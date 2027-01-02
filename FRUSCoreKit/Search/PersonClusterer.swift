// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - PersonClusterInput

/// One per-volume person record fed to the clusterer.
///
/// `listStartYear`/`listEndYear` come from the persons-list text (Phase 1); `mentionStartYear`/
/// `mentionEndYear` are derived from the dates of the body documents that mention this record.
/// The record's span in the rollup runs from the earliest to the latest of all four (#1370); the
/// clusterer's era guardrail reads the list's years first and the mentions only without them
/// (`eraStartYear`), because a document can mention someone long after their time.
public struct PersonClusterInput: Sendable {
    /// The volume the record belongs to.
    public let volumeId: String
    /// The per-volume TEI `ref` (xml:id) of the record.
    public let ref: String
    /// The display name as it appears in the volume's persons list ("Surname, Given M.").
    public let name: String
    /// Full biographical/description text (Phase 1). Carried for rollup aggregation; not used by
    /// the clustering decision.
    public let description: String?
    /// Optional role/title text (Phase 1).
    public let role: String?
    /// Active-range start year from the persons list, if any.
    public let listStartYear: Int?
    /// Active-range end year from the persons list, if any.
    public let listEndYear: Int?
    /// Earliest year of a dated body document that mentions this record, if any. Front matter is
    /// not counted: a preface is dated when the volume was prepared (#1370).
    public let mentionStartYear: Int?
    /// Latest year of a dated body document that mentions this record, if any.
    public let mentionEndYear: Int?
    /// Authoritative canonical id from the bundled crosswalk (Phase 5), if this `(volume, ref)` is
    /// covered. Records sharing an id are force-merged; records with *different* ids are never
    /// merged (the authority both heals fragmentation and prevents same-name conflation).
    public let authorityId: Int?
    /// Number of documents mentioning this `(volume, ref)` record. Not a clustering signal —
    /// used by the rollup consolidation (v8) to pick a cluster's canonical authority id by
    /// majority-of-mentions instead of input order, and by ``PersonLine`` (v16) as the weight of
    /// the record's vote.
    public let mentionCount: Int
    /// Whether the bundled authority index lists this record as belonging to no reconciled person
    /// (`PersonAuthorityIndex.standsApart(volumeId:ref:)`, rollup v13): an entry the generator's
    /// corrections hold apart from the person one of its sources wrongly gave it to, and that no
    /// registry record could be shown to be. The clusterer never joins it, or what it has joined, to
    /// a covered component. Read only when `authorityId` is `nil`.
    public let standsApart: Bool

    public init(volumeId: String, ref: String, name: String, description: String? = nil,
                role: String? = nil, listStartYear: Int? = nil, listEndYear: Int? = nil,
                mentionStartYear: Int? = nil, mentionEndYear: Int? = nil, authorityId: Int? = nil,
                mentionCount: Int = 0, standsApart: Bool = false) {
        self.volumeId = volumeId
        self.ref = ref
        self.name = name
        self.description = description
        self.role = role
        self.authorityId = authorityId
        self.listStartYear = listStartYear
        self.listEndYear = listEndYear
        self.mentionStartYear = mentionStartYear
        self.mentionEndYear = mentionEndYear
        self.mentionCount = mentionCount
        self.standsApart = standsApart
    }

    /// Effective start year, for the rollup's active span: the EARLIEST of every year this record
    /// carries — its list start and end and its mention start and end. The clusterer's era
    /// guardrail reads `eraStartYear` instead.
    ///
    /// #1370: the two ends used to come from different sources, the start from the list
    /// (`listStartYear ?? mentionStartYear`) and the end from the documents
    /// (`listEndYear ?? mentionEndYear`). A list year later than every mention then produced a span
    /// that ran backwards — Abdullah's "from June 13, 1982" against a 1981 mention read 1982–1981 —
    /// and all 235 reversed rollups #1370 measured had that shape. Taking both ends over the same
    /// set of years makes an inverted span impossible, whatever a list says.
    var effectiveStartYear: Int? { carriedYears.min() }
    /// Effective end year: the LATEST of every year this record carries (see `effectiveStartYear`).
    /// A record with a single year has a single-year span.
    var effectiveEndYear: Int? { carriedYears.max() }

    /// Every year this record carries, from its persons-list entry and from the documents that
    /// mention it.
    private var carriedYears: [Int] {
        [listStartYear, listEndYear, mentionStartYear, mentionEndYear].compactMap { $0 }
    }

    /// Start of the span the clusterer's era guardrail reads: the earliest of the persons list's
    /// years when the list names any, else of the mention years. Each end is taken over the same
    /// years, so this span cannot run backwards either.
    ///
    /// **Not the rollup span, and the review of #1370 measured why.** A document can remember a
    /// person long after their time: "Alexander II, Tsar of Russia, 1855–1881" is mentioned in a
    /// 1945 document, so the union of list and mention years put him at 1855–1945 — within the
    /// 30-year gap of King Alexander of the Hellenes, mentioned in 1917, whose name normalises to
    /// the same key — and merged two men. The list says when someone held a post; a mention may
    /// only recall them. With the list read first, 0 of 62,931 records change cluster against
    /// rollup v9 over a full 553-volume index, and the candidate set is unchanged (165); the union
    /// moved 2 records, both of that one false merge.
    var eraStartYear: Int? { eraYears.min() }
    /// End of the span the era guardrail reads (see `eraStartYear`).
    var eraEndYear: Int? { eraYears.max() }

    /// The list's years when it names any, else the mention years.
    private var eraYears: [Int] {
        let list = [listStartYear, listEndYear].compactMap { $0 }
        return list.isEmpty ? [mentionStartYear, mentionEndYear].compactMap { $0 } : list
    }
}

