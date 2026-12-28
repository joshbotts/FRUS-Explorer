// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ParsedSourceNote

/// The result of parsing a FRUS source note string.
///
/// Cases map to the full range of archival citation patterns observed across the
/// FRUS corpus from 1905 to the present (~322,000 source notes analysed).
///
/// ## Era map
/// | Era | Volume range | Format | Example |
/// |-----|-------------|--------|---------|
/// | File No. | 1907–1920s | `File No. 3767/5.` | State Dept. bare file number |
/// | Decimal | 1910–early 1950s | `740.001121/10-1646` | Central decimal file |
/// | Subject-numeric | 1963–1973 | `Source: …, Central Files 1963–66, POL 14` | Subject-numeric files |
/// | CFPF | 1973–1979 | `Source: …, Central Foreign Policy File, P840114–1808` | P/D/N-Reel |
/// | Narrative | 1950s–present | `Source: REPO, RG N, …` | Fully structured |
///
/// ## NARA queryability
/// - `.naraCollection` — queryable by `description.recordGroupNumber` + lot/series
/// - `.lotFile` — queryable by free-text lot number search (RG 59 or RG 84)
/// - `.presidentialLibrary` — queryable by library name + collection keywords
/// - `.centralFiles` — use static URL path (no API key needed)
/// - `.cfpfFile` — link to CFPF FAQ PDF + AAD Electronic Telegrams database
/// - `.ciaCollection` — not in NARA catalog
/// - `.previouslyPublished`, `.foreignGovernmentArchive`, `.unrecognized` — no query
///
/// Version history:
///   1.0 — Session 23: initial implementation
///   1.1 — Session 118: `tryDecimalFile()` uses only regex-matched range
///   1.2 — Session 130: added `.naraCollection`, `.ciaCollection`; enriched `.lotFile`
///          with `recordGroup`; fixed era-1/2/3 pattern gaps; RG extraction from all
///          narrative notes; front-matter support via `ParsedVolumeSources`
///   1.3 — Session 151: added `.cfpfFile`; fixed lot file regex to handle F-designator
///          (RG 84 post records); expanded period routing to pre-1906, 1906–1910,
///          1963–1973; added AAD Electronic Telegrams detection
///   1.4 — Source Explorer Phase 2 (Session 2026-07-03): relocated unchanged to the
///          `SourceNoteKit` shared target so the SPM eval harness
///          (`SourceNoteEvalGenerator`) and both app targets compile the same parser
///   1.5 — Source Explorer Phase 2 step 2 (Session 2026-07-03): added
///          `.namedFileSeries` for named office-file series and manuscript
///          collections cited without a lot number or repository
///          (`IO Files: US(P)/A/351`, `Conference files, CF 292`,
///          `Roosevelt Papers: Telegram`, `J. C. S. Files`) — the audit §2.2
///          "named file series" class. Stored as `citation_era='named_series'`;
///          no archival-neighbor key yet (the Phase 3 matcher work wires it)
///   1.6 — Source Explorer Phase 3 adversarial-review fixes (Session 2026-07-03):
///          shared lot grammar accepts a plural lead (`Lots 64 D 563 and …`) and a
///          spaced letter suffix (`Lot 61 D 282 A` — norm parity with the legacy
///          doc-side captures); the class gate rejects run-together record-group /
///          records-center forms (`RG59`, `NYFRC 84-84-002`) and numbered-issuance
///          identifiers (NSDM/NSSM/NSAM/NSC/NIE/SNIE/PL, PRC accessions); the
///          citation class scan (`decimalClassLocation`) is bounded to the citation
///          sentence so remark sentences can never contribute a class key
///   1.7 — A18 (index version 70, plan of record decision 77 and the owner's answers of
///          2026-10-20): `subjectNumericAreaWords` takes nine country names the corpus prints
///          in title case; `SubjectNumericDesignation` drops a person's name after the country
///          of a visits or case file, with a space or in parentheses, reads a country in
///          parentheses as the element, refuses a digit token in a no-number designation, and
///          reads through an unbalanced closing parenthesis; `completingShortForm` makes
///          `DOM` `DOM REP`; `joiningLeadSlash` and `droppingClosingSlips` read four slips of
///          punctuation; `frontMatterClassKey` and `frontMatterPrimarySubjectKey(leading:)` key
///          a volume's list of sources as a document's citation is keyed
public enum ParsedSourceNote: Sendable, Equatable {

    /// State Department central files cited through the Department: a decimal file number
    /// (e.g. `740.001121/10-1646`), a bare "File No." number, or a Subject-Numeric file
    /// designation (`POL 27 VIET S`).
    ///
    /// The case does not say which filing era the citation belongs to. It carries the decimal
    /// file of 1910–January 1963, the Numerical File before it, and the Subject-Numeric File of
    /// February 1963–1973 as the 1961–1968 volumes cite it. The era is decided by the citation's
    /// form, which `CollectionKeying.centralFilesForm(parsed:note:)` reads (#1543).
    case centralFiles(recordGroup: String, fileIdentifier: String?)

    /// A note that names the State Department Central Foreign Policy File (CFPF) or one of its
    /// film numbers in its citation, or anywhere when its opening names no place (``opening(of:)``).
    /// The file's records are on P-Reels, D-Reels, and N-Reels, and in the AAD
    /// Electronic Telegrams database.
    ///
    /// A Subject-Numeric file cited under the CFPF's name takes this case too (`Central Foreign
    /// Policy File, 1970–73, POL 27–14 Arab-Israeli`);
    /// `CollectionKeying.centralFilesForm(parsed:note:)` tells those apart (#1543).
    case cfpfFile(fileIdentifier: String?)

    /// State Department lot file. Includes the RG number when it can be extracted.
    /// D-designator lot files belong to RG 59; F-designator lot files belong to RG 84.
    case lotFile(recordGroup: String?, lotNumber: String, fileIdentifier: String?)

    /// Presidential library collection (Kennedy, Johnson, Nixon, Ford, Carter,
    /// Reagan, Bush, Clinton, Hoover Institution, etc.).
    case presidentialLibrary(library: String, collection: String, fileIdentifier: String?)

    /// National Archives or Washington National Records Center record with an
    /// extractable record group number. The most queryable case via NARA API v2.
    case naraCollection(
        recordGroup: String,      // e.g. "59", "330", "306"
        series: String?,          // e.g. "Central Decimal File 1910–1929"
        lotFile: String?,         // e.g. "64 D 199"
        box: String?              // e.g. "736"
    )

    /// CIA accession-based citation using "Job" numbers (e.g. `Job 80-01795R`).
    /// CIA records are not in the public NARA catalog.
    case ciaCollection(jobNumber: String?, box: String?, description: String)

    /// A named file series or manuscript collection cited without a lot number and
    /// without an extractable repository: State Department office files
    /// (`IO Files: US(P)/A/351`, `Conference files, CF 292`, `CFM Files`),
    /// agency series (`JCS Records, CCS 092 Asia`), and personal-paper collections
    /// (`Roosevelt Papers: Telegram`, `Collins Papers, Vietnam File`). The series
    /// name is the match key the Phase 3/4 collection-authority work resolves to a
    /// repository; no repository is asserted at parse time.
    case namedFileSeries(seriesName: String, fileIdentifier: String?)

    /// A foreign government archive. Raw description is preserved for display.
    case foreignGovernmentArchive(description: String)

    /// A previously published source (books, journals, other FRUS volumes).
    case previouslyPublished(citation: String)

    /// No known pattern matched. Raw text is preserved.
    case unrecognized(rawText: String)

    // MARK: - Archival neighbor matching

    /// Whether the "Documents from This Collection" query
    /// (`IndexingPipeline.relatedDocuments(for:)`) can match other documents on this
    /// note's archival key. Mirrors the matching switch in that method, so the Source
    /// Explorer can explain *why* the section is empty rather than silently hiding it.
    public var supportsArchivalNeighbors: Bool {
        archivalNeighborKey != nil
    }

    /// A short human-readable description of the archival key the related-documents query
    /// matches on (a lot number, decimal-file base, or library/collection), or `nil` when
    /// this note type isn't matched.
    public var archivalNeighborKey: String? {
        switch self {
        case .lotFile(_, let lot, _):
            return "Lot \(lot)"
        case .naraCollection(_, _, let lot?, _):
            return "Lot \(lot)"
        // W-17 session 1: the series arm has routed since #217 but never had a key, so
        // Source Explorer told these documents no matching was possible while the
        // pipeline matched them (the mirror this property promises had a hole).
        // Central-files-named RG-59 series stay nil HERE — the parse alone cannot
        // promise a match for them (the arm needs a class location from the raw
        // citation), and `archivalNeighborsWithCohort` supplies the class basis when
        // one resolves.
        case .naraCollection(let rg, let series?, nil, _)
            where !Self.seriesNamesCentralFiles(series):
            return "RG \(rg): \(series)"
        case .presidentialLibrary(let library, let collection, _):
            return "\(library): \(collection)"
        case .centralFiles(_, let fileId?) where fileId.contains("."):
            return fileId.components(separatedBy: "/").first?
                .trimmingCharacters(in: .whitespaces) ?? fileId
        // W-17 session 1: the pre-1910 Numerical File and other dotless file numbers
        // ("File No. 6775/5" — case 6775). Same location rule as the dotted form, admitted
        // only for the validated shape so OCR junk keeps its nil. #1460 round 1: and a
        // Subject-Numeric designator, which lost the `.` its sentence's stop used to supply.
        case .centralFiles(_, let fileId?):
            return Self.dotlessFileLocation(of: fileId) ?? Self.subjectNumericFileLocation(of: fileId)
        // W-17 session 1: a CFPF citation's film segment ("P820123–1320" → film P820123),
        // the only key the 1973–79 electronic-era notes carry.
        case .cfpfFile(let fileId?):
            return Self.cfpfFilmPrefix(of: fileId).map { "Central Foreign Policy File, film \($0)" }
        // #808 routed CIA job numbers but never gave them a key — the same mirror hole
        // as the series arm, found while extending the switch for W-17.
        case .ciaCollection(let job?, _, _):
            return "CIA Job \(job)"
        default:
            return nil
        }
    }

    /// The pre-slash location of a **dotless** central-files identifier, or `nil` when
    /// the shape is not a file number.
    ///
    /// The routing switch historically required a `.` in the identifier to distinguish
    /// `862S.01/10–1646` from bare values — which also excluded the entire pre-1910
    /// Numerical File (`File No. 6775/5`) and the dotless class citations (`320/10512`).
    /// Measured over the live index (2026-08-27): 4,441 dotless `num/num` rows whose
    /// pre-slash locations form real cohorts (`320` → 717 documents, case `6775` → 99),
    /// plus bare all-digit values. The validated admission: the location must start with
    /// a digit and the identifier must either carry a slash or be digits throughout —
    /// which keeps the measured OCR junk (`( less than 1 line not declassified )`,
    /// `/4/63-5/63)`, `012—German`) at `nil`.
    public static func dotlessFileLocation(of fileId: String) -> String? {
        let trimmed = fileId.trimmingCharacters(in: .whitespaces)
        guard let first = trimmed.first, first.isNumber else { return nil }
        if let slash = trimmed.firstIndex(of: "/") {
            let location = trimmed[..<slash].trimmingCharacters(in: .whitespaces)
            guard trimmed.index(after: slash) < trimmed.endIndex,
                  trimmed[trimmed.index(after: slash)].isNumber,
                  !location.isEmpty else { return nil }
            return location
        }
        return trimmed.allSatisfy(\.isNumber) && trimmed.count >= 2 ? trimmed : nil
    }

