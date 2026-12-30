// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - NARACatalogResult

/// A single result from the NARA Catalog API.
///
/// Version history:
///   1.0 — Session 23: initial implementation
///   1.1 — Session 130: added `recordGroupNumber`, `seriesTitle`, `dateRange`
public struct NARACatalogResult: Sendable {
    /// NARA unique identifier.
    public let naId: String
    /// Title of the record series or description.
    public let title: String
    /// Deep-link URL to the NARA Catalog record.
    public let catalogURL: URL
    /// Short description or scope note if available.
    public let scopeNote: String?
    /// Record group number when the result is RG-specific (e.g. "59").
    public let recordGroupNumber: String?
    /// Series title when available.
    public let seriesTitle: String?
    /// Date range of the records (e.g. "1963–1966").
    public let dateRange: String?
    /// NARA's `levelOfDescription` (`series`, `fileUnit`, …). Needed by
    /// `LotResolutionAcceptance`; `nil` when the response omitted it, which the test
    /// treats as a failure rather than a pass (#674).
    public let levelOfDescription: String?
    /// The record's own control numbers, used to verify it really carries the queried lot.
    public let variantControlNumbers: [String]
    /// Prose notes attached to those control numbers. NARA states some consolidations only
    /// here, so the acceptance test reads them as a second evidence channel (#679).
    public let controlNumberNotes: [String]

    /// Memberwise init. The two acceptance fields default so existing construction sites
    /// keep compiling — but note that a default of "unknown" makes `isAcceptable` return
    /// `false`, so a caller that forgets them gets refusal, not a silent pass.
    public init(naId: String, title: String, catalogURL: URL, scopeNote: String?,
                recordGroupNumber: String?, seriesTitle: String?, dateRange: String?,
                levelOfDescription: String? = nil, variantControlNumbers: [String] = [],
                controlNumberNotes: [String] = []) {
        self.naId = naId
        self.title = title
        self.catalogURL = catalogURL
        self.scopeNote = scopeNote
        self.recordGroupNumber = recordGroupNumber
        self.seriesTitle = seriesTitle
        self.dateRange = dateRange
        self.levelOfDescription = levelOfDescription
        self.variantControlNumbers = variantControlNumbers
        self.controlNumberNotes = controlNumberNotes
    }
}

// MARK: - NARACatalogError

public enum NARACatalogError: Error, ReadableError {
    case missingAPIKey
    case networkError(underlying: Error)
    case unexpectedResponse(statusCode: Int)
    case decodingError
    /// HTTP 429 — API rate limit reached.
    case rateLimited
    /// HTTP 403 — API key is present but rejected by NARA.
    case apiKeyRejected

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return SourceExplorerCopy.keyNeeded
        case .networkError:
            return String(localized: "nara.error.network",
                          defaultValue: "The app couldn’t reach the NARA Catalog. Check your connection and try again.")
        case .rateLimited:
            return String(localized: "nara.error.rateLimited",
                          defaultValue: "You’ve reached the NARA Catalog’s limit on requests for now. Try again later.")
        case .apiKeyRejected:
            return String(localized: "nara.error.keyRejected",
                          defaultValue: "The NARA Catalog didn’t accept your API key. Check it in Settings → Connections.")
        case .unexpectedResponse:
            return String(localized: "nara.error.response",
                          defaultValue: "The NARA Catalog answered with an error. Try again later.")
        case .decodingError:
            return String(localized: "nara.error.decoding",
                          defaultValue: "The app couldn’t read the NARA Catalog’s answer. Try again later.")
        }
    }

    public var errorBeneath: (any Error)? {
        if case .networkError(let underlying) = self { return underlying }
        return nil
    }
}

// MARK: - CentralFilesPage

/// NARA's five pages on the Department of State's central files, one for each filing system. The raw value is the page's own
/// place under `archives.gov/research/foreign-policy/state-dept/rg-59-central-files/`.
public enum CentralFilesPage: String, Sendable, CaseIterable {
    /// Until August 1906: diplomatic correspondence by country.
    case countrySeries = "1789-1906"
    /// August 1906 to 1910: the Numerical File, by case. FRUS's file numbers are cases until August 1910, and decimal after.
    case numericalFile = "1906-1910"
    /// 1910 to January 1963: the Central Decimal File.
    case decimalFile = "1910-1963"
    /// February 1963 to 1973: the Subject-Numeric File.
    case subjectNumericFile = "1963-1973"
    /// 1973 to 1979: the Central Foreign Policy File.
    case foreignPolicyFile = "1973-1979"
}

// MARK: - NARACatalogKeyProvider

/// Where `NARACatalogClient` reads its NARA Catalog API key, and what it tells after each answer.
///
/// The client asks for the key on each call that needs one, so it is always current. The app's
/// `KeychainStore` answers with the key the user stored in Settings → Connections and counts each
/// answered call in `NARAAPIKeyStore`'s 30-day tally (`NARACatalogClient+App.swift`); a host with
/// keys of its own answers with the key for the request, and may count the calls or not.
///
/// Version history:
///   1.0 — FRUS Explorer Light's S22c: in place of the client's `KeychainStore` and its call to
///          `NARAAPIKeyStore`, when the client moved into FRUSCoreKit
public protocol NARACatalogKeyProvider: Sendable {
    /// The stored key, or `nil` when there is none. A search treats an empty key as none and throws
    /// `NARACatalogError.missingAPIKey`; `hasAPIKey()` answers whether this returns a key at all, empty
    /// or not, as it answered for the Keychain, so a provider with no key returns `nil`.
    func naraCatalogAPIKey() async throws -> String?
    /// Called after each NARA Catalog API response with a 2xx status, before it is decoded.
    func recordNARACatalogAPICall() async
}

extension NARACatalogKeyProvider {
    /// Counts nothing: a provider that keeps no tally needs no method of its own.
    public func recordNARACatalogAPICall() async {}
}

// MARK: - NARACatalogClient