// MARK: - PersonLine

/// The one line that says who a person is, chosen among the descriptions that the volumes' lists of persons give them (#2349;
/// decision 1579, the owner's answer 932). People, a person's page, Search's Person filter and a collection's Persons Index show it.
///
/// A list describes people by the post they held at the time, so one person can have dozens of descriptions: John F. Kennedy is
/// in the lists of 58 volumes, with 27. Until rollup v16 the first by the alphabet was shown, and his was *Democratic Senator
/// from Massachusetts*.
///
/// **Every volume votes for the office it gives,** and the vote of one that names the person in more documents is bigger, by
/// the square root of their number: 100 documents count ten times what one does. So a volume that names someone in passing
/// counts for little, and yet one volume can't easily outvote the rest. The office with the most votes wins, and the line is
/// that office as most volumes word it. Two descriptions give one office when ``compared(_:)`` makes them one text.
///
/// Of the hundred people FRUS names most, 97 get an office a historian would know them by. The alphabet gave 56. William Bundy
/// gets a wrong one, since the volumes word his in several ways and its votes are split, which the owner knew.
enum PersonLine {

    /// The entry whose description is the line, among one person's. Its role goes with it, so the two never come from two
    /// offices.
    ///
    /// A description that only points elsewhere, *see Ngo Dinh Diem*, is left out while there's another.
    ///
    /// - Parameter members: The person's entries, in any order.
    /// - Returns: The entry, or `nil` where none has a description.
    static func entry(among members: [PersonClusterInput]) -> PersonClusterInput? {
        let wordings = Dictionary(grouping: members.filter { !($0.description ?? "").isEmpty }) { $0.description ?? "" }
            .map { Tally(text: $0.key, entries: $0.value) }
        // Most people have one description, however many volumes give it.
        guard wordings.count > 1 else { return wordings.first?.first }
        let real = wordings.filter { !pointsElsewhere($0.text) }
        let office = Dictionary(grouping: real.isEmpty ? wordings : real) { compared($0.text) }
            .map { (votes: Tally(text: $0.key, entries: $0.value.flatMap(\.entries)), wordings: $0.value) }
            .min { $0.votes.wins(over: $1.votes) }
        return office?.wordings.min { $0.isPlainer(than: $1) }?.first
    }

    /// Whether one of a person's `descriptions` says what `line` says, as two descriptions of one office do.
    ///
    /// A line that ends in "…" was cut short, as the Office's own are in the app's file, and is read as the beginning of a
    /// longer one, but for its last word, which the cut may have halved.
    static func isSaid(_ line: String, in descriptions: [String]) -> Bool {
        let text = compared(line)
        guard line.hasSuffix("…"), let last = text.lastIndex(of: " ") else {
            return descriptions.contains { compared($0) == text }
        }
        let beginning = text[..<last]
        return descriptions.contains { compared($0).hasPrefix(beginning) }
    }

    /// A description as two of one person's are compared: its words, in small letters and without accents. Left out are the
    /// dates, with the words that lead into them (*from January 1961 until*); *the*, *of*, *for* and their like; *United
    /// States*; and a bracket that it opens with, which belongs to the name before it (*(Sir Winston from April 24, 1953),
    /// Prime Minister of the United Kingdom*). *In* and *at* are read as *to*: ambassadors are *in*, *at* and *to* a country.
    ///
    /// It's only ever read beside another of the same person's, so what it leaves out can't mix two people up.
    static func compared(_ description: String) -> String {
        let words = words(in: withoutOpeningBracket(description))
        var kept: [String] = []
        var index = 0
        while index < words.count {
            let word = words[index]
            let next = index + 1 < words.count ? words[index + 1] : ""
            if word == "united", next == "states" {
                let isOfAmerica = index + 3 < words.count && words[index + 2] == "of" && words[index + 3] == "america"
                index += isOfAmerica ? 4 : 2
            } else if word == "u", next == "s", index + 2 == words.count || words[index + 2] != "s" {
                index += 2
            } else {
                if isDate(word, before: next, after: index > 0 ? words[index - 1] : "") {
                    while let last = kept.last, leadIns.contains(last) { kept.removeLast() }
                } else {
                    kept.append(word)
                }
                index += 1
            }
        }
        while let last = kept.last, leadIns.contains(last) { kept.removeLast() }
        return kept.lazy.filter { !smallWords.contains($0) }.map { $0 == "in" || $0 == "at" ? "to" : $0 }.joined(separator: " ")
    }

    /// The entries that share a text, an office or its wording, and what they weigh.
    private struct Tally {
        let text: String
        let entries: [PersonClusterInput]
        /// The entries' votes together. They're added from the smallest up, and rounded past any error of adding, so that the
        /// order of a person's entries never decides.
        let votes: Double
        let volumes: Int
        let documents: Int

        init(text: String, entries: [PersonClusterInput]) {
            self.text = text
            self.entries = entries
            votes = (entries.map(\.mentionCount).sorted().reduce(0) { $0 + Double($1).squareRoot() } * 1e9).rounded()
            volumes = Set(entries.map(\.volumeId)).count
            documents = entries.reduce(0) { $0 + $1.mentionCount }
        }

        /// The first of the entries, in order of volume.
        var first: PersonClusterInput? { entries.min { ($0.volumeId, $0.ref) < ($1.volumeId, $1.ref) } }

        /// Whether this office wins: the most votes, then the most volumes, the most documents, and the alphabet.
        func wins(over other: Tally) -> Bool {
            if votes != other.votes { return votes > other.votes }
            if volumes != other.volumes { return volumes > other.volumes }
            if documents != other.documents { return documents > other.documents }
            return text < other.text
        }