    /// A Subject-Numeric designator's lead: one to five capitals — or a hyphenated commodity
    /// category, `INCO–WOOL` — an optional parenthesised agency, and the number. The exclusions
    /// are `decimalClassKey`'s subject-numeric shape's own: record groups and records-center
    /// accessions (`RG 59`, `FRC 330-78-0011`) and numbered issuances (`NSC 5412`, `NSAM 55`).
    private static let subjectNumericLeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?!(?:RG|FRC|NYFRC)[\s\d-]|(?:NSDM|NSSM|NSAM|NSC|NIE|SNIE|PL)\b|PRC\s?\d{1,3}\s?A\s?\d)[A-Z]{1,5}(?:[–—-][A-Z]{2,8})?(?:\s?\([A-Z0-9]{1,4}\))?\s?\d"#,
        options: [])

    /// The pre-slash location of a **letter-led** central-files identifier — a Subject-Numeric
    /// designator (`POL 15 HOND`, `DEF 18–3 USSR (MO)`, `INCO–WOOL 17 US–JAPAN`,
    /// `POL 27–14 VIET/ MARIGOLD` → `POL 27–14 VIET`) — or `nil` when the identifier does not open
    /// with one (#1460, review round 1).
    ///
    /// These identifiers reached the neighbour query by accident until #1460: the narrative rule
    /// kept the sentence's full stop (`POL 15 HOND.`), and the dotted arm's `.` test admitted it.
    /// Dropping the stop left them dotless and letter-led, which `dotlessFileLocation(of:)` refuses,
    /// so every one routed nowhere — among them cohorts of identical designators that had real
    /// neighbours (11 documents stored `DEF 18–3 USSR (MO)` in frus1961-63v07-09mSupp). The route
    /// is the one they always took, `relatedByDecimal`'s location match, which goes location-only for
    /// a letter-led ref (`DecimalFileSegment.segment(for:)` refuses one). Only the LEAD is tested,
    /// so a qualifier the class grammar refuses (`(MO)`) still keys its own cohort, while prose
    /// (`Box 1`, `Records of the 40 Committee`) and the title-case slips (`Def 12 NATO`) keep `nil`.
    public static func subjectNumericFileLocation(of fileId: String) -> String? {
        let trimmed = fileId.trimmingCharacters(in: .whitespaces)
        guard let regex = subjectNumericLeadRegex,
              regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) != nil
                || isDigitlessSubjectNumeric(trimmed)
        else { return nil }
        let location = (trimmed.components(separatedBy: "/").first ?? trimmed)
            .trimmingCharacters(in: .whitespaces)
        return location.isEmpty ? nil : location
    }

    /// The primary-subject categories of the two Subject-Numeric handbooks the app ships
    /// (`subject-numeric-labels.json`, the 1963 and 1964–1973 schedules), united: 60 codes (#1514).
    ///
    /// The digit gate cannot recognise a designator that has no number, and the Subject-Numeric
    /// system has one by design — the GENERAL file of a primary subject, filed by country alone
    /// (`POL US–USSR`, `POL ARAB–ISR`). What tells it from a word is the category, so the category
    /// is read from the handbooks' own vocabulary rather than guessed from letters. Copied from the
    /// label table as it stood at index version 69, and its own since (#1644): it decides what
    /// indexing stores, so `SubjectNumericGrammarListPinTests` pins it word for word.
    public static let subjectNumericCategories: Set<String> = [
        "ACC", "AE", "AGR", "AV", "BG", "BUD", "BY", "CON", "CR", "CSM", "CUL", "DEF", "E", "ECIN",
        "EDU", "EDX", "EP", "ES", "FMGT", "FN", "FSE", "FSV", "FT", "HLTH", "INCA", "INCO", "INF",
        "INT", "INTER", "IT", "LAB", "LEG", "MP", "ORA", "ORG", "OS", "PER", "PET", "PO", "POL",
        "PPB", "PPT", "PPV", "PR", "PRO", "PS", "RAD", "REF", "SCI", "SOC", "SP", "STR", "SY", "TEL",
        "TP", "TR", "TRV", "TV", "V", "VEH",
    ]

    /// The words the two handbooks' country and area codes are made of, and the country names the
    /// corpus prints in title case where a code would stand: 164 words. 155 are the words of the
    /// 316 `areas` codes `subject-numeric-labels.json` held at index 69, none longer than six
    /// letters; nine joined at index version 70 (A18, the owner's answer of 2026-10-20) — the
    /// names printed in title case in the 62 Subject-Numeric citations that stored no class, and
    /// in a count over every note: `ARABIA`, `BANGLADESH`, `BURUNDI`, `ITALY`, `KUWAIT`,
    /// `NIGERIA`, `SAUDI`, `SWITZ`, `UGANDA` (`POL Nigeria-US`, `POL Uganda`, `Pol-Italy`, `POL
    /// Iran-Saudi Arabia`, `DEF 18-3 Switz (GE)`). The strict class shape holds a word to six
    /// letters; a longer one is read by ``SourceNoteParser/SubjectNumericDesignation``, as the
    /// capitals `NIGERIA` of `POL 23-9 NIGERIA` always was.
    ///
    /// A country element printed in title case (`POL 27 S Viet`, `POL 1 Eur-US`) is the code in
    /// another case, and these are what tell it from prose (index version 69). The list is its own
    /// since #1644 and no longer follows the label table: it decides what indexing stores, so a
    /// change to it is an index version. `SubjectNumericGrammarListPinTests` pins it word for word.
    public static let subjectNumericAreaWords: Set<String> = [
        "ADEN", "AF", "AFG", "AFR", "AFRICA", "ALB", "ALG", "AM", "AMER", "ANG", "ANT",
        "ARA", "ARAB", "ARABIA", "ARG", "ASIA", "AUS", "BAH", "BANGLADESH", "BAS", "BEL",
        "BOL", "BONIN", "BR", "BRAZ", "BUL", "BURMA", "BURUNDI", "CAMB", "CAN", "CENTO",
        "CHICOM", "CHILE", "CHINAT", "COAS", "COL", "CONGO", "COSTA", "CUBA", "CYP", "CZ",
        "CZECH", "D", "DOM", "E", "EA", "EAST", "ECE", "ECOSOC", "EFTA", "ETH", "EUR", "FAA",
        "FAO", "FIN", "FR", "GA", "GATT", "GER", "GHANA", "GIB", "GR", "GREECE", "GU", "GUAM",
        "GUAT", "GUIN", "HAI", "HAITI", "HK", "HOND", "HUNG", "IA", "ICE", "IND", "INDIA",
        "INDON", "IRAN", "IRAQ", "IS", "ISR", "ISRAEL", "IT", "ITALY", "JAM", "JAPAN", "JCS",
        "JORDAN", "KOR", "KUW", "KUWAIT", "LA", "LAOS", "LAT", "LEB", "LIBYA", "LUX", "MALTA",
        "MEX", "MONG", "MOR", "MOZ", "N", "NATO", "NEA", "NEAR", "NEARE", "NEW", "NIC",
        "NIGERIA", "NR", "OAU", "OECD", "OMAN", "OPEC", "PAK", "PAL", "PAN", "PAR", "PERU",
        "PHIL", "POL", "PORT", "REP", "RHOD", "RICA", "RUM", "RWANDA", "RYU", "S", "SAUD",
        "SAUDI", "SC", "SE", "SEATO", "SOM", "SOMALI", "SP", "SUDAN", "SW", "SWAZ", "SWE",
        "SWITZ", "SYR", "THAI", "THE", "TR", "TUN", "TUR", "U", "UAR", "UGANDA", "UK", "UN",
        "UNRWA", "UR", "US", "USSR", "VEN", "VIET", "VIETN", "W", "YEMEN", "YUGO",
    ]

    /// A Subject-Numeric designator with no number: a handbook category, an optional parenthesised
    /// agency, then a country or area element in capitals (`POL US–USSR`, `POL CHICOM -US`,
    /// `INCO -DRUGS TUR`, `POL IRAN-U.S.`). Nothing lower-case may follow, which is what keeps a
    /// folder title (`POL Files`) and prose out.
    ///
    /// So it also refuses four shapes the corpus prints, and those notes store no file: a country
    /// not in capitals (`POL Laos`), a commodity joined to its category by a dash (`INCO–GRAINS
    /// GATT`; only a numbered one, `INCO–WOOL 17`, is read), an agency with no country (`DEF(MLF)`)
    /// and a title-case category (`Pol Port-US`) — 126 central-file notes in 11 volumes, measured
    /// in #1514's review round 2.
    private static let digitlessSubjectNumericRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^([A-Z]{1,5})(?:\s?\([A-Z0-9]{1,4}\))?(?:\s+[-–—]?\s?|[-–—]\s+)[A-Z][A-Z .–—\-/&]*$"#,
        options: [])

    /// Whether `candidate` is a Subject-Numeric designator that opens with a handbook category
    /// (#1514): `subjectNumericFileLocation(of:)`'s shape, with or without a number, AND a lead in
    /// `subjectNumericCategories` (a commodity category counts by its head, `INCO–WOOL 17`). The lead
    /// shape alone also reads the INR files' transfer numbers (`TIN 980643000019`), folder titles
    /// (`AF–CIA 1962`) and the Department's electronic record numbers (`STARS 199120884–0`), so this is
    /// the test a Department series' segments are read with. It refuses an organization file
    /// (`UN 6 CHICOM`, `NATO 3`), whose lead is no handbook category, which is why the Archives Visit
    /// packet's crib uses a test of its own (`TripPacketExporter.isSubjectNumericDesignation`).
    public static func isHandbookSubjectNumeric(_ candidate: String) -> Bool {
        let trimmed = candidate.trimmingCharacters(in: .whitespaces)
        guard subjectNumericFileLocation(of: trimmed) != nil,
              let lead = trimmed.range(of: #"^[A-Z]{1,5}"#, options: .regularExpression) else { return false }
        return subjectNumericCategories.contains(String(trimmed[lead]))
    }

    /// Whether `candidate` is a Subject-Numeric designator with no number (#1514) — see
    /// `digitlessSubjectNumericRegex`. The category must be one of `subjectNumericCategories`.
    public static func isDigitlessSubjectNumeric(_ candidate: String) -> Bool {
        let trimmed = candidate.trimmingCharacters(in: .whitespaces)
        guard !trimmed.contains(where: \.isNumber),
              let regex = digitlessSubjectNumericRegex,
              let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let category = Range(match.range(at: 1), in: trimmed)
        else { return false }
        return subjectNumericCategories.contains(String(trimmed[category]))
    }

    /// A Subject-Numeric designator printed with its category in title case or joined to its
    /// number by a hyphen (`Def 12 NATO`, `Pol 7 US/ Kennedy`, `Def(MLF)3`, `POL-1 S AFR`), spelled
    /// with the category in capitals and a space before the number (`DEF 12 NATO`, `POL 7 US/
    /// Kennedy`, `DEF(MLF)3`, `POL 1 S AFR`) — the handbooks' spelling (#1460's title-case residue,
    /// folded into #1514). Measured over the corpus, 38 central-file identifiers print a title-case
    /// category, all in frus1961-63v13, and 5 a hyphen, in frus1961-63v18 and v21. Anything that
    /// does not open with a handbook category followed by its number or agency comes back unchanged.
    ///
    /// Only the LEAD is respelled: the country element stays as printed (`Def 15 Sp-US` → `DEF 15
    /// Sp-US`), because no table here says what a title-case country stands for. Respelled rather
    /// than read case-insensitively, because `relatedByDecimal` matches a stored file number both by
    /// `LIKE`, which ignores case, and by `=`, which in SQLite does not: `Def 12 NATO` would meet
    /// `DEF 12 NATO/…` and never `DEF 12 NATO` itself.
    public static func normalizingSubjectNumericLead(_ identifier: String) -> String {
        guard let match = identifier.range(
            of: #"^[A-Za-z]{1,5}(?=\s?\(|\s?\d|-\d)"#, options: .regularExpression)
        else { return identifier }
        let token = String(identifier[match])
        let upper = token.uppercased()
        guard subjectNumericCategories.contains(upper) else { return identifier }
        var rest = String(identifier[match.upperBound...])
        if rest.first == "-", rest.dropFirst().first?.isNumber == true {
            rest = " " + rest.dropFirst()
        }
        return upper + rest
    }

    /// The film-segment prefix of a CFPF identifier (`P820123–1320` → `P820123`,
    /// `D780225–0373` → `D780225`, `N850001–0117` → `N850001`), or `nil` when the identifier
    /// carries no film number. The N-Reels are read since index version 81 (the owner's answer
    /// 797): 91 documents store one and had no archival neighbors, and 43 of them share a film.
    ///
    /// The segment is the only cohort key a CFPF citation has — measured over the live
    /// index (2026-08-27), P-reel segments cluster genuinely (`P820123` → 41 documents)
    /// while whole-identifier equality almost never repeats (largest: 3).
    public static func cfpfFilmPrefix(of fileId: String) -> String? {
        let trimmed = fileId.trimmingCharacters(in: .whitespaces)
        guard let first = trimmed.first, "PDN".contains(first) else { return nil }
        let digits = trimmed.dropFirst().prefix(while: \.isNumber)
        guard digits.count == 6 else { return nil }
        let prefix = String(first) + digits
        // The prefix must be the whole segment: either the identifier ends there or a
        // dash (the corpus prints an en dash; a plain hyphen also occurs) follows.
        let rest = trimmed.dropFirst(prefix.count)
        guard rest.isEmpty || rest.first == "–" || rest.first == "-" else { return nil }
        return prefix
    }

    /// Whether a NARA series name names the State central files — the guard the
    /// indexer's `decimal_class` derivation and the routing switch share, so a series
    /// cohort can never be minted over "Central Files 1967–69" (a container of most of
    /// the era's corpus, which the class arm serves at meaningful grain instead).
    /// "Decimal File" catches the "Central Decimal File 1910–1929" spelling the
    /// pre-1930 volumes use for the same records.
    public static func seriesNamesCentralFiles(_ series: String) -> Bool {
        series.localizedCaseInsensitiveContains("Central Files")
            || series.localizedCaseInsensitiveContains("Central Foreign Policy")
            || series.localizedCaseInsensitiveContains("Decimal File")
    }
}

// MARK: - ParsedVolumeSources

/// Structured data extracted from a FRUS volume's front-matter sources list.
///
/// The front matter (`<div type="sources">` or similar) lists every archive and
/// collection cited in the volume. Parsing it at index time provides context that
/// enriches terse source notes (e.g. a bare "Lot 64 D 199" can be resolved to
/// its full repository and series name from the volume source list).
///
/// Version history:
///   1.0 — Session 130: initial implementation
public struct ParsedVolumeSources: Sendable {
    /// One entry from the front-matter sources list.
    public struct Entry: Sendable {
        public let repository: String?    // e.g. "National Archives and Records Administration"
        public let recordGroup: String?   // e.g. "59"
        public let lotFile: String?       // e.g. "64 D 199"
        public let seriesName: String?    // e.g. "Central Files"
        public let rawText: String
    }
    public let volumeId: String
    public let entries: [Entry]
}

// MARK: - ArchiveCitation (embedded in footnotes)

/// A structured archival citation extracted from editorial note prose.
///
/// Footnotes frequently embed citations like:
/// "…documentation is in National Archives, RG 59, Central Decimal File 1910–1929, Box 736…"
///
/// Version history:
///   1.0 — Session 130: initial implementation
public struct ArchiveCitation: Sendable {
    public let repository: String?
    public let recordGroup: String?
    public let seriesName: String?
    public let lotFile: String?
    public let box: String?
    public let rawText: String
}

// MARK: - SourceNoteParser

/// Parses plain-text FRUS source notes into structured `ParsedSourceNote` values.
///
/// ## Pattern strategy (most-specific to most-general)
///
/// 1. `File No.` variants (era 1) — bare inline file number → `.centralFiles`
/// 2. Inline lot file (`XYZ Files: Lot …`) → `.lotFile`
/// 3. Decimal file number (`862S.01/10-1646`) → `.centralFiles`
/// 4. Bare file number variant (`5727/248.`) → `.centralFiles`
/// 5. AAD Electronic Telegrams reference → `.cfpfFile`
/// 6. Full narrative beginning with "Source:":
///    - CIA Job number → `.ciaCollection`
///    - CFPF / P-Reel / D-Reel / N-Reel → `.cfpfFile`
///    - National Archives + RG number → `.naraCollection`
///    - Lot file phrase → `.lotFile`
///    - Presidential library name → `.presidentialLibrary`
///    - State Dept. central files → `.centralFiles`
///    - Foreign archive → `.foreignGovernmentArchive`
///    - Previously published → `.previouslyPublished`
/// 7. Fallback → `.unrecognized`
///
/// ## Footnote citation extraction
/// `extractCitations(from:)` finds embedded archival citations in editorial note prose.
///
/// ## Lot file designators
/// - **D-designator** (e.g. `63D135`, `68 D 277`): RG 59 — State Dept. lot files
/// - **F-designator** (e.g. `55F44`, `56 F 28`): RG 84 — diplomatic post records
///
/// Version history:
///   1.0 — Session 23: initial implementation
///   1.1 — Session 118: `tryDecimalFile()` extracts only regex-matched range
///   1.2 — Session 130: added NARA/CIA cases; fixed era-1/2/3 patterns; RG extraction;
///          added `extractCitations(from:)` for footnote prose
///   1.3 — Session 151: fixed `lotFileRegex` to handle F-designator (RG 84);
///          added `lotFileRecordGroup(_:)` helper; added `.cfpfFile` routing for
///          Central Foreign Policy Files and AAD Electronic Telegrams;
///          moved CFPF check before tryNARACollection so CFPF notes are correctly
///          classified rather than falling into `.naraCollection`
///   1.4 — Source Explorer Phase 1 (Session 2026-07-03): `classificationMarking(fromSourceNote:)`
///          added — the frus-sources sentence model splits a source note into
///          sentence 1 = archival citation, sentence 2 = classification markings
///          ("Secret; Nodis"), remainder = remarks; the marking sentence is extracted
///          conservatively (marking vocabulary + shape gate, nil rather than junk) and
///          stored in `document_sources.classification`
///   1.5 — Source Explorer Phase 1 adversarial-review fixes (Session 2026-07-03):
///          `classificationMarking` fragment gate hardened — fragments containing an
///          interior `.` (abbreviation splits like "Dissemination to U.S", missing-space
///          run-ons like "Priority.Drafted by Dulles") or starting with a remark verb
///          (`Drafted`/`Sent`/`Received`/`Repeated`) now return nil, closing the
///          ~0.01% junk-value residue found by the full-corpus replay
///   1.6 — Source Explorer Phase 2 (Session 2026-07-03): relocated unchanged into the
///          `SourceNoteKit` shared target (compiled directly into both app targets per
///          the FTS5Store pattern, and consumed as an SPM target by
///          `SourceNoteEvalGenerator`). Grammar untouched; the per-call `#if DEBUG`
///          parse print was removed — it emitted one line per note and would flood the
///          eval harness's 267k-note corpus runs
///   1.7 — Source Explorer Phase 2 step 2 (Session 2026-07-03): era-aware grammar v2,
///          driven by the citations.csv eval harness (audit §2.2 classes):
///          decimal refs with word/office infixes (`893.51 Manchuria/49`,
///          `740.00112 European War 1939/6363`, `396.1 GE/7–854`, `123M431/163`),
///          space-after-dot classes (`501. BC Indonesia/12–248`) and ½-suffix tails;
///          Paris Peace Conference decimal prefixes (`Paris Peace Conf. 185.001/28`
///          → RG 256); `File No.` punctuation/typo variants (`File. No.`, `File No,`,
///          `FileNo.`, `File Not`, `File Nos.`); loose lot styles (lowercase
///          `…files, lot 60 D 665`, lot-leading `Lot 71–D 440, Box 19232`, en/em-dash
///          and run-together designators); presidential-library lead notes without the
///          `Source:` prefix (`Eisenhower Library, Dulles papers, …`); lead-gated
///          manuscript repositories (`Library of Congress`, `Center of Military
///          History`, universities, historical societies); named file series →
///          `.namedFileSeries`; abstract notes with trailing citations
///          (`… Top Secret. 2 pp. Kennedy Library, NSF, …` — the 1961–1963
///          supplement encoding); `Public Papers`/`The Presidential Campaign`
///          previously-published prefixes; `lotFileNorm(_:)` canonical compact
///          lot key (`64D199`) written to `document_sources.lot_file_norm`
///   1.8 — Source Explorer Phase 2 adversarial-review fixes (Session 2026-07-03):
///          (1) colon-styled inline lots cut at the first `:` and trailing `)`
///          stripped in `splitLotAndBox` — `lotFileNorm` hardened the same way —
///          so `C.F.M. Files: Lot M–88: Box 2063` keys as `M88`, not
///          `M88:BOX2063:…` (1,024 corpus rows); (2) `tryAbstractCitationTail`
///          moved BEFORE `tryNamedFileSeries` and leading classification
///          sentences stripped from tails, so abstracts whose summary fits the
///          named-series shape route to the concrete CIA/NARA citation in the
///          tail; lead-anchored `NARA` acronym accepted as a NARA gate;
///          (3) FRC record-group derivation reads outside parentheses only, and
///          "Nixon Presidential Materials" short-circuits to its own
///          `.presidentialLibrary` identity before the FRC fallback (a
///          parenthetical secondary-copy accession can no longer misattribute
///          RG 330 to the NSC H-Files); en/em-dash box numbers (`Box H–115`)
///          extracted; (4) `tryFileNo` bare-`File` pattern keeps dotted
///          decimals intact (`File 093.11141/21.` → `093.11141/21`, not `093`)
///   1.9 — Source Explorer Phase 3 step 1 (Session 2026-07-03): the loose-lot
///          grammar extracted into the public `firstLotReference(in:)` helper so the
///          front-matter side (`SourcesParserDelegate`) recognizes exactly the same
///          lot grammar as the document side — one designator-agnostic shape for
///          both. The shared pattern additionally skips a `File`/`Files` infix
///          (`Lot File 57 D 577`, `Lot Files 74 D 131` — the audit §2.3 greedy-prefix
///          pollution, which previously keyed `lot="Files 74 D 131"` on the
///          front-matter side and missed entirely on the document side)
///   1.10 — Source Explorer Phase 3 verification fixes (Session 2026-07-03): shared
///          decimal / subject-numeric class grammar — `decimalClassKey(_:)` (the
///          anchored shape gate + canonical form: collapsed whitespace, Unicode
///          dashes → ASCII hyphen, bridging TEI front matter's en-dash against the
///          hyphen document notes use) and `decimalClassLocation(inCitation:)`
///          (comma-segment scan with `/`-suffix and sentence-tail cuts) — so the
///          front-matter class leaves and the citing documents write the identical
///          key. Verification found the class path dead end-to-end without this:
///          0 of 2,850 audit class leaves keyed, and no doc-side column to match.
///          Same pass: the shared lot grammar accepts a single trailing letter
///          suffix (`Lot 61 D 282A` — the two sides' norms diverged, `61D282` vs
///          `61D282A`), and the subject-numeric class shape accepts a parenthesized
///          agency qualifier (`AID (US) 15-4 UAR`)
///   1.11 — Source Explorer Phase 4 step 1 (Session 2026-07-03): `citationSentence(of:)`
///          made public (grammar unchanged) so the collection-authority generator
///          (`CollectionAuthorityGeneratorCore`) tokenizes exactly the sentence the
///          class scan is bounded to when deriving leading-segment authority keys
///   1.12 — 2026-09-25 (#1460): a narrative central-files identifier comes from the citation
///          sentence and is never a date (`isDateOnly(_:)`: a year, a month, or a span of them)
///          or a class the sentence split stranded (`790.`), and a class letter printed apart
///          from its class is rejoined first (`756. D.00` → `756D.00`); "Department of State"
///          makes a central-files note only in the citation sentence; a Subject-Numeric
///          designator, left dotless by the dropped stop, keeps a neighbour key
///          (`ParsedSourceNote.subjectNumericFileLocation(of:)`)
///   1.13 — 2026-09-25 (#1460 review round 2): `Thru` joins a date span and ends an open one
///          (`1964 Thru.`, `Feb thru April 1963`), so the INR files' open spans are dates too
///   1.14 — 2026-09-26 (#1489): the narrative identifier passes over the series' era label
///          (`Central Files 1967–69`), a record group (`RG 59`) and a count of withheld text, ends at
///          `Vol. N` or a lower-case segment (prose, a URL), takes the file from behind a leading
///          Central Files label, and keeps a folder title's second year (`Guyana 1969, 1970`); a
///          note led by a U.N. document symbol (`U.N. document S/1511`) is `.previouslyPublished`
///   1.15 — 2026-09-26 (#1489 review round 1): documentation only — the U.N. rule's lead anchor is
///          measured (20 notes name a symbol later, and unanchored 19 would move, most of them
///          wrongly: two arguably are publications, frus1947v01/d28 and frus1952-54v11p2/d756),
///          the lower-case end applies to a segment holding a digit, and `Vol. N` ends the scan
///          with no file
///   1.16 — 2026-10-01 (#1514, #1515 and their fold-ins): a Department of State series that is not
///          the central files is `.namedFileSeries` (`tryDepartmentSeries`), an agency's FOIA reading
///          room and the Department's press releases are `.previouslyPublished`, a note led by the
///          Nixon Presidential Materials is that collection's, and `OAS Files: 60 D 665` is a lot; the
///          narrative identifier stores a Subject-Numeric designator with no number, respells a
///          title-case or hyphenated lead, cuts a classification run on without a stop, keeps an
///          initials stop, and reads past a citation that ends on a bare Central Files label
///   1.17 — index version 69: `decimalClassKey(_:)` also reads a Subject-Numeric designation the
///          strict shape refuses for its spelling alone (`SubjectNumericDesignation`: a space
///          beside a dash, a long country word, a post in parentheses, stops, an ampersand, a
///          country element in title case), and reads a name after a subject number only in a
///          document's own citation; `classKey(ofDesignation:)` and
///          `primarySubjectClassKey(ofDesignation:)`, the class of a file under the primary
///          subject alone; the suffix dash goes only after a number, so the dash between two
///          countries stays; the digitless identifier takes a dash after its category
///   1.18 — index version 72: `classificationMarking(fromOpenerLines:)`, the marking the volumes
///          covering 1932–1954 print in a document's opener above the dateline, read from one
///          `<seg>`'s lines against a closed vocabulary and written as a source note writes its
///          marking ("Secret; Priority"); the index stores it where the note prints none
///   1.19 — index version 73 (#1856): `classificationMarking(fromSourceNote:)` offers its gates,
///          unchanged, every sentence after the first, each as far as a stop before a remark that
///          opens with a digit, and returns the first that passes, so a stop inside the citation
///          ("U.S.", "Vol. I.", an initial) or a digit-led remark ("Eyes Only. 1 page of source text
///          not declassified.") no longer hides the marking; sentence 2 is offered first, so no
///          marking read before changes. `secondSentenceClassificationMarking(fromSourceNote:)` is the
///          reading as it was, for the Archives Visit packet's test of where a citation ends
///   1.20 — 2026-11-11 (FRUS Explorer Light, S22c): `lotFileRecordGroup(_:)` public, unchanged, for
///          `NARALookupAnalyzer`, which moved into FRUSCoreKit, a module apart from this one
///   1.21 — 2026-11-23 (FRUS Explorer Light, S30a): `withoutClosingStop(_:)` public, unchanged, for
///          `TripPacketBuilder.centralFileDesignation(_:)`, which moved into FRUSCoreKit
///   1.22 — 2026-11-26 (decision 191, index version 76): `cfpfFilmNumber(in:)`, the film-number
///          reader the CFPF case always used, public and static, for the footnote grammar's
///          Central Foreign Policy File anchor; unchanged
///   1.23 — 2026-11-29 (L72, #2079, index version 77): `decimalClassLocation(inCitation:)` reads
///          five forms of a decimal number it refused: the class scan strips every label the parser
///          reads before a number (`strippingFileNumberLabel(_:)`: a bare `File`, a doubled `No.`),
///          and `respellingDecimalNumber(_:)` reads a colon after the class, a class spaced after its
///          dot and a qualifier glued to it as the spellings beside them; the Numerical File's case
///          numbers keep no class
///   1.24 — 2026-11-29 (L72, index version 77, the owner's answer to the residue L72 offered): three
///          more forms read as their dotted or spaced spellings are: a dotless class and a file's name
///          (`namedFileClassKey(_:)`: `710 Consultation 3/16a` is `710.Consultation`), a class spaced
///          after its dot before such a name (`collapsingClassPunctuation(_:)`: `710. Consultation`), and
///          a class joined to a hyphenated word (`respellingDecimalNumber(_:)`: `711.0012Anti-War` is
///          `711.0012`)
///   1.25 — 2026-11-29 (L72, index version 77, the owner's answer "Per officer"): an officer's personnel
///          file of class 123 is the officer's key (`personnelFileKey(inCitation:)`), by code (`123 P 14` is
///          `123.P14`, `123.P 282` is `123.P282`) or by name (`123 Stuart, J. Leighton`)
///   1.26 — 2026-11-29 (L72, index version 77, the owner's answer "Take L72's picks"): the residue's
///          other shapes, each read as its usual spelling is (`respellingCitationNumber(_:volumeYear:)`,
///          `respellingItemSeparator(_:)` and `respellingDecimalNumber(_:)`'s new respellings: a
///          letter spaced or glued on, a comma, colon, space or slash for the dot, a dash for the
///          item's slash, the dot dropped, a qualifier after a dash, an agency after a dotless
///          class); a code glued to 123 and a private person's file by name; a labelled
///          three-digit class from the volumes of 1912 (`decimalClassLocation(inCitation:volumeYear:)`);
///          and the parser takes the Commission's personnel files and an officer's name in brackets
///   1.27 — 2026-11-29 (L72, index version 77, the owner's answer "As proposed"): every dotted class in
///          one spelling (`canonicalDecimalSpelling(_:)`), for the 264 classes the index stored under two
///          or three spellings; a country's letter between two full stops joins its class; a class's dot,
///          a space and a letter at a number's head joined before the citation is cut into sentences
///   1.28 — 2026-11-29 (L72, index version 77, found by its measure at the head): a space inside a dotted
///          class's subdivision read joined (`500.A15 a 1/–` is `500.A15a1`, where the scan stored
///          `500.A15`), and a country's letter after a spaced class dot with no full stop after it left
///          unread, a misprint (`790. C11`)
///   1.29 — 2026-12-19 (L144, index version 79, a finding of L72's): `printsClassBeforeSerial(_:key:)` reads a
///          class whose qualifier stands between it and the item's slash, with a dash or a space (`396.1–GE/`,
///          `110.12–McG/`, `501.BB Palestine/`, `740.0011 European War 1939/`), as standing before its serial
///   1.30 — 2026-12-21 (L159, index version 80, the owner's answer 704): `decimalClassLocation(inCitation:volumeYear:)`
///          reads initials after a class as their capitals and the four files printed in words as their initials,
///          as a footnote's clause is read, so a source note keys `740.0011 P. W./79` as `740.0011-PW` and
///          `740.0011 European War 1939/10905` as `740.0011-EW`
///   1.31 — 2026-12-22 (L171, index version 81, the owner's answer 766): `decimalClassLocation(inCitation:volumeYear:)`
///          reads a file's mark, its letter and number, joined to its class however FRUS spaces it (`462.00 R 29/254`
///          is `462.00R29`, where the scan stored `462.00R`), and `canonicalDecimalSpelling(_:)` gives four marks
///          printed in two letterings one
///   1.32 — 2026-12-22 (L171, index version 81, the owner's answer 796): a document is filed by where its source note
///          begins (`opening(of:)`), not by an archive that a later remark names, and its collection, box, lot and file
///          end where the citation ends. The Nixon materials are known under six misprints, and the Bush Library and the
///          Army's history center each have one name
///   1.33 — 2026-12-22 (L171, index version 81, the owner's answer 796): a foreign archive is known by its own name, where
///          "Archives" in any word was enough, and a National Archives note with no record group is a series that archive
///          holds. A printed source in a note's opening keeps a remark's archive from its document
///   1.34 — 2026-12-22 (L171, index version 81, the owner's answer 810): a note whose box, folder or file would be the word
///          "File", "Files" or "Folder" alone gives none
///   1.35 — 2026-12-22 (L171, index version 81, the owner's answer 797): a lot's key ends where the lot's own form ends
///          (`lotFileNorm(_:)`), and an office's initials after a number aren't the lot's letter
///   1.36 — 2026-12-22 (L171, index version 81, the owner's answer 797): a note that cites STARS alone is the Central Foreign
///          Policy File's, and a misprinted "P9L" is the Subject-Numeric category POL
///   1.37 — 2026-12-22 (L171, index version 81, the owner's answer 797): a Central Foreign Policy File note shows the film
///          number its own citation prints, never a remark's, and the number is read in every form the volumes print
///          (`printedFilmNumber(in:)`). An N-Reel has archival neighbors, and a file number before a sentence in lower case
///          is read
///   1.38 — 2026-12-22 (L171, index version 81, the owner's answer 797): a box of one digit is read in the National Archives'
///          notes and the CIA's, and a box's letter with its number (`extractBoxNumber(from:)`)
///   1.39 — 2026-12-22 (L171, index version 81, the owner's answer 797): a lot is filed under the record group its own citation
///          prints (`lotFileRecordGroup(_:citedIn:)`), and by its letter where the citation prints none
///   1.40 — 2026-12-22 (L171, the owner's answer 797): `lotNumberAlone(_:)`, by which the shared list names a lot
///   1.41 — 2026-12-22 (L171, index version 81, the owner's answer 797): a lot is read where "No." stands before its number
///          (`numberedLotRegex`)
///   1.42 — 2026-12-23 (row L175, the owner's answer 807): `citesOnlyFilmFrom1980(_:)`, for the documents of the Central Foreign
///          Policy File that the Department of State still holds; and a film's archival key spells the file's name out, where
///          it printed "CFPF"; and `printedLotNumber(ofKey:)`. Nothing the index stores changes
public struct SourceNoteParser {

    public init() {}

    // MARK: - Public API

    /// OCR corruptions of the collection keyword `Files`, folded before any strategy runs
    /// (#353).
    ///
    /// The scanned volumes misread `Files` as `Flies` and `Piles` — `Defense Flies`,
    /// `Department of the Army Piles` — and the series grammar's keyword alternation
    /// (`[Ff]iles?|[Pp]apers|Records|Collection`) cannot see them, so the whole note fell to
    /// `unrecognized`.
    ///
    /// **A fold, not a widened regex, on purpose.** Widening the alternation would match the
    /// note but store `Defense Flies` as the series name — and `AuthorityLookup` joins on
    /// names, so the corrupt spelling would never join the real `Defense Files` cluster and
    /// would surface verbatim in the UI. Folding first means every consumer sees the name the
    /// archive actually uses; the OCR error belongs to the transcription, not the archive.
    ///
    /// The guard is the keyword POSITION, not the token alone: only a token immediately after
    /// a capitalized word folds, which is the series-name shape. Neither `Flies` nor `Piles`
    /// names any real archival series, but the position check keeps the fold from ever touching
    /// prose.
    private static let ocrFilesFoldRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<=[A-Za-z] )(?:Flies|Piles)\b"#, options: []
    )

    static func foldOCRKeywords(_ text: String) -> String {
        guard let regex = ocrFilesFoldRegex else { return text }
        let ns = NSRange(text.startIndex..., in: text)
        guard regex.firstMatch(in: text, range: ns) != nil else { return text }
        return regex.stringByReplacingMatches(in: text, range: ns, withTemplate: "Files")
    }

    /// `text` with "P9L" read as "POL", the political category of the Department's Subject-Numeric files, which began in
    /// 1963. `frus1961-63v23` d477 gives "Central Files, P9L THAI-US", a slip for the "POL THAI-US" of d476 beside it, and no
    /// other source note or footnote does. With no category to go by, the document went under the Central Decimal File, which
    /// had closed (the owner's answer 797).
    ///
    /// Read before a note's file is and before its class is, so the two agree. What the index stores as the note's own text
    /// stays as printed.
    static func respellingMisprintedCategory(_ text: String) -> String {
        guard text.contains("P9L ") else { return text }
        return text.replacingOccurrences(of: #"\bP9L(?=\s[A-Z])"#, with: "POL", options: .regularExpression)
    }

    /// Parses `sourceNote` and returns the best-matched `ParsedSourceNote`.
    public func parse(_ sourceNote: String) -> ParsedSourceNote {
        let trimmed = Self.respellingMisprintedCategory(Self.foldOCRKeywords(
            sourceNote.trimmingCharacters(in: .whitespacesAndNewlines)))
        guard !trimmed.isEmpty else { return .unrecognized(rawText: sourceNote) }

        // A U.N. document symbol is a publication (#1489). First, because `tryDecimalFile`'s
        // case-insensitive class reads `U.N` as a decimal class and filed these as RG 59.
        if let published = tryUNDocumentSymbol(trimmed) { return published }

        // Era 1 — "File No." variants (bare inline file number)
        if let result = tryFileNo(trimmed) { return result }

        // Era 3b — "XYZ Files: Lot XX D XXX, Box Y" (inline lot file)
        if let result = tryInlineLotFile(trimmed) { return result }

        // Paris Peace Conference decimal file (RG 256, 1919–1931 volumes)
        if let result = tryParisPeaceConference(trimmed) { return result }

        // Era 2 — decimal file number (e.g. "862S.01/10-1646")
        if let result = tryDecimalFile(trimmed) { return result }

        // Era 2 variant — decimal class with word/office infix ("893.51 Manchuria/49")
        if let result = tryDecimalInfixFile(trimmed) { return result }

        // Era 1 variant — bare "File N/N" or bare decimal without letters
        if let result = tryBareFileNumber(trimmed) { return result }

        // Personnel decimal file without an item number ("123 Ward, Angus I.: Telegram")
        if let result = tryPersonnelFile(trimmed) { return result }

        // Decimal class without an item slash ("102.8951: Telegram")
        if let result = tryDecimalNoItem(trimmed) { return result }

        // AAD Electronic Telegrams reference (does not start with "Source:")
        if let result = tryAADTelegrams(trimmed) { return result }

        // Full narrative beginning with "Source:"
        if trimmed.hasPrefix("Source:") {
            return parseNarrative(trimmed)
        }

        // Presidential-library / manuscript-repository lead without "Source:" prefix
        // ("Eisenhower Library, Dulles papers, …" — 1952–1954 encoding)
        if let result = tryLibraryLeadNote(trimmed) { return result }

        // Loose lot styles: lowercase/comma ("PPS files, lot 64 D 563, …") and
        // lot-leading ("Lot 71–D 440, Box 19232") notes
        if let result = tryLooseLotFile(trimmed) { return result }

        // Abstract notes with a trailing citation after a page count
        // ("… Top Secret. 2 pp. Kennedy Library, NSF, …" — 1961–1963 supplements).
        // Checked BEFORE tryNamedFileSeries: an abstract's summary+classification can
        // accidentally fit the named-series shape ("Military production facilities.
        // Secret. 2 pp. CIA Files, Job 80B01285A"), which would swallow the concrete
        // queryable citation in the tail behind a junk series name.
        if let result = tryAbstractCitationTail(trimmed) { return result }

        // Named file series / named collection ("IO Files: US(P)/A/351",
        // "Conference files, CF 292", "Roosevelt Papers: Telegram", "J. C. S. Files")
        if let result = tryNamedFileSeries(trimmed) { return result }

        // Paris Peace Conference council-document series ("HD–46", "BC–29", "WCP–1133")
        if let result = tryCouncilDocumentSeries(trimmed) { return result }

        // A printed source, cited without a `Source:` prefix. This used to be a one-off
        // `hasPrefix("Treaty Series")`, so the bare-note path recognised exactly one
        // publication while the `Source:` path recognised six — and most publication notes are
        // bare (measured: 331 of 527). Both paths now read `previouslyPublishedLeads`, so a
        // lead added for one is a lead for the other.
        if matchesPreviouslyPublished(trimmed) {
            return .previouslyPublished(citation: trimmed)
        }

        // Tail-only by design — see matchesPublishedReprintPhrase.
        if matchesPublishedReprintPhrase(trimmed) {
            return .previouslyPublished(citation: trimmed)
        }

        // A series of the National Archives' with no "Source:" and no record group: "National Archives, SFRC Records,
        // Bricker Amendment Working File" (`frus1952-54v01p2` d343). Last, so it takes only what no other rule reads.
        if trimmed.hasPrefix("National Archives,"), let result = tryAgencyFileSeries(trimmed) { return result }

        return .unrecognized(rawText: trimmed)
    }

    // MARK: - Lot file normalization

    /// Canonical compact form of a lot-file number for exact-match keying:
    /// uppercase, with all whitespace and hyphen/en-dash/em-dash separators removed
    /// (`"64 D 199"`, `"64-D-199"`, `"71–D 440"` → `"64D199"`, `"71D440"`).
    ///
    /// Written to `document_sources.lot_file_norm` at index time alongside the raw
    /// `lot_file`; Phase 3 writes the same normal form from `volume_sources` so the
    /// archival-neighbor matcher becomes a single indexed equality instead of a
    /// formatting-variant fan-out.
    ///
    /// Defensive against colon-chained tails and parenthesis residue that older
    /// parses (or the Phase 3 front-matter side) may carry in a raw lot value:
    /// the value is cut at the first `:`, `(`, or `)` before compaction
    /// (`"M–88: Box 2063"` → `"M88"`, `"68 F 8) Received at 9"` → `"68F8"`), so
    /// the key always reduces to the audit's compact form.
    ///
    /// The number ends where a lot's own form ends (``lotNumberFormRegex``), since what follows it may be the lot's title or
    /// a folder's with no comma between: "64D563 Files of the Policy Planning Staff" is lot 64D563, and "File 84D241" is
    /// 84D241. Until index version 81 those words joined the number, and 38 documents stood apart from their lots in 29
    /// collections of their own (the owner's answer 797).
    ///
    /// - Parameter raw: A lot number in any observed formatting (spacing, ASCII
    ///   hyphen, en/em-dash, lowercase designator).
    /// - Returns: The compact uppercase key.
    public static func lotFileNorm(_ raw: String) -> String {
        let head = raw.components(separatedBy: CharacterSet(charactersIn: ":()")).first ?? raw
        return (lotNumberForm(atStartOf: head) ?? head).uppercased().filter {
            !$0.isWhitespace && $0 != "-" && $0 != "–" && $0 != "—"
        }
    }

    /// A lot's key with the spaces FRUS prints in one: `66D95` → `66 D 95`, `54D361E` → `54 D 361E` (row L175).
    ///
    /// A key that isn't digits, a letter and digits is given back as it is: a bare number (`122`), a letter first (`F132`,
    /// `W745`), and the volumes' own misprints (`6SD366`). Those are 40 of the authority's 1,693.
    ///
    /// - Parameter key: The key ``lotFileNorm(_:)`` makes.
    public static func printedLotNumber(ofKey key: String) -> String {
        key.replacingOccurrences(of: #"^(\d{1,4})([A-Z])(\d+[A-Z]?)$"#, with: "$1 $2 $3", options: .regularExpression)
    }

    /// A lot's number as its note prints it, without words that the note runs on with: "66 A 3542" of "66 A 3542 Vietnam 1962"
    /// (`frus1961-63v02` d237). The shared list names a lot by it where no volume's list of sources names it (the owner's
    /// answer 797).
    /// - Parameter raw: A lot number in any observed formatting.
    /// - Returns: The number, or `raw` where it has a form that ``lotFileNorm(_:)`` takes whole.
    public static func lotNumberAlone(_ raw: String) -> String {
        lotNumberForm(atStartOf: raw) ?? raw
    }

    /// The lot number `text` begins with, without the words after it, or `nil` where it has another form.
    private static func lotNumberForm(atStartOf text: String) -> String? {
        guard let match = lotNumberFormRegex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) ?? Range(match.range(at: 2), in: text) else { return nil }
        return String(text[range])
    }

    /// A lot number in the form most of them have: two to four digits, a letter and up to four digits, in any spacing and
    /// with any dash, after "File" or a repeated "Lot" if the note prints one. It is read from the text as printed, since
    /// "55F124 312 SC" would run together as 55F1243.
    ///
    /// A single letter after it is part of the number ("61 D 282A", "54 D 361 E") unless a slash or another letter follows: an
    /// office's initials begin that way ("Lot 80D212 S/S–I Files"). The second form is a plain number before the word "Lots",
    /// which `frus1948v01p1` d206 repeats ("Lot 428 Lots 428 and 55D323").
    ///
    /// A number in any other form keeps all its text, as it did: "M–88", "F–96", "W–1444" and the volumes' misprints
    /// ("6D379", "64 D").
    private static let lotNumberFormRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\s*(?:(?:Files?|Lots?)\s+)?(?:(\d{2,4}\s*[–—-]?\s*[A-Z]\s*[–—-]?\s*\d{1,4}(?!\d)(?:\s?[A-Z](?![A-Z/]))?)|(\d{1,4})(?=\s+Lots?\b))"#,
        options: .caseInsensitive)

    // MARK: - Decimal / subject-numeric class keys (shared grammar)

    /// Subject-numeric class-leaf shape (`POL 27 ARAB-ISR`, `DEF 6 MLF`, `E 12 IRAN`),
    /// anchored to the whole candidate, with an optional parenthesized agency
    /// qualifier after the class letters (`AID (US) 15-4 UAR` — the P.L. 480 /
    /// assistance classes, frequent in the 1964–1976 volumes). Applied AFTER dash
    /// canonicalization, so only the ASCII hyphen needs to match.
    ///
    /// The leading negative lookahead excludes identifier families that fit the
    /// letters-then-digits shape but are never citable file classes:
    /// - **record-group / records-center forms** — `RG 59`, and the run-together
    ///   `RG59` the TEI actually writes (a bare `\b` cannot fire between a letter
    ///   and a digit, so the original `RG\b` let `RG59` through, storing it as a
    ///   junk class AND masking the genuine class later in the citation);
    ///   `FRC 330-78-0011`, `NYFRC 84-84-002` accessions;
    /// - **numbered issuances** — `NSDM 93`, `NSSM 114`, `NSAM 55`, `NSC 5412`,
    ///   `NIE 11-8`, `SNIE 100-5`, `PL 480` (public-law / program numbers);
    /// - **FRC-style accessions under other prefixes** — `PRC 64 A 2382`
    ///   (digits-A-digits accession shape only; a plain `PRC nn` candidate is
    ///   already unreachable from citation scans, which are sentence-bounded).
    private static let subjectNumericClassRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?!(?:RG|FRC|NYFRC)[\s\d-]|(?:NSDM|NSSM|NSAM|NSC|NIE|SNIE|PL)\b|PRC\s?\d{1,3}\s?A\s?\d)[A-Z]{1,5}(?:\s?\([A-Z0-9]{1,4}\))?\s?\d{1,3}(?:-\d{1,3})*(?:\s[A-Z0-9]{1,6}(?:-[A-Z0-9]{1,6})*)*$"#,
        options: [])

    /// Dotted decimal class-leaf shape (`711.11`, `611.61`, `500.A15A4`): the central
    /// decimal file classification, anchored to the whole candidate.
    ///
    /// The optional trailing `-ALPHA` group admits the dash-suffixed classes the decimal file
    /// uses for programmes and country pairs — `751G.5-MSP` (Mutual Security Program),
    /// `396.1-GE` (Geneva), `711.11-EI` (Eisenhower). Measured: **1,165 documents across 162
    /// such classes** were refused without it, because the suffix survives the `/` cut and then
    /// fails the anchored shape (#353 / N-1). By the time this runs, `decimalClassKey` has
    /// already mapped en/em dashes to the ASCII hyphen, so only `-` needs matching.
    private static let dottedDecimalClassRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\d{2,3}[A-Za-z]{0,2}(?:\.[0-9A-Za-z]+)+(?:-[A-Z]{1,6})?$"#,
        options: [])

    /// A **dotless** three-digit decimal class (`032`, `330`, `362`).
    ///
    /// The decimal file's top-level classes are used directly, without an extension — 1,565
    /// documents across 46 such codes cite one. They cannot join `dottedDecimalClassRegex`,
    /// which requires a dot precisely so a bare number is never mistaken for a class: the
    /// pre-1910 **Numerical File** case numbers (`File No. 3767/5`) look identical otherwise.
    ///
    /// Safe only under `bareClassCandidate(_:)`'s context test, which is why it is separate
    /// rather than an alternation inside the shape above. Anything reaching this regex has
    /// already been shown to sit where a class sits.
    private static let bareDecimalClassRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\d{3}$"#, options: [])

    /// Validates and canonicalizes one decimal / subject-numeric class-leaf candidate.
    ///
    /// This is the single class-shape gate for **both** citation sides — the
    /// front-matter Sources outline (`SourcesParserDelegate.classLeafKey`) and
    /// document source notes (`decimalClassLocation(inCitation:)`) — so a class keyed
    /// from front matter and the same class keyed from a citing document always reduce
    /// to the identical stored form, and the archival-neighbor matcher stays a plain
    /// indexed equality/prefix lookup.
    ///
    /// **Canonical form:** whitespace collapsed to single spaces, trailing periods
    /// stripped, and every Unicode dash (en/em) mapped to the ASCII hyphen. The dash
    /// mapping is load-bearing: TEI front matter writes the class with an en-dash
    /// (`POL 27 ARAB–ISR`) while the same file cited in document source notes uses
    /// the ASCII hyphen (`POL 27 ARAB-ISR`) — verbatim storage on either side can
    /// never match the other. Case is preserved (classes are uppercase by vocabulary;
    /// mixed-case tokens fail the anchored shapes).
    ///
    /// - Parameter candidate: One candidate string (a colon/semicolon segment of a
    ///   front-matter item, or a comma segment of a citation).
    /// - Returns: The canonical class key, or `nil` when the candidate is not a
    ///   class-leaf shape.
    public static func decimalClassKey(_ candidate: String) -> String? {
        decimalClassKey(candidate, readingNamedElements: false)
    }

    /// `decimalClassKey(_:)`, with the one reading only a document's own citation may take.
    ///
    /// - Parameters:
    ///   - candidate: One candidate string.
    ///   - readingNamedElements: Whether a subject number may be followed by one or two words in
    ///     title case that the handbooks' area codes do not hold (`POL 28 Berlin`, `POL 7 US
    ///     Kennedy`). The scan of a citation sentence passes `true`; a front-matter item passes
    ///     `false`, and `SubjectNumericDesignation` says what was measured there.
    static func decimalClassKey(_ candidate: String, readingNamedElements: Bool) -> String? {
        var s = candidate
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        s = droppingClosingSlips(s, unbalancedParenthesis: false)
        guard s.count >= 3, s.count <= 60 else { return nil }
        let asPrinted = s
        s = unifyingSpacedClassSuffix(s)
        let ns = NSRange(s.startIndex..., in: s)
        let isSubjectNumeric = subjectNumericClassRegex?.firstMatch(in: s, range: ns) != nil
        let isDottedDecimal = dottedDecimalClassRegex?.firstMatch(in: s, range: ns) != nil
        if isSubjectNumeric { return completingShortForm(s) }
        // A dotted class in its one spelling (index version 77, the owner's answer "As proposed").
        if isDottedDecimal { return canonicalDecimalSpelling(s) }
        // A Subject-Numeric designation the strict shape refuses for its spelling alone (index
        // version 69). Read from the candidate as printed: `unifyingSpacedClassSuffix` has by
        // now removed a dash that a space follows, and `POL 1 US - USSR` needs it.
        return SubjectNumericDesignation(asPrinted, readingNamedElements: readingNamedElements)?
            .numberedClassKey.map(completingShortForm)
    }

    /// `key` with the one two-word country code the corpus prints cut to its first word completed
    /// (index version 70, the owner's answer of 2026-10-20): three notes of `frus1964-68v32` end at
    /// `POL 2 DOM`, the file its other documents cite as `POL 2 DOM REP`, and two more of the volume
    /// are cut short after `DOM` in mid-sentence. `DOM` alone is no code of the 1963 handbook's list;
    /// `DOM REP` is the Dominican Republic's.
    static func completingShortForm(_ key: String) -> String {
        key.hasSuffix(" DOM") ? key + " REP" : key
    }

    /// The class key of a designation with no subject number (`POL US-USSR`, `AID (US) S VIET`,
    /// `INCO-GRAINS GATT`), or `nil` (index version 69).
    ///
    /// An office may file under the primary subject alone and arrange the papers by country: the
    /// 1963 handbook's Instruction B for `POL` gives `POLITICAL AFFAIRS & REL, France` and, for
    /// relations between countries, `India-Pakistan`. This code calls such a file a
    /// primary-subject file. 1,613 of the corpus's 9,443 Subject-Numeric citations print one, and
    /// until version 69 none of them stored a class. Only `CollectionKeying.centralFilesClass`
    /// calls this, with a designation the form rule read behind a central-files anchor: the
    /// shape alone is a category and some capitals, which `decimalClassKey(_:)` must not accept
    /// from a front-matter item or a footnote.
    ///
    /// - Parameter designation: `CentralFilesReading.designation`.
    /// - Returns: The canonical key, which has no subject number after its head.
    public static func primarySubjectClassKey(ofDesignation designation: String) -> String? {
        var candidate = joiningLeadSlash(designation)
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
        if let slash = candidate.firstIndex(of: "/") { candidate = String(candidate[..<slash]) }
        candidate = candidate.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        candidate = droppingClosingSlips(candidate)
        guard candidate.count >= 3, candidate.count <= 60 else { return nil }
        return SubjectNumericDesignation(candidate, readingNamedElements: true)?.primarySubjectClassKey
            .map(completingShortForm)
    }

    /// The class key of a segment of a row of a volume's list of sources, with a subject number
    /// (index version 70), or `nil`.
    ///
    /// A document's citation and a list's row name the same file, and until 70 the row was read
    /// only where it printed a subject number in a form the strict shape accepted: 259 rows in 67
    /// volumes printed one continued after a slash (`POL 7 US/Harriman`, `POL 15–1 US/KENNEDY`),
    /// each a collection of its own in the authority, with no neighbours badge (#1645). A
    /// letter-led segment is cut at its item slash, as the document side cuts a designation, and
    /// read as ``decimalClassKey(_:)`` reads a candidate: never with a named element, since an
    /// embassy's files are listed by subject title (`DEF 18–4 Defense Affairs`), which the document
    /// side's rule would take for a country. A decimal number keeps its item and stays as it was.
    /// The app's `SourcesParserDelegate` and the authority generator's `FrontMatterSourcesExtractor`
    /// both key through this, segment by segment, as they always keyed through `decimalClassKey`.
    public static func frontMatterClassKey(_ candidate: String) -> String? {
        decimalClassKey(cuttingItemSlash(candidate))
    }

    /// The class key of the designation that LEADS a row of a volume's list of sources and prints
    /// no subject number (index version 70), or `nil`: `POL US-USSR: general U.S.-Soviet relations`,
    /// `EDX AFR-US, Education and Cultural Exchange`. About 670 such rows in 85 volumes stored no
    /// class and were each a collection named by their text (#1645).
    ///
    /// Only the row's leading designation is read so, never a file named inside a row's prose or
    /// list: a paragraph of frus1961-63v04 on the change to subject-numeric filing lists the
    /// files it cites with semicolons between them, and reading its segments keyed the paragraph
    /// as `PER-LODGE`. A row that names a lot is keyed as a lot before this is asked, so an office
    /// file (`E Files: Lot 64 D 452`) never reaches it, and a title in title case (`PER Files`) is
    /// refused as prose.
    public static func frontMatterPrimarySubjectKey(leading candidate: String) -> String? {
        var designation = cuttingItemSlash(candidate)
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        designation = droppingClosingSlips(designation)
        guard designation.count >= 3, designation.count <= 60 else { return nil }
        return SubjectNumericDesignation(designation, readingNamedElements: false)?.primarySubjectClassKey
            .map(completingShortForm)
    }

    /// A letter-led `candidate` cut at its item slash, a slash between its lead and its number
    /// read as a space first (index version 70): `POL 7 US/Harriman` is `POL 7 US`, as the document
    /// side reads `POL 7 US/ NIXON`. A digit-led candidate is returned whole: a decimal number's
    /// slash introduces its item, and the strict shape reads the number without it or not at all.
    static func cuttingItemSlash(_ candidate: String) -> String {
        let text = joiningLeadSlash(candidate).trimmingCharacters(in: .whitespaces)
        guard text.first?.isLetter == true, let slash = text.firstIndex(of: "/") else { return text }
        return String(text[..<slash])
    }

    /// `candidate` with a slash between a letter lead and its subject number read as the space it
    /// stands for (index version 70): `POL /27 ARAB–ISR` and `POL/7 US/ Harriman` are `POL 27 …`
    /// and `POL 7 …`. The cut at the item slash, which every reader makes next, would otherwise
    /// leave the lead alone and the note with no class.
    static func joiningLeadSlash(_ candidate: String) -> String {
        candidate.replacingOccurrences(of: #"^(\s*[A-Za-z]{1,5})\s*/\s*(?=\d)"#, with: "$1 ",
                                       options: .regularExpression)
    }

    /// `candidate` without the stops and the slips of punctuation that close some printed
    /// designations (index version 70): a `]` (`POL 12 CHILE.]`, `File No. 493.00.]`), a stray
    /// comma, and, where `unbalancedParenthesis` allows, a `)` with no `(` to open it (`AID (US)
    /// INDON)`, `NATO 3 NETH(TH))`, and the file a parenthetical copy citation ends with: `(Ibid.,
    /// RG 59, Central Files 1970–73, POL 38–6)`). Each such note stored no class.
    ///
    /// The strict shape admits any one to five letters as a lead, so it never takes the `)`: a
    /// newspaper page in a run-on sentence, `Washington Post, August 22, 1975, p. D15)`, would read
    /// as the class `D15`. Only ``SubjectNumericDesignation``, which holds the lead to a handbook
    /// category, reads through an unbalanced parenthesis.
    static func droppingClosingSlips(_ candidate: String, unbalancedParenthesis: Bool = true) -> String {
        var s = candidate.trimmingCharacters(in: .whitespaces)
        while let last = s.last {
            if last == "." || last == "]" || last == "," {
                s.removeLast()
            } else if last == ")", unbalancedParenthesis,
                      s.filter({ $0 == ")" }).count > s.filter({ $0 == "(" }).count {
                s.removeLast()
            } else {
                break
            }
            s = s.trimmingCharacters(in: .whitespaces)
        }
        return s
    }

    /// A Subject-Numeric file designation read loosely, part by part, so that one the strict class
    /// shape refuses for its spelling can be respelled as the shape wants it (index version 69).
    ///
    /// Measured over a full index at version 68 (the 553 catalogue volumes at corpus `99d851c79`),
    /// 708 document notes print a designation with a subject number that
    /// `subjectNumericClassRegex` refuses, each for one or more of: a space beside a dash
    /// (`DEF 19-3 US- S VIET`, 218 notes), a country token longer than six letters (`POL 3
    /// MALAYSIA`, 227), a post in parentheses (`DEF 18-3 USSR (MO)`, 72), a stop inside the
    /// element (`POL 17 COL-U.S.`, 21), an ampersand (`POL 19 RHOD & NYAS`, 6), a dash joining the
    /// lead to its number (`E-8 INDON`, 3), or a country element not in capitals (237), which this
    /// type leaves refused.
    ///
    /// ## What keeps prose out
    /// The strict shape admits any one to five capitals as a lead and holds the rest to short
    /// capital tokens. This reading is looser about the rest, so it is stricter about the lead:
    /// a handbook category (`ParsedSourceNote.subjectNumericCategories`) or an organization lead
    /// (`CollectionKeying.subjectNumericOrganizationLeads`), in capitals or, for three or four
    /// letters, in title case. Every element token must be capitals or digits.
    struct SubjectNumericDesignation {
        /// The category or organization lead, in capitals.
        let lead: String
        /// A commodity joined to its category by a dash (`GRAINS` of `INCO-GRAINS`), or `nil`.
        let commodity: String?
        /// The agency in parentheses after the lead (`US` of `AID (US)`), without stops, or `nil`.
        let agency: String?
        /// The subject number (`27-14`), or `nil` for a primary-subject file.
        let number: String?
        /// The country or area element, dashes tight and stops removed (`US-S VIET`), or `""`.
        let element: String
        /// A post in parentheses at the end (`MO` of `USSR (MO)`), or `nil`.
        let post: String?

        private static let headRegex: NSRegularExpression? = try? NSRegularExpression(
            pattern: #"^(?!(?:RG|FRC|NYFRC)[\s\d-]|(?:NSDM|NSSM|NSAM|NSC|NIE|SNIE|PL)\b|PRC\s?\d{1,3}\s?A\s?\d)([A-Za-z]{1,5})(?:-([A-Z]{2,8})(?=\s|$))?\s?(?:\(([A-Za-z0-9. ]{1,7})\))?(?:\s?-?\s?(\d{1,3}(?:-\d{1,3})*)(?![\d.]))?"#)

        private static let postRegex: NSRegularExpression? = try? NSRegularExpression(
            pattern: #"\s?\(([A-Z]{2,3})\)$"#)

        /// Reads `candidate`, already spelled with ASCII hyphens and single spaces, or returns
        /// `nil` when it does not open with a known lead or its element is not capitals.
        ///
        /// - Parameters:
        ///   - candidate: The designation as printed.
        ///   - readingNamedElements: Whether one or two words in title case may follow a subject
        ///     number when the handbooks' area codes do not hold them. Only a document's own
        ///     citation is read so: its 23 such words over 142 notes are all names (`Berlin`,
        ///     `Biafra-Nigeria`, `Saudi Arabia`, `Kennedy`, `Warsaw Pact`). A front-matter item
        ///     is not, because a post's files are listed there by subject title, and the rule
        ///     took the title for the country: frus1969-76ve08 prints `DEF 18–4 Defense Affairs,
        ///     Arms Control and Disarmament` and `SOC 14 Human Rights` under two embassies' lots.
        init?(_ candidate: String, readingNamedElements: Bool) {
            // A `)` with no opener closes a slip or a parenthetical citation (index version 70): read
            // through it here, where the lead is held to a handbook category, and nowhere looser.
            let candidate = SourceNoteParser.droppingClosingSlips(candidate)
            guard let regex = Self.headRegex,
                  let match = regex.firstMatch(in: candidate, range: NSRange(candidate.startIndex..., in: candidate)),
                  let leadRange = Range(match.range(at: 1), in: candidate),
                  let whole = Range(match.range, in: candidate) else { return nil }
            let printedLead = String(candidate[leadRange])
            let upperLead = printedLead.uppercased()
            let isTitleCase = (3...4).contains(printedLead.count) && printedLead.first?.isUppercase == true
                && printedLead.dropFirst().allSatisfy(\.isLowercase)
            guard printedLead == upperLead || isTitleCase,
                  ParsedSourceNote.subjectNumericCategories.contains(upperLead)
                    || CollectionKeying.subjectNumericOrganizationLeads.contains(upperLead)
            else { return nil }
            lead = upperLead
            commodity = Range(match.range(at: 2), in: candidate).map { String(candidate[$0]) }
            if let agencyRange = Range(match.range(at: 3), in: candidate) {
                let cleaned = candidate[agencyRange].uppercased().filter { $0 != "." && $0 != " " }
                guard (1...4).contains(cleaned.count) else { return nil }
                agency = cleaned
            } else {
                agency = nil
            }
            number = Range(match.range(at: 4), in: candidate).map { String(candidate[$0]) }

            var rest = candidate[whole.upperBound...].trimmingCharacters(in: .whitespaces)
            // A dash that only joins the number to its element (`POL 27-VIET`).
            if rest.hasPrefix("-") { rest = String(rest.dropFirst()).trimmingCharacters(in: .whitespaces) }
            var trailingPost: String?
            if let postRegex = Self.postRegex,
               let postMatch = postRegex.firstMatch(in: rest, range: NSRange(rest.startIndex..., in: rest)),
               let postWhole = Range(postMatch.range, in: rest),
               let postName = Range(postMatch.range(at: 1), in: rest) {
                trailingPost = String(rest[postName])
                rest = String(rest[..<postWhole.lowerBound])
            }
            post = trailingPost
            // A parenthesised run at the end that is no post (index version 70): a country in
            // parentheses is the element (`DEF 12-5 (GER W)`), and anything else there is a
            // person's name after the country of a visits file (`POL 7 US (LODGE)`, `POL 7 US
            // (Johnson)`), dropped so the note is filed under the country's file, as `POL 7 US/
            // NIXON` is at its slash.
            if let parenthesised = Self.parenthesisedTail(of: rest) {
                let inside = parenthesised.inside.uppercased().split(whereSeparator: { $0 == " " || $0 == "-" })
                if !inside.isEmpty,
                   inside.allSatisfy({ ParsedSourceNote.subjectNumericAreaWords.contains(String($0)) }) {
                    rest = parenthesised.before + " " + parenthesised.inside
                } else if parenthesised.before.isEmpty {
                    // Right after the number and no country: an organization or a subject
                    // (`DEF 18-3 (ENDC)`), which nothing here can tell from a person. Refused,
                    // as before version 70.
                    return nil
                } else {
                    rest = parenthesised.before
                }
            }
            // A stop before a new word is a space (`E.Eur`) and one inside initials goes (`U.S.`
            // is `US`); then dashes tight and spaces single.
            rest = rest.replacingOccurrences(of: #"(?<=[A-Z])\.(?=[A-Z][a-z])"#, with: " ", options: .regularExpression)
                .replacingOccurrences(of: #"(?<=[A-Za-z])\."#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"\s*-\s*"#, with: "-", options: .regularExpression)
                .split(whereSeparator: \.isWhitespace).joined(separator: " ")
            var tokens = rest.split(whereSeparator: { $0 == " " || $0 == "-" })
            func inCapitals(_ token: Substring) -> Bool {
                token == "&" || ((1...12).contains(token.count)
                    && token.allSatisfy { ($0.isASCII && $0.isUppercase) || $0.isNumber })
            }
            func inTitleCase(_ token: Substring) -> Bool {
                (2...12).contains(token.count) && token.allSatisfy { $0.isASCII && $0.isLetter }
                    && token.first?.isUppercase == true && token.dropFirst().allSatisfy(\.isLowercase)
            }
            func isAreaWord(_ token: Substring) -> Bool {
                ParsedSourceNote.subjectNumericAreaWords.contains(token.uppercased())
            }
            // A person's name after the country (index version 70): a title-case word that is no
            // area code, after a capitals element and a subject number, is the visitor or the
            // subject of a case file (`POL 7 US Connally`, `Pol 7 US Kennedy`, `PS 7-1 US- USSR
            // Barghoorn`), and the note is filed under the country's file. A title-case word first
            // is a place the area codes lack (`POL 28 Berlin`, `POL 27 Biafra-Nigeria`) or an area
            // word in title case (`DEF 18-3 Switz (GE)`), which the rule below reads. The cut comes
            // before the count of words,
            // so a note cut short in mid-sentence (`POL 2 DOM Crimmins and officers of the Political
            // and Economic sections of the Embassy`) keeps its file.
            if number != nil,
               let name = tokens.firstIndex(where: { inTitleCase($0) && !isAreaWord($0) }),
               name > 0, tokens[..<name].allSatisfy(inCapitals) {
                rest = String(rest[..<tokens[name].startIndex])
                    .trimmingCharacters(in: CharacterSet(charactersIn: " -"))
                tokens = rest.split(whereSeparator: { $0 == " " || $0 == "-" })
            }
            guard tokens.count <= 6, !rest.hasPrefix("-"), !rest.hasSuffix("-") else { return nil }
            // A designation with no subject number and a run of digits in its element is a garble
            // (`POL Nigeria 03`, `FT CHICOM-1 US`, `POL US-USSR 5`), not a file (index version 70):
            // no country or area code is a number. The one shape kept is a commodity in capitals
            // joined to its subject number by a space (`INCO FIBERS 17 US-JAPAN`, `INCO DRUGS 17 US`),
            // which the handbook writes `INCO-FIBERS 17` and the corpus prints both ways; its key
            // is as version 69 stored it.
            if number == nil, tokens.contains(where: { $0.allSatisfy(\.isNumber) }),
               rest.range(of: #"^[A-Z]{2,12} \d{1,3}(?:-\d{1,3})*(?: |$)"#, options: .regularExpression) == nil {
                return nil
            }
            if tokens.allSatisfy(inCapitals) {
                element = rest
            } else {
                // A country element not in capitals. Each word is capitals or title case, and
                // either every title-case word is one of the handbook's own area codes (`POL 27 S
                // Viet`, `POL Laos`), or, in a document's own citation, a subject number stands
                // before one or two words (`POL 28 Berlin`, `POL 27 Biafra-Nigeria`). Anything
                // longer or lower is prose.
                guard tokens.allSatisfy({ inCapitals($0) || inTitleCase($0) }) else { return nil }
                let wordsAreAreaCodes = tokens.allSatisfy { inCapitals($0) || isAreaWord($0) }
                guard wordsAreAreaCodes
                        || (readingNamedElements && number != nil && tokens.count <= 2) else { return nil }
                element = rest.uppercased()
            }
        }

        /// A parenthesised run closing `rest` that `postRegex` did not take, apart from what
        /// stands before it: `("US", "LODGE")` for `US (LODGE)`, `("", "GER W")` for `(GER W)`;
        /// `nil` for none, or for one holding anything but letters, spaces, dashes and stops.
        private static func parenthesisedTail(of rest: String) -> (before: String, inside: String)? {
            let trimmed = rest.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasSuffix(")"), let open = trimmed.lastIndex(of: "(") else { return nil }
            let inside = trimmed[trimmed.index(after: open)..<trimmed.index(before: trimmed.endIndex)]
                .trimmingCharacters(in: .whitespaces)
            guard !inside.isEmpty,
                  inside.allSatisfy({ $0.isLetter || $0 == " " || $0 == "-" || $0 == "." }) else { return nil }
            return (String(trimmed[..<open]).trimmingCharacters(in: .whitespaces),
                    inside.replacingOccurrences(of: ".", with: ""))
        }

        /// The lead with its commodity and agency: `POL`, `INCO-GRAINS`, `AID (US)`.
        private var head: String {
            lead + (commodity.map { "-" + $0 } ?? "") + (agency.map { " (" + $0 + ")" } ?? "")
        }

        private var tail: String {
            (element.isEmpty ? "" : " " + element) + (post.map { " (" + $0 + ")" } ?? "")
        }

        /// The class key of a designation with a subject number, spelled as the strict shape
        /// spells one (`DEF 19-3 US-S VIET`, `DEF 18-3 USSR (MO)`), or `nil` for a primary-subject file.
        var numberedClassKey: String? {
            guard let number else { return nil }
            return head + " " + number + tail
        }

        /// The class key of a primary-subject file (`POL US-USSR`, `AID (US) S VIET`, `DEF (MLF)`), or `nil`
        /// for a designation with a number or one that names nothing after its lead.
        var primarySubjectClassKey: String? {
            guard number == nil, !element.isEmpty || agency != nil || commodity != nil else { return nil }
            return head + tail
        }
    }

    /// Removes the three spacings FRUS uses inside a class that mean nothing (#353 / N-1b).
    ///
    /// - **after the class dot** — `501. BC` is the class stored elsewhere as `501.BC`, whose
    ///   sibling `501.BB` already carries 1,331 documents, so this joins an established class
    ///   rather than inventing one. 891 documents.
    /// - **after the class dot, before the name of a file** (index version 77) — `710. Consultation
    ///   (2)/2a` is `710.Consultation (2)/2a`, the spelling 186 notes print. 70 notes.
    /// - **after a suffix dash** — `751G.5– MSP` is the third spelling of the suffix #688
    ///   unified, and removing the dash lets the space rule finish the job. 796 documents.
    ///
    /// Applied to the whole candidate before any rule runs, so the tokenising rules see the
    /// same string the whole-candidate gate does — a first draft collapsed only inside
    /// `decimalClassKey` and `501. BC Indonesia/…` still failed, because `leadingClassKey`
    /// split the *uncollapsed* text into `501.` / `BC` / `Indonesia`.
    static func collapsingClassPunctuation(_ raw: String) -> String {
        var s = raw
        if let re = classDotSpaceRegex {
            // Join with `.` when the class has no extension yet (`501. BC` → `501.BC`, the
            // form its sibling `501.BB` is stored in) and with `-` when it already has one
            // (`840.50. UNRRA` → `840.50-UNRRA`, matching the 145 notes that spell the same
            // class `840.50 UNRRA`). A single template gets one of the two wrong, and the
            // corpus check found it: `840.50.UNRRA` would have been a third key for one class.
            let ns = s as NSString
            var out = ""
            var cursor = 0
            for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
                out += ns.substring(with: NSRange(location: cursor, length: m.range.location - cursor))
                let headEnd = m.range(at: 1).location + m.range(at: 1).length
                let alreadyExtended = ns.substring(to: headEnd).contains(".")
                out += ns.substring(with: m.range(at: 1))
                out += alreadyExtended ? "-" : "."
                out += ns.substring(with: m.range(at: 2))
                cursor = m.range.location + m.range.length
            }
            out += ns.substring(from: cursor)
            s = out
        }
        // A class spaced after its dot before the name of a file filed under it (index version 77): `710.
        // Consultation (2)/2a` is the file 186 notes print `710.Consultation (2)/204b`, and the sentence split,
        // which ends a sentence at a stop, a space and a capital, cut it after `710.`, as it cut `501. BC`. Only a
        // dotless three-digit class that no digit, stop, slash or dash runs into, and only where the item's slash
        // follows the name before any clause punctuation, so the last digits of a dated item before a
        // classification (`611.93/8–255. Confidential.`) keep their sentence.
        if let re = classDotSpaceNameRegex {
            s = re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "$1.")
        }
        // The suffix dash is a NUMBER's own (index version 69): the first dash of the candidate,
        // when a space follows it and the word it ends begins with a digit (`751G.5– MSP`, `123–
        // Cumming`). Until then the first dash went whatever stood before it, and a
        // Subject-Numeric designation printed `POL 27 INDIA – PAK` lost the dash between its two
        // countries: 178 notes stored such a class (`POL 27 INDIA PAK`) and 77 such a file number,
        // 228 notes in all, beside the thousands that store the file with its dash.
        if let dash = s.firstIndex(where: { $0 == "-" || $0 == "–" || $0 == "—" }),
           s.index(after: dash) < s.endIndex, s[s.index(after: dash)] == " ",
           let word = s[..<dash].split(whereSeparator: { $0 == " " || $0 == "," }).last,
           word.first?.isNumber == true {
            s.remove(at: dash)
        }
        return s
    }

    /// A class dot followed by space and a short **all-caps** token — `501. BC`.
    ///
    /// Three constraints, each paying for itself:
    /// - a **digit** before the dot, so ordinary abbreviations (`Dept. of State`) are untouched;
    /// - **two or more** capitals, and
    /// - no lowercase after them.
    ///
    /// The last two are what keep this off a sentence boundary. A first version matched a
    /// single capital and rewrote `Central Files, POL 29. Secret` into `POL 29.Secret`,
    /// destroying the boundary the parse depends on — **158 subject-numeric classes were lost**
    /// (`POL 29`, `DEF 18-6`, `DEF 18-4`) before the corpus check caught it.
    private static let classDotSpaceRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(\d)\.\s+([A-Z]{2,6})(?![a-z])"#, options: [])

    /// A dotless three-digit class, its dot and a space before a word in title case that runs to the item's
    /// slash with no clause punctuation between: `710. Consultation (2)/2a` (index version 77).
    private static let classDotSpaceNameRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<![\d./–—-])(\d{3}[A-Z]?)\.\s+(?=[A-Z][a-z]+[^,/.;:]*/)"#, options: [])

    /// Rewrites a **space**-separated class suffix to the dash form, so `751G.5 MSP` and
    /// `751G.5–MSP` reduce to the same stored key.
    ///
    /// The decimal file writes programme and country suffixes both ways, and the space form is
    /// the more common: **4,851 notes across 277 classes**, against 2,029 across 260 for the
    /// dash. **126 classes appear in both spellings**, so leaving them unreconciled splits those
    /// classes in two — and, worse, the space form used to fall through to the leading-token
    /// rule and be stored as the *bare* class, silently merging `751G.5 MSP` with the unrelated
    /// unsuffixed `751G.5`. Reported on `frus1952-54v13p1/d416`
    /// (`751G.5 MSP /10–553: Telegram`), which is why this is narrow rather than clever.
    ///
    /// The suffix must be **the entire remainder** and short all-caps. That is what keeps
    /// `740.00119 EW (39)`, `740.00119 EW (Peace)` and `740.00119 European War 1939` out of it:
    /// each carries its own qualifier, they are distinct subdivisions of one decimal class, and
    /// deciding whether `EW` and `European War` are the same file is an archival judgement this
    /// parser is not equipped to make. They keep falling to the bare class — identically for
    /// both spellings, which is the property that actually matters.
    static func unifyingSpacedClassSuffix(_ candidate: String) -> String {
        let candidate = collapsingClassPunctuation(candidate)
        guard let space = candidate.firstIndex(of: " ") else { return candidate }
        let head = String(candidate[..<space])
        let tail = String(candidate[candidate.index(after: space)...])
        // The head must be a **dotted decimal**. That is the whole guard, and it is genuinely
        // load-bearing: the subject-numeric classes are legitimately space-separated
        // (`POL 27 ARAB-ISR`), and rewriting one to `POL-27 ARAB-ISR` fails the subject-numeric
        // shape outright — a valid class would be lost, not merely mis-keyed.
        //
        // Deliberately no shape test on `tail`. `decimalClassKey` re-gates the joined string
        // through `dottedDecimalClassRegex`, whose `-[A-Z]{1,6}` group already decides what a
        // suffix may be; a duplicate test here was unobservable under mutation. One definition
        // of the shape, in the regex.
        guard !tail.isEmpty,
              dottedDecimalClassRegex?.firstMatch(
                in: head, range: NSRange(head.startIndex..., in: head)) != nil
        else { return candidate }
        return head + "-" + tail
    }

    /// Extracts the decimal / subject-numeric class **location** from a central-files
    /// document citation, in the canonical form of `decimalClassKey(_:)`.
    ///
    /// The scan is **bounded to the citation sentence**: a note's remark sentences
    /// routinely cite numbered issuances and secondary copies ("… Secret. For the
    /// full text of NSDM 91, see …"), and an unbounded first-passing-segment scan
    /// stored those identifiers as the row's class whenever the citation sentence
    /// itself had no class-shaped segment. The citation sentence is the **first
    /// sentence naming the central files** ("Central Files", "Central Foreign
    /// Policy", or the `CF` abbreviation) — not blindly sentence 1, because the
    /// 1961–1963 abstract notes put the citation in the *tail* ("Discussion of
    /// import restrictions. Confidential. 13 pp. Department of State, Central
    /// Files, 100.4/7–2762."). When no sentence names them, sentence 1 stands in
    /// (the bare decimal-leading notes: "611.41/3–553. Foreign Service despatch.").
    /// A remark's "ibid., 033.84A11/10–158" secondary reference is never reached:
    /// either the citation sentence already named the central files (the remark
    /// sentence is not the first) or the note has none and only sentence 1 is
    /// scanned.
    ///
    /// Within that sentence, comma segments are scanned in order and the first that
    /// passes the class gate wins, after cutting an item suffix at the first `/`
    /// (`788.5/9–1361` → `788.5`, `POL 27-14 ARAB-ISR/SANDSTORM` → `POL 27-14 ARAB-ISR`)
    /// and, failing that, a trailing sentence at the first `". "`
    /// (`POL 27 ARAB-ISR. Secret; Immediate…` → `POL 27 ARAB-ISR`). The `". "` cut is
    /// tried second so dotted decimals (`788.5`) are never split on their own dot.
    ///
    /// Before any of that, initials printed after a class are read as the capitals they stand for
    /// (`FootnoteCitationScanner.joiningInitials(_:)`), and European War, Pacific War, Moral Embargo
    /// and European Advisory Commission, printed in words after a class, as their initials
    /// (`FootnoteCitationScanner.givingQualifiersAsInitials(_:)`), so a source note is keyed as a
    /// footnote's clause has been since index version 79 (plan of record row L159, the owner's answer
    /// 704, index version 80). `740.0011 P. W./79` is `740.0011-PW`, which the scan read as the class
    /// letter `740.0011P`, and `740.0011 E.W./7–2444` and `740.0011 European War 1939/10905` are
    /// `740.0011-EW`, where the scan left the initials and the words out of the key. A source note and
    /// a footnote printing one file give it one key. And first of all, a file's mark printed with spaces
    /// is joined to its class (`FootnoteCitationScanner.joiningFileMarks(_:)`, plan of record row L171, the
    /// owner's answer 766, index version 81): `462.00 R 29/254` is `462.00R29`, as `462.00R296/2613½` always was
    /// `462.00R296`.
    ///
    /// Callers gate by classification: only central-files-shaped notes
    /// (`.centralFiles`, `.cfpfFile`, and `.naraCollection` whose series names the
    /// central files) should be scanned, so box numbers or council-document ids in
    /// other repositories' citations can never masquerade as a class.
    ///
    /// - Parameters:
    ///   - text: The raw citation text (wrapper already stripped).
    ///   - volumeYear: The year of the volume the note is printed in (`volumeYear(ofVolumeId:)`), by which a labelled
    ///     three-digit class is read from the volumes of 1912 and a number's respellings are left alone before 1910
    ///     (index version 77), or `nil`, which reads no labelled three-digit class and makes every respelling.
    /// - Returns: The canonical class location, or `nil` when no segment is a class leaf.
    public static func decimalClassLocation(inCitation text: String, volumeYear: Int? = nil) -> String? {
        // A footnote's reading of initials and of the four files in words (index version 80, the owner's answer 704),
        // and of a file's mark (index version 81, answer 766). A footnote's clause reaches here read so already, and
        // reading it again changes nothing.
        let reading = FootnoteCitationScanner.classReading(of: respellingMisprintedCategory(text))
        // Every dotted class in its one spelling (index version 77, the owner's answer "As proposed").
        return readClassLocation(inCitation: reading, volumeYear: volumeYear).map(canonicalDecimalSpelling)
    }

    /// The class `text` gave until index version 81, where it prints a file's mark, or its class's letter, apart from the
    /// class: `800.51W` for `800.51 W 89/—`, and `352.1153` for `352.1153 St 2/1` (plan of record row L171, the owner's
    /// answer 766). A choice a reader stored under that class follows the note to the file it is keyed on now.
    ///
    /// - Parameters:
    ///   - text: The raw citation text (wrapper already stripped).
    ///   - volumeYear: The year of the volume the note is printed in, as `decimalClassLocation(inCitation:volumeYear:)`
    ///     reads it.
    /// - Returns: `decimalClassLocation(inCitation:volumeYear:)`'s class with the mark left as printed, or `nil` where
    ///   `text` prints no mark apart, so its class is the one it always gave, or gives none.
    public static func decimalClassWithoutItsMark(inCitation text: String, volumeYear: Int? = nil) -> String? {
        guard FootnoteCitationScanner.joiningFileMarks(text) != text else { return nil }
        let reading = FootnoteCitationScanner.givingQualifiersAsInitials(FootnoteCitationScanner.joiningInitials(text))
        return readClassLocation(inCitation: reading, volumeYear: volumeYear).map(canonicalDecimalSpelling)
    }

    /// `decimalClassLocation(inCitation:volumeYear:)`'s reading, before the class is given its one spelling.
    private static func readClassLocation(inCitation text: String, volumeYear: Int?) -> String? {
        // An officer's personnel file, read before the sentence split cuts `J. Leighton` after its initial and the comma
        // split cuts the surname from the given names (index version 77).
        if let key = personnelFileKey(inCitation: text) { return key }
        // Collapse `501. BC` **before** the sentence split, not after. The sentence-boundary
        // regex ends a sentence at a period followed by whitespace and a capital, so
        // `501. BC Indonesia/1–2045` is cut to the citation sentence `"501. "` and the class
        // is gone before any rule here runs. Collapsing first is why this is not simply a
        // segment-level fix — 891 documents. The number's own respellings come first too
        // (index version 77): a comma for the class's dot is cut by the comma split, and a full
        // stop after "Central Files" by the sentence split.
        let citation = citationSentence(of: collapsingClassPunctuation(
            respellingCitationNumber(writingLeadingFileLabel(text), volumeYear: volumeYear)))
        for segment in citation.components(separatedBy: ",") {
            // A slash between a lead and its number is a space (index version 70): `POL /27 ARAB–ISR`.
            // And an item separated by something other than its slash is given one (index version 77).
            var candidate = respellingItemSeparator(joiningLeadSlash(segment))
            let filesAnItem = candidate.contains("/")
            if let slash = candidate.firstIndex(of: "/") {
                candidate = String(candidate[..<slash])
            }
            // The early volumes label the class rather than leading with it: "File No.
            // 861.00/1234" is 21,960 documents over 1,064 classes, every one refused because
            // the label rides in the segment and `File No. 861.00` is not class-shaped.
            let stripped = strippingFileNumberLabel(candidate)
            // A labelled segment can never yield a *dotless* class: `File No. 376/5` is a
            // Numerical File case number, and accepting `376` from it fabricates a class out
            // of a filing sequence. The dot requirement used to carry this distinction on its
            // own; now that dotless classes are admitted, the label has to.
            let wasLabelled = stripped != candidate
            // A class with a full stop and no subdivision before its item's slash, `File No. 731./52.` (index version
            // 77): the full stop says it is a class, labelled or not.
            if filesAnItem, let key = dotWithNoSubdivisionClass(stripped) { return key }
            candidate = respellingDecimalNumber(collapsingClassPunctuation(stripped))
            if let key = decimalClassKey(candidate, readingNamedElements: true) { return key }
            if let tail = candidate.range(of: ". "),
               let key = decimalClassKey(String(candidate[..<tail.lowerBound]),
                                         readingNamedElements: true) {
                return key
            }
            // A class followed by prose inside one segment: "740.0011 Four Power Pact/20"
            // (2,837 documents when #353 added the rule). The `/` cut leaves "740.0011 Four Power
            // Pact", which the whole-candidate gate rejects, and there is no ". " to cut at.
            if let key = leadingClassKey(candidate) { return key }
            if !wasLabelled || readsLabelledBareClass(candidate, volumeYear: volumeYear),
               let key = bareClassCandidate(candidate) { return key }
            if !wasLabelled, filesAnItem, let key = namedFileClassKey(candidate) { return key }
        }
        return nil
    }

    /// The class of a file filed under a dotless class by a name (index version 77, the owner's answer of
    /// 2026-11-29): `710 Consultation 3/16a` and `710 Conference W and PW/12–2144`, the conference files of class
    /// 710, and `026 China/8–1747`.
    ///
    /// Read as the dotted spelling is: the class and the first word of the name, joined by the class dot. That is
    /// the key the 186 notes printing `710.Consultation (2)` store, and `leadingClassKey(_:)` gives `710.Peace
    /// Agenda` the key `710.Peace`. The rest of the name, a meeting's number and a qualifier are left out, as a
    /// spaced qualifier is (`811.20200 (D)` is `811.20200`).
    ///
    /// Only where a class sits: an unlabelled segment whose item the scan cut at its slash, so a Numerical File
    /// case number (`File No. 774 …`) and a name the number files no item under give none. Class 123 is left
    /// out: its subdivisions are officers' files, by code (`123 Ei 6`) or by name (`123 Biddle Anthony J. D.`),
    /// not files named for a subject.
    static func namedFileClassKey(_ candidate: String) -> String? {
        let trimmed = candidate.trimmingCharacters(in: .whitespaces)
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        guard let match = namedFileRegex?.firstMatch(in: trimmed, range: range),
              let number = Range(match.range(at: 1), in: trimmed),
              let word = Range(match.range(at: 2), in: trimmed),
              trimmed[number] != "123" else { return nil }
        return decimalClassKey("\(trimmed[number]).\(trimmed[word])")
    }

    /// A dotless three-digit class, a space, and a word in title case: the head of a named file's number.
    private static let namedFileRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(\d{3}[A-Z]?)\s+([A-Z][a-z]+)\b"#, options: [])

    /// Whether a labelled three-digit number is read as its class (index version 77, the owner's answer of 2026-11-29,
    /// "Take L72's picks", E): from the volumes of 1912, `File No. 195/82` in `frus1917Supp02v01`. Before, the same shape
    /// is a Numerical File case (`File No. 774/42.`), which the label says, and FRUS 1911 still prints case numbers. A
    /// number of class 9 is none (`944/93–95`, a misprint). The volume's year is the caller's: the class reader cannot
    /// see it, and `nil` reads no labelled number, as before.
    static func readsLabelledBareClass(_ candidate: String, volumeYear: Int?) -> Bool {
        guard let volumeYear, volumeYear >= 1912 else { return false }
        return candidate.trimmingCharacters(in: .whitespaces).first.map { $0 != "9" } ?? false
    }

    /// The three digits of a class printed with a full stop and no subdivision (`731.`), or `nil` (index version 77).
    static func dotWithNoSubdivisionClass(_ candidate: String) -> String? {
        let trimmed = candidate.trimmingCharacters(in: .whitespaces)
        guard trimmed.count == 4, trimmed.hasSuffix("."), trimmed.dropLast().allSatisfy(\.isNumber) else { return nil }
        return String(trimmed.dropLast())
    }

    /// `key`, a dotted decimal class, in the one spelling a class has (index version 77, the owner's answer of 2026-11-29,
    /// "As proposed", for the 264 classes the index stored under two or three spellings, 1,536 notes on the spellings
    /// fewer of them print):
    /// 1. **A class letter in capitals**, one that stands alone after the class number or between digits: `760d.61` is
    ///    `760D.61`, `500.A15a3` is `500.A15A3`, as NARA's catalogue writes them and most notes print them (944 notes of
    ///    `867N.01`, 54 of `867n.01`). A word keeps its letters (`710.Consultation`, `812.00Sonora`), and so do two
    ///    letters together (`123.Sm61`).
    /// 2. **A one-letter qualifier joins the class with no dash**, as the Department's notation writes it: `462.00-R` is
    ///    `462.00R`, `893.102-S` is `893.102S`. The dash was the kit's own, joining a spaced letter (`462.00 R/8–3145`).
    ///    **Two or more letters keep their dash**, as most notes print them: `740.0011EW` is `740.0011-EW`. A letter
    ///    with its number is a file's mark, joined before the class is read (`462.00 R 29` is `462.00R29`, index
    ///    version 81, `FootnoteCitationScanner.joiningFileMarks(_:)`).
    /// 3. **A full stop inside a subdivision is dropped**: `740.00.119` is `740.00119`, `839.5.1` is `839.51`. A
    ///    country letter printed between the class's full stop and the subdivision's joins the class first, as its usual
    ///    spelling has it (`856.E.00` is `856E.00`, `756. D.00` is `756D.00`): five such classes, six notes, in a full
    ///    index at 77.
    /// 4. **Four marks printed both ways have a small second letter** (``marksWithASmallLetter``, index version 81):
    ///    `824.6363ST2` is `824.6363St2`.
    ///
    /// A key with a space (an officer's name, a Subject-Numeric file) or no dot is returned as it is, and so is a dash
    /// before a letter and a digit (`711.11-E1`), the four groups the rule leaves apart.
    public static func canonicalDecimalSpelling(_ key: String) -> String {
        guard key.first?.isNumber == true, !key.contains(" ") else { return key }
        let joined = countryLetterBetweenDotsRegex?.stringByReplacingMatches(
            in: key, range: NSRange(key.startIndex..., in: key), withTemplate: "$1$2.") ?? key
        guard let dot = joined.firstIndex(of: ".") else { return joined }
        var characters = Array(String(joined[...dot]) + joined[joined.index(after: dot)...].filter { $0 != "." })
        for index in characters.indices where characters[index].isLowercase {
            let before = index > 0 ? characters[index - 1] : " "
            let after = index + 1 < characters.count ? characters[index + 1] : " "
            if !before.isLetter && !after.isLetter { characters[index] = Character(characters[index].uppercased()) }
        }
        let s = givingItsMarkASmallLetter(String(characters))
        guard let match = qualifierRegex?.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
              let body = Range(match.range(at: 1), in: s), let letters = Range(match.range(at: 2), in: s) else { return s }
        return s[letters].count == 1 ? String(s[body]) + s[letters] : String(s[body]) + "-" + s[letters]
    }

    /// The marks of two letters that FRUS prints both in capitals and with the second one small, in the second spelling,
    /// as it prints most such marks: Standard Oil's `St 2` is `ST 2` in `frus1937v05` (`824.6363 ST 2/81`), and the Saint
    /// Lawrence Waterway's `Sa 29`, the Swan Islands' `Sw 2` and `Am 33` are printed both ways too (plan of record row
    /// L171, index version 81). A closed list, found by listing every mark a full index holds in two letterings:
    /// capitals before a number can be initials, as in `840.51FC53`.
    static let marksWithASmallLetter = ["Am33", "Sa29", "St2", "Sw2"]

    /// `key`, its mark in ``marksWithASmallLetter``'s spelling where it is one of them and stands right after the
    /// class's digits.
    private static func givingItsMarkASmallLetter(_ key: String) -> String {
        guard let mark = marksWithASmallLetter.first(where: { key.hasSuffix($0.uppercased()) }),
              key.dropLast(mark.count).last?.isNumber == true else { return key }
        return key.dropLast(mark.count) + mark
    }

    /// A class that ends on a digit and then capitals, with a dash between them or none.
    private static let qualifierRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(.*\d)-?([A-Z]+)$"#, options: [])

    /// Whether `clause` prints the class `key` names immediately before an item's slash, in any spelling the one
    /// spelling folds (`860c.01/198` for `860C.01`, `462.00-R/12` for `462.00R`): the footnote grammar's serial
    /// evidence (#834), which read `key` as literal text until index version 77 gave every class one spelling, and
    /// then refused 283 footnote citations whose class has a lowercase letter.
    ///
    /// Since index version 79 (plan of record row L144, a finding of L72's), a class whose qualifier stands between
    /// it and the slash stands before its serial too, when the class reader reads the class, its qualifier and the
    /// slash as `key`: with a dash, `396.1–GE/7–2255` (the file `396.1-GE`), `751G.5—MSP/` and `110.12–McG/10–1762`
    /// (the file `110.12`, whose name the reader drops), and spaced, `501.BB Palestine/9–2247`, `740.00119
    /// EW/1–2045` and `740.0011 European War 1939/10905`, the spellings a source note's class is read in as one file.
    /// Until then the qualifier hid the serial, so a footnote's file of any of these shapes was refused as a number
    /// with none.
    ///
    /// - Parameters:
    ///   - clause: A footnote's clause, as `FootnoteCitationScanner` splits it.
    ///   - key: The class the clause yields (`decimalClassLocation(inCitation:volumeYear:)`).
    /// - Returns: Whether the class stands before its serial's slash.
    public static func printsClassBeforeSerial(_ clause: String, key: String) -> Bool {
        let collapsed = collapsingClassPunctuation(clause)
        if collapsed.range(of: NSRegularExpression.escapedPattern(for: key) + #"\s*/"#,
                           options: [.regularExpression, .caseInsensitive]) != nil { return true }
        let range = NSRange(collapsed.startIndex..., in: collapsed)
        // The class as printed, given its one spelling; or the class with its qualifier, as the class reader reads
        // it with the item's slash after it.
        let readsAsKey: (NSTextCheckingResult) -> Bool = { match in
            guard let printed = Range(match.range(at: 1), in: collapsed).map({ String(collapsed[$0]) }) else {
                return false
            }
            return canonicalDecimalSpelling(printed) == key || decimalClassLocation(inCitation: printed + "/") == key
        }
        if let regex = classBeforeSlashRegex, regex.matches(in: collapsed, range: range).contains(where: readsAsKey) {
            return true
        }
        guard let spaced = spacedQualifierBeforeSlashRegex else { return false }
        return spaced.matches(in: collapsed, range: range).contains(where: readsAsKey)
    }

    /// A dotted class as a clause may print it, a qualifier joined to it by a dash included, and the slash after it.
    private static let classBeforeSlashRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<![0-9A-Za-z.])(\d{2,3}[A-Za-z]{0,2}(?:[.\-–—][0-9A-Za-z]+)+)\s*/"#, options: [])

    /// A dotted class, a space and a qualifier that opens on a capital, of one word or more and with a year or none,
    /// and the slash after it (index version 79): `501.BB Palestine/`, `740.00119 EW/`, `711.00111 Armament
    /// Control/`, `740.0011 European War 1939/`. The dot is required, so a count in prose (`1,500 Tons/day`) prints
    /// no class here.
    private static let spacedQualifierBeforeSlashRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<![0-9A-Za-z.])(\d{2,3}[A-Za-z]{0,2}\.[0-9A-Za-z]+(?:[.\-–—][0-9A-Za-z]+)*"#
            + #"\s+[A-Z][A-Za-z.&'’]*(?:\s+(?:[A-Z][A-Za-z.&'’]*|of|and|the|for))*(?:\s+\d{4})?)\s*/"#,
        options: [])

    /// A country's class (6, 7 or 8), its full stop, a letter and a full stop before a digit: `856.E.00`.
    private static let countryLetterBetweenDotsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^([6-8]\d{2})\.([A-Za-z])\.(?=\d)"#, options: [])

    /// The year a volume's id opens with (`frus1917Supp02v01` → 1917), or `nil`: the era
    /// `decimalClassLocation(inCitation:volumeYear:)` and `CollectionKeying.numericalFileCase(ofFileNumber:volumeYear:)`
    /// read a number in.
    public static func volumeYear(ofVolumeId volumeId: String) -> Int? {
        guard volumeId.hasPrefix("frus") else { return nil }
        let digits = volumeId.dropFirst(4).prefix(4)
        guard digits.count == 4, digits.allSatisfy(\.isNumber) else { return nil }
        return Int(digits)
    }

    /// Whether a note printed in this volume can be a source note. In a volume of 1906 or earlier none can, whatever
    /// its tag says (the owner's answer 795).
    ///
    /// Those volumes don't say where a document is kept. Their files still tag 2,034 notes in 45 volumes with
    /// `type="source"` (corpus `e971439bc`), and each is a mark or a heading of the book's own: "[Translation.]",
    /// "[Extract.]", "No. 263.", an enclosure's "A." The first file numbers are printed in the volumes for 1907
    /// ("File No. 3767/5.").
    ///
    /// The index, the files made from the volumes, and the page all ask this one function, so that a mark can't be a
    /// source in one of them and text in another. Its words stay in the document's text.
    ///
    /// - Parameter volumeId: The volume's id (`frus1865p4`), whose year is the one the volume covers. An id that gives
    ///   no year is taken for a later volume's.
    public static func volumeCanHaveSourceNotes(_ volumeId: String) -> Bool {
        guard let year = volumeYear(ofVolumeId: volumeId) else { return true }
        return year > lastYearWithoutSourceNotes
    }

    /// The last year whose volumes print no source notes (``volumeCanHaveSourceNotes(_:)``).
    private static let lastYearWithoutSourceNotes = 1906

    /// `note`, where it can say where its document is kept, and `nil` where it can't: the volume has no source notes
    /// (``volumeCanHaveSourceNotes(_:)``), or the note's words are only a mark of the book's own (``isPrintedMark(_:)``).
    ///
    /// For whatever hands a document's note on: the page to Source Explorer, and the index to a collection's *Source:*
    /// line. An index made before the rule still holds the marks, and so does a window that was opened before it. The
    /// page asks it of each note too, by the note's own words, to know which notes to draw as words.
    ///
    /// - Parameters:
    ///   - note: The note as the page or the index has it.
    ///   - volumeId: The id of its volume. A caller that knows none gets the note back.
    public static func sourceNote(_ note: String?, inVolume volumeId: String?) -> String? {
        guard let note, let volumeId else { return note }
        return volumeCanHaveSourceNotes(volumeId) && !isPrintedMark(note) ? note : nil
    }

    /// Whether a note's own words are only a mark of the book's own, which cites nothing: "[Enclosure]", "[Extract]",
    /// "Tab A", "[Annex 1—Tab A]".
    ///
    /// The volumes after 1906 do print source notes, and tag these marks as the same (corpus `e971439bc`). Most head an
    /// attachment, after the document's own source note. Two other kinds count as marks:
    /// - a despatch's number, printed above it ("No. 2285");
    /// - the notice printed in place of an attachment that is withheld, where it names no source ("[Top Secret. 13 pages
    ///   not declassified]").
    ///
    /// Every word decides, and one that isn't a mark's makes the note a source: "Annex 2953b" is the Reparation
    /// Commission's number for a document, "[Source: … 2 pages not declassified.]" names the withheld document's file,
    /// and "(No file number found.)" says that there is no source to name.
    ///
    /// The page and the index both ask this, as they ask ``volumeCanHaveSourceNotes(_:)``.
    ///
    /// - Parameter words: The note's own words, without those of a footnote inside it: 28 marks hold one ("[Attachment]",
    ///   then a footnote's "Top Secret; Alpha.").
    public static func isPrintedMark(_ words: String) -> Bool {
        let parts = words.lowercased().split { !$0.isLetter && !$0.isNumber }
        if parts.contains(where: { markWords.contains(String($0)) }) {
            return parts.allSatisfy { part in
                markWords.contains(String(part)) || wordsBesideAMark.contains(String(part)) || isMarkLabel(part)
            }
        }
        if parts.count == 2, parts[0] == "no" { return isDigits(parts[1]) }
        return parts.suffix(3) == ["pages", "not", "declassified"]
            && parts.dropLast(3).allSatisfy { classificationWords.contains(String($0)) || isDigits($0) }
    }

    /// The words that make a note a mark (``isPrintedMark(_:)``), in lower case.
    private static let markWords: Set<String> = [
        "enclosure", "enclosures", "inclosure", "inclosures", "subenclosure", "attachment", "attachments",
        "subattachment", "annex", "annexes", "appendix", "tab", "exhibit", "part", "extract", "extracts", "translation",
        "paraphrase", "postscript", "unnumbered",
    ]

    /// The words a mark may hold beside those: what the enclosure is ("[Enclosure—Telegram]"), where it belongs
    /// ("Appendix to Enclosure “B”", "Section VI—Annex A"), and the pieces of "[Sub enclosure]" and "Annex No. 1".
    private static let wordsBesideAMark: Set<String> = [
        "document", "draft", "memorandum", "telegram", "section", "to", "sub", "no",
    ]

    /// The words of a classification, in the notice printed for an attachment that is withheld.
    private static let classificationWords: Set<String> = ["top", "secret", "confidential"]

    /// Whether `part` is the letter or number a mark goes by: "A", "3", "II".
    private static func isMarkLabel(_ part: Substring) -> Bool {
        part.count == 1 || part.allSatisfy { "ivx".contains($0) } || (part.count == 2 && isDigits(part))
    }

    /// Whether `part` is written in the digits 0 to 9.
    private static func isDigits(_ part: Substring) -> Bool {
        part.allSatisfy { $0.isASCII && $0.isNumber }
    }

    // MARK: - A number's own respellings (index version 77)

    /// The lead a file number follows at the head of a note: the central files' wording, a *File No.* label, or none.
    private static let numberLead =
        #"(?:Source:\s*)?(?:Department of State[.,]?\s*)?(?:Central (?:Decimal )?Files?[.,:]?\s*)?(?:File[d]?\s*[.,]?\s*(?:Nos?[.,t]?\s*[.,]?\s*){0,2})?"#

    /// `text` with the respellings that must come before the citation is cut into sentences and segments (index
    /// version 77, the owner's answer of 2026-11-29, "Take L72's picks"), each read as its usual spelling is:
    /// - a full stop, or no comma, after "Central Files" before a class (`Central Files. 611.93/5–1156.`, `Central
    ///   Files 840.1901/3–757.`), at which the sentence split ended the citation, given its comma;
    /// - a comma or a colon for the class's dot (`File No. 822,032.`, `731:51/32.`, `412, 11/39.`), at which the comma
    ///   split cut the class;
    /// - a slash for the class's dot before its item's slash (`File No. 763/72112/2556`);
    /// - a class's dot, a space and a letter before a digit (`756. D.00/5–258.`, `500. A 4e/23`), at which the sentence
    ///   split ended the citation after `756.`: a country's letter joined to its class (`756D.00`), and a subdivision's
    ///   to the subdivision (`500.A4e`); but not a country's class (6 to 8) whose letter has no full stop after it, a
    ///   misprint left unread (`790. C11/6–558`, Nepal's `790C.11`), where a subdivision letter would name a class no
    ///   note has;
    /// - a space inside a dotted class's subdivision before its item's slash (`500.A15 a 1/–`, `500.A 4 e/434`,
    ///   `710.G 1A/127`, `500. A15A 5/549`), at which the scan stopped and stored the class above it (`500.A15`, the
    ///   Preparatory Commission's, for the 1927 Geneva Naval Conference's `500.A15a1`): the subdivision read unspaced,
    ///   its elements digits or single letters, so a word after it is still a named file's (`500.C Covenant/62`);
    /// - the dot dropped, in a number no Numerical File case reaches, 26,000 or more (`File No. 86100/2262` is
    ///   `861.00`, `812512/318` is `812.512`), or of four digits before a dated item (`7405/10–351` is `740.5`): the
    ///   Numerical File's cases run to about 26,000, and a dated item is the decimal file's from 1945.
    ///
    /// None is made in a volume before 1910, where a number is the Numerical File's or the volume's own
    /// (`frus1864p1`'s `57013/1.`); a caller that cannot say the year makes them all.
    static func respellingCitationNumber(_ text: String, volumeYear: Int?) -> String {
        if let volumeYear, volumeYear < 1910 { return text }
        var s = text
        for (regex, template) in citationRespellings {
            guard let regex else { continue }
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
        }
        if let regex = spacedSubdivisionRegex,
           let match = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
           let head = Range(match.range(at: 2), in: s), let tail = Range(match.range(at: 3), in: s),
           s[tail].contains(where: \.isWhitespace) {
            s = String(s[..<head.upperBound]) + s[tail].filter { !$0.isWhitespace } + String(s[tail.upperBound...])
        }
        if let regex = droppedDotRegex,
           let match = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
           let lead = Range(match.range(at: 1), in: s), let head = Range(match.range(at: 2), in: s),
           let tail = Range(match.range(at: 3), in: s), let after = Range(match.range(at: 4), in: s) {
            let number = Int(String(s[head]) + String(s[tail])) ?? 0
            let datedItem = s[after].range(of: #"^/\d{1,2}[–-]\d{3,4}"#, options: .regularExpression) != nil
            if number >= 26_000 || (s[tail].count == 1 && datedItem) {
                s = String(s[..<lead.upperBound]) + String(s[head]) + "." + String(s[tail]) + String(s[after])
            }
        }
        return s
    }

    /// `respellingCitationNumber(_:volumeYear:)`'s respellings by template, in order.
    private static let citationRespellings: [(NSRegularExpression?, String)] = [
        (try? NSRegularExpression(pattern: #"(Central Files?)\.?\s+(?=\d{3}[A-Za-z]?(?:\.\d|/))"#), "$1, "),
        (try? NSRegularExpression(pattern: "^(" + numberLead + #")(\d{3}[A-Z]?)\s?[,:]\s?\.?(?=\d{2})"#), "$1$2."),
        (try? NSRegularExpression(pattern: "^(" + numberLead + #")(\d{3})/(\d{2,})(?=/)"#), "$1$2.$3"),
        (try? NSRegularExpression(pattern: "^(" + numberLead + #")([6-8]\d{2})\.\s+([A-Z])\.(?=\d)"#), "$1$2$3."),
        (try? NSRegularExpression(pattern: "^(" + numberLead + #")([0-59]\d{2})\.\s+([A-Z])\s*(?=\d)"#), "$1$2.$3"),
    ]

    /// A dotted class's subdivision that opens with a capital letter, at the head of a note, and the rest of the
    /// subdivision before its item's slash, in elements of digits (and the letters after them) or single letters with
    /// spaces among them: the lead, the class and its letter, and the rest.
    private static let spacedSubdivisionRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^(" + numberLead + #")(\d{3}\.[A-Z])((?:\s*\d[0-9A-Za-z]*|\s+[A-Za-z](?![A-Za-z]))+)(?=\s*/)"#,
        options: [])

    /// A number of four to six digits before its item's slash at the head of a note: the lead, the class's three
    /// digits, the rest, and what follows.
    private static let droppedDotRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^(" + numberLead + #")(\d{3})(\d{1,3})(/.*)$"#, options: [])

    /// `segment`, a comma segment of a citation, with its item given its slash where the print separated it otherwise,
    /// before the item is cut (index version 77): a dash for the slash (`838.00–1374`, `893.331–1/19`), a full stop for
    /// it before a dated item (`674.84A.1–2257`), the item in brackets (`103.9169[/2–645]`); and a file a note was filed
    /// with (`F.W. 824.6363/10–2846`), read as its number.
    static func respellingItemSeparator(_ segment: String) -> String {
        var s = segment
        for (regex, template) in itemRespellings {
            guard let regex else { continue }
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
        }
        return s
    }

    /// The *File No.* label a segment may still carry, which the item's respellings read past.
    private static let segmentLabel = #"\s*(?:File[d]?\s*[.,]?\s*(?:Nos?[.,t]?\s*[.,]?\s*){0,2})?"#

    /// `respellingItemSeparator(_:)`'s respellings by template, in order.
    private static let itemRespellings: [(NSRegularExpression?, String)] = [
        (try? NSRegularExpression(pattern: #"^\s*F\.?\s?W\.?\s*(?=\d{3})"#), ""),
        (try? NSRegularExpression(pattern: "^(" + segmentLabel + #"\d{3}[A-Z]?\.[0-9A-Za-z]+)\s*\[\s*/"#), "$1/"),
        (try? NSRegularExpression(
            pattern: "^(" + segmentLabel + #"\d{3}[A-Z]?\.[0-9A-Za-z]+?)\.(\d{1,2}[–-]\d{3,4})(?=[.\s]|$)"#), "$1/$2"),
        (try? NSRegularExpression(
            pattern: "^(" + segmentLabel + #"\d{3}[A-Z]?\.[0-9A-Za-z]+)[–-](?=\d+(?:/|\.?\s*$))"#), "$1/"),
    ]

    /// The key of an officer's personnel file of class 123, or `nil` (index version 77, the owner's answer of
    /// 2026-11-29, "Per officer"): one key per officer, as the 38 notes that print a dotted code store theirs
    /// (`123.G35`).
    ///
    /// - **By code**: the officer's letters and number joined to the class, `123 P 14/48a` → `123.P14` (Page's file in
    ///   London), `File No. 123 Ei 6/101` → `123.Ei6`; and a dotted code spaced from its number whole, `123.P 282/73` →
    ///   `123.P282`, where the class grammar read `123.P`.
    /// - **By name**: the class and the name as printed, `123 Stuart, J. Leighton/…` → `123 Stuart, J. Leighton`, with
    ///   an initial printed without its full stop given one (`Angus I` is `Angus I.`), and in the later volumes' dash
    ///   form the dash dropped and the name ended before the classification (`123– Wadsworth, George. Secret; …` →
    ///   `123 Wadsworth, George`).
    ///
    /// Read before the citation sentence is cut, since the sentence split ends `J. Leighton` after its initial and the
    /// comma split parts the surname from the given names. Only where the note opens with the file's number, after the
    /// central files' lead or a *File No.* label. Two officers of one surname stay apart (`123 Service, John S.`, `123
    /// Service, Richard M.`); an officer whose name is printed two ways is two keys, the cost the owner took (19 of the
    /// 106 surnames of a full index at version 76). A name with no comma before its given names (`123– Bonsal Philip W.`)
    /// is not read.
    ///
    /// Since the owner's answer to L72's list of the residue's other shapes ("Take L72's picks"): a code glued to the
    /// class (`123W85/171` → `123.W85`), a name in the editors' brackets (`123 [Ward, Angus I.]`), and a private person's
    /// file by name under the three classes the notes file people under, `130`, `032` and `128` (`130 Petrides, Basil`,
    /// `032–Kalonji, Isaac/3–557`), which have no officer's code.
    ///
    /// - Parameter text: The raw citation text.
    /// - Returns: The officer's or the person's key, or `nil` where the note does not open with such a file.
    static func personnelFileKey(inCitation text: String) -> String? {
        let s = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard let lead = personnelLeadRegex?.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
              let leadRange = Range(lead.range, in: s), let classRange = Range(lead.range(at: 1), in: s) else { return nil }
        let cls = String(s[classRange])
        let rest = String(s[leadRange.upperBound...])
        if cls == "123",
           let code = personnelCodeRegex?.firstMatch(in: rest, range: NSRange(rest.startIndex..., in: rest)),
           let letters = Range(code.range(at: 1), in: rest), let digits = Range(code.range(at: 2), in: rest) {
            return "123.\(rest[letters])\(rest[digits])"
        }
        return personnelName(in: rest).map { "\(cls) \($0)" }
    }

    /// An officer's name as the personnel key holds it, from what follows `123` (`personnelFileKey(inCitation:)`): the
    /// surname, a comma, and the given names up to the item's slash, a colon or a semicolon, or before a word that
    /// begins the note's next sentence (`Secret`, `Drafted`), or after a name the sentence ends on (`George.`).
    static func personnelName(in rest: String) -> String? {
        var body = rest
        // A name the editors supplied in brackets is the name (`123 [Gauss, Clarence E.]`).
        if body.trimmingCharacters(in: .whitespaces).hasPrefix("["), let close = body.firstIndex(of: "]") {
            body = String(body[..<close]).replacingOccurrences(of: "[", with: "")
        }
        if let end = body.firstIndex(where: { "/:;".contains($0) }) { body = String(body[..<end]) }
        guard let match = personnelSurnameRegex?.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
              let surname = Range(match.range(at: 1), in: body),
              let head = Range(match.range, in: body) else { return nil }
        var given: [String] = []
        for piece in body[head.upperBound...].split(separator: " ") {
            var token = String(piece)
            let comma = token.hasSuffix(",")
            if comma { token.removeLast() }
            let bare = token.hasSuffix(".") ? String(token.dropLast()) : token
            if personnelStopWords.contains(bare) { break }
            if bare.count == 1, let letter = bare.first, letter.isLetter {
                // An initial, its full stop supplied where the print left it off.
                given.append(bare.uppercased() + "." + (comma ? "," : ""))
                continue
            }
            if personnelSuffixesAndAbbreviations.contains(bare) {
                given.append(token + (comma ? "," : ""))
                continue
            }
            guard let first = bare.first, first.isUppercase,
                  bare.dropFirst().allSatisfy({ $0.isLetter || "'’-".contains($0) }) else { break }
            given.append(bare + (comma ? "," : ""))
            // A name followed by its full stop ends the sentence, and the name.
            if token.hasSuffix(".") { break }
        }
        if let last = given.last, last.hasSuffix(",") { given[given.count - 1] = String(last.dropLast()) }
        guard !given.isEmpty else { return nil }
        return "\(body[surname]), " + given.joined(separator: " ")
    }

    /// The lead an officer's or a person's file number follows, through its class: the central files' wording, a *File
    /// No.* label, or none, then one of the classes the notes file people under, and a space, a full stop, a dash, a
    /// bracket or a code's capital.
    private static let personnelLeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Source:\s*)?(?:Department of State[.,]?\s*)?(?:Central (?:Decimal )?Files?[.,:]?\s*)?(?:File[d]?\s*[.,]?\s*(?:Nos?[.,t]?\s*[.,]?\s*){0,2})?(123|130|032|128)(?=[\s.–\[-]|[A-Z])"#,
        options: [])

    /// An officer's code after `123`: a space, a full stop or nothing, a capital and up to two letters, its number, and
    /// the item's slash, a colon or the end.
    private static let personnelCodeRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:\s+|\.\s*)?([A-Z][A-Za-z]{0,2})\s?(\d+)\s*(?=[/½:]|$)"#, options: [])

    /// An officer's surname after `123`, and the comma that ends it: a dash allowed before it, and a second word.
    private static let personnelSurnameRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\s*[–-]?\s*([A-Z][A-Za-z'’]+(?:[ -][A-Z][A-Za-z'’]+)?),\s*"#, options: [])

    /// Words that begin a source note's next sentence, which no officer's given name is: where the name stops.
    private static let personnelStopWords: Set<String> = [
        "Secret", "Confidential", "Top", "Limited", "Official", "Unclassified", "Restricted", "Personal", "Eyes",
        "Priority", "Niact", "Immediate", "Drafted", "Received", "Repeated", "Sent", "Transmitted", "Also", "No",
        "Strictly", "Cleared", "Approved", "Printed", "Telegram", "Despatch", "Airgram", "Circular", "Enclosure",
        "See", "The", "This", "These", "That", "It", "In", "For", "On", "At", "According", "Attached", "Another",
        "Copies", "Copy", "Not", "Letter", "Memorandum", "Message", "Instruction", "Translation", "Draft",
    ]

    /// A name's suffixes and the abbreviations of given names and titles the notes print, kept with their full stops.
    private static let personnelSuffixesAndAbbreviations: Set<String> = [
        "Jr", "Sr", "II", "III", "IV", "2d", "3d", "Wm", "Chas", "Geo", "Jas", "Thos", "Jno", "Saml", "Benj", "Gen",
        "Adm", "Col", "Capt", "Maj", "Lt", "Dr", "Mr", "Mrs", "Hon", "Rev",
    ]

    /// The class key of a file designation the form rule found (`POL 26-1 S VIET`, `POL 7 US/
    /// Kennedy`), or `nil` when the class grammar refuses it.
    ///
    /// The designation is cut at its item slash and spelled as the scan spells a segment, then
    /// offered to `decimalClassKey(_:)` whole.
    ///
    /// - Parameter designation: `CentralFilesReading.designation`.
    /// - Returns: The canonical class key.
    public static func classKey(ofDesignation designation: String) -> String? {
        var candidate = joiningLeadSlash(designation)
        if let slash = candidate.firstIndex(of: "/") { candidate = String(candidate[..<slash]) }
        return decimalClassKey(collapsingClassPunctuation(candidate), readingNamedElements: true)
    }

    /// A dotless three-digit class, accepted only where a class belongs.
    ///
    /// The segment must be **exactly** three digits after the `/` cut — no label, no prose.
    /// That is what separates `Central Files, 032/1–2855` (a class) from the Numerical File's
    /// `File No. 3767/5` (a case number, four digits and label-prefixed) and from a bare
    /// number appearing anywhere else in a citation. The `/` that preceded the cut is itself
    /// part of the evidence: a class is what stands to the left of the item suffix.
    static func bareClassCandidate(_ candidate: String) -> String? {
        let trimmed = candidate.trimmingCharacters(in: .whitespaces)
        let ns = NSRange(trimmed.startIndex..., in: trimmed)
        guard bareDecimalClassRegex?.firstMatch(in: trimmed, range: ns) != nil else { return nil }
        return trimmed
    }

    /// Strips an early-volume `File No.` label from a class candidate.
    ///
    /// The 1906–1930s volumes cite the decimal file as `File No. 861.00/1234` rather than
    /// naming the central files, so the citation-sentence anchor falls through to sentence 1
    /// and the segment still carries the label. Matching is anchored and tolerant of the
    /// missing period and of case (`File No`, `file no.`), and returns the input unchanged
    /// when the label is absent.
    ///
    /// **Every label the parser reads before a number** (index version 77, #2079), with the
    /// parser's own pattern (`tryFileNo`): a bare `File` (`File 838.77/109.`), the doubled `No.`
    /// of `frus1918Supp02` (`File No. No. 763.72112/9430`), and `Filed No.`, `File. No.`,
    /// `File No,`, `FileNo.`, `File Not` and `File Nos.`. Until 77 the parser stored such a note's
    /// file number and this left its label on the class, so the note stored none. A label with no
    /// number after it is read as before.
    static func strippingFileNumberLabel(_ candidate: String) -> String {
        let trimmed = candidate.trimmingCharacters(in: .whitespaces)
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        if let match = fileNumberLabelRegex?.firstMatch(in: trimmed, range: range),
           let label = Range(match.range, in: trimmed) {
            return String(trimmed[label.upperBound...]).trimmingCharacters(in: .whitespaces)
        }
        let lowered = trimmed.lowercased()
        for label in ["file no.", "file no", "file number"] where lowered.hasPrefix(label) {
            return String(trimmed.dropFirst(label.count)).trimmingCharacters(in: .whitespaces)
        }
        return candidate
    }

    /// `text` with the file-number label it opens with, in any spelling `tryFileNo` reads, written
    /// `File No.` (index version 77, #2079), or `text` as it is when it opens with none.
    ///
    /// Written before the sentence split, which ends a sentence at a stop, a space and a capital:
    /// `File No. No. 763.72112/9430` was two sentences, the first the label alone, so the scan read
    /// no class from the 146 notes of `frus1918Supp02` that print the doubled label, and `File. No.`
    /// splits the same way. The label then strips from its segment as `File No.` always has, which
    /// is what keeps a Numerical File case number (`File No. 4002/110`) from being read as a class.
    static func writingLeadingFileLabel(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        guard let match = fileNumberLabelRegex?.firstMatch(in: trimmed, range: range),
              let label = Range(match.range, in: trimmed) else { return text }
        return "File No. " + String(trimmed[label.upperBound...])
    }

    /// The labels `tryFileNo` reads before a file number, as it reads them: `File No.` and its
    /// variants, the `No.` doubled at most once, then a digit; or a bare `File` and a digit.
    private static let fileNumberLabelRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^File[d]?\s*[.,]?\s*(?:Nos?[.,t]?\s*[.,]?\s*){1,2}(?=\d)|^File\s+(?=\d)"#,
        options: .caseInsensitive)

    /// `candidate`, a decimal number cut at its item, in the spelling the class gates read
    /// (index version 77, #2079). Three spellings the corpus prints stored no class until 77,
    /// and each now reads as the spelling beside it does:
    ///
    /// - **A colon after the class**, where the number has no item (`711.91: Telegram`, `103.9164:
    ///   Telegram`): the class is what stands before the colon, as before the item's slash
    ///   (`711.91/1: Telegram`). Only a dotted class is cut, so a dotless number (`123: Telegram`)
    ///   is not made a class by it.
    /// - **A class spaced after its dot** (`795B. 5/4–651`, `File No. 511. 4A1/918.`): the space
    ///   means nothing, as `collapsingClassPunctuation(_:)` reads it before capitals (`501. BC`).
    ///   Only a digit after the space joins: a capital there can open a sentence.
    /// - **A qualifier glued to the class** (`811.20200(D)/2–546`, `frus1946v06` d470; `300.115(39)
    ///   City of Flint/60`): the class is read as the spaced qualifier always was (`811.20200 (D)` is
    ///   `811.20200`, `710.Consultation (2)` is `710.Consultation`), the qualifier left out, so the
    ///   two spellings of one file share its key.
    /// - **A class joined to a hyphenated word** (`711.0012Anti-War/104`, the Kellogg–Briand files of
    ///   `frus1928v01`, 177 notes in 49 classes): the word is spaced from the class, so the class is read as
    ///   its spaced spelling is (`711.0012 Anti-War/1279` is `711.0012`). Only a class that ends on a digit
    ///   and a word in title case with a hyphen in it, so letters a class carries (`763.72112Aml`) stay its
    ///   own.
    ///
    /// A candidate that does not open with a digit is returned as it is.
    static func respellingDecimalNumber(_ candidate: String) -> String {
        var s = candidate.trimmingCharacters(in: .whitespaces)
        guard s.first?.isNumber == true else { return candidate }
        if let colon = s.firstIndex(of: ":") {
            let head = s[..<colon].trimmingCharacters(in: .whitespaces)
            if head.contains(".") { s = head }
        }
        for (regex, template) in respellings {
            guard let regex else { continue }
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
        }
        // Capitals after a dash, kept with the class as the spaced `740.00119 PW` is, their full stops dropped
        // (`740.00111A.R.–N.C.` is `740.00111A.R-NC`); and an agency's capitals after a dotless class, joined to it as
        // the dotted `103. XMB` is (`103– XMB`, `357 AC`, `138 U.S.S.R.`, `501 BB Palestine`). Index version 77.
        for (regex, joiner) in [(dashedCapitalsRegex, "-"), (agencyRegex, ".")] {
            guard let regex,
                  let match = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
                  let head = Range(match.range(at: 1), in: s), let tail = Range(match.range(at: 2), in: s) else { continue }
            s = String(s[head]) + joiner + String(s[tail].filter { $0 != "." })
        }
        return s
    }

    /// A dotted class, a dash, and up to six capitals with or without full stops, which end the candidate.
    private static let dashedCapitalsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(\d{3}[A-Z]?\.[0-9A-Za-z.]*[0-9A-Za-z])\.?\s*[–—-]\s*((?:[A-Z]\.?){1,6})$"#, options: [])

    /// A dotless class, a dash or none, and an agency's capitals, two to five or two to six with full stops, with a
    /// bracketed second set or a name after them.
    private static let agencyRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(\d{3})\s*[–-]?\s*((?:[A-Z]\.){2,6}|[A-Z]{2,5})\s*(?:\([A-Z]{2,4}\))?(?:\s+[A-Z][a-z].*)?$"#,
        options: [])

    /// `respellingDecimalNumber(_:)`'s respellings, in order, each with its template: a class spaced after its dot
    /// before a digit, a qualifier glued to the class, a class joined to a hyphenated word; and since L72's picks (the
    /// owner's answer of 2026-11-29), a country letter spaced from its class (`851 G.00`, `756. D.00`), a subdivision
    /// letter spaced from it (`550 E 1`, `500 A.14`, `500. A 4e`), a country letter glued on with its subdivision
    /// undotted (`762A00`, `860C 00`, `860H .01`), a subdivision letter glued to the class (`500A14`, `560AL`,
    /// `123W85`), a lowercase letter glued on (`344d62`), a space for the dot (`763 72112`), a dash left before the
    /// item's slash (`892.01–/53`), a word after a dash (`812.52–Agrarian Commission`, `501.BC–Indonesia`), and an
    /// ampersand between a class's letters (`767.68119T&M`).
    private static let respellings: [(NSRegularExpression?, String)] = [
        (try? NSRegularExpression(pattern: #"^(\d{2,3}[A-Za-z]{0,2})\.\s+(?=\d)"#), "$1."),
        (try? NSRegularExpression(pattern: #"^(\d{2,3}[A-Za-z]{0,2}(?:\.[0-9A-Za-z]+)+)\("#), "$1 ("),
        (try? NSRegularExpression(pattern: #"^(\d{2,3}[A-Za-z]{0,2}(?:\.[0-9A-Za-z]*\d)+)(?=[A-Z][a-z]+[-–][A-Za-z])"#),
         "$1 "),
        // A letter and the class (index version 77).
        (try? NSRegularExpression(pattern: #"^([6-8]\d{2})\s+([A-Z])\s?\.(?=\d)"#), "$1$2."),
        (try? NSRegularExpression(pattern: #"^([6-8]\d{2})\.\s+([A-Z])\.(?=\d)"#), "$1$2."),
        (try? NSRegularExpression(pattern: #"^([0-57]\d{2})\s+([A-Z])\s?(?=\d)"#), "$1.$2"),
        (try? NSRegularExpression(pattern: #"^([0-5]\d{2})\s+([A-Z])\.(?=\d)"#), "$1.$2"),
        (try? NSRegularExpression(pattern: #"^(\d{3})\.\s+([A-Z])\s*(?=\d)"#), "$1.$2"),
        (try? NSRegularExpression(pattern: #"^([6-8]\d{2}[A-Z])(\d{2,})$"#), "$1.$2"),
        (try? NSRegularExpression(pattern: #"^([6-8]\d{2}[A-Z])\s+\.?(?=\d)"#), "$1."),
        (try? NSRegularExpression(pattern: #"^([0-5]\d{2})(?=[A-Z](?:\d|[A-Z]))"#), "$1."),
        (try? NSRegularExpression(pattern: #"^([1-46-8]\d{2}[a-z])(?=\d)"#), "$1."),
        // A space for the dot, a dash left before the item, a word after a dash, an ampersand.
        (try? NSRegularExpression(pattern: #"^(\d{3})\s+(\d{2,})$"#), "$1.$2"),
        (try? NSRegularExpression(pattern: #"^(\d{3}[A-Z]?\.[0-9A-Za-z]+)[–-]$"#), "$1"),
        (try? NSRegularExpression(
            pattern: #"^(\d{2,3}[A-Za-z]{0,2}(?:\.[0-9A-Za-z]*\d)+[A-Z]{0,2})\s*[–—-]\s*(?=[A-Z][a-z])"#), "$1 "),
        (try? NSRegularExpression(pattern: #"^(501\.B[A-D])\s*[–—-]\s*(?=[A-Z][a-z])"#), "$1 "),
        (try? NSRegularExpression(pattern: #"^(\d{3}\.\d+[A-Z])&(?=[A-Z])"#), "$1"),
    ]

    /// The class when a candidate **begins** with one and continues into prose.
    ///
    /// Only the first whitespace-separated token is offered to the gate, so this cannot reach
    /// past a leading class into the rest of the segment — `Central Files` yields `Central`,
    /// which the gate rejects, and `File No. 861.00` yields `File`, which is why the label
    /// strip above has to run first.
    static func leadingClassKey(_ candidate: String) -> String? {
        let tokens = candidate.split(whereSeparator: \.isWhitespace).map(String.init)
        guard tokens.count > 1, let head = decimalClassKey(tokens[0]) else { return nil }
        // Carry a short all-caps second token as the suffix, so the space spelling reaches the
        // same key as the dash spelling when a qualifier follows: `740.00119 EW (39)` and
        // `740.00119–EW (39)` both give `740.00119-EW`. Without this the dash form absorbed
        // the suffix (it rides in token 0) while the space form dropped it — the same
        // split-key defect as #687's, in mirror image.
        // No shape test on `tokens[1]` here on purpose: `decimalClassKey` re-gates the joined
        // string, and mutation testing showed a duplicate test is unobservable — every
        // candidate it would reject (`740.00119-European`, `740.00119-EUROPEANLONG`,
        // `740.00119-Msp`) the gate already returns nil for. One place decides the shape.
        if !head.contains("-"), let suffixed = decimalClassKey(head + "-" + tokens[1]) {
            return suffixed
        }
        return head
    }

    /// Central-files anchor phrases that mark a sentence as the archival citation
    /// for the class scan. The scoped-case-insensitive group covers the spelled
    /// forms; `\bCF\b` stays case-sensitive — the abbreviation in
    /// `"DOS, CF, 033.1161/1–963"` is always capitals, while a lowercase `cf.` is
    /// a cross-reference.
    private static let centralFilesAnchorRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?i:central\s+files|central\s+foreign\s+policy)|\bCF\b"#,
        options: [])

    /// The citation sentence of a source note for the class scan: the **first
    /// sentence naming the central files**, else sentence 1 (see
    /// `decimalClassLocation(inCitation:)` for the rationale and shapes).
    ///
    /// Public since Phase 4: the collection-authority generator tokenizes the same
    /// citation sentence on `", "` (the frus-sources `merge.xq` segment model), so its
    /// leading-segment keys are bounded to the citation exactly as the class scan is.
    public static func citationSentence(of text: String) -> String {
        guard let anchor = centralFilesAnchorRegex else { return text }
        let sentences = self.sentences(of: text)
        guard sentences.count > 1 else { return text }
        for sentence in sentences {
            let range = NSRange(sentence.startIndex..., in: sentence)
            if anchor.firstMatch(in: sentence, range: range) != nil { return sentence }
        }
        return sentences[0]
    }

    /// Sentence 1 of a source note — the archival citation, per the frus-sources sentence model
    /// (citation, then classification markings, then remarks).
    ///
    /// Distinct from `citationSentence(of:)`, which returns the first sentence **naming the
    /// central files** and only falls back to sentence 1. That anchoring is right for the class
    /// scan and for the collection-authority keying, and wrong for anything reading a
    /// presidential-library citation: a note whose remarks cross-reference the White House
    /// Central Files — very common in the Nixon volumes — makes the anchor match the *remarks*,
    /// so the citation itself is never examined. Measured, that is 4,672 Nixon documents whose
    /// sub-collection was being read out of an editor's commentary instead of the citation.
    ///
    /// The two must stay separate rather than one being "fixed" into the other:
    /// `citationSentence` is what keys `collection-authority.json`, so changing it would
    /// invalidate every stored key in a shipped artifact.
    public static func firstSentence(of text: String) -> String {
        sentences(of: text).first ?? text
    }

    /// Splits a source note on sentence boundaries, keeping each terminator with its sentence.
    private static func sentences(of text: String) -> [String] {
        guard let boundary = sentenceBoundaryRegex else { return [text] }
        let ns = text as NSString
        var sentences: [String] = []
        var start = 0
        for match in boundary.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            let end = match.range.location + match.range.length
            sentences.append(ns.substring(with: NSRange(location: start, length: end - start)))
            start = end
        }
        if start < ns.length { sentences.append(ns.substring(from: start)) }
        return sentences.isEmpty ? [text] : sentences
    }

    // MARK: - The opening (the owner's answer 796)

    /// The opening of a source note: where it says its own document is, before the markings and the editors' remarks, which
    /// name the archives of other papers.
    ///
    /// The opening runs to the classification marking, which 71,126 of the 73,169 notes that open "Source:" print after a
    /// stop. A stop inside the citation is left in it: "National Archives. RG 59, Central Files 1970-73,
    /// POL 23-8. Confidential." (`frus1969-76ve01` d112). A note that prints no marking has its first sentence for an
    /// opening, and there a stop ends nothing after an initial or an abbreviation (``openingAbbreviationRegex``), or before
    /// "Lot" or "Box": "Marshall Mission Files. Lot 54–D270" (`frus1946v09` d57), "CFM Files. Lot M 88. Box 159"
    /// (`frus1951v02` d210).
    ///
    /// - Parameter note: A source note's text, with or without its "Source:".
    /// - Returns: The opening with its last stop, or the whole note when nothing follows it.
    static func opening(of note: String) -> String {
        let ns = note as NSString
        let whole = NSRange(location: 0, length: ns.length)
        if let marking = openingMarkingRegex?.firstMatch(in: note, range: whole) {
            return ns.substring(to: marking.range.location + marking.range.length).trimmingCharacters(in: .whitespaces)
        }
        var from = 0
        while let stop = openingStopRegex?.firstMatch(in: note, range: NSRange(location: from, length: ns.length - from)) {
            from = stop.range.location + stop.range.length
            // The longest abbreviation in the list has five letters; ten characters show the stop's own word.
            let start = max(0, stop.range.location - 9)
            let word = ns.substring(with: NSRange(location: start, length: stop.range.location + 1 - start))
            if !matches(openingAbbreviationRegex, word) { return ns.substring(to: from).trimmingCharacters(in: .whitespaces) }
        }
        return note
    }

    /// The stop, and what closes with it, that a classification marking follows, or the editors' "Extract." before one. No
    /// note of the series prints a level right after a stop for anything but its marking.
    private static let openingMarkingRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"[.!?][”"’)\]]*\s+(?=(?:Top Secret|Secret|Confidential|Unclassified|Limited Official Use|Official Use Only|Restricted|No classification marking|Extracts?(?=\.))\b)"#,
        options: [])

    /// A stop that can end the first sentence of a note that prints no marking, or a quoted folder title that the editors'
    /// remark follows with no stop: "Lot 62 D 205, “Passports; Procedures & Standards” The L/UNA files are the working files
    /// of …" (`frus1951v02` d16).
    private static let openingStopRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"[.!?][”"’)\]]*\s+(?=[A-Z\[“"(])(?!Lots?\b|Box(?:es)?\b)|[”"]\s+(?=The\s)"#,
        options: [])

    /// An initial, or an abbreviation the citations print, at the end of the text: its stop ends no sentence. "CD." is C. D.
    /// Jackson, as `frus1955-57v05` d155 prints him.
    private static let openingAbbreviationRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?:\b[A-Z]|\b(?:Acc|Adm|Amb|Asst|Aug|CD|Capt|Chron|Co|Col|Corp|Dec|Dept|Dir|Div|Doc|Docs|Dr|Feb|Gen|Gov|Inc|Jan|Jr|Lt|Maj|Md|Memos?|Misc|Mr|Mrs|Nos?|Nov|Oct|Pt|Sec|Secs|Sen|Sept|Sr|St|Subj|Vols?))\.$"#,
        options: [])

    // MARK: - Classification markings (frus-sources sentence model)

    /// Sentence-boundary regex: a terminal `.`/`!`/`?` followed by whitespace and an
    /// uppercase letter, `[`, or `“`/`"` opener. The lookahead avoids splitting decimal
    /// file numbers (`711.00/11–552`) and lowercase abbreviations mid-citation.
    private static let sentenceBoundaryRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"[.!?]\s+(?=[A-Z\[“"])"#,
        options: []
    )

    /// First-fragment gate: the classification sentence must open with a recognised
    /// classification level (or the editors' explicit "no marking" statement).
    private static let classificationLevelRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Top Secret|Secret|Confidential|Unclassified|Limited Official Use|Official Use Only|Restricted|No classification marking)\b"#,
        options: []
    )

    /// The classification markings a source note prints, per the frus-sources sentence model
    /// (`import/import.xq`): sentence 1 is the archival citation, sentence 2 is classification
    /// markings (a short, semicolon-separated marking vocabulary — "Secret; Nodis", "Top Secret;
    /// Sensitive; Exclusively Eyes Only", "No classification marking"), and the remainder is
    /// remarks. This is the reading the index stores in `document_sources.classification` and every
    /// chip shows.
    ///
    /// The sentence split (``sentenceBoundaryRegex``) has no abbreviation model, so the marking a
    /// note prints is not always its sentence 2 by that split (#1856, index version 73). Each
    /// sentence after the first is offered to the gates below in order, and the first that passes
    /// is the marking:
    /// - **A stop inside the citation** moves the marking past sentence 2. An abbreviation, an
    ///   initial or `U.S.`: `frus1955-57v12` d365, "…Lot 61 D 167, Iran, U.S. Policy Towards (NSC
    ///   5504). Top Secret. Drafted by Hannah." A citation ending on a volume or part number:
    ///   `frus1969-76v17` d1, "…Far East, China, Vol. I. Secret. Sent for action."
    /// - **A remark that opens with a digit joins the marking's sentence**, since a digit is no
    ///   boundary: `frus1969-76v17` d107, "…Subject Files, China. Secret; Sensitive; Eyes Only. 1
    ///   page of source text not declassified.", and the microfiche supplements' abstracts,
    ///   "…with Coolidge. Secret. 2 pp. Eisenhower Library, …". So a sentence is offered as far as
    ///   its first stop that whitespace and a digit follow (``digitLedRemarkRegex``).
    ///
    /// Sentence 2 is offered first, and a sentence the gates accept holds no digit and so is never
    /// cut, so every note whose sentence 2 passed reads as it did.
    ///
    /// The gates are deliberately conservative — `nil` rather than junk — and are sentence 2's
    /// (``secondSentenceClassificationMarking(fromSourceNote:)``), unchanged:
    /// - ≤ 100 characters and contains no digits (dates/times/box numbers are remarks);
    /// - the first semicolon-separated fragment begins with a classification level
    ///   (`Top Secret`, `Secret`, `Confidential`, `Unclassified`, `Limited Official
    ///   Use`, `Official Use Only`, `Restricted`) or `No classification marking`;
    /// - every fragment is capitalized and at most 4 words (handling caveats such as
    ///   `Nodis`, `Exdis`, `Eyes Only`, `Sensitive`, `Priority`, `Niact`, `Cherokee`);
    /// - no fragment contains an interior `.` — the simple sentence-boundary regex has
    ///   no abbreviation model, so a `.` inside a fragment means the boundary split a
    ///   citation mid-abbreviation (`Dissemination to U.S[. Government …]`) or the TEI
    ///   lacked a space after the terminal period (`Priority.Drafted by Dulles`);
    /// - no fragment starts with a remark verb (`Drafted`/`Sent`/`Received`/`Repeated`),
    ///   which rejects short capitalized remarks like `Drafted by Seward (FE/CA/RA)`
    ///   that otherwise pass the shape gate.
    ///
    /// - Parameter note: The stored source-note text (wrapper already normalised).
    /// - Returns: The marking sentence with the trailing period stripped and fragments
    ///   rejoined with `"; "`, or `nil` when no sentence after the first passes the gates.
    public static func classificationMarking(fromSourceNote note: String) -> String? {
        for sentence in classificationSentences(of: note).dropFirst() {
            if let marking = gatedClassificationMarking(headBeforeDigitLedRemark(of: sentence)) {
                return marking
            }
        }
        return nil
    }

    /// The classification markings a source note prints as its sentence 2 by the sentence split,
    /// read through the same gates as ``classificationMarking(fromSourceNote:)``, and nothing else:
    /// no later sentence, and no cut before a remark that opens with a digit. This is the reading
    /// the index stored until version 73.
    ///
    /// For a caller that uses the marking as a test of where the citation's first sentence ends:
    /// the Archives Visit packet cuts a central-file designation at its first boundary when the next
    /// sentence is a marking (`TripPacketBuilder.centralFileDesignation(_:)`). With the later
    /// sentences read too, "…China, Vol. I. Secret." would pass, and the cut would end the
    /// designation at "Vol.".
    ///
    /// - Parameter note: The stored source-note text (wrapper already normalised).
    /// - Returns: Sentence 2 as a marking (trailing period stripped, fragments rejoined with
    ///   `"; "`), or `nil` when the note has no sentence 2 or it does not pass the gates.
    public static func secondSentenceClassificationMarking(fromSourceNote note: String) -> String? {
        let sentences = classificationSentences(of: note)
        guard sentences.count >= 2 else { return nil }
        return gatedClassificationMarking(sentences[1])
    }

    /// A stop, then whitespace and a digit: where a remark that opens with a digit begins inside
    /// one sentence of a source note ("Eyes Only. 1 page of source text not declassified."), which
    /// the sentence split leaves joined because its lookahead wants a capital.
    private static let digitLedRemarkRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<=\.)\s+(?=\d)"#,
        options: []
    )

    /// A source note's sentences for the classification reading, each trimmed, split by
    /// ``sentenceBoundaryRegex``; empty for an empty note.
    private static func classificationSentences(of note: String) -> [String] {
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, sentenceBoundaryRegex != nil else { return [] }
        return sentences(of: text).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    /// A sentence as far as its first stop that whitespace and a digit follow
    /// (``digitLedRemarkRegex``), or the whole sentence when it has none. What comes after such a
    /// stop opens with a digit, which the gates refuse, so the head is the only piece that can be a
    /// marking.
    private static func headBeforeDigitLedRemark(of sentence: String) -> String {
        guard let regex = digitLedRemarkRegex,
              let match = regex.firstMatch(in: sentence, range: NSRange(sentence.startIndex..., in: sentence)),
              let head = Range(NSRange(location: 0, length: match.range.location), in: sentence)
        else { return sentence }
        return String(sentence[head])
    }

    /// One candidate sentence through the classification gates (see
    /// ``classificationMarking(fromSourceNote:)``): the marking with the trailing period stripped
    /// and fragments rejoined with `"; "`, or `nil` when any gate refuses it.
    private static func gatedClassificationMarking(_ sentence: String) -> String? {
        var candidate = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        while candidate.hasSuffix(".") { candidate = String(candidate.dropLast()) }
        candidate = candidate.trimmingCharacters(in: .whitespaces)
        guard !candidate.isEmpty, candidate.count <= 100,
              !candidate.contains(where: { $0.isNumber }) else { return nil }

        let fragments = candidate.components(separatedBy: ";")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard let first = fragments.first, !first.isEmpty,
              let levelRegex = classificationLevelRegex,
              levelRegex.firstMatch(in: first, range: NSRange(first.startIndex..., in: first)) != nil
        else { return nil }
        for fragment in fragments {
            guard !fragment.isEmpty,
                  fragment.first?.isUppercase == true,
                  fragment.split(separator: " ").count <= 4,
                  !fragment.contains("."),
                  fragment.range(of: #"^(?:Drafted|Sent|Received|Repeated)\b"#,
                                 options: .regularExpression) == nil
            else { return nil }
        }
        return fragments.joined(separator: "; ")
    }

    // MARK: - Classification markings printed in the opener (index version 72)

    /// One phrase a document's opener prints in its classification marking.
    private struct OpenerMarkingPhrase {
        /// The phrase as the TEI spells it, lowercased, as characters, which a line is compared
        /// against: the volumes print it in small capitals, so the encoding holds it in lower case
        /// (`<hi rend="smallcaps">top secret</hi>`).
        let characters: [Character]
        /// The phrase as the stored marking writes it, in the source notes' style ("Top Secret").
        let written: String
        /// Whether the phrase is a classification level. A marking holds at least one.
        let isLevel: Bool

        init(printed: String, written: String, isLevel: Bool) {
            self.characters = Array(printed)
            self.written = written
            self.isLevel = isLevel
        }
    }

    /// The phrases the openers of the 1932–1954 volumes print in a classification marking, read
    /// from every `<seg>` in a document's own opener across the 553 manifest volumes at corpus
    /// `6170e4b32` (2026-11-06). Each was printed at least once; a phrase printed only with a slip
    /// (`toap secret`, `priorty`) or a stray character (`secret ߓ urgent`) is not here, so its
    /// line is set aside.
    ///
    /// The levels are the source-note reader's (``classificationLevelRegex``), less its
    /// `No classification marking`, which no opener prints, and with five the openers print that
    /// the note reader does not take: the British `Most Secret`, and `Very Secret`, `Ultra Secret`,
    /// `Strictly Confidential` and `Very Confidential`. The rest are precedences (`Priority`,
    /// `Niact`, `US Urgent` and its two dotted spellings, `Operational Immediate`, `Flash`) and
    /// handling words (`Eyes Only`, `Personal`, `Official–Informal` in each of its four spellings,
    /// `No Distribution`, `Security Information`), which the notes keep after the level in the same
    /// way: "Secret; Priority".
    private static let openerMarkingPhrases: [OpenerMarkingPhrase] = {
        let levels: [(String, String)] = [
            ("top secret", "Top Secret"), ("secret", "Secret"), ("confidential", "Confidential"),
            ("restricted", "Restricted"), ("unclassified", "Unclassified"),
            ("limited official use", "Limited Official Use"), ("official use only", "Official Use Only"),
            ("most secret", "Most Secret"), ("very secret", "Very Secret"), ("ultra secret", "Ultra Secret"),
            ("strictly confidential", "Strictly Confidential"), ("very confidential", "Very Confidential"),
        ]
        let others: [(String, String)] = [
            ("priority", "Priority"), ("niact", "Niact"), ("urgent", "Urgent"), ("us urgent", "US Urgent"),
            ("u.s. urgent", "U.S. Urgent"), ("u. s. urgent", "U. S. Urgent"), ("most urgent", "Most Urgent"),
            ("operational immediate", "Operational Immediate"),
            ("operational priority", "Operational Priority"), ("air priority", "Air Priority"),
            ("first priority", "First Priority"), ("flash", "Flash"), ("most immediate", "Most Immediate"),
            ("immediate", "Immediate"), ("routine", "Routine"), ("rush", "Rush"), ("emergency", "Emergency"),
            ("air pouch", "Air Pouch"), ("eyes only", "Eyes Only"), ("us eyes only", "US Eyes Only"),
            ("u.s. eyes only", "U.S. Eyes Only"), ("personal", "Personal"), ("private", "Private"),
            ("official–informal", "Official–Informal"), ("official-informal", "Official-Informal"),
            ("official—informal", "Official—Informal"), ("official informal", "Official Informal"),
            ("informal", "Informal"), ("official", "Official"), ("no distribution", "No Distribution"),
            ("limited distribution", "Limited Distribution"), ("security information", "Security Information"),
            ("noforn", "Noforn"), ("cosmic", "Cosmic"),
        ]
        // Longest first, so that `top secret` is read before `secret` and `us urgent` before `urgent`.
        return (levels.map { OpenerMarkingPhrase(printed: $0.0, written: $0.1, isLevel: true) }
                + others.map { OpenerMarkingPhrase(printed: $0.0, written: $0.1, isLevel: false) })
            .sorted { $0.characters.count > $1.characters.count }
    }()

    /// The words that join two phrases of a marking into one fragment, as characters.
    private static let openerMarkingConnectors: [[Character]] = [Array("and"), Array("&")]

    /// What may stand between two phrases of an opener's line: a space, a dash, a comma, a semicolon,
    /// a slash, a colon or a stop. A bracket may not, so a marking the editors supplied in brackets
    /// (`[Top Secret]` in `frus1948v06` d683) is not read as one the document printed.
    private static let openerMarkingSeparators: Set<Character> = [" ", "—", "–", "-", ",", ";", "/", ":", "."]

    /// One piece of an opener's line: a phrase of the marking, or a word joining two of them.
    private enum OpenerMarkingToken {
        /// A phrase of ``openerMarkingPhrases``.
        case phrase(OpenerMarkingPhrase)
        /// `and` or `&`, which join the phrases on either side into one fragment ("Personal and
        /// Secret"), across a line break too: `frus1941-43` d133 prints `personal and` above
        /// `most secret`.
        case connector(String)
    }

    /// The classification marking a document prints in its opener, above the dateline, which is
    /// where the volumes covering 1932–1954 print it: `frus1952-54v13p1` d12 opens
    /// `<opener><seg rendition="#left"><hi rend="smallcaps">secret</hi></seg><dateline …>`. From the
    /// 1955–1957 subseries on, the marking is the source note's second sentence instead
    /// (``classificationMarking(fromSourceNote:)``); measured over the 553 manifest volumes at corpus
    /// `6170e4b32`, no opener after 1954 prints one, and no document prints one in both places.
    ///
    /// The caller passes the lines of one `<seg>` of the document's own opener — never the dateline,
    /// whose place names are in small capitals too, and never an enclosure's opener — split at each
    /// `<lb/>`, so that `secret` above `priority` arrives as two lines. Each line is read as a run of
    /// phrases from a closed vocabulary (``openerMarkingPhrases``):
    ///
    /// - **A line that is not wholly marking is set aside**, and the lines beside it are read: the
    ///   despatch number printed under a marking (`No. 1574`), `[Extract]`, a paper's symbol
    ///   (`NSC 138/1`). A line that mixes a marking with anything else is set aside whole, so
    ///   `No. 1709, confidential.]`, the bracketed form of the volumes before 1932, reads as nothing.
    /// - **Each phrase is a fragment** ("Secret; Priority", as the notes write it), except that `and`
    ///   or `&` joins the phrases on either side into one ("Personal and Secret"). Fragments keep the
    ///   printed order: `us urgent` above `secret` is "US Urgent; Secret".
    /// - **A marking holds a classification level.** A seg of precedence alone (`priority`,
    ///   `us urgent` in `frus1946v06` d81) stores nothing, as a note's sentence that opens with no
    ///   level does.
    ///
    /// - Parameter lines: The seg's lines, each with its whitespace collapsed; case does not matter.
    /// - Returns: The fragments, written in the source notes' style and joined with `"; "`, or `nil`
    ///   when no line is wholly marking or none of them holds a level.
    public static func classificationMarking(fromOpenerLines lines: [String]) -> String? {
        var tokens: [OpenerMarkingToken] = []
        for line in lines {
            guard let lineTokens = openerMarkingTokens(ofLine: line) else { continue }
            tokens.append(contentsOf: lineTokens)
        }

        var fragments: [String] = []
        var current: [String] = []
        var pendingConnector: String?
        var holdsLevel = false
        for token in tokens {
            switch token {
            case .connector(let word):
                pendingConnector = word
            case .phrase(let phrase):
                holdsLevel = holdsLevel || phrase.isLevel
                if let word = pendingConnector, !current.isEmpty {
                    current.append(word)
                    current.append(phrase.written)
                } else {
                    if !current.isEmpty { fragments.append(current.joined(separator: " ")) }
                    current = [phrase.written]
                }
                pendingConnector = nil
            }
        }
        if !current.isEmpty { fragments.append(current.joined(separator: " ")) }
        guard holdsLevel, !fragments.isEmpty else { return nil }
        return fragments.joined(separator: "; ")
    }

    /// One line of an opener's seg as marking tokens, or `nil` when anything in it is not marking
    /// vocabulary or a separator (``openerMarkingSeparators``).
    ///
    /// A phrase is read only where it ends at the line's end or before a character that is not a
    /// letter or digit, so `secretariat` is not `secret`.
    private static func openerMarkingTokens(ofLine line: String) -> [OpenerMarkingToken]? {
        let text = Array(line.lowercased())
        var tokens: [OpenerMarkingToken] = []
        var index = 0
        func matches(_ word: [Character], at start: Int) -> Bool {
            let end = start + word.count
            guard end <= text.count, text[start..<end].elementsEqual(word) else { return false }
            return end == text.count || !(text[end].isLetter || text[end].isNumber)
        }
        while index < text.count {
            if openerMarkingSeparators.contains(text[index]) || text[index].isWhitespace {
                index += 1
                continue
            }
            if let phrase = openerMarkingPhrases.first(where: { matches($0.characters, at: index) }) {
                tokens.append(.phrase(phrase))
                index += phrase.characters.count
                continue
            }
            if let connector = openerMarkingConnectors.first(where: { matches($0, at: index) }) {
                tokens.append(.connector(String(connector)))
                index += connector.count
                continue
            }
            return nil
        }
        return tokens
    }

    /// Extracts embedded archival citations from editorial note body text.
    ///
    /// Returns an array because a single editorial note may reference multiple
    /// archival locations.  Returns an empty array when no recognizable patterns
    /// are found.
    public func extractCitations(from text: String) -> [ArchiveCitation] {
        var results: [ArchiveCitation] = []

        // Pattern 1: "National Archives[/WNRC], RG N, Series…"
        let naPattern = #"(?:National Archives(?:\s+and\s+Records\s+Administration)?|Washington\s+National\s+Records\s+Center),?\s*RG[,.]?\s*(\d+\w*),?\s*([^.;,\(]{5,60}?)(?=[.,;\(]|$)"#
        if let regex = try? NSRegularExpression(pattern: naPattern, options: .caseInsensitive) {
            let nsText = text as NSString
            let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
            for match in matches {
                let rg = match.range(at: 1).location != NSNotFound
                    ? nsText.substring(with: match.range(at: 1)) : nil
                let series = match.range(at: 2).location != NSNotFound
                    ? nsText.substring(with: match.range(at: 2)).trimmingCharacters(in: .whitespaces) : nil
                let rawRange = Range(match.range, in: text)
                let raw = rawRange.map { String(text[$0]) } ?? ""
                let lot = Self.lotFileRegex.flatMap { r in
                    let m = r.firstMatch(in: raw, range: NSRange(raw.startIndex..., in: raw))
                    return m.flatMap { Range($0.range(at: 1), in: raw).map { String(raw[$0]) } }
                }
                let box = extractBoxNumber(from: raw)
                results.append(ArchiveCitation(
                    repository: "National Archives",
                    recordGroup: rg,
                    seriesName: series,
                    lotFile: lot,
                    box: box,
                    rawText: raw
                ))
            }
        }

        // Pattern 2: "Presidential Library, Collection name…"
        let libPattern = #"((?:[A-Z]\w+\s+)?(?:Kennedy|Johnson|Nixon|Ford|Carter|Reagan|Bush|Clinton|Obama|Eisenhower|Truman|Roosevelt|Hoover)\s+(?:Library|Presidential\s+Library|Institution))[,\s]+([^.;]{5,80}?)(?=[.,;]|$)"#
        if let regex = try? NSRegularExpression(pattern: libPattern, options: .caseInsensitive) {
            let nsText = text as NSString
            let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
            for match in matches {
                let library = match.range(at: 1).location != NSNotFound
                    ? nsText.substring(with: match.range(at: 1)) : ""
                let collection = match.range(at: 2).location != NSNotFound
                    ? nsText.substring(with: match.range(at: 2)).trimmingCharacters(in: .whitespaces) : ""
                let rawRange = Range(match.range, in: text)
                let raw = rawRange.map { String(text[$0]) } ?? ""
                guard !library.isEmpty else { continue }
                results.append(ArchiveCitation(
                    repository: library,
                    recordGroup: nil,
                    seriesName: collection.isEmpty ? nil : collection,
                    lotFile: nil,
                    box: extractBoxNumber(from: raw),
                    rawText: raw
                ))
            }
        }

        return results
    }

    // MARK: - Era 1: Bare File Number Variants

    /// Handles: "File No. 3767/5.", "File No 1271", "Filed No. 774/245B",
    /// "File Not 7523" (typo), "File 4478/2–3", plus the punctuation/spacing
    /// variants observed in the eval corpus: "File. No. 9254/5–7.", "File No, 352/8.",
    /// "FileNo.812.415A/125.", "File Nos. 817.00/1593, …".
    private func tryFileNo(_ text: String) -> ParsedSourceNote? {
        // Ordered from most-specific to least-specific. The first capture must start
        // with a digit so "File Nothing…" prose can never match.
        let patterns: [(String, NSRegularExpression.Options)] = [
            // File No. / Filed No. / File. No. / File No, / FileNo. / File Not / File Nos.
            // The `{1,2}` admits the doubled label `File No. No. 195.2/1176` — a
            // compositor's repetition running through frus1918Supp02, 146 documents, where
            // the second `No.` is not a digit so the capture never started (#353).
            (#"^File[d]?\s*[.,]?\s*(?:Nos?[.,t]?\s*[.,]?\s*){1,2}(\d[0-9A-Za-z./½–—\-]*)"#, .caseInsensitive),
            // Bare "File <number>" — same capture class as the "File No." form, so
            // dotted decimals keep their class and item ("File 093.11141/21." must
            // store "093.11141/21", not the truncated "093").
            (#"^File\s+(\d[0-9A-Za-z./½–—\-]*)"#, .caseInsensitive),      // File 774/42
        ]
        for (pat, opts) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pat, options: opts) else { continue }
            let ns = NSRange(text.startIndex..., in: text)
            if let match = regex.firstMatch(in: text, range: ns),
               let r = Range(match.range(at: 1), in: text) {
                // Prefer the decimal grammars on the text from the identifier start:
                // they keep dotted classes, office infixes, and the /item tail intact
                // ("File 312.112 B61/50." → "312.112 B61/50"), where the bare capture
                // class would stop at the first space. The infix grammar runs first —
                // its item tail keeps filing-letter suffixes ("793.94/521b") that the
                // strict digits-only tail would drop.
                let rest = String(text[r.lowerBound...])
                if let decimal = tryDecimalInfixFile(rest) ?? tryDecimalFile(rest),
                   case .centralFiles(_, let fid?) = decimal {
                    return .centralFiles(recordGroup: "RG-59", fileIdentifier: fid)
                }
                let raw = String(text[r]).trimmingCharacters(in: CharacterSet(charactersIn: ".,"))
                return .centralFiles(recordGroup: "RG-59", fileIdentifier: raw.isEmpty ? nil : raw)
            }
        }
        return nil
    }

    // MARK: - Era 3b: Inline Lot File

    private func tryInlineLotFile(_ text: String) -> ParsedSourceNote? {
        // #353 §3.5: this runs second in `parse()`, ahead of every decimal rule, so an
        // `Ibid., Conference Files: Lot 65 D 533` in a *remark* used to outrank the decimal
        // citation the note actually leads with. 429 documents — the largest of the three
        // channels, and the one the owner hit in #675. See `lotClaimScope(_:)`.
        let scope = Self.lotClaimScope(text)
        guard let lotRange = scope.range(of: #"\bFiles?:\s*Lot\s+"#,
                                        options: .regularExpression) else { return nil }
        let afterLot = String(scope[lotRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        let (lotNumber, box) = splitLotAndBox(afterLot)
        guard !lotNumber.isEmpty else { return nil }
        let rg = Self.lotFileRecordGroup(lotNumber, citedIn: scope[..<lotRange.upperBound])
        return .lotFile(recordGroup: rg, lotNumber: lotNumber, fileIdentifier: box)
    }

    // MARK: - Era 2: Decimal File

    /// The class body admits **vulgar fraction characters** (#353).
    ///
    /// The decimal file uses them as genuine subdivisions — `311.6121½`, `811.5034½/41` — and
    /// each is a single Unicode character, not digit-slash-digit, so `[A-Z0-9]` could not match
    /// one and the whole note fell to `unrecognized`.
    ///
    /// **Written as literal characters on purpose.** `\u{00BC}` is NOT valid
    /// `NSRegularExpression` syntax: the pattern fails to compile, the property is `nil`, and
    /// every decimal note silently stops matching. Measured, that mistake moved the corpus
    /// residue from 5,974 to 6,292 — a regression that looks like a rule being too narrow rather
    /// than a regex that never ran.
    /// Widened for the 1906–51 suffix-bearing forms (#353), measured family by family:
    ///
    /// * An optional **infix** between the class and the slash — `763.72119 P 43/-`,
    ///   `890h.001 Am 1/–`, `740.00111 A.R.–Subs/la`, `412.11–Catron, Hiram/Orig.`,
    ///   `811.5034 (China); American Radio Service/41`. These are genuine State decimal-file
    ///   subdivisions (country names, personal names, office designators); the bounded 50-char
    ///   non-greedy body must still reach a `/`, so prose cannot ride it.
    /// * The **item** admits the em dash (`818.6363/—`), vulgar fractions (`611.626/⅓` —
    ///   the class side gained them first and the item side turned out to use them too),
    ///   `orig`/`Orig.` (`663.119/orig: Telegram`), a short lowercase token (`…/la`), and a
    ///   trailing item letter (`…/544a`).
    ///   The body was capped at 50 characters, and a subdivision at 40, until index version 81: at 60, three notes of
    ///   the file `462.11 EW International Telephone and Telegraph Corporation` (`frus1945v04`) and one that names a trust
    ///   company (`frus1935v03` d1059) are read, which the parser took for no central file (plan of record row L171).
    /// * The infix may itself be **slash-subdivided** — `711.00111 Armament Control/Military
    ///   Secrets /418` (93 notes), `811.612 Oranges/Spain/—` — with an optional space either
    ///   side of the final slash, and the infix separator is optional because OCR sometimes
    ///   joins it (`811.612Oranges/Spain/—`).
    private static let decimalFileRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^[A-Z0-9¼½¾⅓⅔⅛⅜⅝⅞]+\.[A-Z0-9.¼½¾⅓⅔⅛⅜⅝⅞]*[A-Z0-9¼½¾⅓⅔⅛⅜⅝⅞](?:[ –—-]?[A-Z0-9 ().,;'’&.–—-]{0,60}?(?:/[A-Z0-9 ().,;'’&.–—-]{1,60}?)*)?\s?/\s?(?:[Oo]rig\.?|[\d–—\-¼½¾⅓⅔⅛⅜⅝⅞]+[a-z]?|[a-z]{1,4}(?![A-Za-z]))"#,
        options: .caseInsensitive
    )

    private func tryDecimalFile(_ text: String) -> ParsedSourceNote? {
        guard let regex = Self.decimalFileRegex else { return nil }
        let nsRange = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: nsRange),
              let matchRange = Range(match.range, in: text) else { return nil }
        let identifier = String(text[matchRange])
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return .centralFiles(recordGroup: "RG-59", fileIdentifier: identifier)
    }

    // MARK: - United Nations Document Symbols

    /// A note that leads with a United Nations document symbol — `U.N. document S/1511`,
    /// `U.N. Doc. A/1857`, `Source: U.N. doc. S/3128`, `Source: UN document S / RES /242`, and one
    /// the editors label by a member, `U.K. document S/1501`, a U.N. symbol all the same (#1489).
    ///
    /// The symbol is the U.N.'s own series letter and a slash: the document is the Organization's
    /// issued text, not a State Department record, so the FRUS text was set from a publication.
    /// Measured over the 264,552 document source notes of the 553 manifest volumes: 13 notes lead
    /// this way, in six 1950–1968 volumes. Nine had been filed as RG 59 central files — the bare
    /// decimal rule's case-insensitive class reads `U.N` as a class and `. document S` as an infix,
    /// so an Archives Visit packet printed "— file U.N. document S/1511." — and the four with a
    /// `Source:` lead fell to `.unrecognized`.
    ///
    /// Lead-anchored, and the anchor is load-bearing: 20 more notes name a symbol only LATER, most
    /// of them in a remark about the document their citation names — frus1955-57v16/d476 cites
    /// Central Files 684A.86/11–356 and adds that a statement "was circulated as U.N. doc. A
    /// /3269" — and the same pattern unanchored would move 19 of them to publications, most of
    /// them wrongly (measured: one central file, five lot files, five CFPF files, three NARA
    /// collections, three library citations and two unrecognized notes; the twentieth is one
    /// already). Two of the 19 arguably are publications: frus1947v01/d28's text "is from annex IV
    /// of U.N. Doc. A/371", and frus1952-54v11p2/d756 names the resolution it prints "(UN doc.
    /// S/2883)". Neither leads with its symbol, so the anchor leaves both where they were.
    /// Symbol-gated, so a Subject-Numeric `UN` designator (`POL 19 UN`), which never leads a note
    /// anyway, does not match.
    private static let unDocumentSymbolRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Source:\s*)?(?:U\.\s?N\.|UN|U\.\s?K\.)\s+(?:[Dd]ocument|[Dd]oc\.)\s+[A-Z]{1,4}\s?/"#,
        options: [])

    /// `.previouslyPublished` for a note led by a U.N. document symbol
    /// (`unDocumentSymbolRegex`), its citation without a `Source:` lead as the narrative route
    /// stores one; `nil` otherwise.
    private func tryUNDocumentSymbol(_ text: String) -> ParsedSourceNote? {
        guard let regex = Self.unDocumentSymbolRegex,
              regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        else { return nil }
        guard text.hasPrefix("Source:") else { return .previouslyPublished(citation: text) }
        return .previouslyPublished(citation: String(text.dropFirst("Source:".count))
            .trimmingCharacters(in: .whitespacesAndNewlines))
    }

    // MARK: - Era 2 variant: Decimal File with Word/Office Infix

    /// Decimal-class citation with a word, office-symbol, or personal-name infix
    /// between the class number and the `/item` tail — the audit §2.2 bulk class.
    ///
    /// Three anchored alternatives (the class-number shape is the anchor; the tail
    /// after `/` must be digit-led — or a single filing letter — which validates the
    /// location):
    /// 1. Dotted class + optional infix: `893.51 Manchuria/49`,
    ///    `740.00112 European War 1939/6363`, `500.A15A4 Naval Armaments/153`,
    ///    `396.1 GE/7–854`, `033.4111MacDonald, Ramsay/141`, `300.115 (39)/452`,
    ///    `501. BC Indonesia/12–248` (space after the dot), `841.857 L 97/137½`.
    /// 2. Personnel/letter class without a dot: `123M431/163`, `123 F 84/16`.
    /// 3. Bare numeric file (Numerical File era, with trailing matter the strict
    ///    `bareNumberRegex` rejects): `195/597: Telegram`, `710/35a: Telegram`.
    ///
    /// The infix may not contain `/`, clause punctuation (`:`, `;`), or quotes, and is
    /// capped at 50 characters, so prose can not be swallowed into a location key. The
    /// bare-numeric alternative rejects four-digit years (`1918/19 annual report…` is
    /// prose, not a Numerical File citation).
    private static let decimalInfixRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:\d{2,3}[A-Za-z]{0,2}(?:\.\s?[0-9A-Za-z()]+)+[^/:;"“”]{0,50}?|\d{3}\s?[A-Za-z][^/:;"“”]{0,50}?|(?!(?:1[6-9]\d\d|20\d\d)\s?/)\d{3,6})\s?/\s?(?:\d[0-9A-Za-z½–—\-]*|[A-Za-z]\b)"#,
        options: []
    )

    private func tryDecimalInfixFile(_ text: String) -> ParsedSourceNote? {
        guard let regex = Self.decimalInfixRegex else { return nil }
        let nsRange = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: nsRange),
              let matchRange = Range(match.range, in: text) else { return nil }
        let identifier = String(text[matchRange])
            .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        return .centralFiles(recordGroup: "RG-59", fileIdentifier: identifier)
    }

    // MARK: - Paris Peace Conference Files (RG 256)

    /// Decimal citation prefixed with the Paris Peace Conference file designation
    /// (`Paris Peace Conf. 185.001/28`, `Paris Peace Conference 861 L.00/40`).
    /// These are RG 256 (American Commission to Negotiate Peace), not RG 59.
    /// The prefix is canonicalized to `Paris Peace Conf.` so location keys group
    /// across the spelling variants.
    /// `Paris Peace Conf.` and the space after it, or none, or a comma (index version 77: `Paris Peace Conf.184.01102/146`,
    /// `Paris Peace Conf, 861.77/12`).
    private static let parisPeaceRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^Paris\s+Peace\s+Conf(?:erence|\.)?,?\s*(?=\d)"#,
        options: .caseInsensitive
    )

    private func tryParisPeaceConference(_ text: String) -> ParsedSourceNote? {
        guard let prefixRegex = Self.parisPeaceRegex else { return nil }
        let nsRange = NSRange(text.startIndex..., in: text)
        guard let prefixMatch = prefixRegex.firstMatch(in: text, range: nsRange),
              let prefixRange = Range(prefixMatch.range, in: text) else { return nil }
        let remainder = String(text[prefixRange.upperBound...])
        // The remainder must itself be a decimal citation (strict, then infix form), or since index version 77 a class
        // with no item, the Commission's personnel files among them (`184.1 Polk, Frank L.`, `184.1–Helms, Birch`).
        let decimal: ParsedSourceNote? = tryDecimalFile(remainder) ?? tryDecimalInfixFile(remainder)
            ?? tryDecimalNoItem(remainder)
        guard case .centralFiles(_, let fileId?) = decimal else { return nil }
        return .centralFiles(recordGroup: "RG-256", fileIdentifier: "Paris Peace Conf. \(fileId)")
    }

    // MARK: - Era 1 Variant: Bare Decimal/File Numbers

    /// Handles bare decimal-like numbers: "5727/248.", "No. 8130/11."
    private static let bareNumberRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:No\.\s+)?(\d{3,6}/[\d–\-]+)\s*\.?\s*$"#,
        options: []
    )

    private func tryBareFileNumber(_ text: String) -> ParsedSourceNote? {
        guard let regex = Self.bareNumberRegex else { return nil }
        let nsRange = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: nsRange),
              let r = Range(match.range(at: 1), in: text) else { return nil }
        return .centralFiles(recordGroup: "RG-59", fileIdentifier: String(text[r]))
    }

    // MARK: - Personnel Decimal File without Item Number

    /// Personnel-class decimal citation without an item slash — the whole note is
    /// `class surname, given names` with an optional `: Telegram` suffix
    /// (`123 Ward, Angus I.: Telegram`, `130 Howe, Audrey Marie`). Anchored to the
    /// full note so prose can never match.
    /// Since index version 77 a name in the editors' brackets (`123 [Gauss, Clarence E.]: Telegram`) and a document's
    /// kind in more words (`: Circular telegram`).
    private static let personnelFileRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(\d{3}\s+\[?[A-Z][^,/:;\]]{1,30},[^/:;\]]{1,40}?\]?)[.\s]*(?::\s*[A-Z][a-z]+(?:\s[a-z]+)?)?[.\s]*$"#,
        options: []
    )

    private func tryPersonnelFile(_ text: String) -> ParsedSourceNote? {
        guard let regex = Self.personnelFileRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns),
              let r = Range(match.range(at: 1), in: text) else { return nil }
        let identifier = String(text[r]).trimmingCharacters(in: .whitespaces)
        return .centralFiles(recordGroup: "RG-59", fileIdentifier: identifier)
    }

    // MARK: - Decimal Class without Item Slash

    /// A dotted decimal class cited without an `/item` tail — the whole note is the
    /// class with an optional `: Telegram` suffix (`102.8951: Telegram`,
    /// `103.9151: Telegram`). Anchored to the full note.
    private static let decimalNoItemRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(\d{2,3}[A-Za-z]{0,2}\.\d[\dA-Za-z.¼½¾⅓⅔⅛⅜⅝⅞]*?(?:[\s–—-]?[A-Z][^/:;"“”]{0,40}?)?)\.?\s*(?::\s*[A-Z][a-z]{2,14})?\.?\s*$"#,
        options: []
    )

    private func tryDecimalNoItem(_ text: String) -> ParsedSourceNote? {
        guard let regex = Self.decimalNoItemRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns),
              let r = Range(match.range(at: 1), in: text) else { return nil }
        return .centralFiles(recordGroup: "RG-59", fileIdentifier: String(text[r]))
    }

    // MARK: - Paris Peace Conference Council Series

    /// Council-document designations used by the 1919 Paris Peace Conference
    /// volumes: a 2–4 letter series code, a dash, and a document number
    /// (`HD–46`, `BC–29`, `CF–42`, `WCP–1133`, `IC–175D`). The whole note is the
    /// designation, so prose can never match.
    private static let councilSeriesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^([A-Z]{2,4})[–—\-]\d+[A-Z]?$"#,
        options: []
    )

    private func tryCouncilDocumentSeries(_ text: String) -> ParsedSourceNote? {
        guard let regex = Self.councilSeriesRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns),
              let r = Range(match.range(at: 1), in: text) else { return nil }
        return .namedFileSeries(seriesName: String(text[r]), fileIdentifier: text)
    }

    // MARK: - AAD Electronic Telegrams (CFPF)

    /// Handles source notes referencing the Access to Archival Databases (AAD)
    /// Electronic Telegrams database, which covers CFPF records from 1973–1979.
    /// These notes do not start with "Source:" and would otherwise fall through
    /// to `.unrecognized`.
    ///
    /// Examples:
    /// - "Part of the on-line Access to Archival Databases: Electronic Telegrams, P-Reel I…"
    /// - "Part of the on-line Access to Archive Databases (http://aad.archives.gov): …"
    private func tryAADTelegrams(_ text: String) -> ParsedSourceNote? {
        guard text.range(of: "Access to Archiv", options: .caseInsensitive) != nil
                || text.contains("aad.archives.gov") else { return nil }
        return .cfpfFile(fileIdentifier: Self.cfpfFilmNumber(in: text))
    }

    // MARK: - Full Narrative (Era 3c / Era 4)

    private static let rgRegex: NSRegularExpression? = try? NSRegularExpression(
        // `RG[,.]?\s*` rather than `RG\s+`: the corpus prints `RG, 330` (an OCR comma) and
        // `RG59` (run together), and requiring whitespace dropped those NARA-led notes into
        // weaker classes — both found in the §3.2 steal diff, not by reading. `RG -218` is
        // `frus1969-76v07` d38's (the owner's answer 796).
        pattern: #"\bRG[,.]?\s*(?: -)?(\d+\w*)\b|\bRecord Group\s+(\d+)\b"#,
        options: .caseInsensitive
    )

    /// Matches lot file numbers with D- or F-designator across all whitespace variants.
    ///
    /// Handles:
    /// - D-designator (RG 59): `63D135`, `68 D 277`, `72D316`
    /// - F-designator (RG 84): `55F44`, `56 F 28`, `53 F 11`, `56F 158`
    ///
    /// **Internal, not private, since #784.** `FootnoteCitationGrammar` finds *every* lot
    /// designator in a footnote clause rather than the first in a source note, so it needs the
    /// expression rather than a `firstMatch` helper over it. Sharing the compiled regex is the
    /// point: a second copy of this pattern would let the footnote harvest and
    /// `document_sources.lot_file` disagree about what a lot number looks like, and nothing
    /// downstream would report the disagreement.
    static let lotFileRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bLot\s+(\d{2,3}\s*[A-Za-z]\s*\d+)\b"#,
        options: .caseInsensitive
    )

    /// CIA Job numbers use en-dashes as often as hyphens (`Job 80–R01386R`), so the
    /// capture includes the dash variants.
    private static let jobRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bJob\s+([\w–—\-\/]+)"#,
        options: .caseInsensitive
    )

    /// Extracts the record group number from a text string.
    private static func extractRG(from text: String) -> String? {
        guard let regex = rgRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns) else { return nil }
        if match.range(at: 1).location != NSNotFound,
           let r = Range(match.range(at: 1), in: text) { return String(text[r]) }
        if match.range(at: 2).location != NSNotFound,
           let r = Range(match.range(at: 2), in: text) { return String(text[r]) }
        return nil
    }

    /// Extracts the lot file number from a text string: one with a designator letter, else one called a number
    /// (``numberedLotRegex``), as ten notes of `frus1945-50Intel` print *Lot File No. 122* under Record Group 353.
    private func extractLotFile(from text: String) -> String? {
        for regex in [Self.lotFileRegex, Self.numberedLotRegex].compactMap({ $0 }) {
            guard let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let r = Range(match.range(at: 1), in: text) else { continue }
            return String(text[r]).trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    /// The number of the first box `text` names, as it prints it, or `nil`. The National Archives' notes and the CIA's are read by
    /// this; a library's box and a lot's are read by ``extractBoxOrFileString(from:)``.
    ///
    /// A box of one digit is read since 2026-12-22 (the owner's answer 797). The rule wanted a character before the last digit,
    /// so it passed over "Box 1, Folder 3", and could take the box of another record that a remark cites. A letter after the
    /// number is part of it (`11A`, `88H`), and so is a number after a slash (`4/4`).
    private func extractBoxNumber(from text: String) -> String? {
        guard let regex = Self.boxNumberRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns),
              let r = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[r])
    }

    /// En/em-dash box designations ("Box H–115", the Nixon H-Files) are as common as hyphens in modern volumes, so the capture
    /// includes them. It ends where a word ends, so "Box 3rd" is no box.
    static let boxNumberRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bBox\s+([\w\-–—./]*\d[A-Za-z]?)(?!\w)"#, options: .caseInsensitive)

    /// The first CFPF film number in `text` — a P-, D- or N-Reel number, `P840114–1808`,
    /// `D740218–0840`, `N760031–0012` — or `nil`. The rule a source note's `.cfpfFile` case has
    /// always read, public so that the footnote grammar's Central Foreign Policy File anchor reads
    /// a film number by the same rule (decision 191).
    ///
    /// Since index version 81 a number printed another way is read too, and given in the usual form (the owner's answer 797):
    /// `P–820123–1427` and `D 750010–1075` with a dash or a space after the letter, `D750134—1067` with a long dash, and
    /// `P –820117 – 1955` with spaces around it. A number in the usual form keeps the dash it was printed with. One with a
    /// digit too few or too many is a misprint, and gives none (`D76015–0911`, `frus1969-76ve11p1` d142).
    public static func cfpfFilmNumber(in text: String) -> String? {
        printedFilmNumber(in: text)?.number
    }

    /// The first film number in `text`, as it is printed there and as ``cfpfFilmNumber(in:)`` gives it. A rule that takes the
    /// number out of the text needs the first.
    static func printedFilmNumber(in text: String) -> (printed: String, number: String)? {
        guard let regex = filmNumberRegex,
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let whole = Range(match.range, in: text), let letter = Range(match.range(at: 1), in: text),
              let film = Range(match.range(at: 2), in: text), let frame = Range(match.range(at: 3), in: text) else { return nil }
        let printed = String(text[whole])
        // The usual form is the letter, six digits, a dash and four digits, with nothing between.
        let isUsual = printed.count == 12 && !printed.contains("—")
        return (printed, isUsual ? printed : "\(text[letter])\(text[film])–\(text[frame])")
    }

    /// A film number in any of its printed forms: its letter, the film and the frame. `CollectionKeying`'s test of the
    /// file's forms is built on it, so that a number read here is one there too.
    static let filmNumberPattern = #"([PDN])\s?[–—-]?\s?(\d{6})\s?[–—-]\s?(\d{4})"#

    private static let filmNumberRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b\#(filmNumberPattern)\b"#)

    /// Whether the film a note's own citation gives was all shot from 1980 on, with a P-Reel among it: `P800005–0443`.
    /// The National Archives sends requests for those numbers to the Department of State, whatever the document's date
    /// (`ForeignPolicyFileCustody`, row L175).
    ///
    /// **It reads the citation, not the number the app stores.** Of the 645 documents from before 1980 this is true of, two print
    /// a number with a digit too few or too many (`P8501901–1668`, `frus1977-80v21` d109), which ``cfpfFilmNumber(in:)``
    /// rightly gives as none. And 13 whose first number is from 1980 on cite an earlier film beside it, which the
    /// Archives holds. A number that a remark cites is another document's, so the claim alone is read.
    ///
    /// - Parameter note: The source note as FRUS prints it, with its "Source:" or without.
    public static func citesOnlyFilmFrom1980(_ note: String) -> Bool {
        let claim = archiveClaim(of: withoutSourceLabel(note.trimmingCharacters(in: .whitespacesAndNewlines))).text
        guard let regex = filmYearRegex else { return false }
        let films = regex.matches(in: claim, range: NSRange(claim.startIndex..., in: claim)).compactMap { match -> (reel: Substring, year: Int)? in
            guard let reel = Range(match.range(at: 1), in: claim), let year = Range(match.range(at: 2), in: claim).flatMap({ Int(claim[$0]) })
            else { return nil }
            return (claim[reel], year)
        }
        return films.contains { $0.reel == "P" } && films.allSatisfy { $0.year >= 80 }
    }

    /// A film number's reel and the two digits of its year, in any printed form, and with a digit too few or too many.
    private static let filmYearRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b([PDN])\s?[–—-]?\s?(\d{2})\d{2,6}\s?[–—-]\s?\d{3,4}\b"#)

    /// The record group of a lot, read from the citation that names it (the owner's answer 797, 2026-12-22): the one the citation
    /// prints before the lot, or, where it prints none, the one the lot's letter names (``lotFileRecordGroup(_:)``).
    ///
    /// Of the 13,982 documents filed by a lot, 13,024 print no record group for it and 958 print one. Until index version 81 the
    /// letter decided for them all, and ten were filed under the Department's Record Group 59 while their citation prints another:
    /// *RG 330, OSD Files: Lot 63 A 1770* (`frus1958-60v06` d95), *RG 383, ACDA/DD Files: Lot 77 A 17* (`frus1961-63v07` d57),
    /// *RG 84, Baghdad Post Files: Lot 76D453* (`frus1969-76v27` d231).
    ///
    /// **A post's lot stays in Record Group 84 where its citation prints 59.** The letter F marks a post's records: 163 source
    /// notes print 84 before an F lot, and one prints 59, *RG 59, Addis Ababa Embassy Files: Lot 77 F 121* (`frus1969-76ve06`
    /// d113), a lot that nine notes of its volume cite under 84. Three footnotes of `frus1964-68v31` do the same for the embassy at Lima.
    ///
    /// **The citation is the clause the lot stands in** (`FootnoteCitationScanner.clauses(of:)`), so that a record group printed
    /// for another paper, before a semicolon, a parenthesis or the end of a sentence, is not taken for the lot's.
    ///
    /// - Parameters:
    ///   - lotNumber: The lot as printed.
    ///   - citation: The text that cites it, up to the lot, with the word "Lot".
    /// - Returns: The record group as the parser writes one, `RG-330`.
    public static func lotFileRecordGroup(_ lotNumber: String, citedIn citation: some StringProtocol) -> String {
        let byLetter = lotFileRecordGroup(lotNumber)
        guard let clause = FootnoteCitationScanner.clauses(of: String(citation)).last,
              let printed = extractRG(from: clause) else { return byLetter }
        return byLetter == "RG-84" && printed == "59" ? byLetter : "RG-\(printed)"
    }

    /// Determines the record group for a lot file based on its letter designator.
    ///
    /// - D-designator → RG 59 (State Dept. central files lot series)
    /// - F-designator → RG 84 (State Dept. diplomatic post records)
    /// - Other → RG 59 (conservative default)
    /// Made `static` (and internal) for #784: `FootnoteCitationGrammar` needs the same
    /// designator→record-group rule without owning a `SourceNoteParser` instance, and the rule
    /// reads nothing off `self`. The three in-parser call sites are unchanged in behaviour.
    /// Public since FRUS Explorer Light's S22c, for `NARALookupAnalyzer` in FRUSCoreKit, a module apart.
    public static func lotFileRecordGroup(_ lotNumber: String) -> String {
        // Digits (or the string start, for letter-first designators) + optional
        // dash/space separators + F + optional separators + digits. En/em-dash
        // separators ("57–F103") are as common as spaces in the stored corpus.
        let fPattern = #"(?:\d|^)\s*[–—\-]?\s*[Ff]\s*[–—\-]?\s*\d"#
        if lotNumber.range(of: fPattern, options: .regularExpression) != nil {
            return "RG-84"
        }
        return "RG-59"
    }

    private func parseNarrative(_ text: String) -> ParsedSourceNote {
        let body = String(text.dropFirst("Source:".count))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return parseNarrativeBody(body) ?? .unrecognized(rawText: text)
    }

    /// The narrative grammar, shared by `Source:`-prefixed notes and the trailing
    /// citation of abstract notes (`tryAbstractCitationTail`). Returns `nil` when no
    /// narrative pattern matches (callers decide the fallback).
    ///
    /// - Parameter body: The citation text with any `Source:` prefix removed.
    private func parseNarrativeBody(_ body: String) -> ParsedSourceNote? {
        // Previously published
        if matchesPreviouslyPublished(body) {
            return .previouslyPublished(citation: body)
        }

        // An agency's online FOIA reading room is a publication (#1514) — first, because a remark
        // in these notes names a CFPF film or the White House files, and either strategy below
        // would take the note by it.
        if Self.leadsWithReadingRoom(body) {
            return .previouslyPublished(citation: body)
        }

        // The rules that look for an archive's name anywhere read the note's claim: its opening, where the opening names a
        // place (the owner's answer 796). A library's or a manuscript repository's collection is read from it too, so that
        // no marking or remark runs into the collection's name.
        let claim = Self.archiveClaim(of: body)
        let citation = claim.isOpening ? claim.text : body

        // CIA Job number → .ciaCollection
        if let jobResult = tryCIACollection(body, claim: claim) { return jobResult }

        // Central Foreign Policy Files / P-Reel / D-Reel / N-Reel → .cfpfFile
        // (checked BEFORE tryNARACollection because CFPF notes include "RG 59"
        //  and would otherwise be misclassified as .naraCollection)
        if let cfpfResult = tryCFPFCollection(claim) { return cfpfResult }

        // National Archives or WNRC with an RG number → .naraCollection
        if let naraResult = tryNARACollection(claim) { return naraResult }

        // A note that LEADS with the Nixon Presidential Materials is that collection's citation
        // (#1514). `tryNixonPresidentialMaterials` was reachable only behind a National Archives
        // lead, so the eight notes that open with the collection's own name fell through: six to
        // `.unrecognized` and two — a remark naming the "White House Central Files" — to RG 59.
        if Self.nixonMaterialsRange(in: body)?.lowerBound == body.startIndex,
           let npm = tryNixonPresidentialMaterials(Self.strippingParentheticals(body)) {
            return npm
        }

        // A note that LEADS with a presidential library is that library's citation, even
        // when a State lot number rides later in it (#353 §3.5): `Kennedy Library, Crockett
        // Papers, MS 75–45, Lot 68 D 323` is at the Kennedy Library — the lot is the records'
        // State-era designation, and classifying by it sends a reader to NARA for boxes that
        // are in Boston. Leading means STARTING the note: a mid-note keyword stays with the
        // lot route, so a genuine lot citation remarking on a library is untouched.
        if let (_, keyRange) = Self.earliestLibraryKeyword(in: body),
           keyRange.lowerBound == body.startIndex
            || body[..<keyRange.lowerBound].allSatisfy({ $0.isLetter || $0.isWhitespace }),
           body.distance(from: body.startIndex, to: keyRange.lowerBound) <= 24,
           let libResult = tryPresidentialLibrary(citation) {
            return libResult
        }

        // Lot file in narrative (State Dept.) → .lotFile
        if let lotResult = tryNarrativeLotFile(body) { return lotResult }

        // Presidential library → .presidentialLibrary, where the note's claim names one
        if Self.earliestLibraryKeyword(in: claim.searched) != nil,
           let libResult = tryPresidentialLibrary(citation) { return libResult }

        // Lead-gated manuscript repository ("Library of Congress, Manuscript
        // Division, Harriman Papers, …") → .presidentialLibrary (repository role)
        if let repoResult = tryManuscriptRepositoryLead(citation) { return repoResult }

        // Loose lot styles (lowercase "…files, lot 60 D 665"; en/em-dash lots) —
        // checked BEFORE matchesCentralFiles so a State Dept. lot note yields a lot
        // key instead of a junk decimal identifier
        if let lotResult = tryLooseLotFile(body) { return lotResult }

        // A Department of State series that is not the central files (#1514): the INR/IL and
        // INR–NIE files, the Bundy and Har-Van files, the Executive Secretariat's, USUN's. Before
        // `matchesCentralFiles`, whose bare "Department of State" rule filed every one as RG 59.
        if let departmentResult = tryDepartmentSeries(body) { return departmentResult }

        // State Dept. central files → .centralFiles
        if matchesCentralFiles(claim.searched) {
            let identifier = extractFirstIdentifier(body)
            return .centralFiles(recordGroup: "RG-59", fileIdentifier: identifier)
        }

        // Foreign government archive
        if Self.matches(Self.foreignArchiveRegex, claim.searched) {
            return .foreignGovernmentArchive(description: body)
        }

        // Named collection lead ("Collins Papers, Vietnam File, …",
        // "JCS Records, CCS 092 Asia (6–25–48)") → .namedFileSeries
        if let seriesResult = tryNarrativeNamedSeries(body) { return seriesResult }

        // Agency-held file series ("National Security Council, Carter Intelligence Files,
        // Box 20, …"). Deliberately LAST: it can only claim notes every other strategy has
        // already declined, so it cannot steal from one. See `tryAgencyFileSeries`.
        if let agencyResult = tryAgencyFileSeries(body) { return agencyResult }

        // WNRC-led series under an OLD-STYLE FRC accession (#353). `tryNARACollection`
        // requires a record group, and derives one from a MODERN accession (`FRC 330–78–0011`
        // leads with the RG) — but the year-first style (`FRC 60 A 133`, `FRC 71-A-347`)
        // encodes no RG, so those WNRC citations fell through everything. After the agency
        // pass for the same reason it is after everything: it can only claim declined notes.
        if let wnrcResult = tryWNRCAgencySeries(body) { return wnrcResult }

        // Tail-only by design — see matchesPublishedReprintPhrase.
        if matchesPublishedReprintPhrase(body) {
            return .previouslyPublished(citation: body)
        }

        return nil
    }

    /// `Source: Washington National Records Center, OASD/ISA Files: FRC 60 A 133. …` —
    /// an agency series retired to the records center under a year-first accession number.
    ///
    /// Stored as `.namedFileSeries` on the argument `tryAgencyFileSeries` documents: the
    /// accession is real but encodes no record group, so asserting a NARA catalogue route
    /// would be the confidently-wrong link this workstream removes. The WNRC lead is
    /// REQUIRED (same trust rule as `tryNARACollection`: a trailing "copy in WNRC…" must
    /// never reclassify a note), and the repository is NOT stored in the series name — WNRC
    /// is where the series sits, not what it is.
    private static let wnrcAgencySeriesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^(?:Washington\\s+National\\s+Records?\\s+Center|WNRC)[,:]\\s*([A-Z][^:;]{1,60}?(?:[Ff]iles?|[Rr]ecords|[Pp]apers))\\s*[:,]\\s*((?:[^.;:]{0,30}?)?FRC[ :]?[^.;]{2,40})",
        options: []
    )

    private func tryWNRCAgencySeries(_ body: String) -> ParsedSourceNote? {
        guard let regex = Self.wnrcAgencySeriesRegex else { return nil }
        let ns = NSRange(body.startIndex..., in: body)
        guard let match = regex.firstMatch(in: body, range: ns),
              let nameRange = Range(match.range(at: 1), in: body),
              let keyRange = Range(match.range(at: 2), in: body) else { return nil }
        return .namedFileSeries(
            seriesName: String(body[nameRange]).trimmingCharacters(in: .whitespaces),
            fileIdentifier: String(body[keyRange]).trimmingCharacters(in: .whitespaces))
    }

    // MARK: - Agency-Held File Series

    /// The agencies that hold a file series and appear at the **head** of a citation (#353): the executive branch's, which
    /// keep their own, and the National Archives, where a note gives no record group ("National Archives, PROFS system,
    /// Reagan Administration", `frus1981-88v11` d134; the owner's answer 796).
    ///
    /// The Department of State is deliberately absent: a citation leading with it is a central
    /// files or lot citation, and both have their own strategies far earlier in the dispatch.
    /// The CIA is absent for the same reason — `tryCIACollection` reads its Job numbers.
    static let agencyRepositoryKeywords = [
        "National Archives",
        "National Security Council",
        "National Security Agency",
        "Defense Intelligence Agency",
        "Department of Defense",
        "Department of the Treasury",
        "Department of Energy",
        "Department of Commerce",
        "Joint Chiefs of Staff",
    ]

    /// A file series held by an agency rather than by the National Archives (#353).
    ///
    /// ## The gap
    /// FRUS cites these as `Agency, Series, Box N, Folder`:
    ///
    /// ```
    /// Source: National Security Council, Carter Intelligence Files, Box 20, SCC Meetings…
    /// Source: Department of the Treasury, Office of the Secretary, Executive Secretariat…
    /// Source: Defense Intelligence Agency, DIA Command Files 1970s, Box 3, DIA Command 1976.
    /// ```
    ///
    /// `tryNarrativeNamedSeries` cannot reach them: its patterns are anchored to the start of
    /// the note and require the leading segment to *end* in `Files`/`Papers`/`Records`/
    /// `Collection`. An agency name does not, so the rule never sees the series in segment 2.
    /// The tell is that the same corpus classifies `National Security Council **Files**, …`
    /// correctly and `National Security Council, …` not at all.
    ///
    /// Measured: **592 documents**, 504 of them NSC, every one previously `unrecognized`, and
    /// **0 notes lost a classification** — which the dispatch position guarantees rather than
    /// merely reports, since this runs only where every other strategy returned nothing.
    ///
    /// ## Why `.namedFileSeries` and not a repository claim
    /// These series are agency-held, and where they have been accessioned the accession is not
    /// something the citation states. `.namedFileSeries` is the case whose whole meaning is
    /// "a recognized series with no automated catalogue route", which is exactly true here —
    /// and Source Explorer already renders it that way. Asserting a repository, or guessing
    /// which presidential library an NSC institutional file landed in, would be the
    /// confidently-wrong archival link this workstream exists to remove.
    ///
    /// The agency stays at the head of the stored series name, because `National Security
    /// Council, Institutional Files` and some other body's `Institutional Files` are not the
    /// same series and must not share an archival-neighbour key.
    ///
    /// The National Archives is stored by that name whichever of its names a note prints, so that the Joint Chiefs' records
    /// stand together: "National Archives and Records Administration, JCS Records" (`frus1955-57v12` d306), "… Service"
    /// (`frus1955-57v13` d127), "… Services" (`frus1958-60v01` d103). A segment that says only "Archives" names no series,
    /// so the next one does: "Department of Energy, Archives, Records of the Atomic Energy Commission" (`frus1964-68v34`
    /// d136).
    private func tryAgencyFileSeries(_ body: String) -> ParsedSourceNote? {
        let nameTail = #"\b(?: and Records (?:Administration|Services?)\b)?(?:,? Archives\b)?"#
        var lead: (agency: String, name: Range<String.Index>)?
        for agency in Self.agencyRepositoryKeywords where lead == nil {
            lead = body.range(of: "^" + agency + #"\b"# + nameTail, options: [.regularExpression, .caseInsensitive]).map { (agency, $0) }
        }
        guard let (agency, name) = lead else { return nil }
        let remainder = String(body[name.upperBound...])
            .trimmingCharacters(in: CharacterSet(charactersIn: ",").union(.whitespaces))
        var series = remainder.components(separatedBy: ",").first ?? ""
        // Cut at the first sentence break inside the segment: `Center For Cryptologic History.
        // Top Secret.` names a series and then stops naming one. Doing this *before* the
        // emptiness test is what makes `Department of Defense. Secret. Drafted by …` resolve
        // to nothing rather than to a classification marking — an explicit marking guard was
        // written, measured at 0 documents against this cut, and removed.
        if let stop = series.range(of: ". ") { series = String(series[..<stop.lowerBound]) }
        series = series.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:").union(.whitespaces))
        guard !series.isEmpty,
              series.range(of: #"[A-Za-z]"#, options: .regularExpression) != nil,
              series.count <= 80
        else { return nil }
        return .namedFileSeries(seriesName: "\(agency), \(series)",
                                fileIdentifier: extractBoxOrFileString(from: remainder))
    }

    // MARK: - The note's claim (the owner's answer 796)

    /// What a note says of where its own document is, for the rules that look for an archive's name anywhere in a note.
    struct ArchiveClaim {
        /// The note's opening where that names a place, else the whole note.
        let text: String
        /// ``text`` as those rules search it: an opening without its parentheses, which name copies.
        let searched: String
        /// Whether the claim is the opening alone.
        let isOpening: Bool
    }

    /// The claim of a narrative note: its opening (``opening(of:)``) where that names an archive or a file series, else the
    /// whole note.
    ///
    /// Until index version 81 the rules for the CIA, the Central Foreign Policy File and the National Archives read the whole
    /// note, so a document went under the archive of a copy that a remark names: `frus1964-68v19` d513 opens "Johnson
    /// Library, President’s Appointment File" and was filed in the Department's Central Files. There were 1,487 such
    /// documents, in 198 volumes. The whole note is still read where the opening names no place, since the 1961–63 abstracts
    /// open with a summary and cite their archive at the end (``isAbstract(_:after:)``).
    static func archiveClaim(of body: String) -> ArchiveClaim {
        let opening = self.opening(of: body)
        guard opening.count < body.count, !isAbstract(body, after: opening), namesPlace(withoutSourceLabel(opening)) else {
            return ArchiveClaim(text: body, searched: body, isOpening: false)
        }
        // The last stop belongs to no name, unless an initial prints it ("… Hyde Park, N.Y.").
        let text = opening.replacingOccurrences(of: #"(?<!\b[A-Z])\.$"#, with: "", options: .regularExpression)
        return ArchiveClaim(text: text, searched: strippingParentheticals(text), isOpening: true)
    }

    /// A note's text after its "Source:", for the patterns that ask how a citation begins.
    private static func withoutSourceLabel(_ note: String) -> String {
        note.hasPrefix("Source:") ? String(note.dropFirst("Source:".count)).trimmingCharacters(in: .whitespaces) : note
    }

    /// Whether a note is an abstract: a summary, its marking, a count of pages, then the citation. "Continental Defense.
    /// Top Secret. 12 pp. NARA, RG 59, S/P – NSC Files: Lot 62 D 1" (`frus1958-60v03mSupp` d15).
    private static func isAbstract(_ body: String, after opening: String) -> Bool {
        matches(abstractAfterOpeningRegex, String(body.dropFirst(opening.count)))
    }

    /// A marking, then a count of pages, right after a note's opening.
    private static let abstractAfterOpeningRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\s*(?:[^.]{1,80}\.\s+)?(?:Extracts?\s*[—–-]\s*)?\d{1,3}\s+pp?\.\s"#, options: [])

    /// Whether an opening names an archive, an agency or a file series. A lot number alone doesn't count: the conference
    /// volumes print one before a box name full of stops ("RSC Lot 60–D 224, Box 96: US Cr. Min. 3", `frus1945v01` d108).
    private static func namesPlace(_ opening: String) -> Bool {
        if namesCompetingRepository(opening) || matches(placeRegex, opening) { return true }
        return [institutionLeadRegex, narrativeNamedSeriesRegex, foreignArchiveRegex, printedSourceRegex]
            .contains { matches($0, opening) }
    }

    /// A printed source, which a remark's archive can't replace: an opening that ends on a book's pages ("Merchant,
    /// Recollections, pp. 29–32", `frus1955-57v05` d184), a Congressional document (`frus1917-72PubDipv08` d3), or the
    /// published edition of Haldeman's diaries (`frus1969-76v14` d3).
    private static let printedSourceRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bpp?\.\s*\d[\d–, -]*\.?$|\b(?:House|Senate) Document No\.|\bHaldeman Diaries:"#, options: [])

    /// The places an opening can name besides the libraries: the National Archives and the records centers, the CIA, the
    /// other agencies, and the Department of State, which counts only where the citation begins with it and says more:
    /// "attended by Department of State personnel" (`frus1952-54v15p1` d15) is prose, and the name alone doesn't tell a lot
    /// from the Central Files. The Department's Bulletin is a place too, a printed one (`frus1981-88v01` d174).
    private static let placeRegex: NSRegularExpression? = {
        let agencies = agencyRepositoryKeywords.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        return try? NSRegularExpression(
            pattern: #"(?i:Washington (?:National Records?|Federal Records) Center|Central Intelligence Agency|\#(agencies))|\bWNRC\b|^(?:NARA|CIA|DOS)\b|^(?:RG 59,\s*)?Department of States?(?:\s*[,.:;]\s*\S|\s+Bulletin\b)"#,
            options: [])
    }()

    // MARK: - National Archives / WNRC

    /// Derives the record group from a modern FRC accession number when the note
    /// lacks an explicit `RG N`: the RG leads the accession in
    /// `FRC 330–78–0011`, `FRC 330 70 A 1266`, and `FRC 56 79 15`. The old
    /// year-first style (`FRC 62 A 1698`) carries no RG and yields `nil`.
    private static let frcRecordGroupRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bFRC?:?\s+(\d{2,3})\s*(?:[–—\-]\s*\d{2}\s*[–—\-]|\s\d{2}\s+(?:A\s+)?\d)"#,
        options: []
    )

    /// Extracts the FRC-accession-derived record group, or `nil` for the year-first
    /// accession style.
    private func extractFRCRecordGroup(from body: String) -> String? {
        guard let regex = Self.frcRecordGroupRegex else { return nil }
        let ns = NSRange(body.startIndex..., in: body)
        guard let match = regex.firstMatch(in: body, range: ns),
              let r = Range(match.range(at: 1), in: body) else { return nil }
        return String(body[r])
    }

    /// Removes parenthesized spans from a citation body. FRC accessions (and box
    /// numbers) inside parentheses describe a *secondary copy* of the document
    /// ("… WSAG Minutes … (Washington National Records Center, OSD Files,
    /// FRC 330 76 0197, Box 74, …)"), not the cited original, so identity
    /// derivations must never read them.
    private static func strippingParentheticals(_ body: String) -> String {
        body.replacingOccurrences(of: #"\([^)]*\)"#, with: "",
                                  options: .regularExpression)
    }

    /// A National Archives or records center note that gives a record group. The archive, the record group, the lot, the box
    /// and the series are all read from the note's claim, so none of them comes from a remark (the owner's answer 796).
    private func tryNARACollection(_ claim: ArchiveClaim) -> ParsedSourceNote? {
        let body = claim.searched
        let naraKeywords = [
            "National Archives and Records Administration",
            "National Archives",
            "Washington National Records Center",
            "Washington National Record Center",
            "Washington Federal Records Center",
            "WNRC",
        ]
        // The bare acronym "NARA" is only trusted as a *lead* (the 1961–1963
        // abstract-tail style "NARA, RG 233, JFK Collection") — case-sensitive and
        // anchored, so prose (or the Japanese city) can never gate.
        let naraAcronymLeads = body.range(of: #"^NARA\b"#, options: .regularExpression) != nil
        guard naraAcronymLeads
                || naraKeywords.contains(where: { body.range(of: $0, options: .caseInsensitive) != nil })
        else {
            return nil
        }
        // Extract record group — required to distinguish from other uses of
        // "National Archives". Modern WNRC citations often omit "RG N" but lead the
        // FRC accession number with it ("OSD Files: FRC 330–78–0011"); that
        // derivation is only trusted when the repository *leads* the citation, so a
        // secondary "copy in WNRC…" mention can never reclassify a library-led note,
        // and only outside parentheses, so a parenthesized secondary-copy remark
        // can never lend its accession to the cited original.
        let repositoryLeads = naraAcronymLeads || naraKeywords.contains {
            body.range(of: $0, options: [.caseInsensitive, .anchored]) != nil
        }
        var rg = Self.extractRG(from: body)
        if rg == nil {
            // Nixon Presidential Materials without an explicit RG is its own
            // collection identity (the NARA-held White House materials, cited as
            // "National Archives, Nixon Presidential Materials, NSC Files, …") —
            // short-circuited BEFORE the FRC fallback so a trailing FRC remark can
            // never misattribute a record group to these notes. Gated on the
            // repository lead and searched outside parentheticals, so a
            // "(copy in …, Nixon Presidential Materials, …)" remark on a
            // differently-led note can never hijack the classification.
            if repositoryLeads,
               let npm = tryNixonPresidentialMaterials(Self.strippingParentheticals(body)) {
                return npm
            }
            if repositoryLeads {
                rg = extractFRCRecordGroup(from: Self.strippingParentheticals(body))
            }
            // "Gift Collection (Record Group 200)" (`frus1964-68v15` d141): the opening's own record group, in parentheses.
            if rg == nil { rg = Self.extractRG(from: claim.text) }
        }
        guard let rg else {
            // No RG number — fall through to let lot file or central files handle it
            return nil
        }
        // Extract optional components.
        //
        // **The lot is read from the CLAIM SCOPE, not the whole body**, and this is the fourth
        // strategy to need that bound rather than the first (#1206 follow-up). `tryInlineLotFile`,
        // `tryNarrativeLotFile` and `tryLooseLotFile` all call `lotClaimScope`; this one did not,
        // so a note whose lead already named a competing repository still handed over a lot named
        // later as the home of *another copy* — and `IndexingPipeline` writes a `.naraCollection`
        // lot into `document_sources.lot_file` and `lot_file_norm` through exactly the same code
        // as a `.lotFile` one, so the column could not tell the two apart.
        //
        // **This branch runs BEFORE the library branches** (`parseNarrativeBody` reaches NARA
        // ahead of both presidential-library arms), which is why narrowing only the lot strategies
        // was not enough: `frus1969-76v02/d11` names `RG 59` in its secondary clause, so `rg` is
        // non-nil, the Nixon short-circuit above never fires, and the note arrives here. Its first
        // fix moved it from `.lotFile` to `.naraCollection` and left `75 D 229` in place — the
        // classification changed and the stored value did not.
        let lot    = extractLotFile(from: claim.isOpening ? body : Self.lotClaimScope(body))
        let box    = extractBoxNumber(from: claim.text)
        let series = extractSeriesName(from: claim.text, afterRG: rg)
        return .naraCollection(recordGroup: rg, series: series, lotFile: lot, box: box)
    }

    /// Classifies a citation of the Nixon Presidential Materials (the NARA-held
    /// White House materials, since moved to the Nixon Library) as a
    /// `.presidentialLibrary` identity: library = "Nixon Presidential Materials",
    /// collection = the first comma segment after the phrase ("NSC Files"). Called
    /// only when the body carries no explicit `RG N`, so an explicitly
    /// record-grouped citation still classifies as `.naraCollection`.
    private func tryNixonPresidentialMaterials(_ body: String) -> ParsedSourceNote? {
        guard let range = Self.nixonMaterialsRange(in: body) else { return nil }
        let remainder = String(body[range.upperBound...])
            .trimmingCharacters(in: CharacterSet(charactersIn: ",.").union(.whitespaces))
        let collection = remainder.components(separatedBy: ",").first?
            .trimmingCharacters(in: .whitespaces) ?? ""
        let fileId = extractBoxOrFileString(from: remainder)
        return .presidentialLibrary(library: "Nixon Presidential Materials",
                                    collection: collection, fileIdentifier: fileId)
    }

    /// Where a citation names the Nixon Presidential Materials, by that name or by one of the forms the volumes misprint it
    /// in: "Nixon Presidential Material", "… Files", "Presidental", "President", "NixonPresidential", "Nixon ʼs Presidential".
    /// 20 notes print one, and until index version 81 each was filed under a foreign archive, a record group or a lot (the
    /// owner's answer 796).
    private static func nixonMaterialsRange(in text: String) -> Range<String.Index>? {
        text.range(of: #"Nixon(?:\s*[’ʼ']s)?\s*President?(?:i?al)?\s+(?:Materials?|Files)\b(?:\s+Project)?"#,
                   options: [.regularExpression, .caseInsensitive])
    }

    /// Extracts a series name from the body after the RG number.
    private func extractSeriesName(from body: String, afterRG rg: String) -> String? {
        // Look for text immediately following "RG N," — up to the next comma or lot file reference
        let rgPattern = "RG\\s+-?\(NSRegularExpression.escapedPattern(for: rg))\\s*,\\s*(.{5,60}?)(?:,|\\bLot\\b|$)"
        guard let regex = try? NSRegularExpression(pattern: rgPattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
              match.range(at: 1).location != NSNotFound,
              let r = Range(match.range(at: 1), in: body) else { return nil }
        let name = String(body[r]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let central = Self.centralFilesSeriesRegex?.firstMatch(in: name, range: NSRange(name.startIndex..., in: name)),
              let series = Range(central.range(at: 1), in: name) else { return name }
        return String(name[series])
    }

    /// A Central Files series with its file after it, which is no part of the series' name: "Central Files 788.00/10–3053"
    /// (`frus1951-54Iran` d341), "Central Files 1970-73. SCI 41 ECE" (`frus1969-76ve01` d307).
    private static let centralFilesSeriesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(Central Files(?:\s*\d{4}\s*[–—-]\s*\d{2,4})?)(?:\.\s|\s\d{3}[A-Z]?\.\d)"#, options: [])

    // MARK: - CIA

    /// A note whose claim names the Central Intelligence Agency, where nothing before the name holds the document
    /// (``namesHolder(in:)``).
    private func tryCIACollection(_ note: String, claim: ArchiveClaim) -> ParsedSourceNote? {
        let body = claim.searched
        guard let agency = body.range(of: #"\bCentral Intelligence Agency\b|^CIA\b"#, options: .regularExpression),
              !Self.namesHolder(in: body[..<agency.lowerBound])
        else { return nil }
        let jobNumber: String?
        if let regex = Self.jobRegex {
            let ns = NSRange(body.startIndex..., in: body)
            if let match = regex.firstMatch(in: body, range: ns),
               let r = Range(match.range(at: 1), in: body) {
                jobNumber = String(body[r])
            } else {
                jobNumber = nil
            }
        } else {
            jobNumber = nil
        }
        let box = extractBoxNumber(from: body)
        return .ciaCollection(jobNumber: jobNumber, box: box, description: note)
    }

    /// Whether the text before an agency's name already names a library or the National Archives, which then holds the
    /// document: "Kennedy Library, National Security Files, …, Central Intelligence Agency" is a library's folder, and
    /// "National Archives, RG 263, Records of the Central Intelligence Agency" a record group (the owner's answer 796).
    private static func namesHolder(in lead: Substring) -> Bool {
        let lead = String(lead)
        return earliestLibraryKeyword(in: lead) != nil || matches(nationalArchivesRegex, lead)
    }

    /// The National Archives by any of its names.
    private static let nationalArchivesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?i:National Archives)|^NARA\b"#, options: [])

    // MARK: - CFPF (Central Foreign Policy Files 1973–1979)

    /// Returns true when the body contains CFPF-specific identifiers.
    ///
    /// Patterns detected:
    /// - "Central Foreign Policy File" — literal series name used in FRUS citations
    /// - "STARS" — a part of that file, by the volume's own notes: `frus1989-92v31` prints "Central Foreign Policy File, STARS,
    ///   Document Number 198930120-0" in three and "STARS, Document Number 198921085-0" alone in five. No other volume cites
    ///   it, and this one doesn't say what the letters stand for. Until index version 81 the five were filed under the Central
    ///   Decimal File, which closed in January 1963 (the owner's answer 797)
    /// - P-Reel / D-Reel / N-Reel — microfilm reel designations
    /// - P######–#### / D######–#### / N######–#### — specific reel record identifiers
    private func matchesCFPF(_ body: String) -> Bool {
        let literalPatterns = [
            "Central Foreign Policy File",
            "P-Reel",
            "D-Reel",
            "N-Reel",
        ]
        for pat in literalPatterns {
            if body.range(of: pat, options: .caseInsensitive) != nil { return true }
        }
        if body.range(of: #"\bSTARS\b"#, options: .regularExpression) != nil { return true }
        return Self.cfpfFilmNumber(in: body) != nil
    }

    /// A note whose claim names the Central Foreign Policy File, with the film number the claim prints. Until index version 81
    /// the number was looked for in the whole note, and 23 documents whose own citation gives none, or a misprinted one, showed
    /// the number of a telegram that a remark cites (the owner's answer 797).
    private func tryCFPFCollection(_ claim: ArchiveClaim) -> ParsedSourceNote? {
        guard matchesCFPF(claim.searched) else { return nil }
        return .cfpfFile(fileIdentifier: Self.cfpfFilmNumber(in: claim.text))
    }

    // MARK: - Lot File (narrative)

    private func tryNarrativeLotFile(_ body: String) -> ParsedSourceNote? {
        let scope = Self.lotClaimScope(body)
        guard let lotKeyRange = scope.range(of: #"\bLot\s+"#, options: .regularExpression) else { return nil }
        let afterLot = String(scope[lotKeyRange.upperBound...])
        let (lotNumber, box) = splitLotAndBox(afterLot)
        guard !lotNumber.isEmpty else { return nil }
        let rg = Self.lotFileRecordGroup(lotNumber, citedIn: scope[..<lotKeyRange.upperBound])
        return .lotFile(recordGroup: rg, lotNumber: lotNumber, fileIdentifier: box)
    }

    /// The span of a note within which a `Lot` token speaks for **this** document
    /// (#353 §3.5).
    ///
    /// ## The defect
    /// Both lot strategies used to scan the whole note and take the first `Lot` they found.
    /// FRUS routinely names a *second* archive in a later sentence — where another copy of
    /// the document lives, or where a document the remark cites lives — and those two shapes
    /// were flipping the note onto the lot route:
    ///
    /// ```
    /// Source: Carter Library, National Security Affairs, Brzezinski Material, … Box 102, …
    ///         [later sentence names a lot]                    → filed under the wrong archive
    /// Source: Department of State, Central Files, TEL 9.
    ///         (E Bureau Staff Minutes, March 15; … E/CBA/REP Files: Lot 72 A 6248)
    ///                                                          → the lot is the *footnote's*
    /// ```
    ///
    /// Measured: **554 documents** — 243 whose leading sentence names a presidential library
    /// and 311 whose leading sentence names the central files. The owner reached 229 and 275
    /// for the same two shapes by a different route, from the live index.
    ///
    /// ## Why the leading sentence, and not simply "outside parentheses"
    /// Because the 1961–1963 abstract notes are genuinely lot files and put their citation in
    /// the **tail**: `"Anatomy of the revolution in Ecuador. Secret. 2 pp. WNRC, RG 59, S/P
    /// Files: Lot 67 D 548, Ecuador."` A rule that refused any lot outside sentence 1 would
    /// break **1,006** correct classifications — measured, and more than the defect is worth.
    /// So the scope narrows only when the leading sentence has *already named a competing
    /// repository*; otherwise it is the whole body, exactly as before.
    ///
    /// This is the same principle `strippingParentheticals(_:)` states for FRC accessions —
    /// a secondary copy is not the cited original — applied to the lot channel.
    /// ## Why the parentheticals are stripped too
    /// Narrowing to the leading sentence is not enough on its own. The sentence splitter ends
    /// a sentence at a period followed by whitespace **and a capital**, and a trailing
    /// parenthetical opens with `(` — so `"… Central Files, TEL 9. (E Bureau Staff Minutes,
    /// March 15; … E/CBA/REP Files: Lot 72 A 6248)"` is *one* sentence to the splitter and the
    /// lot rides along inside it. `strippingParentheticals(_:)` already states the principle
    /// for FRC accessions — a parenthesised archive describes a secondary copy, never the
    /// cited original — so the same call finishes the job here.
    ///
    /// ## The note's opening comes first (the owner's answer 796)
    /// Since index version 81 a note whose opening names a place has that opening for its scope (``archiveClaim(of:)``), so a
    /// lot, and the box or the file after it, come from the citation alone. The leading sentence is asked only of the other
    /// notes.
    static func lotClaimScope(_ body: String) -> String {
        let claim = archiveClaim(of: body)
        if claim.isOpening { return claim.searched }
        let lead = firstSentence(of: body)
        guard namesCompetingRepository(lead) else { return body }
        return strippingParentheticals(lead)
    }

    /// Whether a sentence already names a repository that is not a lot file, and so has
    /// claimed the document before any later `Lot` token can.
    ///
    /// Reuses `centralFilesAnchorRegex` rather than `matchesCentralFiles(_:)`: the latter
    /// admits a bare `"Department of State"`, which the abstract lot notes above also carry
    /// (`"… 3 pp. Department of State, S/P Files: Lot 67 D 548"`), so using it here would
    /// discard the very classifications this rule is scoped to protect.
    /// ## Why the central-files *anchor*, and not `matchesCentralFiles(_:)`
    /// Measured, swapping the anchor for that predicate's bare `"Department of State"` test
    /// changes **373 documents**, and the change is a net loss: **61 of them fall back out of a
    /// specific repository into `lotFile`** (36 `naraCollection`, 23 `cfpfFile`, 1
    /// `centralFiles`) and 2 fall to `unrecognized`.
    ///
    /// The reason is a shape the bare test cannot see. `"Source: National Archives and Records
    /// Administration, RG 59, Central Files 1960–63, 110.10/5–1062."` names the central files
    /// and never names the Department, so `"Department of State"` does not fire, the scope
    /// stays the whole note, and a lot mentioned later captures a National Archives citation.
    /// The anchor matches `Central Files 1960–63` and the note keeps its own classification.
    ///
    /// ## Why the manuscript repositories are included
    /// The Library of Congress leads are the same defect: `"Source: Library of Congress,
    /// Manuscript Division, Harriman Papers, …"` filed under a State Department lot named
    /// later in the note. Only 4 documents, but each is a wrong archive on a named personal
    /// collection — and both keyword sets are read, never written, here.
    ///
    /// The Nixon materials count under every name the volumes print for them (``nixonMaterialsRange(in:)``).
    private static func namesCompetingRepository(_ sentence: String) -> Bool {
        let range = NSRange(sentence.startIndex..., in: sentence)
        if centralFilesAnchorRegex?.firstMatch(in: sentence, range: range) != nil { return true }
        if nixonMaterialsRange(in: sentence) != nil { return true }
        return (libraryKeywords + manuscriptRepositoryKeywords + competingRepositoryLeads).contains {
            sentence.range(of: $0, options: .caseInsensitive) != nil
        }
    }

    /// Repository leads that claim a document without being presidential libraries (#1206).
    ///
    /// **Kept apart from `libraryKeywords` deliberately.** That list is read twice — here, to ask
    /// whether the leading sentence has already claimed the document, and by
    /// `tryPresidentialLibrary`, to decide what the note IS. Adding a phrase to it to fix the first
    /// question would silently answer the second, reclassifying every Nixon-materials note out of
    /// `naraCollection` and into `presidentialLibrary`. These entries answer the claiming question
    /// only.
    ///
    /// **`Nixon Presidential Materials` is the measured case.** `libraryKeywords` carries "Nixon
    /// Presidential Library" and "Nixon Library" but not the Materials, which are NARA-held and
    /// correctly not a library — so a note leading `Source: National Archives, Nixon Presidential
    /// Materials, NSC Files, …` named no competing repository, `lotClaimScope` returned the whole
    /// body, and a lot cited 1,247 characters later as *where another copy is* became the
    /// document's own `lot_file`. `frus1969-76v02/d1` and `/d11` both took `75 D 229` that way,
    /// inflating that lot's document count from three to five.
    ///
    /// Measured over the shippable corpus: 268,750 source notes, 13,287 naming a lot, of which
    /// **1,927 name it only outside the leading sentence** — and **63** of those lead with
    /// `Presidential Materials`. The remaining 1,864 are NOT assumed to be defects: the 1961–63
    /// abstract notes legitimately put their lot in the tail, and `lotClaimScope`'s own comment
    /// records that refusing every out-of-lead lot would break 1,006 correct classifications.
    private static let competingRepositoryLeads = [
        "Presidential Materials",
        "Presidential Recordings",
    ]

    // MARK: - Presidential Library

    /// Presidential-library (and analogous manuscript-repository) keywords matched
    /// anywhere in a narrative body, shared with the lead-note gate
    /// (`tryLibraryLeadNote`).
    private static let libraryKeywords = [
        "Kennedy Library",
        "Johnson Library",
        "Nixon Presidential Library", "Nixon Library",
        "Ford Library",
        "Carter Library",
        "Reagan Library",
        "George H.W. Bush Library", "Bush Library",
        "Clinton Library",
        "Obama Library",
        "Eisenhower Library",
        "Truman Library",
        "Roosevelt Library",
        "Hoover Institution",
        "Presidential Library",
        "National Defense University",
    ]

    /// The Bush Library's one name, which 107 of its 109 notes print. `frus1981-88v24` d27 prints "George H. W. Bush Library",
    /// whose stops and spaces cut it to "Bush Library", and `frus1989-92v31` d134 "Bush Library" alone. Until index version
    /// 81 fourteen documents were filed under the short name, apart from the others (the owner's answer 796).
    private static let bushLibraryName = "George H.W. Bush Library"

    private func tryPresidentialLibrary(_ body: String) -> ParsedSourceNote? {
        // #353 §3.2: a library named inside a parenthetical is a *secondary copy*, not the
        // cited original — the principle `strippingParentheticals(_:)` already states for FRC
        // accessions and #712 applied to lot numbers. Without it, 339 documents whose own
        // citation reads `Source: Department of State, Central Files, 033.6141/4–556` were
        // filed at a presidential library because a later parenthetical mentioned one.
        let searchable = Self.droppingSecondaryCopyClauses(Self.strippingParentheticals(body))
        // The keyword is chosen by POSITION IN THE NOTE, not by position in the keyword list.
        // Iterating the list took `Kennedy Library` — which happens to be listed first — out of
        // a remark, on a note whose own citation reads `National Defense University, Taylor
        // Papers` and whose only NDU mention is at character 0. The old repository rule hid
        // this: it took the *first comma segment* of everything before the keyword, which on
        // that note is `National Defense University`, so the wrong keyword produced the right
        // answer by accident and the two bugs cancelled.
        if let (keyword, keyRange) = Self.earliestLibraryKeyword(in: searchable) {
            let printed = Self.libraryNameSegment(in: searchable, endingAt: keyRange, keyword: keyword)
            let library = printed == "Bush Library" ? Self.bushLibraryName : printed

            // Collection = next comma-delimited segment
            let remainder = String(searchable[keyRange.upperBound...])
                .trimmingCharacters(in: CharacterSet(charactersIn: ",").union(.whitespaces))
            let collection = remainder.components(separatedBy: ",").first?
                .trimmingCharacters(in: .whitespaces) ?? ""

            let fileId = extractBoxOrFileString(from: remainder)
            return .presidentialLibrary(library: library, collection: collection, fileIdentifier: fileId)
        }
        return nil
    }

    /// The library keyword that appears **earliest in the note**, with its range.
    ///
    /// `libraryKeywords` is a match list, not a priority list, and iterating it treated it as
    /// one. On `"National Defense University, Taylor Papers, Vietnam, chap. XXIII. … A
    /// memorandum … by Hilsman is in the Kennedy Library, Hilsman Papers, …"` the loop took
    /// `Kennedy Library` — listed first — out of the closing remark, over the repository the
    /// citation opens with.
    ///
    /// ## There is deliberately no tie-break
    /// Two keywords can only start at the same index when one is a **prefix** of the other, and
    /// `libraryKeywords` contains no such pair — `Bush Library` is a *suffix* of
    /// `George H.W. Bush Library`, not a prefix, so the longer name still starts earlier and
    /// wins on position alone. A first draft carried a longest-match tie-break; it was
    /// unreachable, so it is gone and `LibraryKeywordScopeTests` pins the invariant that makes
    /// its absence safe. Adding a keyword that *is* a prefix of another will fail that test
    /// rather than silently make this arbitrary.
    static func earliestLibraryKeyword(in body: String)
        -> (keyword: String, range: Range<String.Index>)? {
        var best: (keyword: String, range: Range<String.Index>)?
        for keyword in libraryKeywords {
            guard let range = body.range(of: keyword, options: .caseInsensitive) else { continue }
            if best == nil || range.lowerBound < best!.range.lowerBound {
                best = (keyword, range)
            }
        }
        return best
    }

    /// The keyword list, for the invariant test above. Not part of parsing.
    static var libraryKeywordsForAudit: [String] { libraryKeywords }

    /// Removes remark sentences that assert where a **second copy** lives (#353 §3.2).
    ///
    /// The unparenthesised half of the same defect. After the parenthetical strip, 139
    /// documents still reached a library through a remark:
    ///
    /// ```
    /// … Another copy is in the Johnson Library.
    /// … A copy of the report is also at the Johnson Library.
    /// … Copies of these documents are in Eisenhower Library.
    /// ```
    ///
    /// Those name where a duplicate was filed, not where the cited document is.
    ///
    /// ## The exception, which is the reason this is content-keyed and not positional
    /// `"Copy obtained from the Franklin D. Roosevelt Library"` opens with the same word and
    /// means the opposite: the WWII-era idiom asserts the document's **actual provenance**, and
    /// #353 lists it as a recovery worth 296 documents rather than a steal. A sentence naming
    /// `obtained from` is therefore kept.
    ///
    /// **Measured, that exception changes 0 documents today**, and the reason is worth
    /// recording: the idiom appears as a *whole-note* form, which reaches `tryLibraryLeadNote`
    /// and never enters this function — only `Source:`-prefixed notes do. It is kept because it
    /// errs toward keeping a provenance assertion rather than discarding one, and because the
    /// recovery item that will handle those 296 notes has no reason to make them `Source:`
    /// forms. It is not load-bearing, and this comment is here so nobody later reads it as if
    /// it were.
    ///
    /// Sentence 1 is never dropped. It carries the citation on the `Source:` forms, and on the
    /// abstract forms the citation is in the tail and never says "copy" — so a content rule is
    /// safe in both directions where a positional one would not be.
    static func droppingSecondaryCopyClauses(_ body: String) -> String {
        // The lowercase-clause cut runs BEFORE sentence splitting, because it exists for the
        // one shape the splitter cannot see: `…320/2–1157. a copy is in the Eisenhower
        // Library…` opens its clause lowercase, so the period-whitespace-capital rule never
        // fires and the remark rides the first sentence — which the index-0 exemption below
        // then protects. Measured on the 14 residual §3.2 steals, this exact form is one of
        // them and no primary citation opens `. a copy is in`.
        var body = body
        if let r = body.range(of: #"(?<=[.;])\s*a copy is in\b[^.]*(?:\.|$)"#,
                              options: .regularExpression) {
            body = body.replacingCharacters(in: r, with: " ")
        }
        let parts = sentences(of: body)
        guard parts.count > 1 else { return body }
        let kept = parts.enumerated().filter { index, sentence in
            guard index > 0 else { return true }
            // A related-material remark: a library named as the LOCATION of some other
            // version — `…drafts of the first two paragraphs are in Eisenhower Library`,
            // `The original of this memorandum is in the Kennedy Library`, `…also made
            // records of this meeting: Kennedy Library`. The audit's §3.2 counted 456 of
            // these; the copy-rule below caught all but 14, and every survivor used a verb
            // phrase instead of the word "copy". The abstract-tail citations this must NOT
            // touch (`… 2 pp. Kennedy Library, NSF, …`) are bare segments with no verb, so
            // the verb phrase is the discriminator.
            if sentence.range(of: #"(?i)\b(?:is|are)\s+in\s+(?:the\s+)?[^.]{0,40}Library\b"#,
                              options: .regularExpression) != nil { return false }
            if sentence.range(of: #"(?i)\brecords? of\b[^.]{0,60}Library\b"#,
                              options: .regularExpression) != nil { return false }
            guard sentence.range(of: #"(?i)\bcop(?:y|ies)\b"#,
                                 options: .regularExpression) != nil else { return true }
            return sentence.range(of: #"(?i)\bobtained\s+from\b"#,
                                  options: .regularExpression) != nil
        }
        // Returning the ORIGINAL body when nothing was dropped is load-bearing, not an
        // optimisation. `sentences(of:)` splits on a period followed by whitespace and a
        // capital, which lands inside `George H.W. Bush Library`; rejoining the pieces with a
        // single space rewrote that to `George H. W. Bush Library`, the keyword stopped
        // matching, and the shorter `Bush Library` alias won instead. Reconstructing a string
        // that was never going to change is how a splitter's edge case reaches every note.
        guard kept.count != parts.count else { return body }
        return kept.map(\.element).joined(separator: " ")
    }

    /// The repository name for a matched library keyword — the segment the keyword sits in,
    /// not everything before it (#353 §3.3).
    ///
    /// ## What it was doing
    /// The old rule took `body[startIndex..<keywordEnd]` and then its first comma segment. On a
    /// `Source: Kennedy Library, …` note that is exactly right. On the **1958–1963 abstract
    /// notes**, whose citation sits in the tail after a prose summary, it swallowed the summary:
    ///
    /// ```
    /// Activist exile groups. Secret. 2 pp. Kennedy Library, NSF, Countries Series, Cuba…
    ///   library = "Activist exile groups. Secret. 2 pp. Kennedy Library"
    /// ```
    ///
    /// **507 documents** carried a repository name like that — up to 150 characters of abstract
    /// prose. It is not merely untidy: the value is the repository key for archival neighbours
    /// and the query string Source Explorer sends the catalogue, so every one of them keyed to
    /// itself and matched nothing.
    ///
    /// The classification was never wrong — these really are library citations, and #712's
    /// measurement of the parallel lot shape is why the tail form is trusted rather than
    /// refused. Only the extracted field was.
    ///
    /// ## Why the cut points are taken strictly before the keyword
    /// A sentence break is searched only in the text *preceding* the keyword. Searching the
    /// whole span would cut inside `George H.W. Bush Library`, whose own name contains `". "`.
    static func libraryNameSegment(in body: String,
                                   endingAt keyRange: Range<String.Index>,
                                   keyword: String) -> String {
        let prefix = body[..<keyRange.lowerBound]
        var start = body.startIndex
        if let comma = prefix.lastIndex(of: ",") {
            start = body.index(after: comma)
        }
        if let sentence = prefix.range(of: ". ", options: .backwards),
           sentence.upperBound > start {
            start = sentence.upperBound
        }
        let segment = body[start..<keyRange.upperBound]
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return segment.isEmpty ? keyword : segment
    }

    /// Presidential-library note without the `Source:` prefix
    /// (`Eisenhower Library, Dulles papers, "Telephone Conversations"` — the
    /// 1952–1954 encoding). The gate is a library-name *lead*: the text before the
    /// keyword must be short (≤ 40 characters) and comma-free, so a library merely
    /// mentioned inside a comma list or later prose never triggers.
    /// Whether the text before a library keyword *asserts the document's provenance* rather
    /// than merely running on (#353).
    ///
    /// The lead gate exists to stop a library mentioned deep in prose from claiming a note, and
    /// it works by length: 40 characters, comma-free. The WWII-era volumes defeat it with an
    /// idiom that is the opposite of incidental —
    ///
    /// ```
    /// Copy of telegram obtained from the Franklin D. Roosevelt Library.
    /// Photostatic copy obtained from the Franklin D. Roosevelt Library.
    /// ```
    ///
    /// — where the prefix runs to 47 characters and every one of them says *this is where the
    /// document came from*. `obtained from` is what distinguishes it: #714 already had to tell
    /// that idiom apart from `a copy is in the … Library`, which names a duplicate, and refuses
    /// to strip it for exactly this reason. That exception had **zero traffic** until now,
    /// because these notes are bare and never reached the function it guards.
    ///
    /// The window after the idiom is bounded so the exception cannot become a general licence:
    /// only a repository's own name may stand between `obtained from` and the keyword.
    static func assertsProvenance(_ prefix: Substring) -> Bool {
        guard let idiom = prefix.range(of: #"(?i)\bobtained\s+from\b"#,
                                       options: .regularExpression) else { return false }
        return prefix[idiom.upperBound...].count <= 30
    }

    private func tryLibraryLeadNote(_ text: String) -> ParsedSourceNote? {
        for keyword in Self.libraryKeywords {
            guard let range = text.range(of: keyword, options: .caseInsensitive) else { continue }
            let prefix = text[..<range.lowerBound]
            guard prefix.count <= 40 || Self.assertsProvenance(prefix),
                  !prefix.contains(",") else { continue }
            return tryPresidentialLibrary(text) ?? tryManuscriptRepositoryLead(text)
        }
        return tryManuscriptRepositoryLead(text)
    }

    // MARK: - Manuscript repositories (lead-gated)

    /// Non-presidential manuscript repositories that FRUS cites in the
    /// `Repository, Collection, …` narrative shape. Matched only when the
    /// repository *leads* the citation (unlike `libraryKeywords`, which match
    /// anywhere), so a passing mention can never reclassify a note.
    private static let manuscriptRepositoryKeywords = [
        "Library of Congress",
        "Center of Military History", "Center for Military History",
        "Naval Historical Center",
        "National War College",
    ]

    /// University / college / historical-society repository lead
    /// (`University of Montana, Mansfield Papers, …`,
    /// `Minnesota Historical Society, Hubert H. Humphrey Papers, …`).
    private static let institutionLeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^((?:[A-Z][A-Za-z.’'\-]*\s+){0,3}(?:University|College)(?:\s+of\s+[A-Z][A-Za-z\-]+)?(?:\s+(?:Librar(?:y|ies)|Archives(?:\s+and\s+Historical\s+Collections)?))?|[A-Z][A-Za-z.’'\- ]{2,40}Historical Society|(?:U\.?\s?S\.?\s*)?(?:Army\s+)?Military\s+Histor(?:y|ical)\s+Institute|USAMHI)\s*,"#,
        options: []
    )

    /// The Army's history center by each of the names the notes print. They are filed under one, "Center of Military
    /// History", which 70 documents had before index version 81: fifteen that print "Center for Military History", or either
    /// name after "U.S. Army", were filed nowhere, and `frus1964-68v06` d250 at the National Archives (the owner's answer 796).
    private static let armyHistoryCenterPattern = #"^(?:U\.S\. Army )?Center (?:of|for) Military History\b"#

    /// Classifies a citation that *begins* with a known manuscript repository as a
    /// `.presidentialLibrary` (the repository/collection case): library = the
    /// repository, collection = the next comma segment.
    private func tryManuscriptRepositoryLead(_ body: String) -> ParsedSourceNote? {
        let center = body.range(of: Self.armyHistoryCenterPattern, options: .regularExpression)
        var repoRange = center
        for keyword in Self.manuscriptRepositoryKeywords where repoRange == nil {
            repoRange = body.range(of: keyword, options: [.caseInsensitive, .anchored])
        }
        if repoRange == nil, let regex = Self.institutionLeadRegex {
            let ns = NSRange(body.startIndex..., in: body)
            if let match = regex.firstMatch(in: body, range: ns) {
                repoRange = Range(match.range(at: 1), in: body)
            }
        }
        guard let repoRange else { return nil }
        let repository = center != nil ? "Center of Military History"
            : String(body[repoRange]).trimmingCharacters(in: .whitespaces)
        let remainder = String(body[repoRange.upperBound...])
            .trimmingCharacters(in: CharacterSet(charactersIn: ",").union(.whitespaces))
        let collection = remainder.components(separatedBy: ",").first?
            .trimmingCharacters(in: .whitespaces) ?? ""
        guard !collection.isEmpty else { return nil }
        let fileId = extractBoxOrFileString(from: remainder)
        return .presidentialLibrary(library: repository, collection: collection, fileIdentifier: fileId)
    }

    // MARK: - Loose Lot Styles

    /// The corpus-wide lot-reference grammar, shared by the document side
    /// (`tryLooseLotFile`) and the front-matter side (`SourcesParserDelegate`), so both
    /// write keys the same way. Matches a lot number in any observed style:
    /// - lowercase `lot`, comma-separated (`…files, lot 60 D 665, "…"`);
    /// - lot-leading (`Lot 71–D 440, Box 19232`);
    /// - all designator letters (`D` RG 59, `F` RG 84 post records, `W`, `M`, …) —
    ///   the digits-designator-digits shape is the validator, so the English word
    ///   "lot" can never match on its own;
    /// - letter-first designators (`lot M 88`, `Lot W 130`) via the optional leading
    ///   digits — a single letter followed by digits cannot occur in prose after "lot";
    /// - en/em-dash separators and run-together designators (`Lot 54–D270`);
    /// - run-together trailing text (`Lot 90 D 313Records…` — the digits terminate
    ///   the match, no trailing word boundary is required);
    /// - a `File`/`Files` infix (`Lot File 57 D 577`, `Lot Files 74 D 131`), skipped
    ///   before the capture so the key is the bare number, never `"Files 74 D 131"`;
    /// - a plural lead (`Lots 64 D 563 and 65 D 101`, `Lots 76D186 and 78D184` —
    ///   83 front-matter rows corpus-wide) — the first lot keys the row, matching
    ///   the parser-wide first-reference rule for multi-lot notes;
    /// - a single trailing letter suffix, run-together or spaced (`Lot 61 D 282A`,
    ///   `Lot 61 D 282a`, `Lot 61 D 282 A`) — a real lot-series form the narrative
    ///   doc-side extractor already captured, so the shared grammar must too or the
    ///   two sides' `lotFileNorm` keys diverge (`61D282` vs `61D282A` — found by the
    ///   Phase 3 verification bucket run; the spaced form by the adversarial-review
    ///   norm-parity sweep). The negative lookahead keeps run-together prose
    ///   (`313Records…`) and following words (`563 and…`) out of the key, and, since index version 81, an
    ///   office's initials (`Lot 75 D 88 L/OES Subject … files`, `Lot 80D212 S/S-I Files`): those two volumes'
    ///   lists gave their lots a letter no document's note has.
    /// The prefix accepts **two to four** digits (#809).
    ///
    /// Modern State lot numbers carry a four-digit accession year — `Lot 2015D608` — and the
    /// former `{2,3}` bound made them match nothing at all, so `firstLotReference(in:)` returned
    /// nil and the app's `volume_sources` missed them too.
    ///
    /// The risk in widening is a nearby year or page number being swallowed, which is presumably
    /// what the tighter bound guarded against. **Measured over all 694 corpus files before the
    /// change**: the widening alters exactly three captures, all of them genuine four-digit lots
    /// (`2015D608`, `2000D471`, `2016F0003`), and changes no existing capture. Zero false
    /// positives — the designator letter immediately after the digits is what carries the
    /// discrimination, not the digit count.
    ///
    /// #809 records the scope as "exactly 1 collection in 1 volume"; that is understated. It is
    /// three lots across three volumes, and it grows with each new volume published.
    ///
    /// **`No.` may stand before the number** (index version 81, the owner's answer 797): `Lot File No. 122, Box 50`,
    /// `Lot No. F–73`. Four documents and one volume's list print it, and none of them was read.
    private static let looseLotRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bLots?\s+(?:Files?\s+)?(?:Nos?\.\s*)?(\#(looseLotNumber))"#,
        options: .caseInsensitive
    )

    /// The number ``looseLotRegex`` takes.
    private static let looseLotNumber = #"(?:\d{2,4}\s*[–—\-]?\s*)?[A-Za-z]\s*[–—\-]?\s*\d+(?:\s?[A-Za-z](?![A-Za-z/]))?|"#
        + #"\d{1,4}(?![0-9A-Za-z]|\s*[–—\-]\s*\d)"#

    /// A lot whose number is called one, `Lot File No. 122`, for the two readers that otherwise want a designator letter
    /// (``lotFileRegex``): a citation of the National Archives, and a footnote. The word is what tells a lot's plain number from
    /// another, so it takes any number that ``looseLotRegex`` does.
    static let numberedLotRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bLots?\s+(?:Files?\s+)?Nos?\.\s*(\#(looseLotNumber))"#, options: .caseInsensitive)

    /// Finds the first lot-file reference in `text` using the shared corpus-wide lot
    /// grammar (see `looseLotRegex`).
    ///
    /// This is the single lot-recognition entry point for **both** citation sides:
    /// `SourceNoteParser` uses it for loose-style document source notes, and
    /// `SourcesParserDelegate` (front-matter Sources outline) uses it at parse time —
    /// so a lot keyed from a volume's front matter and the same lot keyed from a
    /// document's source note always reduce to the identical `lotFileNorm(_:)` key.
    ///
    /// - Parameter text: Any citation or front-matter item text.
    /// - Returns: The raw lot number (whitespace-trimmed, formatting preserved) and
    ///   the range of the full `Lot …` match in `text`, or `nil` when no lot shape
    ///   follows the word "Lot".
    public static func firstLotReference(
        in text: String
    ) -> (lotNumber: String, matchRange: Range<String.Index>)? {
        guard let regex = looseLotRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns),
              let lotRange = Range(match.range(at: 1), in: text),
              let fullRange = Range(match.range, in: text) else { return nil }
        let lotNumber = String(text[lotRange]).trimmingCharacters(in: .whitespaces)
        guard !lotNumber.isEmpty else { return nil }
        return (lotNumber, fullRange)
    }

    /// Finds the first CIA Job number in `text` using the shared corpus-wide Job grammar
    /// (see `jobRegex`), or `nil`.
    ///
    /// The lot-side counterpart of `firstLotReference(in:)`, and it exists for the same reason:
    /// until #733 the Job grammar was reachable **only** through `tryCIACollection`, which is
    /// gated on the note naming the Agency. That gate is right for a document source note, whose
    /// text stands alone, and wrong for a front-matter outline row, whose CIA identity usually
    /// lives in an ancestor heading. Both front-matter extractors need the grammar without the
    /// gate, and a second copy of the pattern is what would let the two sides disagree about what
    /// a Job number looks like — the failure `firstLotReference` was extracted to prevent.
    ///
    /// ## Why there is no CIA-context gate here, and a shape guard instead
    /// The obvious gate — require the text (or an ancestor) to name the Agency — was measured
    /// against the owner's live index and **rejected**: of 664 front-matter rows naming a Job,
    /// only 20 name the CIA in their own text and 562 inherit the repository, leaving **82
    /// genuine CIA rows that such a gate would silently drop** (`DCI (McCone) Files: Job
    /// 80-B01285A`, `DDO/DDP Files: Job 64–00352R`, `NIC Files, Job 79–R01012A`, and the bare
    /// job numbers in `frus1950-55Intel`). The word "Job" followed by a job-shaped token is
    /// already the specific thing: over all 33,764 front-matter rows the bare grammar produced
    /// **zero** non-job captures.
    ///
    /// Zero measured false positives is not the same as zero possible ones, so the leading-digits
    /// requirement below makes the property structural rather than lucky — it costs none of the
    /// 664 real matches (every one begins with two digits) and it is what keeps "Job Corps", "his
    /// job at the Department", and any other prose sense from minting an archival key.
    ///
    /// - Parameter text: Any citation or front-matter item text.
    /// - Returns: The raw job number (whitespace-trimmed, formatting and dash variant preserved),
    ///   or `nil` when no job-shaped token follows the word "Job".
    public static func firstJobNumber(in text: String) -> String? {
        guard let regex = jobRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        let job = String(text[range]).trimmingCharacters(in: .whitespaces)
        // A job number opens with the two-digit accession year (`78–05091A`, `79R01012A`).
        guard job.count >= 3 else { return nil }
        guard job.prefix(2).allSatisfy(\.isNumber) else { return nil }
        return job
    }

    /// The join key for a CIA Job number: non-alphanumerics stripped, upper-cased.
    ///
    /// Job numbers are spelled with a hyphen, an en-dash, or nothing at all, and the corpus uses
    /// all three **for the same job** — `79R01012A`, `79-R01012A`, `79–R01012A` and `79R–01012A`
    /// are one collection cited 214 times. Without this the collection splits four ways and each
    /// fragment reports a fraction of its true membership, which is precisely the silent
    /// under-count `lotFileNorm` exists to prevent on the lot side.
    ///
    /// Deliberately **not** `lotFileNorm`, though the transformation is the same: a job number is
    /// not a lot key, `lot_file_norm` is joined against `central-files-index.json`'s lot table,
    /// and folding the two namespaces together would have a Job looked up as a lot. Measured over
    /// the corpus the two spaces do not currently intersect (395 job norms vs 1,734 lot norms,
    /// **0 collisions**). Nothing pins that at corpus scale: `CIAJobKeyingTests` and
    /// `JobKeyingTests` pin only that the two grammars never cross-recognise on fixtures, and
    /// that a job number folds under `job:` rather than `lot:`.
    public static func jobNumberNorm(_ job: String) -> String {
        String(job.unicodeScalars.filter(CharacterSet.alphanumerics.contains))
            .uppercased()
    }

    private func tryLooseLotFile(_ text: String) -> ParsedSourceNote? {
        let scope = Self.lotClaimScope(text)
        guard let (lotNumber, fullRange) = Self.firstLotReference(in: scope) else { return nil }
        let remainder = String(scope[fullRange.upperBound...])
        let box = extractBoxOrFileString(from: remainder)
        return .lotFile(recordGroup: Self.lotFileRecordGroup(lotNumber, citedIn: scope[..<fullRange.upperBound]),
                        lotNumber: lotNumber, fileIdentifier: box)
    }

    // MARK: - Named File Series

    /// Series-name shape shared by the named-file-series forms: a capitalized name
    /// ending in a collection keyword (`Files`, `files`, `Papers`, `Records`,
    /// `Collection`, `file`).
    private static let seriesNamePattern =
        #"[A-Z][A-Za-z0-9 .,'’&/()\-–—]{0,50}?(?:[Ff]iles?|[Pp]apers|Records|Collection)"#

    /// Colon form: `IO Files: US(P)/A/351`, `War Trade Board Files: Panama Canal, …`.
    private static let namedSeriesColonRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^(\(seriesNamePattern))\\s*:\\s*(\\S.*)$", options: []
    )

    /// FRC-accession comma form (#353): `ECA Telegram Files, FRC Acc. No. 53A278, Paris
    /// Torep : Telegram`, `ECA message files, FRC acc. no. 53 A 278: Telegram`.
    ///
    /// The generic comma form below cannot see these — its key segment excludes dots, which
    /// `Acc.` and `No.` both carry. 170 notes, 1940–76, dominated by the ECA telegram files.
    /// The optional post segment (`Paris Torep`, `Paris Repto – Torep Telegrams`) stays in the
    /// file identifier; the `: Telegram` genre tail is dropped like every other strategy drops
    /// it.
    private static let namedSeriesFRCRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^(\(seriesNamePattern))\\s*,\\s*(FRC\\s+[Aa]cc\\.?\\s*[Nn]o\\.?\\s*[0-9][0-9A-Za-z ]{2,12}(?:,?\\s+[“\"]?[A-Z][A-Za-z –—-]{2,40}[”\"]?)?)\\s*[,.]?\\s*(?::.*)?$",
        options: []
    )

    /// Comma form: `Conference files, CF 292` — the key segment must contain a digit
    /// (a file designation, not prose).
    private static let namedSeriesCommaRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^(\(seriesNamePattern))\\s*,\\s*([^,.;]{1,40}\\d[^,.;]{0,39})\\s*(?:[,.;]|$)",
        options: []
    )

    /// Whole-note form: the entire note is a collection name, optionally suffixed
    /// `: Telegram` (`J. C. S. Files`, `Roosevelt Papers: Telegram`,
    /// `Bohlen Collection`, `Food Administrator’s File`).
    private static let namedSeriesWholeRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^(\(seriesNamePattern))\\s*(?::\\s*Telegram)?\\.?$", options: []
    )

    /// Recognizes named State Department office-file series, agency series, and
    /// personal-paper collections cited without a lot number (audit §2.2 class 5).
    private func tryNamedFileSeries(_ text: String) -> ParsedSourceNote? {
        let ns = NSRange(text.startIndex..., in: text)
        // Whole-note form first: it is the most-anchored (full-string) match.
        if let regex = Self.namedSeriesWholeRegex,
           let match = regex.firstMatch(in: text, range: ns),
           let nameRange = Range(match.range(at: 1), in: text) {
            return .namedFileSeries(seriesName: String(text[nameRange]), fileIdentifier: nil)
        }
        if let regex = Self.namedSeriesFRCRegex,
           let match = regex.firstMatch(in: text, range: ns),
           let nameRange = Range(match.range(at: 1), in: text),
           let keyRange = Range(match.range(at: 2), in: text) {
            return .namedFileSeries(seriesName: String(text[nameRange]),
                                    fileIdentifier: String(text[keyRange])
                                        .trimmingCharacters(in: .whitespaces))
        }
        if let regex = Self.namedSeriesColonRegex,
           let match = regex.firstMatch(in: text, range: ns),
           let nameRange = Range(match.range(at: 1), in: text),
           let keyRange = Range(match.range(at: 2), in: text) {
            let key = String(text[keyRange]).components(separatedBy: ";").first?
                .trimmingCharacters(in: CharacterSet(charactersIn: ". ")) ?? ""
            return .namedFileSeries(seriesName: String(text[nameRange]),
                                    fileIdentifier: key.isEmpty ? nil : String(key.prefix(80)))
        }
        if let regex = Self.namedSeriesCommaRegex,
           let match = regex.firstMatch(in: text, range: ns),
           let nameRange = Range(match.range(at: 1), in: text),
           let keyRange = Range(match.range(at: 2), in: text) {
            return .namedFileSeries(seriesName: String(text[nameRange]),
                                    fileIdentifier: String(text[keyRange])
                                        .trimmingCharacters(in: .whitespaces))
        }
        return nil
    }

    /// Narrative fallback for `Source:` bodies (and abstract tails) whose *first
    /// segment* is a named collection: `Collins Papers, Vietnam File, Series VII, Z;
    /// attached…`, `JCS Records, CCS 092 Asia (6–25–48). Top Secret.`,
    /// `JCS Files. Top secret.` Runs last in the narrative grammar, so it only ever
    /// converts previously-unrecognized notes.
    private static let narrativeNamedSeriesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^([A-Z][A-Za-z0-9 .'’&/()\-–—]{0,50}?(?:[Ff]iles?|[Pp]apers|Records|Collection|(?<=^[A-Z]{3} )Archives))\s*(?:([,:])\s*([^.;]{1,80}?)\s*)?(?:[.;]|$)"#,
        options: []
    )

    private func tryNarrativeNamedSeries(_ body: String) -> ParsedSourceNote? {
        guard let regex = Self.narrativeNamedSeriesRegex else { return nil }
        let ns = NSRange(body.startIndex..., in: body)
        guard let match = regex.firstMatch(in: body, range: ns),
              let nameRange = Range(match.range(at: 1), in: body) else { return nil }
        let fileId = Range(match.range(at: 3), in: body).map {
            String(body[$0]).trimmingCharacters(in: .whitespaces)
        }
        return .namedFileSeries(seriesName: String(body[nameRange]),
                                fileIdentifier: (fileId?.isEmpty ?? true) ? nil : fileId)
    }

    // MARK: - Abstract Notes with Trailing Citations (1961–1963 supplements)

    /// Page-count marker that separates an abstract's summary from its trailing
    /// citation (`… Top Secret. 2 pp. Kennedy Library, NSF, …`).
    private static let abstractPagesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b\d{1,3}\s+pp?\.\s+"#, options: []
    )

    /// Leading classification sentence(s) at the start of an abstract's trailing
    /// citation (`Secret. CIA, DCI Files, …`, `Top Secret; Sensitive. WNRC, …`) —
    /// stripped before the tail is parsed, so the lead-anchored narrative gates
    /// (`^CIA`, repository leads) see the citation itself and library names are
    /// not polluted with the marking.
    private static let leadingClassificationRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Top Secret|Secret|Confidential|Unclassified|Limited Official Use|Official Use Only|Restricted|No classification marking)(?:;[^.;]{0,40})*\.\s+"#,
        options: []
    )

    /// Microfiche-supplement abstracts (1961–1963 volumes) end with
    /// `<n> pp. <citation>.` — the text after the *last* page count (with any
    /// leading classification sentence stripped) is parsed with the narrative
    /// grammar plus the loose-lot and named-series rules. Runs after the anchored
    /// location grammars but BEFORE `tryNamedFileSeries`, so an abstract whose
    /// summary happens to fit the named-series shape still routes to the concrete
    /// citation in its tail.
    private func tryAbstractCitationTail(_ text: String) -> ParsedSourceNote? {
        guard let tail = Self.abstractTail(of: text) else { return nil }
        return parseNarrativeBody(tail)
            ?? tryLooseLotFile(tail)
            ?? tryNamedFileSeries(tail)
    }

    /// An abstract's citation: the text after its last page count, without a classification that opens it, or `nil` where the
    /// note counts no pages or prints fewer than eight characters after them.
    private static func abstractTail(of text: String) -> String? {
        guard let regex = abstractPagesRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        let matches = regex.matches(in: text, range: ns)
        guard let last = matches.last, let range = Range(last.range, in: text) else { return nil }
        var tail = String(text[range.upperBound...]).trimmingCharacters(in: .whitespaces)
        if let strip = leadingClassificationRegex {
            while let m = strip.firstMatch(in: tail, range: NSRange(tail.startIndex..., in: tail)),
                  let r = Range(m.range, in: tail) {
                tail = String(tail[r.upperBound...]).trimmingCharacters(in: .whitespaces)
            }
        }
        return tail.count >= 8 ? tail : nil
    }

    /// The text that `sourceNote`'s citation is read from, with the parser's own respellings: what follows "Source:", or an
    /// abstract's citation, or the whole note. A reader that looks for more in a note than ``parse(_:)`` gives starts here,
    /// so that both read one text (``place(of:parsed:)``).
    static func citationText(of sourceNote: String) -> String {
        let trimmed = respellingMisprintedCategory(foldOCRKeywords(
            sourceNote.trimmingCharacters(in: .whitespacesAndNewlines)))
        guard trimmed.hasPrefix("Source:") else { return abstractTail(of: trimmed) ?? trimmed }
        return String(trimmed.dropFirst("Source:".count)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Department of State Series (#1514)

    /// The Department of State at the head of a citation: `Department of State, …`, `Department of
    /// State Files, …` (frus1964-68v23), `Department of State INR – NIE Files` (no comma,
    /// frus1955-57v25), the misprint `Department of States, …` (frus1989-92v31 d83), and `DOS, …`,
    /// the 1961–1963 abstracts' abbreviation, which `matchesCentralFiles` also reads as the Department
    /// (`DOS, INR /IL Historical Files, Cuba Program`, twelve in frus1961-63v10-12mSupp).
    private static let departmentLeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Department\s+of\s+States?\b(?:\s+Files\b)?|DOS\b)\s*[,.:;]?\s*(?=[A-Z0-9\[])"#,
        options: [])

    /// The word a file series' name ends in. `Microfilm` and `Reels` are the Executive
    /// Secretariat's (`S/S Eyes Only Microfilm`, `Eyes Only Reels`).
    private static let seriesNameEndRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?:[Ff]iles?|[Rr]ecords|[Pp]apers|Collection|Microfilm|Reels?)$"#, options: [])

    /// A lot number printed without the word `Lot` after a series' colon (`OAS Files: 60 D 665`).
    private static let barelotRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\d{2,3}\s*[–—\-]?\s*[DF]\s*[–—\-]?\s*\d{1,4}[A-Z]?$"#, options: [])

    /// The central files named in a Department-led citation: the label as a segment of its own
    /// (`Central File`, `Centrals Files`, the OCR `Central piles`, a bare `Central`, the abstracts'
    /// `CF`) or the series' other names anywhere in it.
    private static let departmentCentralFilesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?i:^centrals?\b|central\s+files?\b|central\s+foreign\s+policy|record\s+group\s+59\b|\bRG[\s-]*59\b)|^CF\b"#,
        options: [])

    /// A file series of the Department of State that is not the central files (#1514, decision D2,
    /// "wide").
    ///
    /// `matchesCentralFiles` takes any note whose citation sentence names the Department, so before
    /// this every Department-led citation that no lot or library strategy claimed was filed as an RG 59
    /// central file: Source Explorer drew the Central Files panel and NARA's RG 59 guidance for it, an
    /// Archives Visit counted it a College Park central-file target, and the provenance counts filed
    /// it under the decimal file. Measured over the 264,552 document source notes of the 553 manifest
    /// volumes (corpus `550a8c5c5`), 605 central-file notes lead with `Department of State` and name
    /// neither the central files nor RG 59. Of those, this strategy makes 555 named series and one a
    /// lot; 28 are publications (the State FOIA reading room, taken first by `leadsWithReadingRoom`,
    /// and the Department's press release and *Dispatch*); and 21 stay central files, by the rules
    /// below. With the 12 abstracts led by `DOS`, 567 notes become named series — the INR/IL
    /// Historical Files 335 (in all their spellings, the Bureau of Intelligence and Research's
    /// included), the INR–NIE files 109, INR Historical 25, Bundy 17, INR Files 14, Har-Van 13,
    /// INR/IL Files 13, USUN 11, the Executive Secretariat 9, IO 6 and 15 others.
    ///
    /// A Department-led note stays where `matchesCentralFiles` puts it when the citation names the
    /// central files (`departmentCentralFilesRegex`), cites a file number (a digit-led first segment,
    /// a Subject-Numeric designator, or any segment the shared class grammar reads as a class:
    /// `Conference Files, 396.1–GE/7–1855`). Otherwise:
    /// - a lot printed without the word `Lot` after its series' colon (`OAS Files: 60 D 665`) is
    ///   `.lotFile`;
    /// - anything else is `.namedFileSeries`, named `Department of State, <series>` — the agency at
    ///   the head of the name, as `tryAgencyFileSeries` stores the other agencies' series, so the
    ///   Department's series and another agency's of the same name are never stored alike, and
    ///   Source Explorer can name the holder (`namedSeriesHolder(ofSeriesName:)`). An office printed
    ///   before its series joins the name (`Bureau of Intelligence and Research, INR/IL Historical
    ///   Files`; `U.S. Mission to the United Nations, Subject Files`); what follows is the file
    ///   (`Chile Chronology 1970`; `Carlson –Department Messages, Vol. 4, 1965–69`, which also ends
    ///   #1515's eight `Vol. N` notes storing nothing), with a classification run on after it cut
    ///   off (`US/A/M(SR)/1—.Confidential` → `US/A/M(SR)/1—`).
    private func tryDepartmentSeries(_ body: String) -> ParsedSourceNote? {
        guard let leadRegex = Self.departmentLeadRegex,
              let match = leadRegex.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
              let leadRange = Range(match.range, in: body) else { return nil }
        // "INR – NIE Files, Secret." (`frus1955-57v07` d217): the comma goes with the marking it stands before.
        let citation = Self.cuttingRunOnClassification(
            Self.departmentCitation(of: String(body[leadRange.upperBound...])))
            .trimmingCharacters(in: CharacterSet(charactersIn: ",").union(.whitespaces))
        guard !citation.isEmpty, !Self.matches(Self.departmentCentralFilesRegex, citation)
        else { return nil }
        var segments = citation.components(separatedBy: ", ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let first = segments.removeFirst()
        var name = first
        var colonTail: String?
        if let colon = first.firstIndex(of: ":") {
            name = String(first[..<colon]).trimmingCharacters(in: .whitespaces)
            let tail = String(first[first.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
            colonTail = tail.isEmpty ? nil : tail
        }
        // A file number, a designator or a class keeps the note a central file.
        guard let initial = name.first, initial.isLetter, initial.isUppercase,
              !([name] + segments).contains(where: Self.isCentralFileDesignator)
        else { return nil }
        let rest = segments
        if let tail = colonTail, Self.matches(Self.barelotRegex, tail) {
            let file = Self.cuttingRunOnClassification(rest.joined(separator: ", "))
            return .lotFile(recordGroup: Self.lotFileRecordGroup(tail), lotNumber: tail,
                            fileIdentifier: file.isEmpty ? nil : file)
        }
        var series = name
        var fileParts = colonTail.map { [$0] } ?? []
        var remaining = ArraySlice(rest)
        if colonTail == nil, !Self.matches(Self.seriesNameEndRegex, name),
           let next = remaining.first, !next.contains(":"),
           Self.matches(Self.seriesNameEndRegex, next) {
            series += ", " + next
            remaining = remaining.dropFirst()
        }
        fileParts += remaining
        let file = Self.cuttingRunOnClassification(fileParts.joined(separator: ", "))
        return .namedFileSeries(seriesName: "Department of State, " + series,
                                fileIdentifier: file.isEmpty ? nil : file)
    }

    /// Whether a segment of a Department-led citation is a central-file designator: a Subject-Numeric
    /// designator (`POL 15 VIET S`, `DEF 4 NATO`) or a DOTTED decimal file number
    /// (`Conference Files, 396.1–GE/7–1855`). Dotted, because a dotless class reads a folder title
    /// as one: `303/40 Committee Files` (frus1969-76v06 d19) would be class 303.
    private static func isCentralFileDesignator(_ segment: String) -> Bool {
        if ParsedSourceNote.isHandbookSubjectNumeric(
            ParsedSourceNote.normalizingSubjectNumericLead(segment)) { return true }
        let location = (segment.components(separatedBy: "/").first ?? segment)
            .trimmingCharacters(in: .whitespaces)
        let head = location.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? location
        return decimalClassKey(head)?.contains(".") == true
    }

    /// A Department-led citation without its lead's remarks: the text up to the first sentence
    /// boundary that ends it, without the stop. A boundary after initials (`U.S. Mission`) does not
    /// end it unless a classification marking follows.
    private static func departmentCitation(of text: String) -> String {
        var citation = text
        if let boundary = sentenceBoundaryRegex {
            let ns = text as NSString
            for m in boundary.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                let before = ns.substring(to: m.range.location + 1)
                let after = ns.substring(from: m.range.location + m.range.length)
                let afterInitials = before.range(of: #"(?:^|[\s(])(?:[A-Z]\.)+$"#,
                                                 options: .regularExpression) != nil
                if afterInitials && !matches(classificationLevelRegex, after) { continue }
                citation = ns.substring(to: m.range.location + 1)
                break
            }
        }
        citation = citation.trimmingCharacters(in: .whitespacesAndNewlines)
        while citation.hasSuffix(".") || citation.hasSuffix(",") || citation.hasSuffix(";") {
            citation.removeLast()
        }
        return citation.trimmingCharacters(in: .whitespaces)
    }

    /// An agency's FOIA reading room at the head of a citation — `Department of State, Electronic
    /// Reading Room, Kissinger Transcripts…`, `Department of State, FOIA Electronic Reading Room`,
    /// `Department of State, Virtual Reading Room, Chile Declassification Project`, `Central
    /// Intelligence Agency, FOIA Electronic Reading Room` (#1514).
    private static let readingRoomLeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Department\s+of\s+State|Central\s+Intelligence\s+Agency|CIA)\s*,\s*(?:FOIA\s+)?(?:Electronic|Virtual)\s+Reading\s+Room\b"#,
        options: [])

    /// Whether a citation leads with an agency's online FOIA reading room (`readingRoomLeadRegex`).
    ///
    /// The reading room is where the agency PUBLISHED the document after a FOIA release, and the
    /// text FRUS printed is that release — the reasoning #1489 applied to a U.N. document symbol. So
    /// the note is `.previouslyPublished`. It was an RG 59 central file (26 notes, every
    /// `Department of State, … Reading Room` that no other strategy took), a CFPF citation read off
    /// a remark (three), and once a CIA collection with no job number.
    static func leadsWithReadingRoom(_ body: String) -> Bool {
        matches(readingRoomLeadRegex, body)
    }

    /// The agency a named file series' stored name opens with — `Department of State` for the
    /// series `tryDepartmentSeries` names, an `agencyRepositoryKeywords` agency for the ones
    /// `tryAgencyFileSeries` names — or `nil` when the name states no holder (#1514).
    ///
    /// Source Explorer's named-series panel says "the repository is not stated in the citation",
    /// which is true of `Conference files, CF 292` and false of `Department of State, INR/IL
    /// Historical Files`; the panel reads this to say which.
    public static func namedSeriesHolder(ofSeriesName seriesName: String) -> String? {
        for agency in ["Department of State"] + agencyRepositoryKeywords
        where seriesName.hasPrefix(agency + ", ") {
            return agency
        }
        return nil
    }

    // MARK: - Central Files Keywords

    /// Whether a narrative note is a State central-files citation.
    ///
    /// The file-series keywords count anywhere in the text, which is the note's claim: its opening, where that names a place
    /// (``archiveClaim(of:)``). The bare **"Department of State"**
    /// counts only in the citation sentence (#1460): a remark mentions the Department constantly —
    /// `frus1961-63v06` d93, a Russian Ministry of Foreign Affairs citation, "made the Russian text
    /// available to the Department of State in September 1995" — and matching it there filed a
    /// foreign archive's document as RG 59, ahead of `foreignArchiveRegex`'s rule.
    private func matchesCentralFiles(_ body: String) -> Bool {
        let keywords = [
            "Central Foreign Policy File",
            "Central Files", "Record Group 59", "RG 59", "RG-59",
        ]
        if keywords.contains(where: { body.range(of: $0, options: .caseInsensitive) != nil }) {
            return true
        }
        if Self.citationSentence(of: body)
            .range(of: "Department of State", options: .caseInsensitive) != nil {
            return true
        }
        // The 1961–1963 abstract citations abbreviate the Department as "DOS"
        // ("DOS, CF, POL 32–1 MEX–US"). Lead-anchored and case-sensitive: an
        // acronym, not prose.
        return body.range(of: #"^DOS\b"#, options: .regularExpression) != nil
    }

    /// A foreign government's archive, by a name of its own: "British National Archives, General Correspondence of the
    /// Foreign Office", "Italian Foreign Ministry Files", "Russian Ministry of Foreign Affairs".
    ///
    /// Until index version 81 the rule looked for "Archiv" in any word and any case, which "Archives" holds. 74 documents
    /// were filed under a foreign archive, and seven of them cite one: the others name the National Archives, or an American
    /// agency's own archives, in the citation or in a remark (the owner's answer 796).
    private static let foreignArchiveRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b(?:Archivo|Archiv|Bundesarchiv|Foreign Ministry|Ministry of Foreign Affairs|Minist[èe]re|Quai d['’]Orsay|Public Record Office|British National Archives|National Archives of (?!the United States))\b"#,
        options: .caseInsensitive)

    /// Publication leads that mark a note as printed-from rather than archival (#353).
    ///
    /// Lead-anchored, always: a note *mentioning* a publication in a remark is still an
    /// archival citation, and only the head of the note says what the FRUS text was set from.
    ///
    /// ## What #353 added, and what it did not
    /// Measured over the corpus, these five leads recover **346 documents** that classified as
    /// `unrecognized`:
    ///
    /// | lead | documents |
    /// |---|---|
    /// | `Reprinted from` (Bulletin, Press Releases, Miller, SC, Senate Q and R, …) | 196 |
    /// | `Executive Agreement Series` | 102 |
    /// | `Documents on Disarmament` | 19 |
    /// | `The Official Bulletin` (the 1917–18 official gazette) | 17 |
    /// | `Issued by the White House as a press release` | 12 |
    ///
    /// **`Unperfected Treaty No. A–10` is deliberately excluded**, though #353 lists it here.
    /// Unperfected treaties are *archival*: NARA holds them in RG 11, and `A–10` is its file
    /// designation, not a publication number. Classifying those 8 documents as
    /// previously-published would tell a researcher to go and find a print that does not exist.
    private static let previouslyPublishedLeads = [
        "Foreign Relations of the United States",
        "Department of State Bulletin",
        // Also covers the "Public Papers of the Presidents" long form and the
        // "Public Papers: Carter, 1978, Book I" short form used by 1977+ volumes.
        "Public Papers",
        // GPO campaign-document compilation cited by the Carter volumes.
        "The Presidential Campaign",
        // The GPO Pentagon Papers print ("United States–Vietnam Relations,
        // 1945–1967, Book 10, pp. 937–940").
        "United States–Vietnam Relations",
        // The treaty-print series, previously a one-off check in `parse()`'s tail.
        "Treaty Series",
        "Executive Agreement Series",
        // Any printed source the volume set its text from: "Reprinted from Department of
        // State Bulletin", "Reprinted from Miller, Treaties", "Reprinted from SC…".
        "Reprinted from",
        "Documents on Disarmament",
        "The Official Bulletin",
        "Issued by the White House as a press release",
        // Congressional document prints — `S. Doc. No. 515, 60th Cong., 1st sess.`, and the
        // OCR-bent variants a prefix still holds (`Senate Doc. N. 36`, `Senate Doc. 157, God
        // Cong.` for "62d Cong.").
        "S. Doc.", "H. Doc.", "Senate Doc", "House Doc",
        // Statutes are publications (Statutes at Large / slip laws).
        "Public Law",
        // The DDRS research collection ("Source: Declassified Documents, 1976, 33H").
        "Declassified Documents",
        // ASCII-hyphen variant: the list already carries the en-dash form, and
        // `frus1961-63` prints "United States-Vietnam Relations" with a plain hyphen, so the
        // prefix silently missed it.
        "United States-Vietnam Relations",
        "Ibid", "ibid",
        // The Department's own press releases and its periodical (#1514): `Department of State
        // Press Release 393`, `Press Releases of the Department of State, April–June, 1954`,
        // `A copy of Department of State press release 145`, `Department of State Dispatch
        // Supplement, October 1991`. The bare "Department of State" rule filed all five as RG 59.
        "Department of State Press Release", "Press Releases of the Department of State",
        "A copy of Department of State press release", "Department of State Dispatch",
    ]

    /// Head shapes that cannot be plain prefixes: a bare Statutes-at-Large cite
    /// (`42 Stat. 122–141.`) and the one congressional print behind a `Printed from` lead.
    /// `Printed from` ALONE is measured-wrong as a lead — of its six distinct notes, three
    /// are archival (`…draft copy obtained from the Library of Congress…`, `…copy in the
    /// records of the FEA Administrator`), so only the S. Doc. continuation is taken.
    private static let publishedHeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:\d+ Stat\. |Printed from S\.? ?Doc)"#, options: []
    )

    /// Mid-note publication statements, allowed ONLY as the exact reprint phrase (#353).
    ///
    /// The Bulletin reprints head with a release clause — `Released to the press by the
    /// White House May 18, 1945; reprinted from Department of State Bulletin…` — so a
    /// prefix cannot see them. A contains-anywhere rule is refuted by two measured traps in
    /// the same residue: long editorial notes whose Bulletin mention is a parenthetical
    /// see-reference (`(Department of State Bulletin, April 25, 1977, p. 401)`) or a "for
    /// text… see". Neither carries `printed/reprinted from|in`, which is what makes the
    /// phrase safe where the name alone is not. This matcher runs only after every archival
    /// strategy has declined the note, so it can never take a classified citation.
    private static let publishedPhraseRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?:[Rr]eprinted|[Pp]rinted) (?:from|in) (?:the )?(?:Department of State Bulletin|Congressional Record)"#,
        options: []
    )

    private func matchesPreviouslyPublished(_ body: String) -> Bool {
        if Self.previouslyPublishedLeads.contains(where: { body.hasPrefix($0) }) { return true }
        let ns = NSRange(body.startIndex..., in: body)
        if let head = Self.publishedHeadRegex, head.firstMatch(in: body, range: ns) != nil {
            return true
        }
        return false
    }

    /// The reprint-phrase check, SEPARATE from `matchesPreviouslyPublished` because position
    /// is its entire safety argument. `matchesPreviouslyPublished` runs EARLY in the
    /// narrative dispatch, and the first cut of this rule lived inside it: measured, that
    /// stole 46 archival citations whose notes merely REMARK on a Bulletin reprint —
    /// `Central Files, 674.84A/2–1157 … reprinted in the Department of State Bulletin`,
    /// lot files, presidential-library notes. The phrase is decisive only for a note every
    /// archival strategy has already declined, so it may run ONLY at the two dispatch tails.
    private func matchesPublishedReprintPhrase(_ body: String) -> Bool {
        guard let phrase = Self.publishedPhraseRegex else { return false }
        let ns = NSRange(body.startIndex..., in: body)
        return phrase.firstMatch(in: body, range: ns) != nil
    }

    // MARK: - Utility

    /// Splits the text after a `Lot ` keyword into the lot number and an optional
    /// box/folder/file fragment. The lot number ends at the first `,`, `.`, `:`,
    /// `(`, or `)` — colon-styled inline lots (`C.F.M. Files: Lot M–88: Box 2063:
    /// US Delegation Minutes`, the 1946–54 CFM/SFM volumes) chain further segments
    /// with `:`, and a parenthesized citation (`(… Lot 68 F 8) Received at 9:32
    /// a.m.`) closes with `)` straight into remark prose — neither may be baked
    /// into the lot key.
    ///
    /// "Lot No. 64–D–563" (`frus1948v09` d115) names lot 64–D–563: the words "No." ahead of the number aren't the lot.
    private func splitLotAndBox(_ text: String) -> (lot: String, box: String?) {
        let parts = text.replacingOccurrences(of: #"^Nos?\.\s+"#, with: "", options: .regularExpression)
            .components(separatedBy: CharacterSet(charactersIn: ",.:()"))
        let lot   = parts.first?.trimmingCharacters(in: .whitespaces) ?? ""
        let remainder = parts.dropFirst().joined(separator: ",")
        return (lot: lot, box: extractBoxOrFileString(from: remainder))
    }

    /// The word "File", "Files", "Folder" or "Box" with nothing after it but closing punctuation. It names no file: it ends
    /// a collection's own name ("National Security Files", `frus1961-63v06` d15; "ECA Cable File", `frus1951v06p2` d10) or a
    /// phrase like "unlabeled folder" (`frus1977-80v02` d189). Until index version 81 it was the document's file: Source
    /// Explorer's **File Identifier** said "Files", and an export's Sources & Archives began a lot's line with it (the
    /// owner's answer 810). About 10,100 notes at libraries, 270 of agencies' series and 212 of lots print no more.
    private static let bareContainerRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:files?|filed|folders?|box(?:es)?)[\s.,:;"”’)\]]*$"#, options: .caseInsensitive)

    /// The box, folder or file a citation gives after its collection or its lot, up to the next comma: the first "Box", or
    /// else the first "Folder", or else the first "File". `nil` where that is the word alone (``bareContainerRegex``).
    private func extractBoxOrFileString(from text: String) -> String? {
        // Word-anchored, because a substring match lands MID-WORD (#960 item 6): the corpus
        // prints `[unfoldered material]` and `Unfoldered Subject File`, and a bare "Folder"
        // search matched the letters inside "unfoldered" — the extractor then took everything
        // from that hit, which is how a Sources & Archives row shipped reading
        // `foldered material], Lot 89D265`. `\bFile` still matches "Files"; it no longer
        // matches "Unfiled". Six notes measured corpus-wide, all six mangled this way.
        for keyword in ["Box", "Folder", "File"] {
            if let r = text.range(of: "\\b\(keyword)",
                                  options: [.caseInsensitive, .regularExpression]) {
                let fragment = String(text[r.lowerBound...])
                    .components(separatedBy: ",").first?
                    .trimmingCharacters(in: .whitespaces)
                if let f = fragment, !f.isEmpty { return Self.matches(Self.bareContainerRegex, f) ? nil : f }
            }
        }
        return nil
    }

    /// A date and nothing else, with at most the sentence's full stop — never a file designator
    /// (#1460). Assembled from three pieces so each shape the corpus prints has one place to live:
    /// - a **point** — a year (`1978`), or a month with an optional qualifier or leading day, an
    ///   optional day or day span and an optional year (`April 1967`, `Jan 21`, `Late Nov 1964`,
    ///   `23 January 1968`, `September 16-30. 1963`);
    /// - an optional **second point** after a dash, `through`, `to` or `Thru`, whole or a bare year
    ///   tail (`1967–1968`, `1963–79`, `July–December 1972`, `January through July 1966`,
    ///   `Feb thru April 1963`, `Nov 1960-Jan 20`, `January–March. 1954`);
    /// - an optional **open end**, a trailing dash (`August 1961-`, `Jan 1961—`) or `Thru` (`1964
    ///   Thru.`, the INR files' open span — review round 2: the dash-only end stored `1964 Thru` as
    ///   frus1964-68v24 d591's file number, where `v2` had stored none).
    ///
    /// `Thru` is matched in any case and with or without its own stop: the INR files print `Thru`,
    /// and a folder title `thru` (`Feb thru April 1963`, frus1961-63v11 d327).
    private static let dateOnlyRegex: NSRegularExpression? = {
        let month = #"(?:January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sept?|Oct|Nov|Dec)\.?"#
        let year = #"(?:1[6-9]|20)\d\d"#
        let dash = #"\s*[–—-]\s*"#
        let thru = #"(?i:thru)\.?"#
        let point = #"(?:(?:(?:Early|Mid|Late)\s+)?(?:\d{1,2}\s+)?"# + month
            + #"(?:\s+\d{1,2}(?:"# + dash + #"\d{1,2})?)?(?:[.,]?\s*"# + year + #")?|"# + year + ")"
        let pattern = "^" + point
            + "(?:(?:" + dash + #"|\s+(?:through|to|"# + thru + #")\s+)(?:"# + point + #"|\d{2,4}))?"#
            + "(?:" + dash + #"|\s+"# + thru + #")?\.?$"#
        return try? NSRegularExpression(pattern: pattern, options: [])
    }()

    /// Whether `candidate` is only a date — a year, a month, or a span of them — which the narrative
    /// identifier rule refuses (#1460).
    ///
    /// The dates it exists for come from INSIDE a citation sentence, where bounding the scan to the
    /// citation cannot reach them: `INR/IL Historical Files: East Asia Country Files, Japan, 1964,
    /// 1965.`, `INR Historical Files, Africa General, 1967–1968.`, `… Chile, July–December 1972.`.
    /// The INR/IL files print their date where a file number would sit, and a bare-year-only rule,
    /// the first cut, let every other date through: it stored 116 of them in 36 volumes, 87 on notes
    /// whose identifier it had changed (41 of those on notes that had stored none) and 29 that `v2`
    /// had stored already. Public so the eval run can assert the rule over the corpus — which is
    /// also why a shape this pattern misses is invisible to that assertion: round 1's pattern knew
    /// no `Thru`, and two of the 116 (`1964 Thru`, `1963 Thru`) passed it (review round 2).
    /// Deliberately NOT applied to `tryFileNo`: `File No. 1636.` (`frus1908` d5) is a Numerical File
    /// case number that happens to be four digits.
    public static func isDateOnly(_ candidate: String) -> Bool {
        guard let regex = dateOnlyRegex else { return false }
        let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        return regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) != nil
    }

    /// A three-digit class, its dot, a space, and a single capital that the class's own extension
    /// continues with a dot and a digit — `756. D.00/5–258`, printed for `756D.00/5–258`.
    ///
    /// `collapsingClassPunctuation` joins only two or more capitals, and must not join one (a single
    /// capital after a class dot is also how a sentence begins: `POL 29. Secret`). The `.digit`
    /// lookahead is what makes the single capital safe here: it is the class's extension, not a word.
    private static let spacedClassLetterRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<![\d./])(\d{3})\.\s+([A-Z])(?=\.\d)"#, options: [])

    /// Joins a class letter the printer spaced away from its class (`756. D.00/5–258` →
    /// `756D.00/5–258`), so the sentence split does not cut the designator at the class's dot.
    ///
    /// Three notes print a class this way (frus1958-60v17 d77 `756. D.00`, frus1958-60v12 d306
    /// `786. A.11`, frus1958-60v15 d273 `790. C11`); the first two are rejoined, and the third's
    /// letter is followed by a digit, so what the split leaves is refused by
    /// `strandedClassRegex` instead. Read by the identifier rule only: the class scan
    /// (`decimalClassLocation(inCitation:)`) keys every class artifact the generators ship, and
    /// rejoining there is a regeneration of its own.
    static func joiningSpacedClassLetter(_ text: String) -> String {
        guard let regex = spacedClassLetterRegex else { return text }
        return regex.stringByReplacingMatches(
            in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "$1$2")
    }

    /// A three-digit class standing alone before the sentence's stop (`790.`): what the sentence
    /// split leaves of a designator it cut at the class's dot (`790. C11/6–558`). The class names a
    /// different, wider file than the one cited, so it is refused rather than stored as the file
    /// number ("— file 790." in a packet).
    private static let strandedClassRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\d{3}\.$"#, options: [])

    /// The file identifier of a narrative central-files note: the first comma segment of the
    /// **citation sentence** after the lead that carries a digit and is under sixty characters,
    /// without the sentence's closing full stop — unless that segment is a date (`isDateOnly`) or a
    /// class the sentence split stranded, which end the scan with no identifier (#1460), or one of
    /// the digit-bearing segments that name no file, which the scan passes over or ends at (#1489,
    /// below).
    ///
    /// It used to scan the whole note. A designator's segment then ran on to the next comma, through
    /// the classification and the remarks (`761.5411/1-2361. Secret; Niact. Drafted by Kohler … Also
    /// printed in Declassified Documents`), failed the length gate, and the scan returned whatever
    /// came next: the reprint year `1977`, a remark's `August 29`. Bounding it to
    /// `citationSentence(of:)` — the same sentence, after the same `collapsingClassPunctuation`, that
    /// `decimalClassLocation(inCitation:)` reads — ends the designator's segment at its own stop.
    ///
    /// A date ENDS the scan rather than being skipped: in the citation sentence it opens a dated
    /// folder's description, and what follows it is that folder's volume or the classification the
    /// printer ran on without a stop — `Bundy Files, Working Papers, Nov 1964, Vol. 1.`, `HarVan
    /// Files, Vietnam Coup Two, January 30,1964 Secret.`. Measured over the corpus export
    /// (2026-09-25), six identifiers sat after a date, and none was a file number.
    ///
    /// Dropping the stop leaves a Subject-Numeric designator with no dot at all (`POL 15 HOND.` →
    /// `POL 15 HOND`); `ParsedSourceNote.subjectNumericFileLocation(of:)` is the neighbour route that
    /// reads it, where the `.` the stop supplied used to be.
    ///
    /// ## Segments that hold a digit and name no file (#1489)
    /// "The first segment with a digit" stored, as a note's file, whatever of these came first; an
    /// Archives Visit packet then printed "— file Central Files 1967–69." where the note cites
    /// POL 27 VIET S. Each is recognised by its own shape, and each either passes the scan on to
    /// the next segment or ends it:
    /// - **passed over** — the series' own era (`Central Files 1967–69`, `afterCentralFilesLabel`
    ///   then a date), the record group (`RG 59`, `recordGroupLabelRegex`) and a count of withheld
    ///   text (`3 pages not declassified`, `withheldCountRegex`) say nothing about what follows, and
    ///   the file the note cites is usually next;
    /// - **ending the scan** — a volume number (`Vol. 4`, `volumeNumberRegex`) continues the folder
    ///   the previous segment names, as a date does; and a segment that holds a digit and opens in
    ///   lower case is prose or a URL (`the revision being transmitted by Lodge in telegram 706`,
    ///   `http://foia.state.gov/…`), after which nothing is a citation. (Measured over the corpus,
    ///   passing over prose instead would change no note, and ending at a withheld count instead of
    ///   passing it would change none either: those two are argued, not observed.) Ending at
    ///   `Vol. N` stores NO file: the folder or series it continues is named by a segment with no
    ///   digit, which the scan has already passed (`Carlson –Department Messages, Vol. 4`, a
    ///   folder's volume; `INR/IL Files, Vol. 17`, the series' own), and `Vol. 4` alone names
    ///   neither. Joining that title back is a possible refinement, not what this rule does.
    ///
    /// The Central Files label printed IN FRONT of a file (`Central Files. 611.80/3–559`,
    /// `Central Files; POL 25–3 INDON`) comes off and the file stays. A folder title ending in a year
    /// keeps a bare year printed after it (`Guyana 1969, 1970`, `joiningTitleYears`), which the comma
    /// split used to cut off.
    private func extractFirstIdentifier(_ body: String) -> String? {
        let collapsed = Self.collapsingClassPunctuation(Self.joiningSpacedClassLetter(body))
        let citation = Self.citationSentence(of: collapsed)
        let allSegments = citation.components(separatedBy: ",")
        var segments = Array(allSegments.dropFirst())
        // A citation sentence that ENDS on a bare Central Files label continues in the next
        // sentence (#1514): `Department of State. Central Files. ORG 7 S.` is split at both stops,
        // so the sentence naming the files holds nothing after them. A classification marking is
        // never taken from there.
        if let last = allSegments.last,
           Self.afterCentralFilesLabel(last.trimmingCharacters(in: .whitespacesAndNewlines))?
            .isEmpty == true,
           let next = Self.sentence(after: citation, in: collapsed),
           !Self.matches(Self.classificationLevelRegex, next) {
            segments.append(next)
        }
        for (index, segment) in segments.enumerated() {
            var trimmed = segment.trimmingCharacters(in: .whitespacesAndNewlines)
            if let rest = Self.afterCentralFilesLabel(trimmed) {
                // The series' era (`Central Files 1967–69`) names no file; the file is after it.
                if Self.isDateOnly(rest) { continue }
                trimmed = rest
            }
            // A designator printed with the classification run on after it, without a stop
            // (`POL 26 S VIET Top Secret; Emergency`): the marking is not part of the file (#1514).
            trimmed = Self.cuttingRunOnClassification(trimmed)
            trimmed = Self.cuttingLowerCaseSentence(trimmed)
            let isDesignator = trimmed.contains(where: { $0.isNumber })
                || ParsedSourceNote.isDigitlessSubjectNumeric(Self.withoutClosingStop(trimmed))
            guard isDesignator, trimmed.count < 60 else { continue }
            if Self.matches(Self.recordGroupLabelRegex, trimmed)
                || Self.matches(Self.withheldCountRegex, trimmed) { continue }
            if Self.isDateOnly(trimmed) || Self.isStrandedClass(trimmed)
                || Self.matches(Self.volumeNumberRegex, trimmed)
                || trimmed.first?.isLowercase == true { return nil }
            trimmed = Self.withoutClosingStop(trimmed)
            // A designator with no number is stored as printed, with one space between its
            // elements (`POL CHICOM - CHINAT`). A dash that only joins the category to what
            // follows comes off, as `normalizingSubjectNumericLead` takes one off before a number
            // (`PER- LODGE` is `PER LODGE`). Until index version 69 the class collapse above took
            // the first spaced dash off any designator, the one between two countries too.
            if ParsedSourceNote.isDigitlessSubjectNumeric(trimmed) {
                return trimmed
                    .replacingOccurrences(of: #"^([A-Z]{1,5})[-–—]\s+"#, with: "$1 ", options: .regularExpression)
                    .split(whereSeparator: \.isWhitespace).joined(separator: " ")
            }
            return ParsedSourceNote.normalizingSubjectNumericLead(
                Self.joiningTitleYears(trimmed, following: segments[(index + 1)...]))
        }
        return nil
    }

    /// A decimal file number and its item, a stop, and a sentence that opens in lower case. The sentence split ends a citation
    /// only before a capital, so the number's segment ran on past the length gate, and the note gave no file.
    private static let lowerCaseSentenceRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(\d{3}[^\s,;]*/[^\s,;]*\d)\.\s+[a-z][\s\S]*$"#)

    /// `candidate` without a sentence that opens in lower case after its file number: `320/2–1157. a marginal notation
    /// indicates the letter was delivered to Johnson on February 22.` (`frus1955-57v17` d127) is `320/2–1157`. Three notes print
    /// one (the owner's answer 797).
    private static func cuttingLowerCaseSentence(_ candidate: String) -> String {
        guard let regex = lowerCaseSentenceRegex else { return candidate }
        return regex.stringByReplacingMatches(
            in: candidate, range: NSRange(candidate.startIndex..., in: candidate), withTemplate: "$1")
    }

    /// `candidate` without the stop that closes its sentence — unless that stop closes an
    /// abbreviation of initials (`POL IRAN-U.S.`), which keeps it (#1515). `DEF 15–3 IRAN-U.S..`,
    /// printed with both stops, keeps one.
    public static func withoutClosingStop(_ candidate: String) -> String {
        guard candidate.hasSuffix(".") else { return candidate }
        if candidate.range(of: #"(?:^|[^A-Za-z.])(?:[A-Z]\.){2,}$"#, options: .regularExpression) != nil {
            return candidate
        }
        return String(candidate.dropLast())
    }

    /// A classification marking run on after a designator without a stop — after a space, a
    /// semicolon, or the em dash of an unnumbered series symbol (`POL 26 S VIET Top Secret;
    /// Emergency`, `993.61/11–1755; Secret`, `US/A/M(SR)/1—.Confidential Drafted on November 26`).
    /// The marking must end the text or be followed by what follows a marking — a semicolon, a
    /// stop, or a handling or remark word — so a folder title (`Secret Files`) is not one.
    private static let runOnClassificationRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?:\s*;\s*|\s+|(?<=[—–])\.?)(?:Top Secret|Secret|Confidential|Unclassified|Limited Official Use|Official Use Only|No classification marking)(?=$|\s*[;.]|\s+(?:Drafted|Eyes|Exdis|Nodis|Limdis|Niact|Priority|Immediate|Flash|Operational|Sensitive)\b)[\s\S]*$"#,
        options: [])

    /// `candidate` without a classification marking run on after it (`runOnClassificationRegex`).
    static func cuttingRunOnClassification(_ candidate: String) -> String {
        guard let regex = runOnClassificationRegex,
              let match = regex.firstMatch(in: candidate,
                                           range: NSRange(candidate.startIndex..., in: candidate)),
              let range = Range(match.range, in: candidate),
              range.lowerBound > candidate.startIndex
        else { return candidate }
        return String(candidate[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
    }

    /// The sentence of `text` that follows `sentence`, or `nil` when `sentence` is the last one or
    /// is not one of `text`'s sentences.
    private static func sentence(after sentence: String, in text: String) -> String? {
        let all = sentences(of: text)
        guard let index = all.firstIndex(of: sentence), index + 1 < all.count else { return nil }
        return all[index + 1]
    }

    /// The Central Files named as a series at the head of a segment, and what the segment carries
    /// after it (#1489): `Central Files 1967–69` → `1967–69`, `Central Files. 611.80/3–559` →
    /// `611.80/3–559`, `Central Files; POL 25–3 INDON`, `Central File 122.536H3/3–2157`.
    private static let centralFilesLabelRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^Central\s+(?:Foreign\s+Policy\s+)?Files?\b[.;:]?\s*(.*)$"#,
        options: [.caseInsensitive])

    /// What a segment carries after a leading Central Files label (`centralFilesLabelRegex`), or
    /// `nil` when it does not open with one.
    private static func afterCentralFilesLabel(_ segment: String) -> String? {
        guard let regex = centralFilesLabelRegex,
              let match = regex.firstMatch(in: segment, range: NSRange(segment.startIndex..., in: segment)),
              let rest = Range(match.range(at: 1), in: segment) else { return nil }
        return String(segment[rest])
    }

    /// A record group standing alone as a segment (`RG 59`, `Record Group 59`): the series' home,
    /// not a file in it (#1489). Measured, 88 notes stored `RG 59`, 86 of them the abstracts of
    /// frus1958-60v03mSupp, which cite `NARA, RG 59, Central Files, 711.5/5-858.`
    private static let recordGroupLabelRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:RG|Record\s+Group)\s*[-–]?\s*\d+\.?$"#, options: [])

    /// A count of withheld text standing alone as a segment — `3 pages not declassified`,
    /// `[less than 1 line not declassified]`, `2 pages of source text not declassified` (#1489). A
    /// COUNT, so a designation that merely carries a bracketed withheld title (`Box 5 [folder title
    /// not declassified]`) is still a designation.
    private static let withheldCountRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^\[?(?:less\s+than\s+)?\d+\s+(?:pages?|lines?|paragraphs?)\b[^\]]*\bnot\s+declassified\]?\.?$"#,
        options: [.caseInsensitive])

    /// A volume number standing alone as a segment (`Vol. 4`, `vol. 12`, `Volume 22`) — a volume of
    /// the folder, or of the series, the previous segment names (#1489). It ENDS the scan rather
    /// than being passed over: of the eight corpus notes, passing over reached two transfer numbers
    /// and stored three worse values — two slash-dated spans (`10/2/64–12/31/64`, `1/1/65–7/6/65`)
    /// and `Box 5 [Moscow`, cut at a bracketed comma.
    private static let volumeNumberRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Vol\.?|Volume)\s*\d+\.?$"#, options: [.caseInsensitive])

    /// Whether `regex` matches `candidate` (a `nil` regex matches nothing).
    private static func matches(_ regex: NSRegularExpression?, _ candidate: String) -> Bool {
        guard let regex else { return false }
        return regex.firstMatch(in: candidate, range: NSRange(candidate.startIndex..., in: candidate)) != nil
    }

    /// A kept identifier ending in a space and a year — a folder title, `Guyana 1969` — with each
    /// bare year printed after it joined back (`Guyana 1969, 1970`), which the comma split cut off
    /// (#1489). Anything else is returned unchanged: a decimal item never ends in a spaced year,
    /// and the first segment that is not a bare year stops the join.
    private static func joiningTitleYears(_ kept: String, following: ArraySlice<String>) -> String {
        guard kept.range(of: #"\s(?:1[6-9]|20)\d\d$"#, options: .regularExpression) != nil else {
            return kept
        }
        var joined = kept
        for segment in following {
            var year = segment.trimmingCharacters(in: .whitespacesAndNewlines)
            if year.hasSuffix(".") { year.removeLast() }
            guard year.range(of: #"^(?:1[6-9]|20)\d\d$"#, options: .regularExpression) != nil else { break }
            joined += ", " + year
        }
        return joined
    }

    /// Whether `candidate` is a class the sentence split stranded (`strandedClassRegex`).
    private static func isStrandedClass(_ candidate: String) -> Bool {
        guard let regex = strandedClassRegex else { return false }
        return regex.firstMatch(in: candidate, range: NSRange(candidate.startIndex..., in: candidate)) != nil
    }
}