/// Actor that queries the NARA Catalog API (v2) and constructs static NARA URLs.
///
/// ## Authentication
/// The NARA Catalog API requires an `x-api-key` request header. The key is
/// read from the client's `NARACatalogKeyProvider` on each call, so it is always current;
/// the app's is its `KeychainStore`.
///
/// ## RG-59 Central Files (no API call)
/// State Dept. central file identifiers are resolved by constructing a static
/// NARA Catalog search URL. No API key is required for this path.
///
/// ## Endpoints used
/// - v2 Search: `GET https://catalog.archives.gov/api/v2/records/search`
///   Structured filter: `recordGroupNumber`, free-text `q`, and `limit` for how many records come back
///
/// ## Query strategy (matched to ParsedSourceNote cases)
/// | Case | Method | NARA query approach |
/// |---|---|---|
/// | `.naraCollection` | `searchByRecordGroup` | RG filter + series/lot keywords |
/// | `.lotFile` | `searchByLotFile` | Free-text lot number search |
/// | `.presidentialLibrary` | `searchByPresidentialMaterials` | Library + collection keywords |
/// | `.centralFiles` | `resolveRG59CentralFiles` | Static URL (no API key) |
///
/// ## Log prefix
/// `[SourceExplorer]`
///
/// Version history:
///   1.0 — Session 23: initial implementation
///   1.1 — Session 94: recordAPICall() called after each successful NARA API response
///   1.2 — Session 130: v2 API support; structured RG queries; new method overloads
///          matching the expanded ParsedSourceNote cases
///   1.3 — Session 150: `variantControlNumber_is` lot file resolution; static URL helpers
///          for decimal file period routing, presidential library fallbacks, and CIA CREST;
///          specific error cases for rate limiting (429) and key rejection (403)
///   1.4 — Session 151: expanded `decimalFilePeriodURL/Label` to cover 1789–1906, 1906–1910,
///          and 1963–1973 periods; added `filingManualURL(year:)` for per-period PDF filing
///          manuals; added `cfpfFAQURL`, `cfpfAADURL`, `resolveRG84LotFile(lotNumber:)`;
///          added `recordGroup` parameter to `resolveLotFileVariants`
///   1.5 — 2026-10-01 (2026-09-28 audit, folded into #1514): a result's `dateRange` reads NARA's
///          date objects and both date pairs, and is their union (`seriesDateRange(in:)`)
///   1.6 — FRUSCoreKit, part 2: `isDecimalFileNumber(_:)` forwards to
///          `DecimalFileSegment.isDecimalFileNumber(_:)`, in the kit
///   1.7 — FRUS Explorer Light's S22c: in FRUSCoreKit, with `URLSession` from FoundationNetworking
///          on Linux; the key read through a `NARACatalogKeyProvider` in place of `KeychainStore`,
///          which each answered call is told to in place of `NARAAPIKeyStore`; the app's
///          `init(keychainStore:urlSession:)` stays the app's, over this one; `searchCatalog(query:)`,
///          which the Mac's manual search runs, public with the other queries
///   1.8 — 2026-11-16 (#1908, plan of record row N1): a record's record group falls back to its
///          `recordGroup` ancestor (`recordGroupNumber(in:)`), where NARA's live answers carry it,
///          so a lot lookup's acceptance test can pass; a 2xx body that is not JSON throws
///          `decodingError` and is not counted, where it read as no records
///   1.9 — 2026-11-26 (#1970, plan of record row L31): `buildResult(from:)` reads a v2 record's own
///          `scopeAndContentNote` first, where NARA puts it, before the two older shapes, so a live lookup
///          shows a series' scope note; an empty note reads as none
///   1.10 — 2026-12-23 (row L175, the owner's answer 807): `centralFilesPage(year:fileIdentifier:)`, the rule behind
///          `decimalFilePeriodURL`, so that the sentence under the link fits the page it opens; and the errors say what
///          happened and what to do, with no status code. `manualSearchURL(query:recordGroup:groups:)`: the manual search looks
///          in the note's own record group (the owner's answer 842)
///   1.11 — 2026-12-28 (row L187, the owner's answer 934): `searchCatalog(query:maxResults:)` asks version 2 for up to five records, where
///          it asked version 1 for one, so no search asks version 1 any more; every search sends version 2's own names,
///          `recordGroupNumber` and `limit`, by its documentation (not seen live); and which documents are in the
///          Numerical File is SourceNoteKit's rule, `NumericalFileCitation.isNumericalFile(year:fileIdentifier:)`, which the export
///          asks too (#2430)
public actor NARACatalogClient {

    // MARK: - Dependencies

    private let keyProvider: any NARACatalogKeyProvider
    private let urlSession: URLSession

    // MARK: - Constants

    private static let apiV2Base   = "https://catalog.archives.gov/api/v2"
    private static let catalogBase = "https://catalog.archives.gov"

    /// naId for the **RG 59 record group** (General Records of the Department of State), which
    /// contains every central-files era — the Numerical File, the decimal files, the
    /// subject-numeric files, and the Central Foreign Policy File. The previous value (302028)
    /// scoped only to the CFPF description, so a pre-1973 decimal / subject-numeric search was
    /// filtered to the wrong subset. RG 59 is the honest, era-agnostic scope for this fallback.
    private static let rg59NaId = "388"

    // MARK: - Init

    /// A client that reads its key from `keyProvider` on each call that needs one.
    public init(
        keyProvider: any NARACatalogKeyProvider,
        urlSession: URLSession = .shared
    ) {
        self.keyProvider = keyProvider
        self.urlSession  = urlSession
    }

    // MARK: - RG-59 Central Files (static URL — no API call)

    /// Returns the NARA Catalog search URL for the given State Dept. central file identifier,
    /// scoped to the **RG 59 record group** (NAID 388).
    ///
    /// No API key is required. Uses the catalog's `search-within/<naId>?q=` route, which actually
    /// constrains results to descendants of RG 59 (verified 2026-07-17: it returns RG-59-only
    /// hits). The older `search?q=…&f.parentDescriptionNaId=<naId>` form is inert — today's catalog
    /// ignores that facet and returns the same unscoped result set for any value — so it is not used.
    public nonisolated func resolveRG59CentralFiles(fileIdentifier: String) -> URL {
        manualSearchURL(query: fileIdentifier, recordGroupNaId: Self.rg59NaId)
    }

    /// The NARA Catalog's own search page for what a note cites, within the record group that the note gives.
    ///
    /// Until row L175 the link under a search that found nothing went to Record Group 59 whatever the note's group. 2,628 of the 10,173
    /// National Archives notes at index version 81 give another one, 1,228 of them Record Group 330, the Office of the Secretary of
    /// Defense's. A lot in Record Group 84 went to a search of the whole catalog, which ignores the record-group number that its
    /// address carried (seen on 2026-12-23: draft cards of Record Group 147).
    ///
    /// - Parameters:
    ///   - query: What to search for: a series' name, or a lot's number.
    ///   - recordGroup: The group, as a note gives it (`330`) or as the parser writes it (`RG-330`).
    ///   - groups: The bundled list of record groups with their NAIDs. It has all but 5 of the 32 that National Archives notes
    ///     give, and those 5 are on 8 notes. For one that it hasn't, the search is of the whole catalog.
    public nonisolated func manualSearchURL(query: String, recordGroup: String?, groups: VolumeSourcesIndex?) -> URL {
        let group = CollectionKeying.bareRG(recordGroup)
        return manualSearchURL(query: query, recordGroupNaId: groups?.resolution(recordGroup: group, lotFile: nil)?.naId
                               ?? (group == "59" ? Self.rg59NaId : nil))
    }

    /// The NARA Catalog's search page for `query`, within the record that `recordGroupNaId` names, or of the whole catalog.
    private nonisolated func manualSearchURL(query: String, recordGroupNaId: String?) -> URL {
        let page = Self.catalogBase + (recordGroupNaId.map { "/search-within/\($0)" } ?? "/search")
        var components = URLComponents(string: page)!
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        return components.url ?? URL(string: page)!
    }

    // MARK: - Decimal File Period Routing (static URLs — no API call)

    /// Returns the NARA finding-aid page URL for the State Dept. central file
    /// period that covers the given document year.
    ///
    /// NARA publishes period-specific research pages for the State Dept. central
    /// files spanning 1789–1973. No API key is required.
    ///
    /// ## Period coverage
    /// | Years | Filing system | NARA page |
    /// |---|---|---|
    /// | 1789–1906 | Numerical/register | `rg-59-central-files/1789-1906` |
    /// | 1906–1910 | Numerical (transitional) | `rg-59-central-files/1906-1910` |
    /// | 1910–January 1963 | Central decimal files | `rg-59-central-files/1910-1963` |
    /// | February 1963–1973 | Subject-numeric files | `rg-59-central-files/1963-1973` |
    /// | 1973–1979 | Central Foreign Policy File | `rg-59-central-files/1973-1979` |
    ///
    /// ## The mid-year boundaries
    /// Three eras split *inside* a calendar year, so `year` alone is ambiguous — but the file-number
    /// **form** resolves it, because the filing system is fixed by the number, not the document date:
    /// - **1910**: the Numerical File runs to that August, when the decimal file replaces it. A case number (`11302/123A`)
    ///   is numerical (1906–1910), and a dotted one (`893.77/800`) decimal; with none, the decimal page is used
    ///   (``isNumericalFile(year:fileIdentifier:)``, row L175).
    /// - **1963**: the decimal file runs through *January* 1963; the subject-numeric file starts
    ///   *February* 1963. A dotted decimal number (`611.61/…`) is decimal (1910–1963); a
    ///   subject-numeric number (`POL 27 …`) is subject-numeric (1963–1973). `fileIdentifier`
    ///   disambiguates; with none, the (more common) subject-numeric page is used.
    /// - **1973**: subject-numeric ends December 1973 while the CFPF begins July 1973. A
    ///   central-files-shaped note (decimal/subject-numeric) dated ≤1973 stays subject-numeric;
    ///   ≥1974 it has outlived both systems, so a decimal-form number falls back to its decimal
    ///   home and anything else to the CFPF (1973–1979) page.
    ///
    /// - Parameters:
    ///   - year: The year the document was created (from the dateline).
    ///   - fileIdentifier: The parsed central-file number, used to resolve the mid-year boundaries.
    /// - Returns: URL to the appropriate NARA research page.
    public nonisolated func decimalFilePeriodURL(year: Int, fileIdentifier: String? = nil) -> URL {
        let page = centralFilesPage(year: year, fileIdentifier: fileIdentifier)
        // NARA consolidated all seven decimal-file sub-period pages onto one parent page. The individual
        // sub-period URLs (/1910-1963/1910-1929 etc.) all return HTTP 404 (verified 2026-06-04).
        return URL(string: "https://www.archives.gov/research/foreign-policy/state-dept/rg-59-central-files/\(page.rawValue)")!
    }

    /// Which of NARA's five pages on the central files covers a file number: the rule behind
    /// ``decimalFilePeriodURL(year:fileIdentifier:)``, under a name of its own so that the sentence under the link can
    /// say what that page has (`SourceExplorerCopy.findingAidsNote(for:)`, row L175).
    public nonisolated func centralFilesPage(year: Int, fileIdentifier: String? = nil) -> CentralFilesPage {
        if isNumericalFile(year: year, fileIdentifier: fileIdentifier) { return .numericalFile }
        // A decimal file number is 1910–January 1963 *by definition*; when the year says 1963 or
        // later it is a mis-dated or retrospective decimal citation, so the number form (not the
        // year) picks its home. The `year >= 1910` gate ignores the form below the decimal era,
        // where a leading-digit number is a Numerical File case, not a decimal class.
        let isDecimal = (fileIdentifier.map(Self.isDecimalFileNumber) ?? false) && year >= 1910
        switch year {
        case ..<1906:
            return .countrySeries
        case 1906...1962:   // to 1909 is the Numerical File's, above
            return .decimalFile
        case 1963...1973:
            // Decimal (through January 1963) vs subject-numeric (February 1963 on), by number form.
            return isDecimal ? .decimalFile : .subjectNumericFile
        default:   // 1974+ — both central-file systems have ended
            return isDecimal ? .decimalFile : .foreignPolicyFile
        }
    }

    /// Whether a document's file is the Numerical File of 1906–1910: SourceNoteKit's rule, which the Source Explorer export asks too
    /// (`NumericalFileCitation.isNumericalFile(year:fileIdentifier:)`).
    public nonisolated func isNumericalFile(year: Int, fileIdentifier: String?) -> Bool {
        NumericalFileCitation.isNumericalFile(year: year, fileIdentifier: fileIdentifier)
    }

    /// Human-readable label for the central-file period covering `year` (and, at the mid-year
    /// boundaries, the file-number `fileIdentifier` — see ``decimalFilePeriodURL(year:fileIdentifier:)``).
    public nonisolated func decimalFilePeriodLabel(year: Int, fileIdentifier: String? = nil) -> String {
        if isNumericalFile(year: year, fileIdentifier: fileIdentifier) { return "1906–1910" }
        let isDecimal = (fileIdentifier.map(Self.isDecimalFileNumber) ?? false) && year >= 1910
        switch year {
        case ..<1906:     return "1789–1906"
        case 1906...1929: return "1910–1929"   // to 1909 is the Numerical File's, above
        case 1930...1939: return "1930–1939"
        case 1940...1944: return "1940–1944"
        case 1945...1949: return "1945–1949"
        case 1950...1954: return "1950–1954"
        case 1955...1959: return "1955–1959"
        case 1960...1962: return "1960–January 1963"
        case 1963:        return isDecimal ? "1960–January 1963" : "February 1963–1973"
        case 1964...1973: return isDecimal ? "1910–January 1963" : "1963–1973"
        default:          return isDecimal ? "1910–January 1963" : "1973–1979"
        }
    }

    /// Returns the NARA filing manual PDF URL for the given document year, or
    /// `nil` when no filing manual applies (e.g. pre-1910 or post-1972).
    ///
    /// NARA publishes scanned filing manuals for each filing system. These
    /// PDFs explain how records are classified and organized within each period.
    /// At the January/February 1963 boundary the manual is chosen by file-number form:
    /// a decimal number gets the 1960–January 1963 decimal manual, a subject-numeric number the
    /// 1963 records-classification handbook.
    ///
    /// - Parameters:
    ///   - year: Document year.
    ///   - fileIdentifier: The parsed central-file number, used at the 1963 boundary.
    /// - Returns: URL to the filing manual PDF, or `nil`.
    public nonisolated func filingManualURL(year: Int, fileIdentifier: String? = nil) -> URL? {
        // DO NOT "FIX" THIS BASE BECAUSE IT 404s. It is a directory PREFIX, not a page: archives.gov
        // serves no listing for it, but every PDF built from it is live — all six were fetched
        // 2026-08-22 and answered 200. A URL audit on 2026-08-22 flagged the bare path as a dead
        // link and a replacement landing page was offered in good faith; swapping it would have
        // broken six working manual links while the audit reported an improvement. The test for a
        // prefix is whether the things built from it resolve, never whether the prefix itself does.
        let base = "https://www.archives.gov/files/research/foreign-policy/state-dept/finding-aids"
        if isNumericalFile(year: year, fileIdentifier: fileIdentifier) { return nil }
        let decimalManual = URL(string: "\(base)/manual-1960-63.pdf")   // the last decimal manual
        let isDecimal = (fileIdentifier.map(Self.isDecimalFileNumber) ?? false) && year >= 1910
        switch year {
        case 1910...1949:
            return URL(string: "\(base)/manual-1910-49.pdf")
        case 1950...1954:
            return URL(string: "\(base)/manual-1950-59.pdf")
        case 1955...1959:
            return URL(string: "\(base)/manual-1955.pdf")
        case 1960...1962:
            return decimalManual
        case 1963:
            // January decimal → last decimal manual; February on → subject-numeric handbook.
            return isDecimal
                ? decimalManual
                : URL(string: "\(base)/records-classification-handbook-1963.pdf")
        case 1964...1973:
            // The 1965–1973 handbook covers through 1973; a mis-dated decimal keeps its manual.
            return isDecimal
                ? decimalManual
                : URL(string: "\(base)/dos-records-classification-handbook-1965-1973.pdf")
        default:
            // Pre-1910 (no manual) or 1974+ — only a decimal-form (mis-dated) number has one.
            return isDecimal ? decimalManual : nil
        }
    }

    /// Whether a central-file number is a **decimal** file number (1910–January 1963) rather than a
    /// subject-numeric (`POL 27 ARAB-ISR`) or Numerical File (`5276/1`, `195/597`) number.
    ///
    /// A decimal number opens with a 2–3 digit class, then **either** a dot (`711.61…`, `862S.01…`,
    /// `500.A15A4`) **or** — for the dotless class-123 personnel files SourceNoteKit also recognizes
    /// as decimal — a letter or name (`123M431/163`, `123 F 84/16`, `123 Ward, Angus I.`). The
    /// subject-numeric system leads with letters (`POL`, `DEF`) and the Numerical File is all digits,
    /// so neither can match. Used to resolve the 1963/1973 mid-year boundaries where the calendar
    /// year alone is ambiguous. Forwards to `DecimalFileSegment.isDecimalFileNumber(_:)`, in
    /// FRUSCoreKit, whose segments use the same test.
    nonisolated static func isDecimalFileNumber(_ identifier: String) -> Bool {
        DecimalFileSegment.isDecimalFileNumber(identifier)
    }

    // MARK: - Presidential Library Fallback URLs (static — no API call)

    /// Returns the institution-specific finding-aid URL for the given library name.
    ///
    /// Used as a fallback when the NARA Catalog API returns zero results for a
    /// presidential library query. Never returns a generic NARA search link —
    /// each library has its own online finding-aid portal.
    ///
    /// ## Re-checked 2026-08-22, and SEVEN of these were dead
    /// Every URL was fetched redirect-following with a browser user agent. Ford, LBJ, Nixon,
    /// Carter, Reagan and Truman all answered **404**, and the Bush host
    /// (`www.bush41library.tamu.edu`) was **NXDOMAIN** — Texas A&M no longer serves the library,
    /// and the bare domain now only forwards to the `.gov` homepage. Eisenhower and Roosevelt were
    /// the only two still live. Replacements are the owner's, each verified to answer `200` with a
    /// title naming the right institution.
    ///
    /// **A 404 alone did not settle any of these, and the control that did is worth reusing.**
    /// Several of these hosts answer 404 to an invented path too, so the invented-path test says
    /// only "the host discriminates" when the codes differ. What proved the deaths was a POSITIVE
    /// control: each host's root and parent section answered `200`, so a 404 beneath a live parent
    /// is a real absence rather than a blanket refusal to robots.
    ///
    /// **Two entries here can never be machine-checked, and that is a property of the hosts.**
    /// `jfklibrary.org` and `discoverlbj.org` sit behind Cloudflare and answer **403 to every
    /// path, including their own roots and invented ones** — so a fetch proves nothing either way
    /// and no link checker will ever validate them. Both are owner-asserted, which is the only
    /// verification available. `discoverlbj.org` is independently corroborated as the LBJ holdings
    /// host by `CuratedLibraryResolutionsTests`.
    ///
    /// **The JFK entry is a faceted SEARCH url and is brittle in a way a checker cannot see.**
    /// `source:46` and `type_dctm_object` are the CMS's internal identifiers; if the library
    /// re-indexes, the endpoint will still answer `200` while returning the wrong result set or
    /// none at all. A green link check on this row means the search page exists, never that it
    /// still lists finding aids.
    public nonisolated func libraryFallbackURL(libraryName: String) -> URL {
        let lc = libraryName.lowercased()
        switch lc {
        case _ where lc.contains("kennedy") || lc.contains("jfk"):
            return URL(string: "https://www.jfklibrary.org/search?f%5B0%5D=type_dctm_object%3ACollection&f%5B1%5D=source%3A46&sort_by=aggregated_title&sort_order=ASC&items_per_page=25")!
        case _ where lc.contains("johnson") || lc.contains("lbj"):
            return URL(string: "https://discoverlbj.org/loh")!
        case _ where lc.contains("nixon"):
            return URL(string: "https://www.nixonlibrary.gov/research/guide-holdings")!
        case _ where lc.contains("ford"):
            return URL(string: "https://www.fordlibrarymuseum.gov/digital-research-room/finding-aids")!
        case _ where lc.contains("carter"):
            return URL(string: "https://www.jimmycarterlibrary.gov/research/archives/finding-aids")!
        case _ where lc.contains("reagan"):
            return URL(string: "https://www.reaganlibrary.gov/archives/white-house-inventories")!
        case _ where lc.contains("bush"):
            return URL(string: "https://www.bush41library.gov/digital-research-room/about-textual-collections/all-textual-collections")!
        case _ where lc.contains("eisenhower") || lc.contains("ddel"):
            return URL(string: "https://www.eisenhowerlibrary.gov/research/finding-aids")!
        case _ where lc.contains("truman") || lc.contains("hstl"):
            return URL(string: "https://www.trumanlibrary.gov/library/truman-papers")!
        case _ where lc.contains("roosevelt") || lc.contains("fdrl"):
            return URL(string: "https://www.fdrlibrary.org/finding-aids")!
        default:
            return URL(string: "https://www.archives.gov/presidential-libraries")!
        }
    }

    // MARK: - CFPF Static URLs (static — no API call)

    /// URL to the NARA CFPF research guide PDF.
    ///
    /// Covers the Central Foreign Policy Files (1973–1979) on P-Reels, D-Reels,
    /// and N-Reels. No API key required.
    public nonisolated var cfpfFAQURL: URL {
        URL(string: "https://www.archives.gov/files/research/foreign-policy/"
            + "state-dept/rg-59-central-files/cfpf-faqs.pdf")!
    }

    /// NARA's landing page for the records of the Department of State, and its label.
    ///
    /// **Static, and shared by both platform views deliberately.** The iOS panel and the macOS
    /// twin are hand-maintained copies, and a URL written twice is two places to drift — the same
    /// reason `ManuscriptRepositoryGuidance` and `NamedFileSeriesRouting` hold their own wording.
    ///
    /// ## Who this is for, and it is not the reader who already has an answer
    /// A central-file citation already routes to a period-specific finding aid, and a resolved lot
    /// reaches the catalogue. This is for the citations that reach **nothing**: a named file series
    /// carries no record group and states no repository, and 5,369 of those 5,745 documents are
    /// told only that the citation does not say where the records are. NARA's own State-records
    /// page is the honest next step — it covers the central files, the post files (RG 84) and the
    /// lot files together, which is exactly the ambiguity a name-only citation leaves open.
    ///
    /// Verified 2026-08-22: `200`, titled "Records of the Department of State | National Archives".
    /// Note this is a PAGE, unlike the deliberately-similar-looking `/files/…/finding-aids` path in
    /// `filingManualURL`, which is a directory prefix and must not be swapped for a landing page.
    public nonisolated static let stateDepartmentRecordsURL = URL(
        string: "https://www.archives.gov/research/foreign-policy/state-dept/agency-records")!

    /// The link's title, naming the destination so it can be judged before it is opened.
    public nonisolated static var stateDepartmentRecordsLabel: String {
        String(localized: "source.explorer.stateRecords.link",
               defaultValue: "Department of State records at the National Archives")
    }

    /// URL to the NARA Access to Archival Databases (AAD) Electronic Telegrams series list.
    ///
    /// The AAD database contains the electronic telegrams component of the CFPF.
    /// No API key required.
    public nonisolated var cfpfAADURL: URL {
        URL(string: "https://aad.archives.gov/aad/series-list.jsp?cat=WR43")!
    }

    /// Returns a NARA Catalog search URL within RG 84 (NAID 413), the diplomatic posts' records, for a given lot number.
    ///
    /// The app's views ask ``manualSearchURL(query:recordGroup:groups:)``, which gives the same page for such a lot.
    public nonisolated func resolveRG84LotFile(lotNumber: String) -> URL {
        manualSearchURL(query: "Lot \(lotNumber)", recordGroupNaId: "413")
    }

    // MARK: - CIA Research URL (static — no API call)

    /// CREST's front page, for a record whose job number isn't known, and for an Archives Visit's section of the CIA's records (row L182).
    public static let ciaReadingRoomURL = URL(string: "https://www.cia.gov/readingroom/")!

    /// Returns the CIA CREST database URL for the given job number, or the
    /// general CIA reading-room URL when no job number is available.
    ///
    /// CIA records are not indexed in the NARA Catalog. CREST is the
    /// appropriate resource for CIA operational records and historical files.
    ///
    /// ## Measured 2026-08-23, and DELIBERATELY LEFT UNCHANGED
    /// `cia.gov/readingroom` answers `302` pointing at **itself**, so an automated client loops
    /// until it gives up — 50 hops with a browser user agent, a cookie jar, and a full
    /// `Accept`/`Accept-Language`/`Upgrade-Insecure-Requests` header set. Every path under
    /// `/readingroom` behaves the same way, including `/readingroom/search/site/` and
    /// `/readingroom/advanced-search`.
    ///
    /// **The link is FINE and must not be "fixed".** The owner confirmed 2026-08-23 that
    /// `cia.gov/readingroom/` loads normally in Safari, so the loop is bot defence and nothing
    /// else — cia.gov fingerprints clients beyond headers, and curl never gets past it however it
    /// is dressed up.
    ///
    /// This is the third URL in this file that a status-code check condemns wrongly, and the three
    /// fail in three different ways: `filingManualURL`'s base is a directory prefix whose children
    /// all resolve; `jfklibrary.org` answers 403 to every path including its own root; and this one
    /// redirects forever at any client that is not a real browser. **A checker can prove a URL
    /// resolves. It cannot prove one is broken.** Confirm in a browser before touching any of them.
    public nonisolated func ciaResearchURL(jobNumber: String? = nil) -> URL {
        if let job = jobNumber, !job.isEmpty {
            let encoded = job.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? job
            return URL(string: "https://www.cia.gov/readingroom/search/site/\(encoded)") ?? Self.ciaReadingRoomURL
        }
        return Self.ciaReadingRoomURL
    }

    // MARK: - Structured Queries (v2 API)

    /// Searches for a specific National Archives series using a record group number
    /// and optional keywords derived from the series name or lot file number.
    ///
    /// This is the primary query path for `.naraCollection` source notes, and *Keywords in RG 59* and *RG 84* in Look Up in NARA.
    /// Results are ordered by relevance, at every level of description.
    ///
    /// The record group was sent as `description.recordGroupNumber` until row L187, and how many records as `rows`. Version 2's
    /// documentation has neither name, and it says nothing of a name that it doesn't know (measured by the harvests:
    /// `CatalogSearchClient.pageURL` and `NARACatalogHarvestClient.resolveRecordGroup`). So by its documentation this looked in every
    /// record group, and brought back twenty. Nobody has seen either live, since that takes a key.
    ///
    /// - Parameters:
    ///   - recordGroup: e.g. `"59"`, `"330"`, `"306"`.
    ///   - keywords: e.g. `"Central Files"`, `"Lot 64 D 199"`. Passed as free-text `q`.
    ///   - maxResults: Maximum results to return. Default 3 (series-level queries return few useful hits).
    /// - Returns: Matching catalog descriptions.
    public func searchByRecordGroup(
        _ recordGroup: String,
        keywords: String,
        maxResults: Int = 3
    ) async throws -> [NARACatalogResult] {
        let apiKey = try await fetchAPIKey()
        // v2 supports structured filter by record group number alongside free-text query.
        var components = URLComponents(string: "\(Self.apiV2Base)/records/search")!
        components.queryItems = [
            URLQueryItem(name: "q",                  value: keywords),
            URLQueryItem(name: "recordGroupNumber",  value: recordGroup),
            URLQueryItem(name: "limit",              value: "\(maxResults)"),
        ]
        guard let url = components.url else { throw NARACatalogError.decodingError }
        return try await executeSearch(url: url, apiKey: apiKey)
    }

    /// Searches for a State Department lot file series by lot number.
    ///
    /// Primary query path for `.lotFile` source notes.
    ///
    /// - Parameters:
    ///   - recordGroup: Typically `"59"` for State Dept. lot files.
    ///   - lotNumber: e.g. `"64 D 199"`, `"72D415"`.
    /// - Returns: The best-matching series description, or `nil` if not found.
    /// How many results to request when a lot may be claimed by several series.
    ///
    /// The observed maximum is **13** claimants on one lot (`61D146`), and `64D563` has 12 —
    /// so the previous `rows=5` made seven of its twelve series structurally unreachable
    /// (#679). NARA divides a lot across series routinely; the query has to be able to see
    /// that before anything downstream can present it.
    public static let claimantScanRows = 20

    /// How many free-text results to scan before giving up. The generator uses 20 for the
    /// same query and for the same reason: one result cannot be filtered, and the acceptable
    /// record is frequently not the top hit.
    public static let fallbackScanRows = 20

    public func searchByLotFile(
        recordGroup: String,
        lotNumber: String,
        maxResults: Int = fallbackScanRows
    ) async throws -> [NARACatalogResult] {
        // Quote the lot number to encourage phrase matching.
        let keywords = "\"\(lotNumber)\""
        return try await searchByRecordGroup(recordGroup, keywords: keywords, maxResults: maxResults)
    }

    /// Queries the NARA Catalog for a State Dept. lot file series record.
    /// Backward-compatible entry point for existing callers.
    ///
    /// - Parameter lotNumber: e.g. `"61-D 146"`.
    public func resolveLotFile(lotNumber: String) async throws -> NARACatalogResult? {
        let page = try await searchByLotFile(recordGroup: "59", lotNumber: lotNumber)
        return Self.firstAcceptable(page, recordGroup: "59", lotNumber: lotNumber)
    }

    /// Resolves a State Dept. lot file using the `variantControlNumber_is` field
    /// query in the NARA Catalog v2 API, which matches against NARA's indexed lot
    /// numbers rather than performing free-text search.
    ///
    /// ## Normalization strategy
    /// FRUS citations use compact form almost exclusively (`63D135`, `72D316`).
    /// NARA may index them with spaces (`63 D 135`) or without. Three variants
    /// are tried in sequence; the first non-empty result wins:
    ///   1. Compact:  `"63D135"`
    ///   2. Spaced:   `"63 D 135"`
    ///   3. Mixed:    `"63 D135"`
    ///
    /// If all three `variantControlNumber_is` queries return zero results, falls
    /// back to the free-text `searchByLotFile` phrase query as a safety net.
    ///
    /// - Parameters:
    ///   - lotNumber: Raw lot number from the source note. May include "Lot " prefix,
    ///     spaces, dashes, or similar noise.
    ///   - recordGroup: NARA record group number. `"59"` for D-designator lot files
    ///     (State Dept. central files); `"84"` for F-designator lot files (post records).
    ///     Defaults to `"59"`.
    /// - Returns: Up to 5 matching series descriptions, newest first.
    public func resolveLotFileVariants(
        lotNumber: String,
        recordGroup: String = "59"
    ) async throws -> [NARACatalogResult] {
        let variants = Self.lotNumberVariants(from: lotNumber)

        for variant in variants {
            let page = try await searchByVariantControlNumber(variant, recordGroup: recordGroup)
            // #674: scan the page and keep only records that pass the acceptance test. The
            // exact-field query can still return a wrong-RG or file-unit record, and before
            // this the app took whatever came back.
            let results = page.filter {
                Self.firstAcceptable([$0], recordGroup: recordGroup, lotNumber: variant) != nil
            }
            if !results.isEmpty {
                #if DEBUG
                print("[SourceExplorer] Lot file '\(variant)' (RG \(recordGroup)) matched \(results.count) result(s)")
                #endif
                return results
            }
        }

        // All variantControlNumber_is attempts returned zero — fall back to phrase query.
        #if DEBUG
        print("[SourceExplorer] variantControlNumber_is found nothing for '\(lotNumber)' "
              + "(RG \(recordGroup)); falling back to phrase query")
        #endif
        // #674: the fallback is a FREE-TEXT phrase query, whose top hit for a lot string was often a
        // large wrong-RG series (this is how `90 D 234` reached a Census Bureau record). Until row L187 the
        // record group was sent under a name that NARA's documentation doesn't have. It is kept
        // rather than deleted because it can still find a record the exact query missed: NARA
        // indexes some lots as `"Lot File 74D476"`, which `variantControlNumber_is` cannot
        // match but `foldControlNumber` can. It is only useful *with* the acceptance test —
        // the fallback now has to prove the record carries the lot, like any other route.
        let page = (try? await searchByLotFile(recordGroup: recordGroup,
                                               lotNumber: lotNumber,
                                               maxResults: Self.fallbackScanRows)) ?? []
        if let accepted = Self.firstAcceptable(page, recordGroup: recordGroup, lotNumber: lotNumber) {
            return [accepted]
        }
        return []
    }

    /// Generates up to three normalised lot number variants from a raw string.
    ///
    /// Strips "Lot " prefix, dashes, and excess whitespace, then produces:
    /// compact (`63D135`), spaced (`63 D 135`), and mixed (`63 D135`) forms.
    nonisolated static func lotNumberVariants(from raw: String) -> [String] {
        // 1. Strip leading "Lot " prefix (case insensitive), dashes, collapse spaces.
        let stripped = raw
            .replacingOccurrences(of: "Lot ", with: "", options: [.caseInsensitive, .anchored])
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")

        // 2. Match the canonical NNxNNN pattern (2-3 digits, one letter, 1+ digits).
        let pattern = #"^(\d{2,3})([A-Za-z])(\d+)$"#
        guard let regex  = try? NSRegularExpression(pattern: pattern),
              let match  = regex.firstMatch(in: stripped,
                                            range: NSRange(stripped.startIndex..., in: stripped)),
              let r1     = Range(match.range(at: 1), in: stripped),
              let r2     = Range(match.range(at: 2), in: stripped),
              let r3     = Range(match.range(at: 3), in: stripped)
        else {
            // Unusual format — try the stripped form as-is.
            return [stripped]
        }

        let d1 = String(stripped[r1])
        let lt = String(stripped[r2]).uppercased()
        let d2 = String(stripped[r3])

        return [
            "\(d1)\(lt)\(d2)",      // compact:  63D135
            "\(d1) \(lt) \(d2)",    // spaced:   63 D 135
            "\(d1) \(lt)\(d2)",     // mixed:    63 D135
        ]
    }

    /// Queries the v2 API using `variantControlNumber_is` for an exact lot number match.
    private func searchByVariantControlNumber(
        _ lotNumber: String,
        recordGroup: String
    ) async throws -> [NARACatalogResult] {
        let apiKey = try await fetchAPIKey()
        var components = URLComponents(string: "\(Self.apiV2Base)/records/search")!
        components.queryItems = [
            URLQueryItem(name: "variantControlNumber_is",  value: lotNumber),
            URLQueryItem(name: "recordGroupNumber",        value: recordGroup),
            URLQueryItem(name: "limit",                    value: "\(Self.claimantScanRows)"),
        ]
        guard let url = components.url else { throw NARACatalogError.decodingError }
        return try await executeSearch(url: url, apiKey: apiKey)
    }

    /// Searches for Presidential Library materials using library name and collection keywords.
    ///
    /// Primary query path for `.presidentialLibrary` source notes. Presidential Library
    /// holdings transferred to NARA can appear in the catalog.
    ///
    /// - Parameters:
    ///   - library: e.g. `"Kennedy Library"`, `"Carter Library"`.
    ///   - collection: e.g. `"National Security Files, Vietnam Country Series"`.
    ///   - maxResults: Default 3.
    public func searchByPresidentialMaterials(
        library: String,
        collection: String,
        maxResults: Int = 3
    ) async throws -> [NARACatalogResult] {
        let apiKey = try await fetchAPIKey()
        let q = [library, collection].filter { !$0.isEmpty }.joined(separator: " ")
        var components = URLComponents(string: "\(Self.apiV2Base)/records/search")!
        components.queryItems = [
            URLQueryItem(name: "q",     value: q),
            URLQueryItem(name: "limit", value: "\(maxResults)"),
        ]
        guard let url = components.url else { throw NARACatalogError.decodingError }
        return try await executeSearch(url: url, apiKey: apiKey)
    }

    /// Backward-compatible Presidential Library resolution.
    public func resolvePresidentialLibrary(
        library: String,
        collection: String
    ) async throws -> NARACatalogResult? {
        try await searchByPresidentialMaterials(library: library, collection: collection, maxResults: 1).first
    }

    // MARK: - General Search

    /// Searches the whole NARA Catalog for words, in every record group: Look Up in NARA's *General keyword search*, and the Mac's
    /// manual search field.
    ///
    /// It was the last search to ask version 1 of the API, and it gave its best match alone (row L187, the owner's answer 934).
    /// `limit` is version 2's own name for how many records come back, by its documentation (`/api/v2/swagger.json`, read on 2026-12-28)
    /// and by the harvests, which page with it (`NARACatalogHarvestClient`). A name that it doesn't know, it ignores and says nothing.
    ///
    /// - Parameters:
    ///   - query: The words to look for.
    ///   - maxResults: The most records to return.
    /// - Returns: The records found, best first. Nothing checks them against a citation.
    public func searchCatalog(query: String, maxResults: Int = 5) async throws -> [NARACatalogResult] {
        let apiKey = try await fetchAPIKey()
        var components = URLComponents(string: "\(Self.apiV2Base)/records/search")!
        components.queryItems = [
            URLQueryItem(name: "q",     value: query),
            URLQueryItem(name: "limit", value: "\(maxResults)"),
        ]
        guard let url = components.url else { throw NARACatalogError.decodingError }
        return try await executeSearch(url: url, apiKey: apiKey)
    }

    // MARK: - Internal Execution

    private func executeSearch(url: URL, apiKey: String) async throws -> [NARACatalogResult] {
        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15

        #if DEBUG
        print("[SourceExplorer] NARA Catalog query: \(url)")
        #endif

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await urlSession.data(for: request)
        } catch {
            throw NARACatalogError.networkError(underlying: error)
        }

        if let httpResponse = response as? HTTPURLResponse,
           !(200..<300).contains(httpResponse.statusCode) {
            switch httpResponse.statusCode {
            case 403: throw NARACatalogError.apiKeyRejected
            case 429: throw NARACatalogError.rateLimited
            default:  throw NARACatalogError.unexpectedResponse(statusCode: httpResponse.statusCode)
            }
        }

        // A body that is not JSON is not an answer: thrown before the call is counted (#1908).
        let results = try Self.decodeResults(from: data)

        // Record successful API hit for 30-day usage tracking displayed in Settings.
        await keyProvider.recordNARACatalogAPICall()

        return results
    }

    // MARK: - JSON Decoding

    /// The records of a search answer, or `NARACatalogError.decodingError` when the body is not
    /// a JSON object.
    ///
    /// On 2026-11-16 `catalog.archives.gov/api/v2/records/search` answered every request, with
    /// a key or without, with HTTP 200 and the Catalog website's HTML page (`x-cache: Error from
    /// cloudfront`): the CDN's fallback when it could not reach the API. Read as "no records",
    /// that showed "No matching records found" for a lot the bundled index resolves, and counted
    /// the call as answered. A JSON object of a shape this does not know still reads as no
    /// records, as before.
    nonisolated static func decodeResults(from data: Data) throws -> [NARACatalogResult] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NARACatalogError.decodingError
        }

        // Version 2 answers {"body": {"hits": {"hits": [{"_source": {"record": {…}}}]}}} (NARA's answer for series 2839192, in
        // `NARALiveRecordGroupTests`). {"opaResponse": {"results": {"result": [...]}}} was version 1's.
        let records: [[String: Any]]

        if let opaResponse = json["opaResponse"] as? [String: Any],
           let results     = opaResponse["results"] as? [String: Any] {
            if let resultArray = results["result"] as? [[String: Any]] {
                records = resultArray
            } else if let single = results["result"] as? [String: Any] {
                records = [single]
            } else {
                return []
            }
        } else if let body = json["body"] as? [String: Any],
                  let hits = body["hits"] as? [String: Any],
                  let hitArray = hits["hits"] as? [[String: Any]] {
            records = hitArray.compactMap { $0["_source"] as? [String: Any] }
                              .compactMap { $0["record"] as? [String: Any] }
        } else {
            return []
        }

        return records.compactMap { Self.buildResult(from: $0) }
    }

    /// Every control number on a decoded record, across the v1/v2 nestings NARA uses.
    /// Returns `[]` when the field is absent — which makes the acceptance test refuse,
    /// since it cannot verify what it cannot see.
    nonisolated static func variantControlNumbers(in record: [String: Any]) -> [String] {
        let container = (record["variantControlNumbers"] as? [Any])
            ?? ((record["description"] as? [String: Any])?["variantControlNumbers"] as? [Any])
            ?? []
        return container.compactMap { entry in
            if let s = entry as? String { return s }
            if let d = entry as? [String: Any] {
                return d["number"] as? String ?? d["variantControlNumber"] as? String
            }
            return nil
        }
    }

    /// Every prose `note` attached to a decoded record's control numbers.
    ///
    /// NARA records some consolidations only here — see
    /// `LotResolutionAcceptance.lotsNamedInNote`. Reading only `number` refused naId 596518
    /// for five of the six lots its own note names (#679).
    nonisolated static func controlNumberNotes(in record: [String: Any]) -> [String] {
        let container = (record["variantControlNumbers"] as? [Any])
            ?? ((record["description"] as? [String: Any])?["variantControlNumbers"] as? [Any])
            ?? []
        return container.compactMap { ($0 as? [String: Any])?["note"] as? String }
    }

    /// The first result that passes `LotResolutionAcceptance` — the app-side equivalent of
    /// the generator's harvest-time filter (#674).
    ///
    /// Separated from the network call so the decision is unit-testable without a round
    /// trip, which is the only way to prove the filter is applied at all: an integration
    /// test would need a key, and a key-less run exercises none of this.
    nonisolated static func firstAcceptable(
        _ results: [NARACatalogResult],
        recordGroup: String,
        lotNumber: String
    ) -> NARACatalogResult? {
        results.first {
            LotResolutionAcceptance.isAcceptable(
                recordGroup: recordGroup,
                normalizedLot: lotNumber,
                candidateRecordGroup: $0.recordGroupNumber,
                levelOfDescription: $0.levelOfDescription,
                variantControlNumbers: $0.variantControlNumbers,
                controlNumberNotes: $0.controlNumberNotes)
        }
    }

    /// A record's date span as years — the UNION of NARA's two pairs, inclusive and coverage — or
    /// `nil` when neither pair gives a start and an end (2026-09-28 audit, fold-in of #1514).
    ///
    /// This read only `coverageStartDate`/`coverageEndDate`, and only as strings. NARA writes every
    /// date as an object, `{"logicalDate": "1877-01-01", "year": 1877}` (the bulk export's shape,
    /// which `RecordGroupCatalogGeneratorCore.CatalogDate` decodes, and the v2 API was verified
    /// field-complete against it), so a live result never carried a span. And the inclusive pair was
    /// never read, though neither pair contains the other: over 1,155 RG 59 series carrying both,
    /// coverage starts earlier in 880 and later in 1 — the measurement behind the series-facts
    /// artifact's union rule (`y0`/`cy0`, CLAUDE.md's `SeriesFactsIndexGenerator` entry), applied
    /// here too. A string date is still read, by its first four digits, in case an endpoint returns
    /// one.
    nonisolated static func seriesDateRange(in record: [String: Any]) -> String? {
        let description = record["description"] as? [String: Any]
        func year(_ key: String) -> Int? {
            let value = record[key] ?? description?[key]
            if let object = value as? [String: Any] {
                if let year = object["year"] as? Int { return year }
                return (object["logicalDate"] as? String).flatMap { Int($0.prefix(4)) }
            }
            return (value as? String).flatMap { Int($0.prefix(4)) }
        }
        let starts = [year("inclusiveStartDate"), year("coverageStartDate")].compactMap { $0 }
        let ends = [year("inclusiveEndDate"), year("coverageEndDate")].compactMap { $0 }
        guard let start = starts.min(), let end = ends.max() else { return nil }
        return start == end ? "\(start)" : "\(start)–\(end)"
    }

    /// A decoded record's record group: the record's own `recordGroupNumber`, then its
    /// `description`'s, then the `recordGroup`-level member of its `ancestors` (#1908).
    ///
    /// NARA's live answers carry the field on the ancestor alone. Series 2839192, the S/S–NSC
    /// Files (Lot 63 D 351), read on 2026-11-16, has no `recordGroupNumber` of its own and an
    /// `ancestors` member `{"levelOfDescription": "recordGroup", "recordGroupNumber": 59, …}`,
    /// as the generator's `CatalogAncestor` records of the bulk export. Reading the record alone
    /// gave `nil`, which `LotResolutionAcceptance` refuses (#321), so every lot lookup found
    /// nothing. The record's own fields are still read first, so an answer that carries one
    /// reads as before, and a record with neither still reads `nil` and is still refused.
    nonisolated static func recordGroupNumber(in record: [String: Any]) -> String? {
        let description = record["description"] as? [String: Any]
        func text(_ value: Any?) -> String? {
            switch value {
            case let number as Int: return String(number)
            case let string as String where !string.isEmpty: return string
            case let number as NSNumber: return number.stringValue
            default: return nil
            }
        }
        if let own = text(record["recordGroupNumber"]) ?? text(description?["recordGroupNumber"]) {
            return own
        }
        let ancestors = (record["ancestors"] as? [[String: Any]])
            ?? (description?["ancestors"] as? [[String: Any]])
            ?? []
        return ancestors
            .first { $0["levelOfDescription"] as? String == "recordGroup" }
            .flatMap { text($0["recordGroupNumber"]) }
    }

    /// Decodes one search-response record.
    ///
    /// `nonisolated static` and internal so it is directly testable: a mutation that stops
    /// this from parsing `variantControlNumbers` starves `LotResolutionAcceptance` and makes
    /// the app resolve *nothing*, and that regression survived a first round of tests which
    /// exercised the extractor but never its caller.
    nonisolated static func buildResult(from record: [String: Any]) -> NARACatalogResult? {
        // Field names vary between v1 and v2 responses
        let naId: String
        if let id = record["naId"] as? String, !id.isEmpty {
            naId = id
        } else if let id = record["naId"] as? Int {
            naId = String(id)
        } else if let desc = record["description"] as? [String: Any],
                  let id = desc["naId"] as? String {
            naId = id
        } else {
            return nil
        }

        let title = record["title"] as? String
            ?? (record["description"] as? [String: Any])?["title"] as? String
            ?? ""

        // The record's own note first: a v2 record carries `scopeAndContentNote` beside its title and naId, and
        // no `description`, so the two older shapes after it found nothing and no lookup showed a note (#1970;
        // NARA's answer for series 2839192, `NARALiveRecordGroupTests.liveAnswer`). They are kept, so an answer
        // in either reads as before; a note that is empty or only whitespace is none.
        let scopeNote = [record["scopeAndContentNote"] as? String,
                         record["scopeContent"] as? String,
                         (record["description"] as? [String: Any])?["scopeAndContentNote"] as? String]
            .lazy.compactMap { $0 }
            .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        let rgNumber = Self.recordGroupNumber(in: record)

        let seriesTitle = record["seriesTitle"] as? String
            ?? (record["description"] as? [String: Any])?["seriesTitle"] as? String

        let dateRange = Self.seriesDateRange(in: record)

        let level = record["levelOfDescription"] as? String
            ?? (record["description"] as? [String: Any])?["levelOfDescription"] as? String

        let variants = Self.variantControlNumbers(in: record)
        let notes = Self.controlNumberNotes(in: record)

        let catalogURL = URL(string: "\(Self.catalogBase)/id/\(naId)")
            ?? URL(string: Self.catalogBase)!

        return NARACatalogResult(
            naId: naId, title: title, catalogURL: catalogURL,
            scopeNote: scopeNote, recordGroupNumber: rgNumber,
            seriesTitle: seriesTitle, dateRange: dateRange,
            levelOfDescription: level, variantControlNumbers: variants,
            controlNumberNotes: notes
        )
    }

    // MARK: - API Key

    private func fetchAPIKey() async throws -> String {
        guard let key = try await keyProvider.naraCatalogAPIKey(), !key.isEmpty else {
            throw NARACatalogError.missingAPIKey
        }
        return key
    }

    /// Returns `true` if the key provider currently holds an API key (in the app, the keychain).
    public func hasAPIKey() async -> Bool {
        (try? await keyProvider.naraCatalogAPIKey() != nil) ?? false
    }
}