        /// Whether this wording of an office is shown: one that opens with no bracket, then the one most volumes print, the
        /// one with the most documents, the shortest, and the alphabet.
        func isPlainer(than other: Tally) -> Bool {
            let (opens, otherOpens) = (opensWithBracket(text), opensWithBracket(other.text))
            if opens != otherOpens { return !opens }
            if volumes != other.volumes { return volumes > other.volumes }
            if documents != other.documents { return documents > other.documents }
            let (length, otherLength) = (text.unicodeScalars.count, other.text.unicodeScalars.count)
            return length != otherLength ? length < otherLength : text < other.text
        }
    }

    /// Whether `description` only sends the reader to another entry: *see Ngo Dinh Diem*, *(See Rüstü Bey, Tevfik.)*, and
    /// *seeBurhanuddin*, as some lists give it, with no space before the name's own tag. A list that enters a king under his
    /// country says *The King of. See Simeon II*.
    private static func pointsElsewhere(_ description: String) -> Bool {
        let words = description.drop { !$0.isLetter }
        return words.prefix(3).lowercased() == "see" && words.dropFirst(3).first?.isLowercase != true
            || description.contains(". See ")
    }

    /// Whether `description` opens with a bracket.
    private static func opensWithBracket(_ description: String) -> Bool {
        description.first { !$0.isWhitespace }.map { $0 == "(" || $0 == "[" } ?? false
    }

    /// `description` without the bracket it opens with, where there are words after it.
    private static func withoutOpeningBracket(_ description: String) -> Substring {
        let text = description.drop { $0.isWhitespace }
        guard let open = text.first, open == "(" || open == "[",
              let close = text.firstIndex(of: open == "(" ? ")" : "]") else { return text }
        let rest = text[text.index(after: close)...]
        return rest.contains { $0.isLetter } ? rest : text
    }

    /// The words of `text`, in small letters and without accents: letters and digits, with an apostrophe between two of them.
    ///
    /// It reads a scalar at a time, and folds only a letter outside ASCII, since a correction in People runs the rule for
    /// everyone while its reader waits.
    private static func words(in text: some StringProtocol) -> [String] {
        var words: [String] = []
        var word: [UInt8] = []
        var hasApostrophe = false
        func end() {
            if !word.isEmpty { words.append(String(decoding: word, as: UTF8.self)) }
            word.removeAll(keepingCapacity: true)
            hasApostrophe = false
        }
        func add(_ letters: some Sequence<UInt8>) {
            if hasApostrophe { word.append(UInt8(ascii: "'")) }
            word.append(contentsOf: letters)
            hasApostrophe = false
        }
        for scalar in text.unicodeScalars {
            switch scalar {
            case "a"..."z", "0"..."9": add(CollectionOfOne(UInt8(scalar.value)))
            case "A"..."Z": add(CollectionOfOne(UInt8(scalar.value) + 0x20))
            case "'", "\u{2019}", "\u{02BC}":
                if hasApostrophe || word.isEmpty { end() } else { hasApostrophe = true }
            case _ where scalar.isASCII: end()
            case _ where scalar.properties.generalCategory == .nonspacingMark: break
            case _ where scalar.properties.isAlphabetic || scalar.properties.numericType != nil:
                add(String(scalar).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).utf8)
            default: end()
            }
        }
        end()
        return words
    }

    /// Whether `word` is of a date: a number, a month, or *present*. *May* and *Mar.* are, before a number or after a word
    /// that leads into a date.
    private static func isDate(_ word: String, before next: String, after previous: String) -> Bool {
        if word.utf8.first.map({ (0x30...0x39).contains($0) }) == true || months.contains(word) { return true }
        guard word == "may" || word == "mar" else { return word == "present" }
        return next.utf8.first.map { (0x30...0x39).contains($0) } == true || leadIns.contains(previous)
    }

    /// The months, in full and as the lists shorten them, but for May and March's short form, which are words as well.
    private static let months: Set<String> = [
        "january", "february", "march", "april", "june", "july", "august", "september", "october", "november", "december",
        "jan", "feb", "apr", "jun", "jul", "aug", "sep", "sept", "oct", "nov", "dec",
    ]

    /// The words that lead into a date, and go with it.
    private static let leadIns: Set<String> = [
        "from", "until", "till", "to", "through", "thru", "before", "after", "since", "between", "and", "in", "on", "during",
        "by", "as", "of", "beginning", "early", "mid", "late", "the", "end", "his", "her", "death", "assassination", "again",
        "circa", "ca", "spring", "summer", "fall", "autumn", "winter",
    ]

    /// The words that say nothing of the office.
    private static let smallWords: Set<String> = [
        "the", "a", "an", "of", "for", "on", "and", "also", "then", "thereafter", "until", "till", "since",
    ]
}

// MARK: - PersonClusterCandidate

/// A sub-threshold "possibly the same person" pair, referencing two distinct output clusters by
/// index. Surfaced (Phase 3/4) as a "possibly same — Merge?" suggestion; never auto-merged.
public struct PersonClusterCandidate: Sendable, Equatable {
    /// Index of the first cluster in `PersonClusterOutput.clusters`.
    public let clusterA: Int
    /// Index of the second cluster (always `> clusterA`).
    public let clusterB: Int
    /// Short human-readable reason ("name variant; era unknown").
    public let reason: String

    public init(clusterA: Int, clusterB: Int, reason: String) {
        self.clusterA = clusterA
        self.clusterB = clusterB
        self.reason = reason
    }
}

// MARK: - PersonClusterOutput

