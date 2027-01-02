// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionIdentity

/// The level-1 authority identity of an archival citation — the fields that produce a
/// `collection-authority.json` merge key (`"lot:64D199"` /
/// `"txt:johnson library|national security file"`).
///
/// Produced by ``CollectionKeying/identity(of:note:)`` from a parsed source note; the
/// `CollectionAuthorityGenerator` derives its clustering keys through the **same**
/// function, so an app-side lookup agrees with the bundled artifact by construction.
///
/// Version history:
///   1.0 — Session 2026-07-03 (Source Explorer Phase 4 step 2): initial implementation
public struct CollectionIdentity: Sendable, Equatable {

    /// Canonical compact lot key (`"64D199"`) when the citation is lot-keyed.
    public let lotFileNorm: String?
    /// Canonical repository keyword (`"Johnson Library"`, `"Department of State"`),
    /// or `nil` when the citation names no repository.
    public let repository: String?
    /// The leading citation segment (`"National Security File"`) for textual identities;
    /// `nil` for lot-keyed identities (the lot alone is the identity).
    public let leadingSegment: String?
    /// The canonical decimal / subject-numeric class key carried by the citation
    /// (`"POL 27 ARAB-ISR"`), when one exists — a level-2 hint, not part of the key.
    public let decimalClass: String?

    /// Memberwise initializer.
    public init(lotFileNorm: String? = nil, repository: String? = nil,
                leadingSegment: String? = nil, decimalClass: String? = nil) {
        self.lotFileNorm = lotFileNorm
        self.repository = repository
        self.leadingSegment = leadingSegment
        self.decimalClass = decimalClass
    }

    /// The level-1 merge key this identity clusters under, or `nil` when the identity
    /// carries neither a lot nor a leading segment.
    public var key: String? {
        CollectionKeying.level1Key(lotFileNorm: lotFileNorm, repository: repository,
                                   leadingSegment: leadingSegment)
    }
}

// MARK: - CentralFilesForm

/// Which of the Department of State's central filing systems an RG 59 central-files citation
/// gives a file in: a decimal file number (the Central Decimal File, 1910–January 1963) or a
/// Subject-Numeric file designation (the Subject-Numeric File, February 1963–1973).
///
/// Read from the citation's form by ``CollectionKeying/centralFilesForm(parsed:note:)``, never
/// from the document's year (#1543).
public enum CentralFilesForm: String, Sendable, Equatable {
    /// A decimal file number, `611.61/3-2763`.
    case decimal
    /// A Subject-Numeric file designation, `POL 27 VIET S`, or its block of years.
    case subjectNumeric
}

/// What decided a central-files citation's form — the three kinds of evidence
/// ``CollectionKeying/centralFilesReading(parsed:note:)`` reads, in the order it reads them.
public enum CentralFilesEvidence: String, Sendable, Equatable {
    /// The class grammar read a class key from the citation sentence.
    case classKey
    /// The stored identifier or a segment opens with a Subject-Numeric lead the class grammar
    /// refuses (`AID (US) S VIET`, `POL Kuwait`, `UN`).
    case designation
    /// Only the block of years (`Central Files 1964–66`) names the file.
    case block
}

/// One central-files citation as ``CollectionKeying/centralFilesReading(parsed:note:)`` read it.
public struct CentralFilesReading: Sendable, Equatable {
    /// The filing system the citation gives a file in.
    public let form: CentralFilesForm
    /// What decided the form.
    public let evidence: CentralFilesEvidence
    /// The file designation as one string, or `nil` when the citation gives only its block.
    public let designation: String?
    /// The Subject-Numeric lead that decided a `.designation` reading, upper-cased; else `nil`.
    public let lead: String?
}

// MARK: - CollectionKeying

/// The shared collection-authority keying rules: the normal form, repository
/// canonicalization, citation-segment tokenization and gating, and the per-provenance
/// level-1 identity derivation.
///
/// **Single source of truth** for both sides of the authority join: the
/// `CollectionAuthorityGenerator`'s `ReferenceBuilder` clusters corpus references
/// through these functions, and the app's `CollectionAuthorityStore` computes lookup
/// keys through the same functions — so a runtime citation lands on the artifact record
/// its corpus siblings were merged into, with no variant fan-out.
///
/// Ports the *idea* of the frus-sources `merge.xq` reconciliation model: a citation
/// sentence tokenizes on `", "` into ordered segments; the leading segment under the
/// repository is the collection. Segments that are locators (boxes, folders, reels,
/// quoted folder titles, file identifiers) never become authority keys.
///
/// Version history:
///   1.0 — Session 2026-07-03 (Source Explorer Phase 4 step 2): extracted from the
///          generator's `ReferenceBuilder` (grammar unchanged) so the app-side
///          authority lookups share every key-producing rule
///   1.1 — Session 2026-07-04 (Phase 4 verification): `segmentNorm` — merge keys for
///          segments and alias forms fold a trailing plural of the final word, so
///          `"National Security Files"` ≡ `"National Security File"` (38 level-1
///          singular/plural splits in the corpus, incl. Whitman File and the
///          Kennedy/Johnson NSF, collapse to one record each)
///   1.2 — Session 2026-07-04 (Phase 4 adversarial review): secondary-copy gate —
///          `identity(of:)` `.presidentialLibrary` accepts the parsed library only
///          when it genuinely names a library / manuscript repository
///          (`isLibraryRepositoryName`), so "Department of State, …, Johnson
///          Library, NSF…" notes no longer mint phantom repository buckets;
///          `leadingMergeSegment` refuses the sentence cut at a name initial
///          ("Charles S. Murphy Papers" keeps its full segment); the central-files
///          repository override is provenance-independent
///          (`centralFilesOverrideApplies(to:)` — never under a presidential
///          library, matching the `.presidentialLibrary` note identity)
///   1.3 — Session 2026-08-05 (N-4 step 1): `manuscriptRepositoriesConflict(_:_:)` —
///          the repository test the authority lookup's alias step needs so a citation
///          naming one manuscript repository can never resolve to a collection held
///          by a different one
///   1.4 — 2026-09-25 (#1466, #1469): `isRepositoryHeading(_:)`, `OutlineItemScope`,
///          `scopeTexts(open:closing:)` and `siblingHeading(after:hadChildItems:current:)` — the
///          sibling-heading rule — and `isApparatusDivision(_:)`, shared by the app's Sources
///          parser and both generator extractors
///   1.5 — 2026-10-01 (#1514 and its fold-ins): `bridgedRepository(ofHeading:)`, the full-name
///          heading both Sources parsers now inherit; a Department of State named series keys no
///          authority collection (`identity(of:note:)`)
///   1.6 — 2026-10-02 (#1543): `centralFilesReading(parsed:note:)` and its three readers
///          (`centralFilesForm`, `isSubjectNumericCitation`, `centralFileDesignation`), which
///          place an RG 59 central-files citation by its form — a decimal file number or a
///          Subject-Numeric file designation — in either wording; `subjectNumericLead(ofCandidate:)`,
///          `subjectNumericOrganizationLeads` and `printedSubjectNumericBlock(inCitation:)`. No
///          collection identity changes
///   1.7 — index version 69: `centralFilesClass(parsed:note:)` is the one definition of the class
///          a note stores, and also reads the class the form rule finds; `matchesOnClass` and
///          `archivalNeighborBasis`, the archival-neighbour route's rule; `subjectNumericParts(of:)`
///          divides a class key, and a file under the primary subject alone folds to its head. A
///          Department-worded note that prints no subject number has a collection identity now,
///          the central files with its class
///   1.8 — 2026-11-29 (L72, index version 77, the owner's answer "Take L72's picks"):
///          `centralFilesClass(parsed:note:volumeYear:)` passes the volume's year to the comma scan, and
///          `numericalFileCase(ofFileNumber:volumeYear:)` reads a Numerical File case from a file number
///   1.9 — 2026-11-29 (L72, index version 77, decision 341): `centralFilesClass(parsed:note:volumeYear:)` gives
///          the Commission's own file (RG 256) no class, its comma form (`Paris Peace Conf, 861.77/4`) included
///   1.10 — 2026-12-22 (L171, index version 81, decision 1154): `sourcesHeading(_:)` and `PublishedSourcesPart`, the one
///          rule for which rows of a Sources division are published works, shared by the app's Sources parser and both
///          generator extractors, which each had its own
///   1.11 — 2026-12-22 (L171, the owner's answer 739, decision 1148): `spacingFolded(_:)`, so that `segmentNorm(_:)` reads
///          `J. C. S. Files`, `J.C.S. Files` and `JCS Files` as one name. `normalized(_:)` keeps them apart: the index stores
///          what is read through it
///   1.12 — 2026-12-22 (L171, the owner's answer 796): a series the National Archives holds keys no collection
///   1.13 — 2026-12-22 (L171, the owner's answer 797): the test for a film number is the parser's own pattern
///   1.14 — 2026-12-22 (L171, index version 81, the owner's answer 797): `rowEdge(of:)` and `printedRow(_:)`, the one rule
///          for the spaces in a row of a Sources division, which the app's Sources parser and both generator extractors
///          follow; `withoutTagSpaces(_:)`, for a name that the shared list takes from a document's note; and
///          `segmentNorm(_:)` joins a plural's "s" that a tag has parted from its word
///   1.15 — 2026-12-22 (L171): `typing(of:)`, by which a collection's documents are found however their notes type its name
public enum CollectionKeying {

    // MARK: - Normal form

    /// Apostrophe codepoints the corpus mixes for the same mark, all folded to ASCII `'`.
    ///
    /// The corpus writes `President’s Office Files` (U+2019) and `Presidentʼs Office Files`
    /// (U+02BC, MODIFIER LETTER APOSTROPHE) for one collection. Those were two authority
    /// records, and neither was wrong — they simply never compared equal.
    private static let apostropheVariants: Set<Character> = [
        "\u{2019}",   // RIGHT SINGLE QUOTATION MARK
        "\u{02BC}",   // MODIFIER LETTER APOSTROPHE
        "\u{2018}",   // LEFT SINGLE QUOTATION MARK
        "\u{0060}",   // GRAVE ACCENT
        "\u{00B4}",   // ACUTE ACCENT
    ]

    /// Quotation marks the corpus wraps a collection's own name in — `Project “Clean Up”
    /// Records` beside `Project Clean Up Records`. Dropped rather than folded to `"`,
    /// because the quoted and unquoted spellings are the same name.
    private static let quoteMarks: Set<Character> = ["\u{201C}", "\u{201D}", "\u{201E}", "\""]

    /// Normal form for merge keys: lowercased, whitespace collapsed, Unicode dashes →
    /// ASCII hyphen with adjacent spaces removed (`"1967- 69"` ≡ `"1967–69"`), apostrophe
    /// variants folded to `'`, quotation marks dropped, trailing `.`/`,`/`;`/`:` stripped.
    /// Applied to repository names and citation segments; **merging requires equality of
    /// this form** (conservative).
    ///
    /// The apostrophe and quote folds are purely **orthographic** — two spellings of one
    /// character. Lexical variants (`adviser`/`advisor`, `President's`/`Presidential`) are
    /// folded one level up, in ``segmentNorm(_:)``, because they are claims about
    /// collection *names* and have no business normalizing a repository.
    public static func normalized(_ text: String) -> String {
        var s = String(text.map { c -> Character in
                apostropheVariants.contains(c) ? "'" : c
            })
            .filter { !quoteMarks.contains($0) }
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .lowercased()
            .replacingOccurrences(of: " -", with: "-")
            .replacingOccurrences(of: "- ", with: "-")
        while let last = s.last, ".,;:".contains(last) { s = String(s.dropLast()) }
        return s.trimmingCharacters(in: .whitespaces)
    }

    /// `name` with what may differ in the typing of one name taken out: its spaces and its quotation marks, the kind of its dashes
    /// and apostrophes, and its capitals. "INR – NIE Files" and "INR-NIE files" are typed alike, and so are "Central Files
    /// 1964–66" and "Central Files 1964-66" (the owner's answer 797, and the orchestrator's yes of 2026-12-22).
    ///
    /// Less than ``normalized(_:)``, which also drops a last period or colon, and than ``segmentNorm(_:)``, by which "National
    /// Security File" and "National Security Files" are one name. A query that has no repository to go by would find another
    /// library's documents by those.
    public static func typing(of name: String) -> String {
        String(name.compactMap { character -> Character? in
            if character.isWhitespace || quoteMarks.contains(character) { return nil }
            if apostropheVariants.contains(character) { return "'" }
            return character == "–" || character == "—" ? "-" : character
        }).lowercased()
    }