/// The result of clustering: disjoint clusters of input indices plus candidate pairs between them.
public struct PersonClusterOutput: Sendable {
    /// Each element is a cluster: the indices (into the original input array) of its members.
    /// Clusters are emitted in order of first member appearance for determinism.
    public let clusters: [[Int]]
    /// Candidate "possibly the same" pairs, referencing `clusters` by index.
    public let candidates: [PersonClusterCandidate]
}

// MARK: - PersonClusterer

/// Groups per-volume person records into cross-corpus identities (Phase 2).
///
/// Replaces the Phase-0 exact-normalised-name grouping with a blocked, guardrailed clusterer that
/// both **heals fragmentation** (the same person under slightly different name strings across
/// volumes) and **prevents conflation** (different people who share an exact name but are separated
/// in time). It honours the program's **under-merge bias**: only high-confidence pairs are merged
/// automatically; uncertain pairs stay split and are emitted as `candidates` for user confirmation.
///
/// Pipeline: surname + first-initial **blocking** → pairwise comparison within each block
/// (name relation × era relation × role relation) → union-find → connected components are clusters;
/// recorded-but-unmerged pairs become candidates. Pure and deterministic; the SQLite materialisation
/// lives in `IndexingPipeline.consolidatePersonRollup`.
///
/// Version history:
///   Phase 2 — initial blocked/guardrailed clusterer (replaces exact-name grouping)
///   Phase 3 — user must-link/detach constraints
///   Phase 5 — authority-crosswalk pairs are decisive (same id merges, different ids never merge)
///   Rollup v8 (people-eval audit) — three conflation fixes:
///   • differing authority ids are a **cannot-link union-find constraint**, not just a pairwise
///     non-link: an uncovered member can no longer transitively bridge two clusters carrying
///     different canonical ids (Fidel↔Raúl Castro, Jimmy/Chip/Hodding Carter); blocked bridges
///     surface as candidates (under-merge bias)
///   • `normalize()` no longer folds "Mrs." away, so "Churchill, Mrs. Winston S" (Clementine)
///     stops merging into "Churchill, Winston S."
///   • generational suffixes (`jr/sr/ii/iii/…`) are captured as a distinguishing field instead
///     of being dropped: differing suffixes never merge (FDR vs. FDR Jr.); a suffixed/unsuffixed
///     pair only folds when neither record is authority-covered and eras are informative,
///     otherwise it is demoted to a candidate (Herter Sr./Jr.)
///   Rollup v10 (#1370) — a member's effective span is the minimum and maximum of every year it
///     carries (list and mentions alike), so it can no longer run backwards; the era guardrail
///     reads the list's years first and the mentions only without them (`eraStartYear`), which
///     changes no record's cluster against v9
///   Rollup v13 (#1767) — a member **stands apart** when the bundled index lists it as belonging
///     to no reconciled person (`PersonClusterInput.standsApart`), or when its own merges in its
///     block reach two reconciled identities and its exact name does not fit just one of them (the
///     tie rule, #1658's undecided tie); one whose exact name does joins that one. A component
///     holding a member standing apart never unites with a covered component; the refused pair is a
///     candidate. It may still unite with uncovered members, so one unrecorded person's entries
///     roll up together
///   Rollup v17 (row L218, the owner's answer 1100) — someone the bundled index holds apart and a
///     reconciled person are never a candidate pair, whatever left the pair undecided: the index has
///     answered it. A pair refused by the tie rule still is one
public enum PersonClusterer {

    /// The reason recorded for a pair refused because one side fits two reconciled identities.
    static let tieReason = "possible match; fits two reconciled identities"

    /// Whether the tie rule runs (rollup v13, #1767). The rollup always runs it; `.off` is the
    /// clusterer of v12 with the bundle's apart members honoured, which the suites compare with.
    ///
    /// The owner chose the rule on 2026-10-29 from a census of one full library: of the uncovered
    /// members whose own merges reach two reconciled identities, holding every one apart moved eight,
    /// three of them away from the one person their exact name fits (Peter G. Peterson's 1969–1976
    /// entry among them); propagating the reach along chains of uncovered members moved sixteen,
    /// seven of them Jimmy Carter's own entries.
    enum TieRule {
        /// No member is held apart for a tie.
        case off
        /// A member whose own merges reach two reconciled identities in its block joins the one its
        /// exact name fits, when only one does, and stands apart otherwise.
        case exactFirst
    }

    /// What the tie rule decides before any pair is visited: the members it holds apart, and the
    /// members it joins to a covered member, by input index.
    struct TieDecisions {
        /// Uncovered members held apart.
        var held: [Int] = []
        /// An uncovered member, and the covered member whose exact name it fits.
        var joins: [(member: Int, covered: Int)] = []
    }

    /// Years apart (between two records' era spans, `eraStartYear`…`eraEndYear`) beyond which they
    /// are treated as different people. ~one generation; chosen to split same-name figures across
    /// distant eras.
    static let eraGapYears = 30

    /// A stable `(volumeId, ref)` member key, used to anchor user corrections to the TEI data.
    public struct MemberKey: Sendable, Hashable {
        public let volumeId: String
        public let ref: String
        public init(volumeId: String, ref: String) {
            self.volumeId = volumeId
            self.ref = ref
        }
    }

    /// Clusters `inputs` and returns the grouped member indices plus candidate pairs.
    ///
    /// `mustLink` (user "merge" corrections) forces the anchored member pairs into the same cluster,
    /// overriding blocking and the era/role guardrails. `detach` (user "split" corrections) pulls the
    /// anchored member out of whatever cluster it landed in, into its own identity. Detaches are
    /// applied before must-links, so a member can be detached and then re-merged elsewhere.
    ///
    /// A member with no authority id whose own merges in its block reach two components carrying
    /// different ids joins the one its exact name fits, when only one does, and neither otherwise
    /// (the tie rule, rollup v13), whatever the order of `inputs`. The result still depends on that
    /// order where a chain of such members links two components, or links one to a member standing
    /// apart: the first pair to reach the chain decides. A caller that needs one answer for one set
    /// of records passes them in a fixed order, as `IndexingPipeline` does (`volume_id`, then
    /// `ref`; #1658).
    public static func cluster(_ inputs: [PersonClusterInput],
                               mustLink: [(MemberKey, MemberKey)] = [],
                               detach: [MemberKey] = []) -> PersonClusterOutput {
        cluster(inputs, mustLink: mustLink, detach: detach, tieRule: .exactFirst)
    }

    /// `cluster(_:mustLink:detach:)` with the tie rule on or off, for the suites (#1767).
    static func cluster(_ inputs: [PersonClusterInput],
                        mustLink: [(MemberKey, MemberKey)] = [],
                        detach: [MemberKey] = [],
                        tieRule: TieRule) -> PersonClusterOutput {
        let n = inputs.count
        guard n > 0 else { return PersonClusterOutput(clusters: [], candidates: []) }

        let normalized = inputs.map { normalize($0.name) }
        var indexByKey: [MemberKey: Int] = [:]
        for i in 0..<n { indexByKey[MemberKey(volumeId: inputs[i].volumeId, ref: inputs[i].ref)] = i }

        // Blocking: only records sharing a surname + first-given-initial are ever compared.
        var blocks: [String: [Int]] = [:]
        for i in 0..<n {
            blocks[normalized[i].blockingKey, default: []].append(i)
        }

        var uf = UnionFind(count: n)

        // Authority crosswalk groups (Phase 5): unite every member sharing a canonical id, across
        // blocks, BEFORE the pairwise pass — so each covered identity is one union-find component
        // and the cannot-link guardrail below can veto any bridge between two different ids.
        var byAuthority: [Int: [Int]] = [:]
        for i in 0..<n where inputs[i].authorityId != nil {
            byAuthority[inputs[i].authorityId!, default: []].append(i)
        }
        for members in byAuthority.values where members.count > 1 {
            for m in members.dropFirst() { uf.union(members[0], m) }
        }

        // Component-level authority id (rollup v8 guardrail): each union-find root maps to the
        // single canonical id its component carries, or is absent when the component is fully
        // uncovered. Maintained across every union below.
        var authorityOfRoot: [Int: Int] = [:]
        for i in 0..<n {
            if let id = inputs[i].authorityId { authorityOfRoot[uf.find(i)] = id }
        }

        // Components standing apart (rollup v13), by their roots. An uncovered member is still its own
        // root here, since only covered members have been united. Maintained across every union below,
        // like `authorityOfRoot`; no root is in both.
        let heldByTheIndex = (0..<n).filter { inputs[$0].authorityId == nil && inputs[$0].standsApart }
        var apartRoots = Set(heldByTheIndex)
        // The tie rule (#1658): decided before any pair is visited, so the order of the pairs no
        // longer chooses for a member whose own merges reach two reconciled identities. A member it
        // joins to the identity its exact name fits is united here, as the authority groups were, and
        // the cannot-link below refuses its other unions.
        let ties = tieDecisions(inputs, normalized: normalized, blocks: blocks, rule: tieRule)
        apartRoots.formUnion(ties.held)
        for (member, covered) in ties.joins {
            let id = authorityOfRoot.removeValue(forKey: uf.find(covered))
            uf.union(member, covered)
            authorityOfRoot[uf.find(member)] = id
        }

        // Raw candidate pairs by input index; resolved to cluster indices after union-find.
        var rawCandidates: [(Int, Int, String)] = []

        // Blocks are visited in sorted-key order: with the component-level guardrail a merge in
        // one block can influence decisions in another (components span blocks through authority
        // pre-merges), and Dictionary iteration order would make the outcome nondeterministic.
        // Inside a block the pairs go in input order. Where an uncovered member's own merges reach
        // two reconciled identities the tie rule has already decided, but where a chain of
        // uncovered members links two, or links one to a member standing apart, the first pair to
        // reach the chain still wins. `IndexingPipeline` passes `persons` in key order so that this
        // is the same choice in every library (#1658).
        for blockKey in blocks.keys.sorted() {
            let indices = blocks[blockKey]!
            guard indices.count > 1 else { continue }
            for a in 0..<indices.count {
                for b in (a + 1)..<indices.count {
                    let i = indices[a], j = indices[b]
                    switch decide(inputs[i], normalized[i], inputs[j], normalized[j]) {
                    case .merge:
                        let ri = uf.find(i), rj = uf.find(j)
                        guard ri != rj else { break }
                        // Cannot-link (rollup v8): never union two components carrying different
                        // authority ids — an uncovered member must not transitively bridge two
                        // reconciled identities. Under-merge: surface the pair as a candidate.
                        if let ai = authorityOfRoot[ri], let aj = authorityOfRoot[rj], ai != aj {
                            rawCandidates.append((i, j, "possible match; would bridge two reconciled identities"))
                            break
                        }
                        // Apart (rollup v13): never union a component standing apart with a
                        // covered one, by the same under-merge rule. Where the bundled index holds
                        // it apart, the pair is dropped below.
                        if (apartRoots.contains(ri) && authorityOfRoot[rj] != nil)
                            || (apartRoots.contains(rj) && authorityOfRoot[ri] != nil) {
                            rawCandidates.append((i, j, tieReason))
                            break
                        }
                        let carried = authorityOfRoot[ri] ?? authorityOfRoot[rj]
                        let standsApart = apartRoots.contains(ri) || apartRoots.contains(rj)
                        authorityOfRoot.removeValue(forKey: ri)
                        authorityOfRoot.removeValue(forKey: rj)
                        apartRoots.subtract([ri, rj])
                        uf.union(i, j)
                        if let carried { authorityOfRoot[uf.find(i)] = carried }
                        if standsApart { apartRoots.insert(uf.find(i)) }
                    case .candidate(let reason):
                        rawCandidates.append((i, j, reason))
                    case .none:
                        break
                    }
                }
            }
        }

        // Someone the bundled index holds apart is no reconciled person, by the index's own list, so the
        // two are not offered as possibly one (rollup v17): not Adlai Stevenson II and III, whose names
        // fit, nor Hamilton Fish and Hamilton Fish, Jr., whose suffixes differ. Asked once every union is
        // made, so that the order of the pairs has no say.
        let heldRoots = Set(heldByTheIndex.map { uf.find($0) })
        if !heldRoots.isEmpty {
            rawCandidates.removeAll { i, j, _ in
                let a = uf.find(i), b = uf.find(j)
                return (heldRoots.contains(a) && authorityOfRoot[b] != nil)
                    || (heldRoots.contains(b) && authorityOfRoot[a] != nil)
            }
        }

        // Connected components → clusters, ordered by first appearance for determinism.
        var clusterIndexOfRoot: [Int: Int] = [:]
        var clusters: [[Int]] = []
        var clusterOf = [Int](repeating: -1, count: n)
        for i in 0..<n {
            let root = uf.find(i)
            if let ci = clusterIndexOfRoot[root] {
                clusters[ci].append(i)
                clusterOf[i] = ci
            } else {
                let ci = clusters.count
                clusterIndexOfRoot[root] = ci
                clusters.append([i])
                clusterOf[i] = ci
            }
        }

        // Apply user corrections (Phase 3) on top. A user must-link may merge across authority
        // ids — the user's explicit correction has the final say over the v8 cannot-link.
        applyConstraints(mustLink: mustLink, detach: detach,
                         indexByKey: indexByKey, clusters: &clusters, clusterOf: &clusterOf)

        // Drop empty clusters left by must-link merges and reindex, keeping a member→cluster map.
        if clusters.contains(where: \.isEmpty) {
            var compact: [[Int]] = []
            for c in clusters where !c.isEmpty {
                let ci = compact.count
                for m in c { clusterOf[m] = ci }
                compact.append(c)
            }
            clusters = compact
        }

        // Map raw candidate pairs to cluster-index pairs, dropping any that ended up merged.
        var seen = Set<Int>()
        var candidates: [PersonClusterCandidate] = []
        for (i, j, reason) in rawCandidates {
            let ca = clusterOf[i], cb = clusterOf[j]
            guard ca != cb else { continue }
            let lo = min(ca, cb), hi = max(ca, cb)
            let key = lo * n + hi
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            candidates.append(PersonClusterCandidate(clusterA: lo, clusterB: hi, reason: reason))
        }

        return PersonClusterOutput(clusters: clusters, candidates: candidates)
    }