    /// Merge normal form for collection **segments and alias forms**: ``normalized(_:)``
    /// plus a trailing-plural fold of the final word, so `"National Security Files"` ≡
    /// `"National Security File"`. The fold strips one trailing `s` when the final word
    /// is at least four characters, all letters (an apostrophe or hyphen may join two
    /// letter runs — `"aides’ files"`), and does not end in `ss` (`"Congress"`,
    /// `"Press"` keep theirs). Repository names keep the plain ``normalized(_:)`` form.
    public static func segmentNorm(_ text: String) -> String {
        pluralFolded(lexicalFolded(spacingFolded(normalized(joiningPlurals(text)))))
    }

    /// `text` with a plural's "s" joined to its word, where a tag has parted them (the owner's answer 797, 2026-12-22):
    /// `<gloss>NIE</gloss>s` is "NIE s" in a document's note (`frus1969-76v19p1` d30) and "NIEs" in its volume's list, and both
    /// name the CIA's *ODDI Registry of NIEs and SNIEs*.
    ///
    /// Only a small "s": "POL CAMB–VIET S" is a file on South Vietnam. So this reads the name as printed, before ``normalized(_:)``
    /// puts it in small letters. And only after a word with a capital in it, as an abbreviation that a tag marks has ("NIE s",
    /// "Memcon s"): 554 of the 557 that the notes and the lists print, and every one in a collection's name. A name already in
    /// small letters is left as it is, so a key read again is the same key: "papers of harry s. truman" keeps the initial.
    static func joiningPlurals(_ text: String) -> String {
        guard text.contains(" s"), let regex = partedPluralRegex else { return text }
        return regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "$1")
    }

    /// A word of two letters or more with a capital among them, and the space between it and a small "s" that stands alone.
    private static let partedPluralRegex = try? NSRegularExpression(pattern: #"\b(?=\w\w)(\w*\p{Lu}\w*) (?=s\b)"#)

    /// A name that a document's note gives, less the spaces that a tag left in it, for the shared list to print (the owner's
    /// answer 797, 2026-12-22).
    ///
    /// The text of a note keeps a space where a tag stands beside a dash or a slash, or before a plural's "s". So the list had
    /// "DDO –IMS Files" (`frus1951-54Iran` d14), and "NSAM s" (`frus1964-68v24`) beside other volumes' "NSAMs". A space on one
    /// side only of a dash or a slash goes, and so does the one before the "s". A dash with a space on each side keeps both,
    /// since some names are printed so. A volume's own list needs none of this: ``printedRow(_:)`` reads it as printed.
    public static func withoutTagSpaces(_ name: String) -> String {
        guard name.contains(" "), let regex = oneSidedSpaceRegex else { return name }
        let joined = joiningPlurals(name)
        return regex.stringByReplacingMatches(in: joined, range: NSRange(joined.startIndex..., in: joined), withTemplate: "")
    }

    /// A space on one side only of a dash or a slash.
    private static let oneSidedSpaceRegex = try? NSRegularExpression(pattern: #"(?<=\S) (?=[–—/-](?! ))|(?<=\S[–—/-]) (?=\S)"#)

    /// Folds the ways the volumes space one collection's name, which split 27 records of the shipped authority into 13 groups:
    /// - a space inside a bracket: `DCI ( McCone ) Files` beside `DCI (McCone) Files`;
    /// - a space before an apostrophe: `Kissinger ’s Staff Meetings` beside `Kissinger’s Staff Meetings`;
    /// - no space before a year: `Central Files1970-73` beside `Central Files 1970–73`;
    /// - spaces between initials, `C. D. Jackson Papers` beside `C.D. Jackson Papers`. Three initials or more lose their periods
    ///   too, since they are printed without them: `J. C. S. Files`, `J.C.S. Files` and `JCS Files`.
    ///
    /// Here and not in ``normalized(_:)``, though a space is a matter of spelling: the class and the repository an index
    /// stores for a note are read through ``normalized(_:)``, and none of them needs this.
    static func spacingFolded(_ norm: String) -> String {
        guard let regex = spacingRegex else { return norm }
        var name = norm
        for match in regex.matches(in: norm, range: NSRange(norm.startIndex..., in: norm)).reversed() {
            guard let range = Range(match.range, in: name) else { continue }
            let printed = name[range], letters = printed.filter(\.isLetter)
            // An empty match is the place of a missing space.
            name.replaceSubrange(range, with: printed.isEmpty ? " " : letters.count > 2 ? letters : printed.filter { $0 != " " })
        }
        return name
    }

    /// What ``spacingFolded(_:)`` changes: a bracket with its space, an apostrophe with the one before it, the place before a
    /// year run into a word, and two initials or more, the last without its period where the name ends there
    /// (``normalized(_:)`` drops it). One pattern, since the list's 13,000 names are all read through it as the app loads it.
    private static let spacingRegex = try? NSRegularExpression(pattern: #"[(\[] | [)\]]| '(?=s\b| |$)|"#
        + #"(?<=[a-z]{3})(?=(?:18|19|20)\d\d\b)|(?<![a-z0-9.])(?:[a-z]\. ?)+[a-z](?:\.|$)"#)

    /// Folds the lexical variants the corpus writes for one collection name.
    ///
    /// All are attested across the shipped authority and were splitting real collections:
    /// - **adviser / advisor** — Ford's `National Security Adviser` is the library's own
    ///   spelling; FRUS writes both.
    /// - **President's / Presidential** — `President's Handwriting File` beside
    ///   `Presidential Handwriting File`, `Vice President's Security File` beside `Vice
    ///   Presidential Security File`.
    /// - **CleanUp / Clean Up** — the Eisenhower Library's `Project Clean Up`, which two volumes
    ///   print as `Project “CleanUp”`.
    ///
    /// Runs **after** ``normalized(_:)`` so the possessive has already been folded to an
    /// ASCII apostrophe; on its own the possessive rule matches nothing, because the corpus
    /// writes the curly form. Deliberately narrow: this is a fixed list of spelling
    /// variants, not a stemmer. Name-prefix (`Matlock` ⊂ `Jack Matlock`), inversion
    /// (`Papers of George Ball` / `Ball Papers`) and abbreviation (`Sp. Asst. for Nat.
    /// Sec.`) are **not** folded here — those are curation judgements, and one of them
    /// would be wrong: DDEL genuinely holds both `C. D. Jackson Papers` and
    /// `C. D. Jackson Records`.
    static func lexicalFolded(_ norm: String) -> String {
        norm.replacingOccurrences(of: "adviser", with: "advisor")
            .replacingOccurrences(of: "president's ", with: "presidential ")
            .replacingOccurrences(of: "project cleanup", with: "project clean up")
    }

    /// Folds a trailing plural of the last word of a normal-form string — see
    /// ``segmentNorm(_:)`` for the rule. Possessive tails (`"secretary's"`) never
    /// fold: the character before the trailing `s` must itself be a letter.
    static func pluralFolded(_ norm: String) -> String {
        guard let lastSpace = norm.lastIndex(of: " ").map(norm.index(after:))
                ?? (norm.isEmpty ? nil : norm.startIndex) else { return norm }
        let word = norm[lastSpace...]
        guard word.count >= 4, word.hasSuffix("s"), !word.hasSuffix("ss"),
              word.dropLast().last?.isLetter == true,
              word.allSatisfy({ $0.isLetter || $0 == "-" || $0 == "'" || $0 == "’" }),
              word.first?.isLetter == true else { return norm }
        return String(norm.dropLast())
    }

    /// The level-1 merge key for an identity's fields, or `nil` when neither a lot nor
    /// a leading segment exists (`"lot:64D199"` / `"txt:<repoNorm>|<segmentNorm>"`).
    /// The segment part is the plural-folded ``segmentNorm(_:)``.
    public static func level1Key(lotFileNorm: String?, repository: String?,
                                 leadingSegment: String?) -> String? {
        if let lot = lotFileNorm { return "lot:" + lot }
        guard let segment = leadingSegment else { return nil }
        return "txt:" + normalized(repository ?? "") + "|" + segmentNorm(segment)
    }

    // MARK: - Repository canonicalization

    /// Repository keywords in match-priority order — shared by the app's front-matter
    /// delegate, the generator's extractor, and the authority lookups, so repository
    /// identity matches across all three.
    public static let repositoryKeywords = [
        "National Archives", "Library of Congress", "Washington National Records Center",
        "Kennedy Library", "Johnson Library", "Nixon", "Ford Library", "Carter Library",
        "Reagan Library", "Bush Library", "Clinton Library", "Eisenhower Library",
        "Truman Library", "Roosevelt Library", "Hoover Institution",
        "Central Intelligence Agency", "Department of State",
        "Department of Defense", "Naval Historical", "Center of Military History",
    ]

    /// Presidential surnames whose libraries FRUS cites with full names
    /// (`"Lyndon B. Johnson Library"`, `"Gerald R. Ford Presidential Library"`).
    private static let presidentialSurnames = [
        "Roosevelt", "Truman", "Eisenhower", "Kennedy", "Johnson", "Nixon",
        "Ford", "Carter", "Reagan", "Bush", "Clinton",
    ]

    /// Canonical repository keyword for any repository string: the first keyword of
    /// ``repositoryKeywords`` the string contains; else, for a presidential-library
    /// full name (`"Gerald R. Ford Presidential Library"`), the keyword form of its
    /// surname (`"Ford Library"`; `"Nixon"` matches the app's bare keyword); else the
    /// trimmed string itself. Bridges doc-note and heading library-name variants to
    /// one repository bucket.
    public static func canonicalRepository(_ repository: String?) -> String? {
        guard let repository else { return nil }
        let trimmed = repository.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        for keyword in repositoryKeywords
        where trimmed.range(of: keyword, options: .caseInsensitive) != nil {
            return keyword
        }
        if trimmed.range(of: "Librar", options: .caseInsensitive) != nil {
            for surname in presidentialSurnames
            where trimmed.range(of: surname, options: .caseInsensitive) != nil {
                return surname == "Nixon" ? "Nixon" : "\(surname) Library"
            }
        }
        // A university's library is the university. Outside `repositoryKeywords` this
        // function falls through to the raw string, so `Yale University` and `Yale
        // University Library` were separate buckets — while
        // `manuscriptRepositoriesConflict` already treats that exact containment as
        // *agreement*. The two now say the same thing. Narrow on purpose: only a trailing
        // "Library"/"Libraries" comes off, and only when what remains still names the
        // institution, so `Library of Congress` (a keyword, resolved above) and
        // `Truman Library` (likewise) are untouched.
        if let range = trimmed.range(of: #"\s+Librar(y|ies)$"#,
                                     options: [.regularExpression, .caseInsensitive]) {
            let institution = String(trimmed[..<range.lowerBound])
                .trimmingCharacters(in: .whitespaces)
            // The remainder must NAME a university, not merely be the word. Stripping
            // "University Libraries" down to a bare "University" invented a repository
            // called "University" and moved a real collection under it — caught by
            // regenerating the authority and diffing, not by reading.
            let bare = normalized(institution)
            if institution.range(of: "Universit", options: .caseInsensitive) != nil,
               bare != "university", bare != "universities",
               institution.split(whereSeparator: \.isWhitespace).count > 1 {
                return institution
            }
        }
        return trimmed
    }

    /// The repository a heading names by its FULL name, which the keyword list cannot read —
    /// `Princeton University Library, Dulles Papers, Appointment Book` → `Princeton University`,
    /// `Jimmy Carter Presidential Library` → `Carter Library` — or `nil` when its first comma segment
    /// bridges to nothing (2026-09-28 audit, folded into #1514).
    ///
    /// `ReferenceBuilder` already bridged these headings when it clustered the authority, so the
    /// authority keyed the rows under them to `txt:princeton university|dulles paper`; the app's
    /// Sources parser and its generator port read only keywords, so the same rows stored no
    /// repository and the app's lookup landed on the repository-less `txt:|dulles paper`. Both
    /// parsers now inherit this from an ancestor heading where they found no keyword.
    public static func bridgedRepository(ofHeading text: String) -> String? {
        let first = text.components(separatedBy: ", ").first?
            .trimmingCharacters(in: .whitespaces) ?? text
        guard let canonical = canonicalRepository(first), canonical != first else { return nil }
        return canonical
    }

    /// Whether a parsed presidential-library `library` string genuinely names a
    /// library / manuscript repository.
    ///
    /// `SourceNoteParser.tryPresidentialLibrary` attributes the note's **first comma
    /// segment** as the library whenever a library keyword appears *anywhere* later,
    /// so a note citing a State-held original with a library copy mentioned afterwards
    /// (`"Source: Department of State, Bundy Files, … Johnson Library, National
    /// Security File…"`) parses with `library == "Department of State"`. Crystallizing
    /// that identity minted phantom repository buckets — the same physical collection
    /// split across a real library record and a spurious non-library one (adversarial
    /// review 2026-07-04, finding 1) — so ``identity(of:note:)`` accepts the parsed
    /// library only when the string itself carries a library / archive marker. The
    /// parser's anchored manuscript-repository shapes (Library of Congress,
    /// universities, historical societies, the military history repositories) and
    /// its synthesized `"Nixon Presidential Materials"` identity all do.
    public static func isLibraryRepositoryName(_ library: String) -> Bool {
        let lower = library.lowercased()
        let markers = [
            "librar", "hoover institution", "university", "college",
            "historical society", "military history", "naval historical", "usamhi",
            "presidential materials",
        ]
        return markers.contains { lower.contains($0) }
    }

    /// The canonical forms ``canonicalRepository(_:)`` produces for presidential
    /// libraries, in ``normalized(_:)`` form.
    ///
    /// All but one are `"<Surname> Library"`, which ``isLibraryRepositoryName(_:)``
    /// already recognizes by its `"librar"` marker. **Nixon is the exception**: its
    /// canonical form is the bare keyword `"Nixon"`, which carries no marker at all —
    /// so a Nixon citation would be invisible to any check written on
    /// `isLibraryRepositoryName` alone. That bucket is the corpus's largest (7,056
    /// documents), which is exactly the wrong one to leave unguarded. Derived from
    /// ``presidentialSurnames`` so the two lists cannot drift apart.
    private static let presidentialLibraryCanonicalForms: Set<String> = Set(
        presidentialSurnames.map { normalized($0 == "Nixon" ? "Nixon" : "\($0) Library") })

    /// Whether a repository string names a manuscript repository — a physical building
    /// holding papers — in either raw or canonical form.
    public static func isManuscriptRepository(_ repository: String) -> Bool {
        isLibraryRepositoryName(repository)
            || presidentialLibraryCanonicalForms.contains(normalized(repository))
    }

    /// Whether two repository strings name **different** manuscript repositories.
    ///
    /// This is the test the authority lookup's alias step applies before returning a
    /// record (see `CollectionAuthorityIndex.record(repository:leadingSegment:)`). It is
    /// deliberately narrow in two ways, both measured against the corpus:
    ///
    /// - **Only manuscript repositories conflict.** `"National Archives"`,
    ///   `"Department of State"`, `"Washington National Records Center"` and
    ///   `"Department of Defense"` are custody, creator and accession descriptions of
    ///   *the same* federal records, and the corpus mixes them freely — a citation
    ///   reading "Washington National Records Center, RG 286, AID Administrator Files"
    ///   legitimately resolves to a record the artifact attributes to WNRC while the
    ///   note's own identity canonicalizes to National Archives. Treating those as
    ///   conflicts refuses 179 correct resolutions. Two presidential libraries are
    ///   different buildings in different states and can never mean each other.
    /// - **Containment counts as agreement.** ``canonicalRepository(_:)`` falls through
    ///   to the raw string for repositories outside ``repositoryKeywords``, so the same
    ///   institution appears as both `"Princeton University"` and `"Princeton University
    ///   Library"`. Requiring equality would refuse that pair, which is one repository.
    public static func manuscriptRepositoriesConflict(_ a: String?, _ b: String?) -> Bool {
        guard let a, let b,
              let left = canonicalRepository(a), let right = canonicalRepository(b),
              isManuscriptRepository(left), isManuscriptRepository(right)
        else { return false }
        let x = normalized(left), y = normalized(right)
        guard !x.isEmpty, !y.isEmpty else { return false }
        return !(x == y || x.contains(y) || y.contains(x))
    }

    // MARK: - Segment tokenization & gating

    /// Tokenizes a citation sentence on `", "` into trimmed segments (the `merge.xq`
    /// segment model over the class-scan citation sentence).
    public static func segments(ofCitation text: String) -> [String] {
        SourceNoteParser.citationSentence(of: text)
            .components(separatedBy: ", ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Locator lead words: a segment starting with one of these is a box/folder-level
    /// locator, never a collection or sub-series name.
    private static let locatorLeads = [
        "box", "boxes", "folder", "entry", "reel", "roll", "tab", "vol", "volume",
        "file no", "frc", "job", "lot", "lots", "rg", "record group", "microfilm",
        "accession", "drawer", "tape", "conversation no", "item",
    ]

    /// Whether `segment` is a plausible collection / sub-series name: leads with an
    /// uppercase letter, contains a letter, is 4–80 characters, is not quoted (quoted
    /// segments are folder titles), is not a locator, is not a bare class key (classes
    /// are level-2 identities via `decimalClassKey`, not series names), and contains no
    /// `/` (file identifiers).
    public static func isSeriesSegment(_ segment: String) -> Bool {
        let s = segment.trimmingCharacters(in: .whitespaces)
        guard s.count >= 4, s.count <= 80 else { return false }
        guard let first = s.first, first.isUppercase, first.isLetter else { return false }
        guard !s.contains("/") else { return false }
        guard s.first != "\"", s.first != "“", s.first != "‘", s.first != "'" else { return false }
        let lower = s.lowercased()
        for lead in locatorLeads {
            if lower == lead { return false }
            if lower.hasPrefix(lead) {
                // Word-bounded: "Box 12" is a locator, "Boxer Rebellion File" is not.
                let next = lower[lower.index(lower.startIndex, offsetBy: lead.count)...].first
                if next == nil || next == " " || next == "." || next == ":" || next == "#" {
                    return false
                }
            }
        }
        guard SourceNoteParser.decimalClassKey(s) == nil else { return false }
        return true
    }

    /// Generic first segments too broad to merge on alone (plural-folded
    /// `segmentNorm` forms, so singular and plural variants are equally generic): a
    /// reference whose leading segment folds to one of these keeps its **full text**
    /// as the merge key (no cross-variant merging — conservative rather than
    /// over-merged).
    private static let genericLeads: Set<String> = [
        "record", "paper", "file", "general record", "miscellaneous record",
        "subject file", "country file", "memoranda", "correspondence", "document",
    ]

    /// Whether a plural-folded ``segmentNorm(_:)`` form is a generic lead too broad to
    /// merge (or bridge) on alone — the `genericLeads` gate, exposed so the app's
    /// authority lookups can refuse the unattributed-bucket fallback for generic
    /// segments (a bare `"Subject File"` under an unrecorded repository must not
    /// resolve to the unattributed grab-bag record).
    public static func isGenericLead(_ segmentNorm: String) -> Bool {
        genericLeads.contains(segmentNorm)
    }

    /// The level-1 merge segment for a front-matter item text or citation: the first
    /// `", "` segment when it is distinctive, else the whole text (see `genericLeads`).
    /// A prose-ish lead is additionally cut at its first sentence boundary (`". "`)
    /// when the cut still passes the gate (`"Central Files. During the 1964–1968
    /// period…"` → `"Central Files"`; dotted forms like `"U.S. Delegation Files"`
    /// fail the cut's gate and keep the uncut segment).
    ///
    /// A candidate cut ending in a **single-letter word is a name initial, not a
    /// sentence boundary** (`"Charles S. Murphy Papers"`), so the scan skips it and
    /// tries the next `". "` — the initial-keyed truncations (`"txt:truman
    /// library|charles s"`, canonical names like `"George P"`) that merged distinct
    /// collections and shipped garbage display names are refused (adversarial review
    /// 2026-07-04, finding 2).
    public static func leadingMergeSegment(of text: String) -> String? {
        var first = text.components(separatedBy: ", ")
            .first?.trimmingCharacters(in: .whitespaces) ?? text
        var searchStart = first.startIndex
        while let dot = first.range(of: ". ", range: searchStart..<first.endIndex) {
            let cut = String(first[..<dot.lowerBound]).trimmingCharacters(in: .whitespaces)
            // A cut ending in a name initial is not a sentence boundary — keep scanning.
            if cut.range(of: #"(^|[\s.])[A-Za-z]$"#, options: .regularExpression) != nil {
                searchStart = dot.upperBound
                continue
            }
            if isSeriesSegment(cut) { first = cut }
            break
        }
        guard isSeriesSegment(first) else { return nil }
        if genericLeads.contains(segmentNorm(first)) {
            return text.trimmingCharacters(in: .whitespaces)
        }
        return first
    }

    // MARK: - Central-files override

    /// Central-files leading prefixes (normalized). A collection whose leading segment
    /// starts with one of these is the State Department central files regardless of the
    /// holding-institution phrasing around it — doc notes attribute them to
    /// `"Department of State"` (the pipeline's `.centralFiles` convention) while front
    /// matter nests them under a National Archives heading, and without this override
    /// the same file series splits across two repository buckets.
    private static let centralFilesLeads = [
        "central files", "central foreign policy", "central decimal file",
        "decimal central files", "subject-numeric indexed central files",
        "decimal and subject-numeric indexed central files", "indexed central files",
        "subject-numeric central files",
    ]

    /// Whether `segment` names the State Department central files (see
    /// `centralFilesLeads`). `"White House Central Files"` (a library collection)
    /// does not lead with the phrase and is not overridden.
    public static func isCentralFilesSegment(_ segment: String) -> Bool {
        let norm = normalized(segment)
        return centralFilesLeads.contains { norm.hasPrefix($0) }
    }

    /// Whether the central-files repository override may re-bucket a citation with
    /// this **canonical** repository to `"Department of State"`: unattributed rows
    /// and rows held by the National Archives, the Washington National Records
    /// Center, or the Department of State itself re-bucket (the same file series
    /// split across those holders' phrasings); any other repository — presidential
    /// libraries above all — keeps its own bucket, because a library-attributed
    /// `"Central Files…"` row names the library's own collection, not the State
    /// central files. Keeps ``frontMatterIdentity(text:repository:lotFileNorm:decimalClass:)``
    /// symmetric with ``identity(of:note:)``, whose `.presidentialLibrary` branch
    /// never overrides (adversarial review 2026-07-04, finding 5).
    public static func centralFilesOverrideApplies(to canonicalRepository: String?) -> Bool {
        guard let repo = canonicalRepository else { return true }
        return repo == "National Archives"
            || repo == "Washington National Records Center"
            || repo == "Department of State"
    }

    /// The citation-sentence segment naming the central files (`"Central Files
    /// 1967–69"`, `"Central Foreign Policy File"`), or `nil` for bare decimal notes.
    public static func centralFilesAnchorSegment(in note: String) -> String? {
        for segment in segments(ofCitation: note) {
            let lower = segment.lowercased()
            if lower.contains("central files") || lower.contains("central foreign policy") {
                // Trim a trailing colon-attached class ("Central Files 1967-69: POL…").
                let lead = segment.components(separatedBy: ":").first?
                    .trimmingCharacters(in: .whitespaces) ?? segment
                return isSeriesSegment(lead) ? lead : nil
            }
        }
        return nil
    }

    /// Whether a class key is a **subject-numeric** designator (`POL 27 VIET S`) rather than a
    /// **decimal** file number (`763.72`).
    ///
    /// Both filing systems reach `decimal_class` through the same grammar, because the corpus
    /// cites both the same way — but they are different archives with different eras and
    /// different label vocabularies, and a caller that groups or labels them must branch. The
    /// discriminator is the first character: a decimal file number opens with its three digits,
    /// a subject-numeric designator with its category letters.
    public static func isSubjectNumericClass(_ classKey: String) -> Bool {
        guard let first = classKey.first else { return false }
        return !first.isNumber
    }

    /// A subject-numeric class key folded to its **category and number** (`POL 27 VIET S` →
    /// `POL 27`; `AID (US) 15-4 UAR` → `AID (US) 15-4`), or `nil` for a decimal class. A file
    /// under the primary subject alone, which has no number, folds to its head (`POL US-USSR` →
    /// `POL`, index version 69): `subjectNumericParts(of:)` holds the rule and its measurement.
    ///
    /// The leaf grain is too thin to rank: measured on the 2026-08-08 usage index, the corpus's
    /// 1,362 subject-numeric leaves carry 6,876 documents, of which 691 leaves — half of them —
    /// have exactly one, and only 8 reach a hundred. Folded, **323** groups remain, 13 of them past
    /// a hundred documents (`POL 27` 1,197, `POL 7` 490, `DEF 12-5` 218), which is a list a reader
    /// can actually work with. This is the grain owner decision **D-3** admits the subject-numeric
    /// lens at. (326 before the one-letter widening below.)
    ///
    /// ## One letter, not two
    /// The pattern required `{2,6}` category letters, which refused every key in the corpus's
    /// one-letter category — `E`, Economic Affairs — so those keys fell out of the lens entirely
    /// rather than grouping. Measured over the shipped usage index, widening to `{1,6}` moves
    /// **7 keys** carrying **22 documents** into a group (326 groups to 323) and moves **0** key
    /// that already had one. That is a small number of documents, and the change is not worth
    /// having for them: it is worth having because it CLOSES the two cross-family leaks
    /// `ClassFamilyDefinitionTests` had pinned as a bounded residue: `E 1` reached `E 1 JAPAN-US`
    /// and `E 1 US` precisely because it could not be parsed and each became its own group.
    ///
    /// ## The group is the MATCHED PREFIX, never a rebuilt string
    /// Rebuilding it from the captures reads better — it would key `DEF1-1` and `DEF 1-1` as one
    /// heading — and it is wrong here, because #841's decision is that *the fold is the definition
    /// and the query follows it*. The query is
    /// `IndexingPipeline.classLeafPatterns`, a set of SQL `LIKE` prefixes, so a group that is not
    /// a literal prefix of its own leaves names a family whose members it cannot find: measured,
    /// folding `DEF1-1` to `DEF 1-1` gave that family a query matching none of its one document.
    /// SQL `LIKE` cannot express "any run of whitespace", so the query could not be made to
    /// follow a normalising fold; the fold stays literal instead. The anchored match starts at
    /// index 0 and ends on a digit, so the returned substring is a prefix by construction.
    public static func subjectNumericGroup(_ classKey: String) -> String? {
        subjectNumericParts(of: classKey)?.group
    }

    /// A Subject-Numeric class key divided where the handbooks divide a file designation: the
    /// primary subject with its commodity and agency, the subject number, and the country or
    /// area the file is arranged under (index version 69).
    public struct SubjectNumericClassParts: Equatable, Sendable {
        /// The primary subject or organization (`POL`, `AID`, `INCO`).
        public let category: String
        /// The category with its commodity and agency, as the key spells them (`POL`,
        /// `INCO-WOOL`, `AID (US)`).
        public let head: String
        /// The subject number (`27`, `15-4`), or `nil` for a primary-subject file.
        public let number: String?
        /// The family the key belongs to: the head and its number as the key spells them, or the
        /// head alone for a primary-subject file. Always a literal prefix of the key.
        public let group: String
        /// The country, area or organization element without a post (`VIET S` of `POL 27 VIET
        /// S`, `USSR` of `DEF 18-3 USSR (MO)`), or `""`.
        public let area: String
        /// A post in parentheses at the end of the key (`MO`), or `nil`.
        public let post: String?
    }

    /// Divides a Subject-Numeric class key, or returns `nil` for a decimal file number and for a
    /// shape that opens with no category.
    ///
    /// ## A primary-subject file folds to its head (index version 69)
    /// An office may file under the primary subject alone and arrange the papers by country: the
    /// 1963 handbook's Instruction B for `POL` gives `POLITICAL AFFAIRS & REL, France` and, for
    /// relations between countries, `India-Pakistan`. FRUS cites such a file with no subject
    /// number (`POL US-USSR`, `AID (US) INDIA`), and since version 69 those citations store a
    /// class key. "Primary-subject file" is this code's name for one, after the handbooks' "the
    /// primary subject alone".
    ///
    /// Such a key has no number, so its family is its head: `POL US-USSR` and `POL ARAB-ISR` are
    /// two files under `POL`, as `POL 27 VIET S` and `POL 27 CYP` are under `POL 27`. Left to
    /// fold to themselves they would be leaves ranked as groups, the grain owner decision D-3
    /// refused: measured on the usage index regenerated for version 69, 303 keys over 1,498
    /// documents, 127 of them holding one. Folded they are 30 heads, and `POL` holds 1,242 of
    /// the documents.
    ///
    /// The head keeps a commodity (`INCO-WOOL`) and an agency (`AID (US)`), which the handbooks
    /// file apart from the bare category, and a numbered key keeps them too (`INCO-WOOL 17 US`
    /// folds to `INCO-WOOL 17`). The numbered pattern is the one this function has always used
    /// with the commodity added, and no key of the version-68 vocabulary has one, so no existing
    /// group moves.
    ///
    /// The group stays a literal prefix of the key in both forms, which
    /// `IndexingPipeline.classLeafPatterns` depends on (#841); a bare head's query also has
    /// to leave out the numbered keys that share the prefix, and
    /// `IndexingPipeline.classFamilyExclusion` is where it does.
    ///
    /// - Parameter classKey: A class key as `document_sources.decimal_class` stores it.
    public static func subjectNumericParts(of classKey: String) -> SubjectNumericClassParts? {
        guard isSubjectNumericClass(classKey), let regex = subjectNumericPartsRegex,
              let match = regex.firstMatch(
                in: classKey, range: NSRange(classKey.startIndex..., in: classKey)),
              let whole = Range(match.range, in: classKey),
              let headRange = Range(match.range(at: 1), in: classKey),
              let categoryRange = Range(match.range(at: 2), in: classKey) else { return nil }
        let number = Range(match.range(at: 3), in: classKey).map { String(classKey[$0]) }
        let groupEnd: String.Index
        if number != nil {
            groupEnd = whole.upperBound
        } else {
            // A primary-subject file. The head must end the key or stand before a space: `[A-Z]{1,6}`
            // matches the first six letters of any longer word.
            groupEnd = headRange.upperBound
            guard groupEnd == classKey.endIndex || classKey[groupEnd].isWhitespace else { return nil }
        }
        var rest = classKey[groupEnd...].trimmingCharacters(in: .whitespaces)
        var post: String?
        if let postRegex = subjectNumericPostRegex,
           let postMatch = postRegex.firstMatch(in: rest, range: NSRange(rest.startIndex..., in: rest)),
           let postWhole = Range(postMatch.range, in: rest),
           let postName = Range(postMatch.range(at: 1), in: rest) {
            post = String(rest[postName])
            rest = String(rest[..<postWhole.lowerBound]).trimmingCharacters(in: .whitespaces)
        }
        return SubjectNumericClassParts(
            category: String(classKey[categoryRange]),
            head: String(classKey[headRange]),
            number: number,
            group: String(classKey[..<groupEnd]).trimmingCharacters(in: .whitespaces),
            area: rest,
            post: post)
    }

    /// Category letters, an optional commodity joined by a dash, an optional parenthesised agency
    /// qualifier, then the number, which may itself be hyphenated (`POL 23-9`, `DEF 12-5`) and
    /// which a primary-subject file does not have.
    ///
    /// The space before the number is OPTIONAL, which costs nothing and says something: a key
    /// written `FT7` then folds to `FT7` rather than to `nil`, so every numbered key has a group.
    /// It is deliberately NOT a normalisation: the group must stay a literal prefix (see
    /// `subjectNumericGroup`).
    private static let subjectNumericPartsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(([A-Z]{1,6})(?:-[A-Z]{2,8}(?=\s|$))?(?:\s*\([^)]*\))?)(?:\s*(\d+(?:-\d+)*))?"#)

    /// A post in parentheses closing a key's area element (`USSR (MO)`).
    private static let subjectNumericPostRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\s*\(([A-Z]{2,3})\)$"#)

    /// The class key a document source note stores in `document_sources.decimal_class`, or `nil`.
    ///
    /// The ONE definition: `IndexingPipeline` stores what this returns, the archival-neighbour
    /// route reads it again from the note, and `identity(of:note:)` keys the usage index's class
    /// children by it. Until index version 69 the pipeline kept a copy of its own, and the two
    /// had parted: the pipeline read a series named `Central Decimal File 1910–1929` and this
    /// function did not, so ten notes of `frus1917-72PubDip` stored a class the usage index
    /// never counted.
    ///
    /// ## Two readings, the first that answers
    /// 1. **The comma scan**, `SourceNoteParser.decimalClassLocation(inCitation:)`, where the
    ///    parse is central-files-shaped: `.centralFiles`, `.cfpfFile`, and a `.naraCollection`
    ///    whose parsed series names the central files (`ParsedSourceNote.seriesNamesCentralFiles`).
    /// 2. **The form rule**, `centralFilesReading(parsed:note:)`, where the scan was not offered
    ///    the note or found no class in it (index version 69):
    ///    - a reading by class key is that key. The scan never ran for it because the parsed
    ///      series is not the central files' name: `RG 59, Records of the Department of State,
    ///      Central Files 1964–66, POL 15-1 IRAQ` parses with the record group's own name as its
    ///      series. 173 Subject-Numeric notes, measured on a full index at version 68;
    ///    - a Subject-Numeric reading by designation gives its designation to the class grammar,
    ///      cut at the item slash as the scan cuts a segment. The scan reads comma segments, and
    ///      a classification can follow the designation with no full stop (`Central Files, POL
    ///      26-1 S VIET Top Secret.`), so the segment was never a class. 112 notes.
    ///
    /// The second reading keeps the form rule's own gates: record group 59, no lot, and for a
    /// citation worded through the National Archives an anchor behind a clean lead.
    ///
    /// **The Commission's own file stores none** (RG 256, L72, decision 341): its class is the American Commission's
    /// scheme, which Sources & Archives and an Archives Visit read from the note's number, and every reader of this
    /// column takes a class for the Department's file. Its notes printed `Paris Peace Conf. 184.01102/146` gave the scan
    /// no class at a segment's head; one printed with a comma after *Conf* (`frus1919Parisv02` d436, `Paris Peace Conf,
    /// 861.77/4`), which the parser takes as RG 256 since index version 77, gave it the class after the comma.
    ///
    /// - Parameters:
    ///   - parsed: The note's parse.
    ///   - note: The note.
    ///   - volumeYear: The year of the volume the note is printed in
    ///     (`SourceNoteParser.volumeYear(ofVolumeId:)`), by which the comma scan reads a labelled three-digit class from
    ///     the volumes of 1912 (index version 77), or `nil`, which reads none, as before.
    public static func centralFilesClass(parsed: ParsedSourceNote, note: String, volumeYear: Int? = nil) -> String? {
        switch parsed {
        case .centralFiles(let recordGroup, _) where recordGroup == "RG-256":
            return nil
        case .centralFiles, .cfpfFile:
            if let scanned = SourceNoteParser.decimalClassLocation(inCitation: note, volumeYear: volumeYear) {
                return scanned
            }
        case .naraCollection(_, let series, _, _):
            if let series, ParsedSourceNote.seriesNamesCentralFiles(series),
               let scanned = SourceNoteParser.decimalClassLocation(inCitation: note, volumeYear: volumeYear) {
                return scanned
            }
        default:
            return nil
        }
        guard let reading = centralFilesReading(parsed: parsed, note: note) else { return nil }
        switch reading.evidence {
        case .classKey:
            return SourceNoteParser.decimalClassLocation(inCitation: note, volumeYear: volumeYear)
        case .designation:
            guard reading.form == .subjectNumeric, let designation = reading.designation else { return nil }
            return SourceNoteParser.classKey(ofDesignation: designation)
                ?? SourceNoteParser.primarySubjectClassKey(ofDesignation: designation)
        case .block:
            return nil
        }
    }

    /// The Numerical File case a central file's number names, or `nil` (L72, the owner's answer of 2026-11-29, "Take
    /// L72's picks", D): from 1906 to 1910 the Department filed by case, and the volumes of 1907 to 1911 cite a document
    /// by its case and item, `File No. 4478/1.` → `4478`, `1271` → `1271`, `774/309 A` → `774`. A case number is not a
    /// class and is never stored as one: Sources & Archives and an Archives Visit group a volume's documents by it.
    ///
    /// - Parameters:
    ///   - number: The note's file number, as `document_sources.series_name` stores it.
    ///   - volumeYear: The year of the volume the note is printed in; a number of another volume names no case.
    /// - Returns: The case, or `nil`.
    public static func numericalFileCase(ofFileNumber number: String, volumeYear: Int?) -> String? {
        guard let volumeYear, (1906...1911).contains(volumeYear) else { return nil }
        let trimmed = number.trimmingCharacters(in: .whitespaces)
        guard let match = numericalCaseRegex?.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let range = Range(match.range(at: 1), in: trimmed) else { return nil }
        return String(trimmed[range])
    }

    /// A case number of up to five digits, a letter after it or none, then its item or nothing.
    private static let numericalCaseRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:No\.\s*)?(\d{1,5})[A-Z]?(?:\s*/.*)?\.?$"#, options: [])

    /// What an Archival Neighbors list for a document source note is matched on, in a short
    /// readable form, or `nil` when the neighbour query has no key for the note.
    ///
    /// The class the citation gives where `IndexingPipeline.relatedDocuments(for:)` matches on it
    /// (`matchesOnClass(parsed:note:)`); else the parse's own key
    /// (`ParsedSourceNote.archivalNeighborKey`). The pipeline's basis and both Source Explorer
    /// views' "Matching archival source" line read this, so a note worded `RG 59, Records of the
    /// Department of State, Central Files 1964–66, POL 15-1 IRAQ` is never described by the
    /// record group's name while it is matched on its file (index version 69).
    public static func archivalNeighborBasis(parsed: ParsedSourceNote, note: String) -> String? {
        matchesOnClass(parsed: parsed, note: note) ?? parsed.archivalNeighborKey
    }

    /// The class key an Archival Neighbors list for this note is matched on, or `nil` when the
    /// neighbour query matches the note some other way or not at all (index version 69).
    ///
    /// Two cases, the ones `IndexingPipeline.relatedDocuments(for:)` takes before any other for
    /// their parse:
    /// - a no-lot collection worded through the National Archives whose citation gives a class,
    ///   decimal or Subject-Numeric;
    /// - a citation worded through the Department, or parsed as the Central Foreign Policy File,
    ///   that gives a Subject-Numeric class. A decimal number in that wording is matched on its
    ///   stored file number and its filing period (`relatedByDecimal`), not here.
    public static func matchesOnClass(parsed: ParsedSourceNote, note: String) -> String? {
        switch parsed {
        case .naraCollection(_, _, nil, _):
            return centralFilesClass(parsed: parsed, note: note)
        case .centralFiles, .cfpfFile:
            guard let classKey = centralFilesClass(parsed: parsed, note: note),
                  isSubjectNumericClass(classKey) else { return nil }
            return classKey
        default:
            return nil
        }
    }

    // MARK: - Central-files form (#1543)

    /// Leads of a Subject-Numeric designation that are an organization or agency file and no
    /// handbook category: NARA's hints leaflet gives `UN` as a designator, and the two handbooks
    /// file an international organization's papers under its own name. These seven are the leads
    /// `TripPacketExporter.isSubjectNumericDesignation` documents as organization files; the test
    /// below reads them beside `ParsedSourceNote.subjectNumericCategories`.
    public static let subjectNumericOrganizationLeads: Set<String> = [
        "AID", "UN", "NATO", "SEATO", "CENTO", "EEC", "OECD",
    ]

    /// The form of an RG 59 central-files citation, with what decided it and the file designation
    /// it gives, or `nil` when the citation is not one this rule reads or gives no evidence
    /// (#1543).
    ///
    /// NARA names five eras of the Department's central files, and the name does not separate
    /// them: its catalog lists "Central Foreign Policy File" as another title of the
    /// Subject-Numeric series and "Central Files" as another title of the decimal series. Only the
    /// citation's form does, so this reads the form and never the document's year.
    ///
    /// ## Gate
    /// - `.centralFiles` in record group 59. No anchor is needed, and the stored identifier is
    ///   tested before the segments.
    /// - `.naraCollection` in record group 59 with no lot, whose citation sentence has an anchor
    ///   (a segment naming the central files, see `centralFilesAnchor(in:)`) behind a clean lead:
    ///   every segment before the anchor is a holder or record-group phrase. A library-, lot- or
    ///   office-led note whose remark names the central files is refused here.
    /// - `.cfpfFile` with an anchor behind a clean lead, whose citation sentence has neither a lot
    ///   nor a film form. This case answers `.subjectNumeric` or `nil`, never `.decimal`.
    ///
    /// ## Evidence, the first that applies
    /// 1. `SourceNoteParser.decimalClassLocation(inCitation:)` returns a class key: letter-led is
    ///    Subject-Numeric, digit-led is decimal.
    /// 2. The stored identifier, or a candidate after the anchor, opens with a Subject-Numeric
    ///    lead (`subjectNumericLead(ofCandidate:)`).
    /// 3. The anchor segment or the one after it prints a block of years inside 1964–1973, and no
    ///    later segment opens with `Entry`, `Records of` or `Lot`. A single year never decides.
    ///
    /// A `.centralFiles` note with no evidence gets `nil`, and its callers keep it where it was.
    public static func centralFilesReading(parsed: ParsedSourceNote,
                                           note: String) -> CentralFilesReading? {
        // The parse's own gates first, so a lot, a library or an unparsed note — most of the
        // corpus after 1955 — leaves before its citation sentence is tokenized.
        var identifier: String?
        var isForeignPolicyFile = false
        let needsAnchor: Bool
        switch parsed {
        case .centralFiles(let recordGroup, let fileIdentifier):
            guard recordGroup == "RG-59" || recordGroup == "59" else { return nil }
            identifier = fileIdentifier
            needsAnchor = false
        case .naraCollection(let recordGroup, _, let lotFile, _):
            guard recordGroup == "59", lotFile == nil else { return nil }
            needsAnchor = true
        case .cfpfFile:
            isForeignPolicyFile = true
            needsAnchor = true
        default:
            return nil
        }
        let segs = segments(ofCitation: note)
        let anchor = centralFilesAnchor(in: segs)
        if needsAnchor {
            guard let anchor, hasCleanLead(segs, before: anchor.index) else { return nil }
        }
        if isForeignPolicyFile {
            let scope = SourceNoteParser.citationSentence(of: note)
            guard !matches(filmFormRegex, scope),
                  SourceNoteParser.firstLotReference(in: scope) == nil else { return nil }
        }

        let candidates = anchor.map { centralFilesCandidates(segs, anchor: $0) } ?? []

        // 1. The class key.
        if let classKey = SourceNoteParser.decimalClassLocation(inCitation: note) {
            if isSubjectNumericClass(classKey) {
                return CentralFilesReading(form: .subjectNumeric, evidence: .classKey,
                                           designation: identifier ?? classKey, lead: nil)
            }
            guard !isForeignPolicyFile else { return nil }
            return CentralFilesReading(
                form: .decimal, evidence: .classKey,
                designation: identifier ?? candidates.lazy
                    .map(droppingTrailingStops)
                    .first { $0.first?.isNumber == true },
                lead: nil)
        }

        // 2. A Subject-Numeric lead.
        if let identifier, let lead = subjectNumericLead(ofCandidate: identifier) {
            return CentralFilesReading(form: .subjectNumeric, evidence: .designation,
                                       designation: identifier, lead: lead)
        }
        for candidate in candidates {
            if let lead = subjectNumericLead(ofCandidate: candidate) {
                return CentralFilesReading(
                    form: .subjectNumeric, evidence: .designation,
                    designation: identifier ?? designation(fromCandidate: candidate), lead: lead)
            }
        }

        // 3. A block of years.
        if let anchor {
            let near = segs[anchor.index...].prefix(2).joined(separator: ", ")
            if matches(subjectNumericBlockRegex, near),
               !segs[(anchor.index + 1)...].contains(where: { matches(officeFileLeadRegex, $0) }) {
                return CentralFilesReading(form: .subjectNumeric, evidence: .block,
                                           designation: identifier, lead: nil)
            }
        }
        return nil
    }

    /// The form of an RG 59 central-files citation — a decimal file number or a Subject-Numeric
    /// file designation — or `nil` (#1543). See `centralFilesReading(parsed:note:)` for the rule.
    public static func centralFilesForm(parsed: ParsedSourceNote, note: String) -> CentralFilesForm? {
        centralFilesReading(parsed: parsed, note: note)?.form
    }

    /// Whether a note cites the Subject-Numeric File of February 1963–1973, in either wording:
    /// `Department of State, Central Files, POL 27 VIET S` or `National Archives, RG 59, Central
    /// Files 1964–66, POL 27 VIET S` (#1543).
    public static func isSubjectNumericCitation(parsed: ParsedSourceNote, note: String) -> Bool {
        centralFilesForm(parsed: parsed, note: note) == .subjectNumeric
    }

    /// The file designation a central-files citation gives, as one string: `POL 27 VIET S`,
    /// `AID (US) INDIA`, or `399.731/7–2561` for a decimal number cited through the National
    /// Archives (#1543). `nil` for a citation that gives only its block of years, and for one
    /// `centralFilesReading(parsed:note:)` does not read.
    ///
    /// The stored `.centralFiles` identifier wins when the parse kept one; else the class key;
    /// else the first candidate that opened with a Subject-Numeric lead, taken after a `": "`,
    /// cut at the first `;`, with a trailing classification marking and trailing stops removed.
    public static func centralFileDesignation(parsed: ParsedSourceNote, note: String) -> String? {
        centralFilesReading(parsed: parsed, note: note)?.designation
    }

    /// The block of years a central-files citation prints, when it is one of NARA's three
    /// Subject-Numeric blocks — `1964–66`, `1967–69` or `1970–73`, returned in that spelling
    /// whether the note prints two digits or four for the closing year — or `nil` (#1543).
    ///
    /// Read from the anchor segment and the one after it, where rule 3 of
    /// `centralFilesReading(parsed:note:)` reads its range. Any other printed range is no block:
    /// the corpus prints `Central Files 1960–63` over 70 Subject-Numeric files of 1963 and
    /// `Central Files 1964–67` over 4, and NARA has no block of either name. NARA's fourth
    /// segment, February–December 1963, is one year and is never printed as a range, so a caller
    /// places a file in it by the document's date.
    public static func printedSubjectNumericBlock(inCitation note: String) -> String? {
        let segs = segments(ofCitation: note)
        guard let anchor = centralFilesAnchor(in: segs), let regex = naraBlockRegex else { return nil }
        let near = segs[anchor.index...].prefix(2).joined(separator: ", ")
        guard let match = regex.firstMatch(in: near, range: NSRange(near.startIndex..., in: near)),
              let first = Range(match.range(at: 1), in: near),
              let last = Range(match.range(at: 2), in: near) else { return nil }
        switch (String(near[first]), String(near[last])) {
        case ("64", "66"): return "1964–66"
        case ("67", "69"): return "1967–69"
        case ("70", "73"): return "1970–73"
        default: return nil
        }
    }

    /// The Subject-Numeric lead a candidate opens with, upper-cased (`POL`, `AID`, `NATO`), or
    /// `nil`.
    ///
    /// The candidate is read after a `": "` and without its trailing stops. It must open with one
    /// to six letters followed by the end, whitespace, `(`, `/`, a hyphen or dash, or a digit. The
    /// letters are all capitals, or three or four letters in title case (`Pol`, `Def`, `Inco`,
    /// the corpus's 23 title-case designations), and upper-cased they are a handbook category
    /// (`ParsedSourceNote.subjectNumericCategories`) or an organization lead
    /// (`subjectNumericOrganizationLeads`). A five-letter title-case word is refused, so
    /// `Inter-American Affairs` is not read as the category `INTER`.
    public static func subjectNumericLead(ofCandidate candidate: String) -> String? {
        let text = droppingTrailingStops(afterColon(candidate))
        guard let regex = leadTokenRegex,
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        let token = String(text[range])
        let upper = token.uppercased()
        let isCapitals = token == upper
        let isTitleCase = (3...4).contains(token.count) && token.first?.isUppercase == true
            && token.dropFirst().allSatisfy(\.isLowercase)
        guard isCapitals || isTitleCase else { return nil }
        guard ParsedSourceNote.subjectNumericCategories.contains(upper)
                || subjectNumericOrganizationLeads.contains(upper) else { return nil }
        return upper
    }

    /// The first segment of a citation sentence that names the central files, with its text once
    /// leading `Source:` labels and a leading `RG 59` are dropped, or `nil`.
    ///
    /// A segment is the anchor when that text passes `isCentralFilesSegment(_:)`, begins with the
    /// singular `Central File`, `Central Foreign Policy File` or `Central Decimal File`, begins
    /// with `Decimal File`, or is exactly `CF`.
    static func centralFilesAnchor(in segments: [String]) -> (index: Int, text: String)? {
        for (index, segment) in segments.enumerated() {
            let text = removingPrefix(rg59PrefixRegex, from: bare(segment))
            if isCentralFilesSegment(text) || matches(singularAnchorRegex, text)
                || matches(decimalFileAnchorRegex, text) || text == "CF" {
                return (index, text)
            }
        }
        return nil
    }

    /// Whether every segment before `anchorIndex` is a holder or record-group phrase: the
    /// National Archives, NARA, the Department of State, DOS, the Records or General Records of
    /// the Department of State, each optionally followed by `RG 59` with no comma, or `RG 59`
    /// alone. An anchor at index 0 has a clean lead.
    static func hasCleanLead(_ segments: [String], before anchorIndex: Int) -> Bool {
        segments[..<anchorIndex].allSatisfy { matches(holderLeadRegex, bare($0)) }
    }

    /// The segments a designation is looked for in, in order: the anchor's own tail (what follows
    /// the series words, an optional range of years and any `,` or `:`) when it is not empty, then
    /// each later segment that is not only a range of years.
    static func centralFilesCandidates(_ segments: [String],
                                       anchor: (index: Int, text: String)) -> [String] {
        var candidates: [String] = []
        if anchor.text != "CF", let regex = anchorHeadRegex,
           let match = regex.firstMatch(in: anchor.text,
                                        range: NSRange(anchor.text.startIndex..., in: anchor.text)),
           let range = Range(match.range, in: anchor.text) {
            let tail = anchor.text[range.upperBound...].trimmingCharacters(in: .whitespaces)
            if !tail.isEmpty { candidates.append(tail) }
        }
        for segment in segments[(anchor.index + 1)...] {
            let trimmed = segment.trimmingCharacters(in: CharacterSet(charactersIn: " ."))
            if !matches(yearRangeOnlyRegex, trimmed) { candidates.append(segment) }
        }
        return candidates
    }

    /// A segment without its leading `Source:` labels (the corpus doubles the label in places).
    private static func bare(_ segment: String) -> String {
        removingPrefix(sourceLabelRegex, from: segment.trimmingCharacters(in: .whitespaces))
    }

    /// `text` after its first `": "`, or `text` itself when it has none.
    private static func afterColon(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard let colon = trimmed.range(of: ": ") else { return trimmed }
        return String(trimmed[colon.upperBound...])
    }

    /// `text` without trailing full stops and spaces.
    private static func droppingTrailingStops(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespaces)
        while result.hasSuffix(".") || result.hasSuffix(" ") { result.removeLast() }
        return result
    }

    /// The designation a candidate carries: read after a `": "`, cut at the first `;`, without a
    /// trailing classification marking and without trailing stops.
    private static func designation(fromCandidate candidate: String) -> String? {
        var text = afterColon(candidate)
        if let semicolon = text.firstIndex(of: ";") { text = String(text[..<semicolon]) }
        text = droppingTrailingStops(text)
        if let regex = trailingClassificationRegex,
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range, in: text) {
            text = droppingTrailingStops(String(text[..<range.lowerBound]))
        }
        return text.isEmpty ? nil : text
    }

    private static func matches(_ regex: NSRegularExpression?, _ text: String) -> Bool {
        guard let regex else { return false }
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    private static func removingPrefix(_ regex: NSRegularExpression?, from text: String) -> String {
        guard let regex,
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range, in: text) else { return text }
        return String(text[range.upperBound...])
    }

    private static let sourceLabelRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Source:\s*)+"#)

    private static let rg59PrefixRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:RG[\s-]?59|Record Group 59)\s+"#, options: .caseInsensitive)

    private static let holderLeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:(?:National Archives(?: and Records Administration)?|NARA|Department of State|DOS|(?:General )?Records of the Department of State)(?:\s+(?:RG[\s-]?59|Record Group 59))?|RG[\s-]?59|Record Group 59)$"#,
        options: .caseInsensitive)

    private static let singularAnchorRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^Central\s+(?:Foreign\s+Policy\s+|Decimal\s+)?File\b"#, options: .caseInsensitive)

    private static let decimalFileAnchorRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^Decimal\s+Files?\b"#, options: .caseInsensitive)

    /// The anchor's series words, an optional range of years, and the punctuation after them.
    private static let anchorHeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:(?:(?:Decimal\s+and\s+)?Subject-Numeric\s+(?:Indexed\s+)?)?Central\s+(?:Foreign\s+Policy\s+|Decimal\s+)?|Decimal\s+)Files?\s*[,:]?\s*(?:(?:19)?\d{2,4}\s?[–—-]\s?(?:19)?\d{2,4})?[\s:,]*"#,
        options: .caseInsensitive)

    private static let yearRangeOnlyRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:19)?\d{2,4}\s?[–—-]\s?(?:19)?\d{2,4}$"#)

    private static let leadTokenRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^([A-Za-z]{1,6})(?=$|[\s(/\-–—]|\d)"#)

    /// The Central Foreign Policy File's own forms: a film number (`P840114–1808`,
    /// `P–860122–0281`, `D 750010–1075`; `SourceNoteParser.filmNumberPattern`, which the parser
    /// reads one by), a stated absence of one, the electronic telegrams, a reel, or the
    /// Department's STARS record numbers.
    private static let filmFormRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b\#(SourceNoteParser.filmNumberPattern)\b|\[?no (?:film|N|reel) number|Electronic Telegrams|\b[PDN]-?Reel|\breel #|STARS"#,
        options: .caseInsensitive)

    /// A range of years with both ends in 1964…1973 — NARA's blocks are 1964–66, 1967–69 and
    /// 1970–73, and the corpus prints a few others (`1964–67`).
    private static let subjectNumericBlockRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<!\d)19(?:6[4-9]|7[0-3])\s?[–—-]\s?(?:19)?(?:6[4-9]|7[0-3])(?!\d)"#)

    /// A range of years opening in 1964, 1967 or 1970 and closing in 1966, 1969 or 1973, in two
    /// digits or four; the caller checks the two ends are one block's.
    private static let naraBlockRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<!\d)19(64|67|70)\s?[–—-]\s?(?:19)?(66|69|73)(?!\d)"#)

    /// A segment that names an office's or a lot's records under the "Central Files" heading.
    private static let officeFileLeadRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"^(?:Entry\b|Records of\b|Lot\b)"#)

    private static let trailingClassificationRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\s+(?:Top Secret|Secret|Confidential|Unclassified|Limited Official Use|Official Use Only|No classification marking)$"#,
        options: .caseInsensitive)

    /// The record-group pattern both parsers use: `SourceNoteParser.rgRegex` and
    /// `FRUSDocumentParser.rgPat` are this literal string. Pinned by
    /// `CollectionKeyingRecordGroupTests` against the corpus's real heading texts.
    private static let namedRecordGroupRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bRG\s+(\d+\w*)\b|\bRecord Group\s+(\d+)\b"#, options: .caseInsensitive)

    /// The record group a row's **own text** names (`"Record Group 59, Records of the
    /// Department of State"` → `"59"`), or `nil` when it names none.
    ///
    /// The front-matter outline stores an **inherited** record group on every descendant of a
    /// record-group heading, so `volume_sources.record_group` cannot distinguish a row that *is*
    /// a record group from one that merely sits beneath one. This is that distinction: a row
    /// earns a whole-record-group catalogue link only by naming the record group itself.
    ///
    /// Without it, `frus1961-63v25`'s "USIA Historical Collection" — nested under the heading
    /// "Lot Files … Record Group 59" exactly as the published volume nests it — inherited RG 59
    /// and linked to *General Records of the Department of State*. USIA's records are **RG 306**,
    /// which the same volume names correctly a few rows further down.
    public static func recordGroupNamedIn(_ text: String) -> String? {
        guard let regex = namedRecordGroupRegex else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: ns) else { return nil }
        for group in 1...2 where match.range(at: group).location != NSNotFound {
            if let r = Range(match.range(at: group), in: text) { return String(text[r]) }
        }
        return nil
    }

    /// Strips the `RG-` prefix the parser writes (`"RG-59"` → `"59"`), matching the
    /// bare record-group numbers front matter stores.
    public static func bareRG(_ rg: String?) -> String? {
        guard let rg else { return nil }
        let bare = rg.replacingOccurrences(of: #"^RG[\s\-]*"#, with: "",
                                           options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: .whitespaces)
        return bare.isEmpty ? nil : bare
    }

    // MARK: - Front-matter repository headings

    /// Whether a front-matter Sources item is a **repository heading** — a row that names a
    /// custodian or a record group rather than a collection, and so scopes the rows under it
    /// (#1466).
    ///
    /// The test the generator's `ReferenceBuilder.isStructural` has always applied, lifted here so
    /// the app's `SourcesParserDelegate` and both generator walks decide it identically: no lot
    /// number, and either a record group named anywhere (`Record Group 59, General Records of the
    /// Department of State`) or a repository named in the **first comma segment**
    /// (`Dwight D. Eisenhower Library, Abilene, Kansas`, `Princeton University Library, Princeton,
    /// New Jersey`). A collection that merely mentions a repository later (`Ball Papers, Johnson
    /// Library`) is not a heading.
    ///
    /// It matters most where the heading has **no nested list**: frus1952-54v12p1 prints the
    /// Eisenhower Library as an `<item>` of its own and its collections as the items after it, so
    /// a rule that looked only at ancestors left `Whitman File` with no repository and the
    /// authority shipped a second, repository-less Whitman File.
    ///
    /// - Parameter text: The item's own text, whitespace-collapsed.
    public static func isRepositoryHeading(_ text: String) -> Bool {
        guard SourceNoteParser.firstLotReference(in: text) == nil else { return false }
        if recordGroupNamedIn(text) != nil { return true }
        let first = text.components(separatedBy: ", ").first?
            .trimmingCharacters(in: .whitespaces) ?? text
        if repositoryKeywords.contains(where: {
            first.range(of: $0, options: .caseInsensitive) != nil
        }) {
            return true
        }
        // Full-name library headings the keyword list misses ("Gerald R. Ford Presidential
        // Library", "Princeton University Library") — the ones `canonicalRepository` bridges.
        return first.range(of: "Librar", options: .caseInsensitive) != nil
            && canonicalRepository(first) != first
    }

    /// One item of a Sources outline as the sibling-heading rule reads it (#1466): its own
    /// whitespace-collapsed text, the childless repository heading printed before it in its list,
    /// and — when its text OPENS with a `<hi>` (any `rend`), the corpus's typographic heading — the
    /// whitespace-collapsed text of that `<hi>`.
    public struct OutlineItemScope: Sendable, Equatable {
        /// The item's own text, whitespace-collapsed.
        public let text: String
        /// The childless repository heading in force when the item opened, if any.
        public let siblingHeading: String?
        /// The text of the `<hi>` the item's text opens with, or `nil` when it opens with none.
        public let styledLead: String?

        /// Memberwise initializer.
        public init(text: String, siblingHeading: String?, styledLead: String?) {
            self.text = text
            self.siblingHeading = siblingHeading
            self.styledLead = styledLead
        }

        /// Whether the item is printed as a heading — its text opens with `<hi>`.
        public var startsStyled: Bool { styledLead != nil }

        /// The heading this item opens for the items after it, when it is childless: its styled
        /// lead, when that lead names a repository or record group (`isRepositoryHeading`).
        ///
        /// The LEAD, not the whole row: frus1964-68v06 prints `<hi>Central Files.</hi> See National
        /// Archives and Records Administration below.`, whose first segment names the National
        /// Archives in a cross-reference, and read whole it opened a scope that refiled that list's
        /// State lots under the National Archives.
        public var openedHeading: String? {
            guard let styledLead, isRepositoryHeading(styledLead) else { return nil }
            return styledLead
        }

        /// Whether the sibling heading reaches this item. A heading never takes one — neither a row
        /// printed as a heading (`National Security Council`) nor a row the heading test reads as a
        /// repository or record group.
        public var takesSiblingHeading: Bool {
            siblingHeading != nil && styledLead == nil && !isRepositoryHeading(text)
        }
    }

    /// The texts a closing Sources item inherits from, outermost first — the `ancestorTexts` the
    /// app's `makeItemEntry` and the generator's `makeItemRow` walk innermost-first (#1466).
    ///
    /// Each open ancestor contributes the sibling heading it took (see
    /// `OutlineItemScope.takesSiblingHeading`) and then its own text; the closing item's own
    /// sibling heading comes last, so the nearest scope is read first. Shared so the app's
    /// `volume_sources` rows and the authority generator's rows inherit identically.
    ///
    /// - Parameters:
    ///   - open: The open ancestor items, outermost first.
    ///   - closing: The item closing now.
    public static func scopeTexts(open: [OutlineItemScope], closing: OutlineItemScope) -> [String] {
        var texts: [String] = []
        for ancestor in open {
            if ancestor.takesSiblingHeading, let heading = ancestor.siblingHeading {
                texts.append(heading)
            }
            texts.append(ancestor.text)
        }
        if closing.takesSiblingHeading, let heading = closing.siblingHeading {
            texts.append(heading)
        }
        return texts
    }

    /// The sibling heading in force for the items after `closing` in the same list (#1466).
    ///
    /// Only a row **printed as a heading** — its text opens with `<hi>` — changes the scope:
    /// - childless, with a styled lead naming a repository or record group, it opens one
    ///   (frus1952-54v12p1's italic `Dwight D. Eisenhower Library, Abilene, Kansas`; the strong one
    ///   in frus1955-57v20 and frus1958-60v06);
    /// - with its own nested list, or with a lead naming no repository, it ends the scope.
    ///   Measured on the first cut, frus1964-68v26's `Johnson Library, Austin, Texas` otherwise
    ///   reached through the strong `National Security Council` and `Washington Federal Records
    ///   Center` headings after it and filed a Djakarta Embassy lot under the Johnson Library.
    ///
    /// A plain row never opens or ends one, even when its first segment names a repository: the
    /// repository test is a keyword match, and the first cut opened a scope at frus1964-68v20's
    /// class leaf `POL 15-1 US/NIXON: Head of State, … Pres.-elect Richard M. Nixon` and filed the
    /// five class leaves after it under the Nixon materials. Every rule here errs toward the
    /// attribution a row already had.
    ///
    /// - Parameters:
    ///   - closing: The item closing now.
    ///   - hadChildItems: Whether a child `<item>` opened inside it.
    ///   - current: The sibling heading in force before it closed.
    public static func siblingHeading(after closing: OutlineItemScope, hadChildItems: Bool,
                                      current: String?) -> String? {
        guard closing.startsStyled else { return current }
        return hadChildItems ? nil : closing.openedHeading
    }

    /// The `type` / `xml:id` values of the front-matter apparatus lists that are not sources.
    private static let apparatusDivisionNames: Set<String> = [
        "terms", "persons", "listofabbreviations",
    ]

    /// Whether a `<div>` met INSIDE a Sources division is a persons or abbreviations list rather
    /// than part of the list of sources (#1469): `subtype="index"`, or a `type` or `xml:id` of
    /// `terms`, `persons` or `listofabbreviations`.
    ///
    /// frus1955-57v13's sources division does not close before its List of Abbreviations and List of
    /// Persons (both `<div type="section" subtype="index">`, `xml:id` `terms` and `persons`), and
    /// frus1964-68v06 nests the same two lists after its Published Sources heading. Every Sources
    /// parser read their entries as collections — 309 authority records were people and
    /// abbreviations. Shared so the app's `SourcesParserDelegate` and the two generator extractors
    /// skip exactly the same divisions. frus1964-68v06's nested covert-actions note
    /// (`subtype="note-on-covert-actions"`) is deliberately NOT apparatus: the parsers keep it.
    ///
    /// - Parameter attributes: The division's attributes as `XMLParser` reports them.
    public static func isApparatusDivision(_ attributes: [String: String]) -> Bool {
        if attributes["subtype"]?.lowercased() == "index" { return true }
        return [attributes["type"], attributes["xml:id"]].contains {
            $0.map { apparatusDivisionNames.contains($0.lowercased()) } ?? false
        }
    }

    // MARK: - The text of a Sources division's rows

    /// What a tag leaves in a row's text when its element begins no line on the page: a vertical tab, which ``printedRow(_:)``
    /// takes out again. XML 1.0 allows that character nowhere in a file, so none of a volume's own text is taken for it. It is
    /// white space to Swift, so a row that holds nothing else still counts as empty.
    private static let inlineEdge: Character = "\u{B}"

    /// The elements of a Sources division that begin a line on the page, and the footnote, which the page prints apart.
    private static let lineElements: Set<String> = ["div", "head", "item", "label", "lb", "list", "note", "p"]

    /// What a reader of a Sources division adds to the open row's text at a tag, both where an element opens and where it
    /// closes: a space for an element that begins a line, and for any other the mark that ``printedRow(_:)`` reads.
    /// - Parameter element: The element's name.
    public static func rowEdge(of element: String) -> String {
        lineElements.contains(element) ? " " : String(inlineEdge)
    }

    /// The text of a row in a volume's list of sources, joined as the page prints it (the owner's answer 797, 2026-12-22).
    ///
    /// Tags cut a row's text up: `<gloss>INR</gloss>–<gloss>NIE</gloss>Files` (`frus1955-57v12`). The app's parser put nothing
    /// where a tag stands and read "INR–NIEFiles". The shared list's reader put a space at every tag and read "INR – NIE
    /// Files". `SourcesParserDelegate` (the app), `FrontMatterSourcesExtractor` (`collection-authority.json`) and
    /// `VolumeSourcesExtractor` (`volume-sources-index.json`) all read a row by this one rule now.
    ///
    /// **A tag that begins a line is a space** (``rowEdge(of:)``). **Any other tag adds nothing**, so "INR/GGI Files", "(NSDMs)"
    /// and "Nixonʼs" come out whole. But some files print two words against each other with only a tag between them, so a space
    /// stays at such a tag in three kinds of places:
    /// 1. between two words: "INR–NIE Files";
    /// 2. between a word and an opening parenthesis: "AID (AFP)" (`frus1964-68v31`);
    /// 3. between a colon, a semicolon, a comma, a period or a closing parenthesis, and a word: "OASD/ISA Files: FRC 64 A 2382"
    ///    (`frus1961-63v01`), "TOHAK/HAKTO; HAK Trip" (`frus1969-76v39`), "John McCone, CIA" (`frus1964-68v15`), "Taylor, Maxwell
    ///    D. Swords and Plowshares" (`frus1961-63v08`), "AID 15 (US) POL" (`frus1969-76v29`).
    ///
    /// The word after the tag is two letters or digits, or a capital that stands alone before another ("POL S VIET"). So the "s"
    /// of "NSDMs" is no word, and neither is a possessive. And no space goes between two small letters, because a page can end
    /// inside a word (`char<pb/>acter`).
    ///
    /// - Parameter text: The row's characters, with ``rowEdge(of:)`` at each tag. A run of white space, such as a line's end in
    ///   the file and the next line's indentation, counts as one space.
    public static func printedRow(_ text: String) -> String {
        let pieces = text.split(whereSeparator: \.isWhitespace)
        guard var row = pieces.first.map(String.init) else { return "" }
        for (index, piece) in pieces.enumerated().dropFirst() {
            let before = pieces[index - 1]
            let isTagAlone = text[before.endIndex..<piece.startIndex].allSatisfy { $0 == inlineEdge }
            let next = index + 1 < pieces.count ? pieces[index + 1].first : nil
            if !isTagAlone || spaceStays(after: before.last, before: piece, then: next) { row += " " }
            row += piece
        }
        return row
    }

    /// Whether a space stays at a tag that begins no line: the three kinds of places in ``printedRow(_:)``.
    /// - Parameters:
    ///   - last: The character before the tag.
    ///   - piece: The characters after it, up to the next tag or space.
    ///   - next: The first character after that.
    private static func spaceStays(after last: Character?, before piece: Substring, then next: Character?) -> Bool {
        guard let last, let first = piece.first, !(last.isLowercase && first.isLowercase) else { return false }
        /// U+02BC, the apostrophe of a possessive, is a letter to Unicode.
        func isInAWord(_ character: Character) -> Bool {
            (character.isLetter || character.isNumber) && character != "\u{02BC}"
        }
        if first == "(" { return isInAWord(last) }
        guard isInAWord(last) || ":;,.)".contains(last), isInAWord(first) else { return false }
        if let second = piece.dropFirst().first { return isInAWord(second) }
        return ("A"..."Z").contains(first) && next.map { ("A"..."Z").contains($0) } == true
    }

    // MARK: - The published part of a Sources division

    /// One of the two headings a Sources division prints over the parts of its list (decision 1154).
    public enum SourcesHeading: Sendable, Equatable {
        /// `Published Sources`, or another wording of it: books, memoirs and documentary collections follow.
        case published
        /// `Unpublished Sources`: archival collections follow.
        case unpublished
    }

    /// The letter that may come before a Sources heading's words: `Part A. `, `B. `.
    private static let sourcesPartLetter = #"^(?:part [a-z][.:]? |[a-z]\. )?"#

    /// The published part's headings, lowercased. Most volumes print `Published Sources` or `Selected Published Sources`. The
    /// others are each one volume's: `Published References` (frus1945-50Intel), `Part B. Published Works` (frus1952-54v04),
    /// `B. Published Sources (with short titles in parentheses)` (frus1961-63v01), `Published Documentary Collections`
    /// (frus1964-68v27) and `Documentary Collections and Memoirs` (frus1969-76v40).
    private static let publishedSourcesRegex = try? NSRegularExpression(
        pattern: sourcesPartLetter
            + "(?:(?:selected )?published (?:sources|references|works|documentary collections)"
            + "|documentary collections and memoirs)"
            + #"(?: \([^()]*\))?$"#)

    /// The archival part's heading, lowercased.
    private static let unpublishedSourcesRegex = try? NSRegularExpression(
        pattern: sourcesPartLetter + "unpublished sources$")

    /// Which of the two headings a line of a Sources division is, or `nil` when it's neither.
    ///
    /// The whole line has to be the heading: a line over 60 characters is a paragraph that happens to use the words. A
    /// heading inside the published part (`Memoirs`, `Documentary Collections`) is neither, since it changes nothing.
    ///
    /// - Parameter line: The line's text, whitespace-collapsed.
    public static func sourcesHeading(_ line: String) -> SourcesHeading? {
        guard line.count <= 60 else { return nil }
        var words = line.lowercased()
        while words.hasSuffix(".") { words.removeLast() }
        words = words.trimmingCharacters(in: .whitespaces)
        let whole = NSRange(words.startIndex..., in: words)
        if publishedSourcesRegex?.firstMatch(in: words, range: whole) != nil { return .published }
        if unpublishedSourcesRegex?.firstMatch(in: words, range: whole) != nil { return .unpublished }
        return nil
    }

    /// Whether a Sources parser is inside the published part of the division it's reading (decision 1154).
    ///
    /// The rows of that part are books, not archival collections. 193 of the manifest's 553 volumes open it inside their
    /// Sources division, by a heading in one of four places (two more, frus1969-76v34 and v36, give it a division of its own):
    /// - a paragraph of the division, with the books after it: 185 volumes;
    /// - a paragraph inside an item, with the books after it in the same item: frus1977-80v04, whose items hold nothing else,
    ///   and frus1969-76ve12, frus1977-80v17p2 and v22, where the item is the last collection's;
    /// - an item, with the books in its own list: frus1969-76v18 and ve05p1, frus1981-88v11;
    /// - a paragraph with the books' list inside it: frus1969-76v07.
    ///
    /// The part lasts as long as what the heading heads: to the end of the division for a paragraph of the division, and to
    /// the end of the item for a heading inside one. `Unpublished Sources` ends it sooner, and so does a division inside the
    /// Sources division, as frus1964-68v06's note on covert actions is. Length never ends it: until index version 81 a
    /// paragraph over 200 characters did, and in five of the six volumes where that happened the paragraph was a book's
    /// citation or the part's own introduction, so the books after it were filed as collections or as notes on the sources.
    ///
    /// The app's `SourcesParserDelegate`, `CollectionAuthorityGeneratorCore.FrontMatterSourcesExtractor` and
    /// `VolumeSourcesIndexGeneratorCore.VolumeSourcesExtractor` each hold one and tell it the same things, so a book is a book
    /// in all three. An item is named by its place on the parser's stack of open items, 0 the outermost.
    public struct PublishedSourcesPart: Sendable, Equatable {

        /// What the part's heading heads.
        private enum Scope: Sendable, Equatable {
            /// The rest of the Sources division.
            case division
            /// The rest of one open item.
            case item(Int)
        }

        /// What the open part runs to the end of, or `nil` outside it.
        private var scope: Scope?

        /// A part that isn't open.
        public init() {}

        /// Whether a row that opens now is a published work.
        public var isOpen: Bool { scope != nil }

        /// Reads a line that may be a heading, and opens or ends the part by it.
        ///
        /// Ask it about a paragraph when the paragraph closes, and about a paragraph's or an item's own words when a list
        /// opens after them. A heading met inside a part already open leaves that part as wide as it was.
        ///
        /// - Parameters:
        ///   - line: The line's text, whitespace-collapsed.
        ///   - item: The innermost open item, or `nil` for a paragraph of the division.
        /// - Returns: The heading the line is, or `nil` when it's neither.
        @discardableResult
        public mutating func read(_ line: String, inItem item: Int?) -> SourcesHeading? {
            let heading = CollectionKeying.sourcesHeading(line)
            switch heading {
            case .published:
                if let item {
                    if scope == nil { scope = .item(item) }
                } else {
                    scope = .division
                }
            case .unpublished:
                scope = nil
            case nil:
                break
            }
            return heading
        }

        /// An item closed: a part that its heading opened ends with it.
        public mutating func itemClosed(_ item: Int) {
            if scope == .item(item) { scope = nil }
        }

        /// A division opened inside the Sources division: it's not part of the list.
        public mutating func divisionOpened() {
            scope = nil
        }
    }

    // MARK: - Level-1 identity of a front-matter row

    /// Derives the level-1 authority identity of a volume front-matter Sources item —
    /// the exact derivation the generator's `ReferenceBuilder.textualLevel1` clusters
    /// by (colon-split class leaves, the bare-class-leaf refusal, the central-files
    /// repository override), so a `volume_sources` row looks up the artifact record its
    /// corpus siblings merged into.
    ///
    /// - Parameters:
    ///   - text: The item's full display text (`entry_text`).
    ///   - repository: The row's repository (own or inherited), raw or canonical.
    ///   - lotFileNorm: The row's canonical compact lot key, when lot-keyed.
    ///   - decimalClass: The row's canonical class key, when it is a class leaf.
    /// - Returns: The identity, or `nil` when the row is not clusterable (a bare class
    ///   leaf with no enclosing collection, or a lead that fails the segment gate).
    public static func frontMatterIdentity(text: String, repository: String?,
                                           lotFileNorm: String?,
                                           decimalClass: String?) -> CollectionIdentity? {
        if let lotFileNorm {
            return CollectionIdentity(lotFileNorm: lotFileNorm,
                                      repository: canonicalRepository(repository))
        }
        var leadText = text
        var classChild: String? = nil
        if let cls = decimalClass {
            if let colon = text.firstIndex(of: ":") {
                leadText = String(text[..<colon]).trimmingCharacters(in: .whitespaces)
                classChild = cls
            } else if SourceNoteParser.decimalClassKey(text) != nil
                        || text.components(separatedBy: ",").first
                            .map({ SourceNoteParser.decimalClassKey($0) != nil }) == true {
                // A bare class leaf with no enclosing collection — not clusterable
                // at level 1 (conservative).
                return nil
            }
        }
        guard let segment = leadingMergeSegment(of: leadText) else { return nil }
        // Central-files override — see `isCentralFilesSegment` and
        // `centralFilesOverrideApplies(to:)` (provenance-independent: a
        // presidential-library row citing "Central Files…" keeps the library bucket,
        // matching the `.presidentialLibrary` note identity).
        let canonical = canonicalRepository(repository)
        let repo = isCentralFilesSegment(segment) && centralFilesOverrideApplies(to: canonical)
            ? "Department of State" : canonical
        return CollectionIdentity(repository: repo, leadingSegment: segment,
                                  decimalClass: classChild)
    }

    // MARK: - Level-1 identity of a parsed note

    /// Derives the level-1 authority identity of a parsed document source note — the
    /// exact derivation the generator's `ReferenceBuilder.reference(volumeId:note:parsed:)`
    /// clusters by, so app-side lookups and artifact keys agree by construction.
    ///
    /// Returns `nil` when the note carries no clusterable collection identity (foreign
    /// archives, previously-published citations, unrecognized notes, bare decimal notes
    /// with no central-files anchor segment, and series names that fail the segment gate).
    public static func identity(of parsed: ParsedSourceNote, note: String) -> CollectionIdentity? {
        switch parsed {
        case .lotFile(_, let lot, _):
            return CollectionIdentity(lotFileNorm: SourceNoteParser.lotFileNorm(lot),
                                      repository: "Department of State")
        case .naraCollection(_, let series, let lot, _):
            if let lot {
                return CollectionIdentity(lotFileNorm: SourceNoteParser.lotFileNorm(lot),
                                          repository: "Department of State")
            }
            let cls = centralFilesClass(parsed: parsed, note: note)
            guard let series, let segment = leadingMergeSegment(of: series) else { return nil }
            // Central-files override — see `isCentralFilesSegment`.
            let repo = isCentralFilesSegment(segment) ? "Department of State" : "National Archives"
            return CollectionIdentity(repository: repo, leadingSegment: segment,
                                      decimalClass: cls)
        case .presidentialLibrary(let library, let collection, _):
            // Secondary-copy gate — see `isLibraryRepositoryName`: when the parsed
            // library is really the note's non-library lead segment (a State-held
            // original with a library copy cited later), the note carries no
            // clusterable library identity (conservative).
            guard isLibraryRepositoryName(library),
                  let repo = canonicalRepository(library),
                  let segment = leadingMergeSegment(of: collection) else { return nil }
            return CollectionIdentity(repository: repo, leadingSegment: segment)
        case .centralFiles, .cfpfFile:
            guard let cls = centralFilesClass(parsed: parsed, note: note) else { return nil }
            // The anchor segment naming the central files is the level-1 collection;
            // a bare decimal note has none and is not clusterable (conservative).
            guard let anchor = centralFilesAnchorSegment(in: note) else { return nil }
            return CollectionIdentity(repository: "Department of State",
                                      leadingSegment: anchor, decimalClass: cls)
        case .namedFileSeries(let series, _):
            // A Department of State series (#1514) is named `Department of State, <series>`, and its
            // leading segment is the HOLDER: keyed on it, every Department series in the corpus would
            // be one collection called "Department of State". These notes keyed nothing while they
            // were central files with no class, so they key nothing now. Nor does a series the National
            // Archives holds (`National Archives, PROFS system`, the owner's answer 796), for the same reason.
            if let holder = SourceNoteParser.namedSeriesHolder(ofSeriesName: series),
               ["Department of State", "National Archives"].contains(holder) {
                return nil
            }
            guard let segment = leadingMergeSegment(of: series) else { return nil }
            return CollectionIdentity(leadingSegment: segment)
        case .ciaCollection:
            let segs = segments(ofCitation: note)
            guard let anchorIdx = segs.firstIndex(where: {
                $0.range(of: "Central Intelligence Agency", options: .caseInsensitive) != nil
                    || $0.range(of: #"^(?:Source:\s*)?CIA\b"#, options: .regularExpression) != nil
            }) else { return nil }
            guard let segment = segs.dropFirst(anchorIdx + 1).first(where: isSeriesSegment)
            else { return nil }
            return CollectionIdentity(repository: "Central Intelligence Agency",
                                      leadingSegment: segment)
        default:
            return nil
        }
    }
}

// MARK: - DecimalScheduleComposition

/// Whether a central-file class key composes under a State Department classification schedule
/// (#834) — class digit + country number, the filing system's own grammar.
///
/// ## Why this lives here and takes its vocabularies as arguments
/// Two callers need the identical answer and neither can own it. The generator
/// (`ExternalCitationIndexRunner`) reads the schedule out of `decimal-class-labels.json`; the app
/// (`DecimalClassLabelStore`) already holds it decoded. If each implemented the rule the two would
/// drift, and the failure would be silent in the worst way: the bundled artifact would count a
/// citation the indexed table refused, so Archival Analytics and the cross-reference graph would
/// disagree about the same footnote with nothing to show a reader why.
///
/// So the rule is here, in the module both compile against, and the **payload is injected** rather
/// than read — the pattern `WordCloudKit` uses for its lexicons for the same reason: `SourceNoteKit`
/// has no business loading a bundled JSON.
///
/// ## What it does NOT ask
/// Only the class digit and the country number. The subject suffix is not required, because the
/// shipped subject vocabulary covers classes 6 and 8 only and demanding one would reject every
/// well-formed key in the other seven classes.
///
/// **It is also not "`DecimalClassLabelTable.file(_:citedIn:)` has a name"**, which is a
/// narrower test: a name additionally needs years that a manual covers and a class the table can
/// name, so asking for one here would silently refuse classes 0, 1 and 5 of the 1910–49 schedule —
/// a mistake this comment exists to stop the next reader making.
///
/// Version history:
///   1.0 — Session 2026-08-20: #834 commit 3
public enum DecimalScheduleComposition {

    /// Whether `key` opens with a schedule class digit followed by a schedule country number.
    ///
    /// - Parameters:
    ///   - key: A class key as the shared grammar spells it (`763.72`, `851R.00`, `222`).
    ///   - classes: The schedule's class digits (`"0"..."9"`).
    ///   - countries: The schedule's country numbers, **lower-cased** by the caller.
    public static func composes(_ key: String,
                                classes: Set<String>, countries: Set<String>) -> Bool {
        let stem = key.split(separator: ".").first.map(String.init) ?? key
        guard let first = stem.first, classes.contains(String(first)) else { return false }
        let rest = stem.dropFirst().lowercased()
        // The longer match first: a country number may carry a letter suffix (`51r` is Algeria),
        // and testing two characters first would read `851R.00` as `51` — France — and attribute
        // an Algerian file to the wrong country.
        for length in [3, 2] where rest.count >= length {
            if countries.contains(String(rest.prefix(length))) { return true }
        }
        return false
    }
}

// MARK: - CollectionNameMarks

/// A collection's name in a sentence, without the mark its volume printed after it.
///
/// A volume's list of sources prints a mark of its own after many names. The authority held them as printed until row L171,
/// and 260 of its 3,977 names ended in one: 245 in a period, 12 in a colon and 3 in a comma (measured 2026-12-22). In a
/// sentence that mark meets the sentence's: "Rusk Files:, with 3 shared volumes", "ODDI Registry. shares the most volumes:
/// 3". A period that closes an abbreviation, as "Washington, D.C." does, is part of the name.
///
/// It sits beside the identity rules so that whatever reads or writes the authority can use one rule. No identity reads it.
/// `CollectionAuthorityGeneratorCore.AuthorityBuilder` writes each name by it, so in the bundled list only an abbreviation's
/// period is left, for a sentence that ends in the name to drop.
///
/// Version history:
///   1.0 — 2026-12-22: row L169
///   1.1 — 2026-12-22: row L171, the authority's own names are written by it (the owner's answer 746)
public enum CollectionNameMarks {

    /// The words that end in a period of their own, lower-cased, beside the initials ``closesAbbreviation(_:)`` reads.
    ///
    /// They're the ones the bundled names end in. `CollectionAuthorityStoreTests` fails when a name ends in another short
    /// word and a period, so that a new abbreviation is read and added here.
    static let abbreviations: Set<String> = ["dept", "ff", "jr"]

    /// The name without its last period, comma or colon, and with no space at its end.
    ///
    /// - Parameters:
    ///   - name: A collection's name, as the authority holds it.
    ///   - endsSentence: Whether the sentence's own period comes next. An abbreviation's period goes too then, since one
    ///     period does for both: "…cite both this and … Washington, D.C. In those volumes…".
    /// - Returns: The name as the sentence prints it.
    public static func inSentence(_ name: String, endsSentence: Bool = false) -> String {
        var text = Substring(name)
        while text.last?.isWhitespace == true { text.removeLast() }
        guard let mark = text.last, ".,:".contains(mark),
              mark != "." || endsSentence || !closesAbbreviation(text) else { return String(text) }
        text.removeLast()
        // Two names print a space before their period.
        while text.last?.isWhitespace == true { text.removeLast() }
        return String(text)
    }

    /// Whether the period that ends `text` closes an abbreviation: initials ("U.S.", "D. C."), or one of
    /// ``abbreviations``, which can follow a number ("1975ff.").
    ///
    /// An initial alone counts only after another, so "Box A." ends in the list's period.
    static func closesAbbreviation(_ text: Substring) -> Bool {
        let words = text.split(whereSeparator: \.isWhitespace)
        guard let last = words.last?.dropLast() else { return false }
        let parts = last.split(separator: ".", omittingEmptySubsequences: false)
        if parts.allSatisfy({ $0.count == 1 && $0.allSatisfy(\.isLetter) }) {
            guard parts.count == 1 else { return true }
            guard let before = words.dropLast().last else { return false }
            return before.count == 2 && before.last == "." && before.first?.isLetter == true
        }
        return abbreviations.contains(last.drop(while: \.isNumber).lowercased())
    }
}