    // MARK: - User corrections (Phase 3)

    /// Applies user corrections (Phase 3), mutating `clusters`/`clusterOf`. Order matters: a user
    /// detach (which can pull a member out of an authority or heuristic cluster) runs before a user
    /// must-link — so a member can be detached and then re-merged elsewhere, and a user correction
    /// always has the final say (authority groups are already folded into the union-find by the
    /// caller). Must-links leave an emptied slot the caller compacts away.
    private static func applyConstraints(mustLink: [(MemberKey, MemberKey)],
                                         detach: [MemberKey],
                                         indexByKey: [MemberKey: Int],
                                         clusters: inout [[Int]],
                                         clusterOf: inout [Int]) {
        func merge(_ i: Int, _ j: Int) {
            let ci = clusterOf[i], cj = clusterOf[j]
            guard ci != cj else { return }
            for m in clusters[cj] { clusterOf[m] = ci }
            clusters[ci].append(contentsOf: clusters[cj])
            clusters[cj] = []
        }
        for key in detach {
            guard let m = indexByKey[key] else { continue }
            let ci = clusterOf[m]
            guard clusters[ci].count > 1 else { continue }   // already its own identity
            clusters[ci].removeAll { $0 == m }
            clusterOf[m] = clusters.count
            clusters.append([m])
        }
        for (a, b) in mustLink {
            guard let i = indexByKey[a], let j = indexByKey[b] else { continue }
            merge(i, j)
        }
    }

    // MARK: - The tie rule (rollup v13)

    /// What the tie rule decides for the uncovered members, by input index (#1658's undecided tie,
    /// #1767).
    ///
    /// A member's reach is the set of authority ids of the covered members of its block it would
    /// merge with directly. Only members of one block are ever compared, so the reach is exactly the
    /// set of reconciled people the member could join through one pair. A member whose reach holds
    /// two or more ids joins the one it fits by its exact name, when only one does: an exact name is
    /// the stronger of `decide`'s two grounds for a merge, since a variant also needs its era and role
    /// to agree. Otherwise it stands apart. A member already standing apart has no reach, since it
    /// never joins a covered component. `decide` is symmetric, so the answer does not depend on the
    /// order of `inputs`.
    static func tieDecisions(_ inputs: [PersonClusterInput], normalized: [NormalizedName],
                             blocks: [String: [Int]], rule: TieRule) -> TieDecisions {
        var decisions = TieDecisions()
        guard rule == .exactFirst else { return decisions }
        for blockKey in blocks.keys.sorted() {
            let indices = blocks[blockKey]!
            let covered = indices.filter { inputs[$0].authorityId != nil }
            let uncovered = indices.filter { inputs[$0].authorityId == nil && !inputs[$0].standsApart }
            guard !covered.isEmpty, !uncovered.isEmpty else { continue }
            for u in uncovered {
                var reach = Set<Int>()
                // The first covered member, in the block's order, of each id the member fits by its
                // exact name.
                var exact: [Int: Int] = [:]
                for c in covered where decide(inputs[u], normalized[u], inputs[c], normalized[c]) == .merge {
                    let id = inputs[c].authorityId!
                    reach.insert(id)
                    if nameRelation(normalized[u].given, normalized[c].given) == .exact, exact[id] == nil {
                        exact[id] = c
                    }
                }
                guard reach.count >= 2 else { continue }
                if exact.count == 1, let c = exact.values.first {
                    decisions.joins.append((u, c))
                } else {
                    decisions.held.append(u)
                }
            }
        }
        return decisions
    }

    // MARK: - Pairwise decision

    private enum Decision: Equatable {
        case merge
        case candidate(String)
        case none
    }

    private static func decide(_ a: PersonClusterInput, _ na: NormalizedName,
                               _ b: PersonClusterInput, _ nb: NormalizedName) -> Decision {
        // Authority crosswalk (Phase 5) is decisive when both records are covered: same canonical id
        // → merge; different ids → never merge (even if names match — this splits a conflation the
        // heuristic would miss). A mixed pair (one covered) falls through to the heuristic, which can
        // bridge an uncovered straggler into a covered cluster on a strong name+era match.
        if let idA = a.authorityId, let idB = b.authorityId {
            return idA == idB ? .merge : .none
        }
        // Generational suffixes (rollup v8): two records carrying *different* suffixes are
        // different people ("Carter, James Earl, Jr." vs. "Carter, James Earl III"), regardless
        // of era — Sr./Jr. pairs are contemporaries, so the era guardrail never separates them.
        if let sa = na.suffix, let sb = nb.suffix, sa != sb { return .none }
        let relation = nameRelation(na.given, nb.given)
        if relation == .incompatible { return .none }
        // One record carries a generational suffix the other lacks ("Herter, Christian A., Jr."
        // vs. "Herter, Christian A."). Fold the suffix away only when the crosswalk covers
        // neither record AND the eras are informative (the guardrails below can still act);
        // otherwise demote to a candidate (under-merge bias) — a covered record's identity must
        // not absorb its suffixed relative, and an unknown era gives the fold no corroboration.
        if (na.suffix == nil) != (nb.suffix == nil) {
            if a.authorityId != nil || b.authorityId != nil {
                return .candidate("generational suffix differs; possibly the same person")
            }
            if eraRelation(a, b) == .unknown {
                return .candidate("generational suffix differs; era unknown")
            }
        }
        switch relation {
        case .incompatible:
            return .none
        case .exact:
            // Same name: merge unless their active ranges are clearly separated in time, in which
            // case they are different people who happen to share a name (the conflation we split).
            return eraRelation(a, b) == .disjoint ? .none : .merge
        case .variant:
            // Near-variant names: only auto-merge with positive era corroboration and no role
            // conflict; otherwise hold as a candidate (under-merge bias).
            switch eraRelation(a, b) {
            case .disjoint:
                return .none
            case .overlap:
                return roleRelation(a.role, b.role) == .incompatible
                    ? .candidate("name variant; era overlaps; role differs")
                    : .merge
            case .unknown:
                return .candidate("name variant; era unknown")
            }
        }
    }

    // MARK: - Name relation

    enum NameRelation { case exact, variant, incompatible }

    /// Compares two given-name token lists. `.exact` when identical; `.variant` when compatible but
    /// not identical (initial vs. full name, or an extra middle name/initial); `.incompatible` when
    /// a shared position has clearly different names ("Henry" vs. "Harold").
    static func nameRelation(_ g1: [String], _ g2: [String]) -> NameRelation {
        if g1 == g2 { return .exact }
        let shared = min(g1.count, g2.count)
        // Surname-only on one side: uncertain — treat as a variant (candidate, not a merge).
        if shared == 0 { return .variant }
        for k in 0..<shared where !tokensCompatible(g1[k], g2[k]) { return .incompatible }
        return .variant
    }

    /// Two name tokens are compatible if equal, or one is a single-letter initial of the other.
    static func tokensCompatible(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        if a.count == 1 { return b.hasPrefix(a) }
        if b.count == 1 { return a.hasPrefix(b) }
        return false
    }

    // MARK: - Era relation

    enum EraRelation { case overlap, disjoint, unknown }

    /// `.overlap` when the records' era spans (`eraStartYear`/`eraEndYear`) intersect or sit within
    /// `eraGapYears`; `.disjoint` when farther apart; `.unknown` when either record has no year
    /// information.
    static func eraRelation(_ a: PersonClusterInput, _ b: PersonClusterInput) -> EraRelation {
        guard let s1 = a.eraStartYear, let s2 = b.eraStartYear else { return .unknown }
        let e1 = a.eraEndYear ?? s1
        let e2 = b.eraEndYear ?? s2
        // Gap between the two intervals; <= 0 means they overlap.
        let gap = max(s1, s2) - min(e1, e2)
        return gap <= eraGapYears ? .overlap : .disjoint
    }

    // MARK: - Role relation

    enum RoleRelation { case compatible, incompatible, unknown }

    /// Light role comparison used only to hold back variant merges. `.unknown` unless both roles
    /// carry a significant (4+ letter) word; `.incompatible` only when they share none.
    static func roleRelation(_ a: String?, _ b: String?) -> RoleRelation {
        guard let ra = a?.lowercased(), let rb = b?.lowercased(), !ra.isEmpty, !rb.isEmpty else {
            return .unknown
        }
        if ra == rb { return .compatible }
        let wa = significantWords(ra)
        let wb = significantWords(rb)
        if wa.isEmpty || wb.isEmpty { return .unknown }
        return wa.isDisjoint(with: wb) ? .incompatible : .compatible
    }

    private static func significantWords(_ s: String) -> Set<String> {
        Set(s.split { !$0.isLetter }.map(String.init).filter { $0.count >= 4 })
    }

    // MARK: - Name normalisation

    /// A name split into a folded surname and folded given-name tokens, with a blocking key.
    struct NormalizedName {
        let surname: String
        let given: [String]
        /// Canonicalised generational suffix ("jr", "sr", "ii", "iii", "iv"), or `nil` when the
        /// name carries none (rollup v8: suffixes distinguish identities instead of folding away).
        let suffix: String?
        /// Surname plus the first given initial — the coarse bucket used for blocking.
        var blockingKey: String { surname + "|" + (given.first.map { String($0.prefix(1)) } ?? "") }
    }

    /// Generational suffixes dropped from any remaining name-token position before comparison.
    /// A *trailing* suffix is captured as `NormalizedName.suffix` first (see `normalize`); this
    /// set only cleans stragglers, and "v" — indistinguishable from the initial "V." — is
    /// fold-only by design and never treated as a distinguishing suffix.
    private static let suffixes: Set<String> = ["jr", "sr", "ii", "iii", "iv", "v", "2d", "3d"]
    /// Canonical spelling for each generational-suffix token captured as a distinguishing field
    /// (rollup v8). "2d"/"3d" are period-typography variants of II/III. "v" is intentionally
    /// absent (see `suffixes`).
    private static let generationalSuffixes: [String: String] = [
        "jr": "jr", "sr": "sr", "ii": "ii", "2d": "ii", "iii": "iii", "3d": "iii", "iv": "iv"
    ]
    /// Honorifics/ranks dropped from given-name tokens (they appear inconsistently across volumes).
    /// "mrs" is intentionally NOT in this set (rollup v8): the "Mrs. <husband's name>" convention
    /// names a *different person* (the wife), so the token must distinguish, not fold away.
    private static let titles: Set<String> = [
        "dr", "mr", "ms", "sir", "gen", "general", "col", "colonel", "capt", "captain",
        "lt", "lieutenant", "maj", "major", "adm", "admiral", "sgt", "rev", "hon", "prof"
    ]

    /// Splits "Surname, Given M." (or a space-separated name) into folded surname + given tokens,
    /// capturing a trailing generational suffix as a distinguishing field (rollup v8).
    static func normalize(_ name: String) -> NormalizedName {
        let folded = name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        let surnameRaw: String
        let givenRaw: String
        if let comma = folded.firstIndex(of: ",") {
            surnameRaw = String(folded[folded.startIndex..<comma])
            givenRaw = String(folded[folded.index(after: comma)...])
        } else {
            // No comma — assume "Given … Surname"; the last whitespace token is the surname,
            // except a trailing generational suffix ("Franklin D. Roosevelt Jr"), which is
            // re-appended to the given tokens so the common suffix capture below sees it.
            var toks = folded.split(whereSeparator: { $0 == " " }).map(String.init)
            var trailing: [String] = []
            while toks.count >= 2, generationalSuffixes[cleanToken(toks.last!)] != nil {
                trailing.append(toks.removeLast())
            }
            if toks.count >= 2 {
                surnameRaw = toks.last!
                givenRaw = (toks.dropLast() + trailing.reversed()).joined(separator: " ")
            } else {
                surnameRaw = toks.first ?? folded
                givenRaw = trailing.reversed().joined(separator: " ")
            }
        }
        let surname = cleanToken(surnameRaw)
        var given = givenRaw
            .split(whereSeparator: { $0 == " " || $0 == "." })
            .map { cleanToken(String($0)) }
            .filter { !$0.isEmpty && !titles.contains($0) }
        // Capture a trailing generational suffix as a distinguishing field (rollup v8). The
        // `count > 1` guard keeps a *lone* roman-numeral/ordinal token as a given name — e.g.
        // "Molotov, V." is an initial, not "Molotov the 5th".
        var suffix: String? = nil
        if given.count > 1, let canonical = generationalSuffixes[given[given.count - 1]] {
            suffix = canonical
            given.removeLast()
        }
        // Fold away any remaining (non-trailing) suffix tokens, exactly as pre-v8.
        given.removeAll { suffixes.contains($0) }
        return NormalizedName(surname: surname, given: given, suffix: suffix)
    }

    /// Lowercases and strips everything but letters/digits from a single token.
    static func cleanToken(_ s: String) -> String {
        String(s.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) })
    }
}

// MARK: - UnionFind

/// Disjoint-set forest with path compression and union by size, over `0..<count`.
private struct UnionFind {
    private var parent: [Int]
    private var size: [Int]

    init(count: Int) {
        parent = Array(0..<count)
        size = Array(repeating: 1, count: count)
    }

    mutating func find(_ x: Int) -> Int {
        var root = x
        while parent[root] != root { root = parent[root] }
        var cur = x
        while parent[cur] != root { let next = parent[cur]; parent[cur] = root; cur = next }
        return root
    }

    mutating func union(_ a: Int, _ b: Int) {
        let ra = find(a), rb = find(b)
        guard ra != rb else { return }
        if size[ra] < size[rb] {
            parent[ra] = rb; size[rb] += size[ra]
        } else {
            parent[rb] = ra; size[ra] += size[rb]
        }
    }
}
