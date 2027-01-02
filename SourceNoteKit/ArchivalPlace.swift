// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// Where a source note says its document is, read for an Archives Visit's list (row L182, the owner's answer 930, "By
// series"): the series or the accession an entry goes by, the box, and what the note prints between the two. It is read
// from the note when a visit is built. Nothing of it is stored, and `SourceNoteParser.parse(_:)` is as it was, so it
// asks no index version.
//
// Version history:
//   1.0 — 2026-12-28 (row L182, the owner's answer 930): initial implementation
//   1.1 — 2026-12-28 (row L182, the owner's answer 949): the boxes a library's note prints (``PrintedBoxes``)
//   1.2 — 2026-12-28 (row L182): and those of a lot cited through the Department of State, and of an agency's own files
//   1.3 — 2026-12-28 (row L182, the owner's answer 950, "An entry per job"): a Central Intelligence Agency note's place, by its job
//         number (``IntelligenceJob``)
//   1.4 — 2026-12-28 (row L182, the owner's answer 965, "By number"): the shipment an agency's own files are cited in, where the note
//         names the records center and no record group (`SourceNoteParser.shipment(of:parsed:)`)
//   1.5 — 2026-12-31 (row L214, the owner's answer 1100): a series that a visit's notes name two ways (``ArchivalPlace/namedTwoWays(_:)``)

// MARK: - RecordsCenterAccession

/// A records center's accession number, as a source note prints it: `FRC 330–76–0197`.
///
/// A Federal Records Center gives one to each shipment of boxes an agency sends it, and numbers the boxes within it. So
/// "Box 70" names a box only with its number: `frus1969-76v24` d30's is in 330–76–0197, and `frus1969-76v27` d158's in
/// 330–79–0049 (issue 2347).
///
/// **One number is printed several ways.** Read over the 1,637 National Archives notes that print one in a full index at
/// version 81, 218 accessions, two forms of one number differ in no more than this:
/// - the dashes: `330–76–197`, `330 76 197`;
/// - the zeros before the last part: `330–76–197` and `330–76–0197`, each *OSD Files* of 1971;
/// - an *A* before it, which the older numbers carry and some volumes leave out: `56 79 15` and `56 79 A 15`, each *Files of
///   Under Secretary Volcker*;
/// - the record group, where the note prints it apart: `RG 330, … FRC 71 A 3470` and `FRC 330 71 A 3470`, each *OSD Files*.
///
/// Thirteen notes of agencies' own files, which name no record group, print one in two more ways: `330–780002`, run together
/// (nine, all in `frus1969-76ve09p1`), and with a comma inside it, `330, 69 A 7425` (`frus1964-68v32` d263) or `330–73A, 1975`
/// (three in `frus1969-76ve04`, where d88 has `330–73A–1975`).
///
/// **Two numbers that differ in anything else are two accessions**, since nothing in the notes says otherwise: `60 A 1339`
/// and `60 B 1339`, `330–82–0217` and `330–82–0217B`.
public struct RecordsCenterAccession: Equatable, Sendable {

    /// What two notes that cite one accession share, however each prints its number: `330-76-197`, `330-60-B-1339`.
    public let identity: String

    /// The number as the note prints it, after its "FRC", without a comma printed inside it: `330–76–0197`, `71 A 3470`.
    public let printed: String

    /// The record group in ``identity``: `330`, or empty where neither the number nor its note gives one.
    public var recordGroup: String { String(identity.prefix { $0 != "-" }) }

    /// ``identity`` without its record group: `76-197`. Two notes of one shipment share it where one of them prints no record group.
    public var number: String { String(identity.dropFirst(recordGroup.count + 1)) }

    /// The first accession that `text` prints, and where, its "FRC" included.
    ///
    /// Not one in parentheses, where the notes name a copy of the document, nor one the records had before they came to
    /// the National Archives ("Djakarta Embassy Files [formerly FRC 69 A 6509]", `frus1964-68v26`).
    ///
    /// - Parameters:
    ///   - text: A note's citation.
    ///   - recordGroup: The record group the note gives, which a number printed without one belongs to.
    static func first(in text: String, recordGroup: String) -> (accession: RecordsCenterAccession, range: Range<String.Index>)? {
        for mark in center.ranges(in: text) {
            guard !isInParentheses(mark.lowerBound, in: text), !formerly.matches(String(text[..<mark.lowerBound])) else { continue }
            let rest = String(text[mark.upperBound...].prefix(40))
            for form in Form.allCases {
                guard let parts = form.pattern.groups(in: rest) else { continue }
                let (group, year, letter, number, part) = form.fields(of: parts)
                guard let serial = Int(number.text), let end = part.end ?? number.end, let start = parts.dropFirst().first(where: { $0 != nil })??.range.lowerBound
                else { continue }
                let series = letter.uppercased()
                let identity = [group.isEmpty ? recordGroup : group, year] + (series.isEmpty || series == "A" ? [] : [series])
                    + [String(serial)] + (part.text.isEmpty ? [] : [part.text])
                let printed = form.withoutComma(String(rest[start..<end]))
                let upper = text.index(mark.upperBound, offsetBy: rest.distance(from: rest.startIndex, to: end))
                return (RecordsCenterAccession(identity: identity.joined(separator: "-"), printed: printed), mark.lowerBound..<upper)
            }
        }
        return nil
    }

    /// The forms a number is printed in, each read at the start of what follows "FRC".
    private enum Form: CaseIterable {
        /// `330–76–0197`, `330 70 A 1266`, `56 79 15`, `330–82–0217B`. One note prints a second record group before the
        /// number's own (`FRC 330 383–97–0010`, `frus1969-76v32` d251).
        case whole
        /// `71 A 3470`, `67A677`, with no record group.
        case withoutGroup
        /// `77–0075`, with neither.
        case yearAndNumber
        /// `330–780002`: the year and a number of four digits, run together.
        case runTogether
        /// `330, 69 A 7425` and `330–73A, 1975`, with a comma after the record group or before the number.
        case withComma

        var pattern: Pattern {
            switch self {
            case .whole: Self.wholePattern
            case .withoutGroup: Self.withoutGroupPattern
            case .yearAndNumber: Self.yearAndNumberPattern
            case .runTogether: Self.runTogetherPattern
            case .withComma: Self.withCommaPattern
            }
        }

        // The last of these is a minus sign: "FRC 330−78-0058" (`frus1969-76v37` d52).
        private static let dash = "[–—\u{2212}-]", gap = "[ –—\u{2212}-]"
        private static let tail = "(?!\\d)(?:\(dash)?([A-Z]))?(?![A-Za-z0-9])"
        private static let wholePattern = Pattern(
            "^(?:\\d{2,3} (?=\\d{3}\(dash)\\d{2}\(dash)))?(\\d{2,3})\(gap)+(\\d{2})(?!\\d)\(gap)*([A-Za-z])?\(gap)*(\\d{1,5})" + tail)
        private static let withoutGroupPattern = Pattern("^(\\d{2})(?!\\d)\(gap)*([A-Za-z])\(gap)*(\\d{1,5})" + tail)
        private static let yearAndNumberPattern = Pattern("^(\\d{2})\(dash)(\\d{1,5})" + tail)
        private static let runTogetherPattern = Pattern("^(\\d{3})\(dash)(\\d{2})(\\d{4})" + tail)
        private static let withCommaPattern = Pattern(
            "^(\\d{3})(?:, |\(gap))(\\d{2})\(gap)*([A-Za-z])(?:, (?=\\d{4}(?!\\d))|\(gap)*)(\\d{1,5})" + tail)

        /// A number of ``withComma``'s as the volumes print it elsewhere, since a label's own commas part its names: "FRC
        /// 330–73A–1975".
        func withoutComma(_ printed: String) -> String {
            guard case .withComma = self else { return printed }
            return printed.replacingOccurrences(of: ", ", with: printed.contains { "–—\u{2212}-".contains($0) } ? "–" : " ")
        }

        /// The record group, year, letter, number and part of a match of the form's pattern.
        func fields(of parts: [Pattern.Group?])
            -> (group: String, year: String, letter: String, number: (text: String, end: String.Index?), part: (text: String, end: String.Index?)) {
            func text(_ index: Int) -> String { index < parts.count ? parts[index]?.text ?? "" : "" }
            func ended(_ index: Int) -> (text: String, end: String.Index?) { (text(index), index < parts.count ? parts[index]?.range.upperBound : nil) }
            switch self {
            case .whole, .withComma: return (text(1), text(2), text(3), ended(4), ended(5))
            case .withoutGroup: return ("", text(1), text(2), ended(3), ended(4))
            case .yearAndNumber: return ("", text(1), "", ended(2), ended(3))
            case .runTogether: return (text(1), text(2), "", ended(3), ended(4))
            }
        }
    }

    /// "FRC" before a number, with the marks a volume can put between them (`FRC: 330–80–0017`, `FRC #383–98–0143`); "FR", a
    /// misprint (`frus1964-68v10` d145); and "RG" before a whole number, as one note prints it: `RG 330–75–0014, OSD Files`
    /// (`frus1969-76v08` d1).
    private static let center = Pattern(#"\b(?:FRCs?|FR)\b[\s:.#–—-]*(?=\d)|\bRG\s+(?=\d{2,3}[–—-]\d{2}[–—-]\d)"#)
    private static let formerly = Pattern(#"(?i)\bformerly\s*$"#)
}

// MARK: - IntelligenceJob

/// A job number of the Central Intelligence Agency's, as a source note prints it: `Job 80–B01676R`.
///
/// It is the Agency's own number for a set of boxes, as an accession is a records center's (``RecordsCenterAccession``), and a
/// request to the Agency names it with the box (row L182, the owner's answer 950).
///
/// **One number is printed several ways.** Read over the notes of a full index at version 81 that print one, two forms of one number
/// differ in no more than this:
/// - the dashes and the spaces: `79–R01012A`, `79R01012A` and `79 R 01012A`. The parse stops at a space, so the index has 25
///   documents under a job "80" and 13 under a job "79";
/// - the zeros before the last part: `80B1676R` and `80B01676R`;
/// - a letter O for a zero: `80 BO 1285A`.
///
/// **Two numbers that differ in anything else are two jobs**, `80B01285` and `80B01285A` among them.
public struct IntelligenceJob: Equatable, Sendable {

    /// What two notes that cite one job share, however each prints its number: `80-B-1676-R`.
    public let identity: String

    /// The number as the note prints it, after its "Job": `80–B01676R`.
    public let printed: String

    /// The first job number `text` prints, and the words it is cited in: `Job 80–B01676R`.
    ///
    /// A number in none of the Agency's forms, a misprint most likely, is a job by itself, as printed: `Job 8300D30R`
    /// (`frus1961-63v07-09mSupp` d261).
    static func first(in text: String) -> (job: IntelligenceJob, cited: String)? {
        for match in numbered.matches(in: text) {
            guard let cited = match[0]?.text, let number = match[1]?.text else { continue }
            // The number alone, or the year, its letter and the number; and the letter after either.
            func part(_ index: Int) -> String { match[index]?.text ?? "" }
            let letter = part(4).hasSuffix("O") ? String(part(4).dropLast()) : part(4)
            guard let serial = Int((part(2) + part(5)).replacingOccurrences(of: "O", with: "0")) else { continue }
            return (IntelligenceJob(identity: [part(3), letter, String(serial), part(6)].joined(separator: "-"), printed: number), cited)
        }
        guard let match = unread.groups(in: text), let cited = match[0]?.text, let number = match[1]?.text else { return nil }
        return (IntelligenceJob(identity: ArchivalPlace.compared(number), printed: number), cited)
    }

    /// "Job", "JOB", "Job No.", as the notes lead up to a number with them.
    private static let lead = #"\b(?i:Jobs?)(?:\.?\s+|[–—-])(?:(?i:Nos?\.?|Numbers?|#)\s*)?"#
    /// A year of two digits, a letter in most, and a number of two to six digits; or, in four notes, the number alone, no more than six
    /// digits run together (`01676R`). Two notes print a whole one with no "Job", right after the Agency's name (`frus1969-76ve04` d31).
    private static let numbered = Pattern(
        #"(?:\#(lead)|(?<=^Central Intelligence Agency, |^Central Intelligence Agency Files, )(?=\d{2}[\s–—-]*[A-Z]?[\s–—-]*\d{5}\s?[A-Z]\b))"#
        + #"((?:(\d{4,6})(?!\d)|(\d{2})[\s–—-]*(?:([A-Z]{1,2})[\s–—-]*)?([\dO]{2,6}))(?:\s?([A-Z]))?)(?![A-Za-z0-9])"#)
    private static let unread = Pattern(#"\#(lead)([\w–—/-]*\d[\w–—/-]*)"#)
}

// MARK: - ArchivalPlace

/// Where a source note of the National Archives' or of the Central Intelligence Agency's says its document is, as an Archives
/// Visit lists it: the unit an entry goes by, the box, and what the note prints between the two (row L182, the owner's answers 930
/// and 950).
///
/// ``ParsedSourceNote`` gives a National Archives note's series as the words after its record group, and its box apart. An entry
/// needs more in three cases, of the 10,173 notes of a full index at version 81:
/// - **An accession in place of a series.** `OSD Files: FRC 330–76–0197, Box 70` names no series when no "RG 330" stands
///   before it, and where one does, the series it gives is the office and the number together. 1,589 notes go by the number.
/// - **A series' whole name.** The parse stops at 60 characters, so 207 notes with a longer name give none: "Records of
///   Assistant Secretary of the Treasury for International Affairs C. Fred Bergsten" (`frus1977-80v03`).
/// - **Nothing but a record group**, in five notes (`RG 263`, `frus1964-68v10`).
///
/// An embassy's files keep the embassy's name though an accession follows it, since one shipment can hold the files of
/// several: 66 A 878 has Saigon's and Phnom Penh's.
public struct ArchivalPlace: Equatable, Sendable {

    /// What an entry of a visit goes by.
    public enum Unit: Equatable, Sendable {
        /// A series, by the name the note gives it, without the mark that ends it: "Tehran Embassy Files".
        case series(String)
        /// A records center's accession.
        case accession(RecordsCenterAccession)
        /// The record group, where the note names nothing in it.
        case recordGroup
        /// A job number of the Central Intelligence Agency's.
        case job(IntelligenceJob)
        /// The Central Intelligence Agency, where the note prints no job number.
        case agency
    }

    /// What the entry goes by.
    public let unit: Unit
    /// The note's record group, as a number: `84`. Empty for the Central Intelligence Agency's, and for an agency's own files, whose
    /// notes print none.
    public let recordGroup: String
    /// The box, as the note prints it, or `nil` where it prints none.
    public let box: String?
    /// What the note prints between the unit and the box: "1950–1952, classified general records". Empty where it prints
    /// nothing, or no box.
    public let wordsBeforeBox: String
    /// What the note prints before an accession's number or a job's, past the archive and the record group: "Department of the
    /// Treasury, Office of the Assistant Secretary for International Affairs", "DDO Files". Empty where it prints nothing there, and
    /// for any other unit.
    public let wordsBeforeNumber: String

    /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
    public init(unit: Unit, recordGroup: String, box: String?, wordsBeforeBox: String, wordsBeforeNumber: String = "") {
        self.unit = unit
        self.recordGroup = recordGroup
        self.box = box
        self.wordsBeforeBox = wordsBeforeBox
        self.wordsBeforeNumber = wordsBeforeNumber
    }

    /// What two notes of one entry share: a series' name and its record group, by ``compared(_:)``; an accession's number, or a
    /// job's; or the record group. Two record groups never share a series: *Executive Secretariat* is the State Department's in
    /// Record Group 59 and the Treasury's in 56.
    public var identity: String {
        switch unit {
        case .series(let name): "series|\(recordGroup)|\(Self.compared(name))"
        case .accession(let accession): "accession|\(accession.identity)"
        case .recordGroup: "group|\(recordGroup)"
        case .job(let job): "job|\(job.identity)"
        case .agency: "agency"
        }
    }

    // MARK: Comparing printed words

    /// What two spellings of one name share: its letters and digits, in lower case, with a span's last year written out and
    /// a hyphen where a mark or a space parts two digits.
    ///
    /// "Central Files 1970-73", "Central Files 1970–73", "Central files 1970—73" and "Central Files 1970–1973" are one series,
    /// and so are "Records of Henry Kissinger" and "Records of Henry Kissinger:", which a lot's number follows. "56–10–1" and
    /// "56–101" are two numbers.
    public static func compared(_ words: String) -> String {
        let characters = Array(yearsWrittenOut(words).lowercased())
        func isWord(_ character: Character) -> Bool { character.isLetter || character.isNumber }
        var folded = "", parted = false
        for character in characters {
            guard isWord(character) else { parted = true; continue }
            if parted, character.isNumber, folded.last?.isNumber == true { folded.append("-") }
            folded.append(character)
            parted = false
        }
        return folded
    }

    /// Whether `one` and `other`, each a name an entry is known by, are one entry's: one accession or one job, in whichever form each
    /// prints it, or one series by ``compared(_:)``. A record group that only one of them names keeps no two apart, since an
    /// entry's name leaves it out where it needs none: "FRC 330 69 A 7425" is "OSD Files: FRC 69 A 7425", and "Executive
    /// Secretariat" is "Executive Secretariat, RG 59".
    public static func namesOneEntry(_ one: String, _ other: String) -> Bool {
        func parts(_ name: String) -> (accession: String?, series: String, group: String) {
            if name.hasPrefix("Job "), let job = IntelligenceJob.first(in: name)?.job { return ("job|\(job.identity)", "", "") }
            if let accession = RecordsCenterAccession.first(in: name, recordGroup: "")?.accession, !SourceNoteParser.namesPost(name) {
                return (accession.number, "", accession.recordGroup)
            }
            let group = named.groups(in: name)
            let series = group.flatMap { $0[0] }.map { String(name[..<$0.range.lowerBound]) } ?? name
            return (nil, compared(series), group?[1]?.text ?? "")
        }
        let (a, b) = (parts(one), parts(other))
        guard a.group.isEmpty || b.group.isEmpty || a.group == b.group else { return false }
        return a.accession == b.accession && a.series == b.series && (a.accession != nil || !a.series.isEmpty)
    }

    // MARK: One series under two names

    /// The series that a visit's notes name in two ways or more, each one's ``identity`` to the one they all go by (row L214). A series
    /// with one name isn't here.
    ///
    /// Two names are one series' where their notes give one number for it, a lot's or the National Archives' own entry number in one
    /// record group, and the names say the same: `Records of Deputy Secretary of State Charles W. Robinson` and `Records of the
    /// Deputy Secretary …`, both Entry 5176 (`frus1969-76v38p2`). The number alone doesn't tell, since a note can give an office for the series,
    /// and an office has many: lot 83 D 66 is `Muskie Papers` and `Office of the Secretariat Staff` in `frus1977-80v22`, which stay two.
    ///
    /// Over a visit of each whole volume of a full index at version 81, a number has two names or more 37 times, in 24 volumes. In 29 the names say
    /// the same, by this rule, and each pair was read.
    ///
    /// - Parameter notes: Each note's place, and the lot it cites or `nil`.
    public static func namedTwoWays(_ notes: [(place: ArchivalPlace, lot: String?)]) -> [String: String] {
        var words: [String: Set<String>] = [:], named: [String: Set<String>] = [:]
        for note in notes {
            guard case .series(let name) = note.place.unit else { continue }
            let lot = note.lot.map(SourceNoteParser.lotFileNorm) ?? "", identity = note.place.identity
            words[identity] = telling(name, lot: lot)
            for number in [lot.isEmpty ? nil : "lot \(lot)", note.place.entryNumber.map { "entry \($0)" }].compactMap(\.self) {
                named["\(note.place.recordGroup)|\(number)", default: []].insert(identity)
            }
        }
        // Each series to the first of those it's one with.
        var first: [String: String] = [:]
        func root(_ identity: String) -> String { first[identity].map(root) ?? identity }
        func join(_ one: String, _ other: String) {
            let (a, b) = (root(one), root(other))
            if a != b { first[max(a, b)] = min(a, b) }
        }
        let shared = named.values.filter { $0.count > 1 }.map { $0.sorted() }.sorted { $0.lexicographicallyPrecedes($1) }
        for series in shared {
            for (at, one) in series.enumerated() {
                for other in series[(at + 1)...] {
                    guard let a = words[one], let b = words[other], !a.isEmpty, !b.isEmpty, isWithin(a, b) || isWithin(b, a) else { continue }
                    join(one, other)
                }
            }
        }
        // A name that is only the number, `Lot 81F1`, is the one series that has it, where one has.
        for series in shared {
            let told = Set(series.filter { words[$0]?.isEmpty == false }.map(root))
            guard told.count == 1, let only = told.first else { continue }
            for bare in series where words[bare]?.isEmpty == true { join(bare, only) }
        }
        return Dictionary(uniqueKeysWithValues: first.keys.map { ($0, root($0)) })
    }

    /// The words of a series' name that tell it from another: not its years, nor the lot in it, nor the words two notes put in and
    /// leave out (`the`, `Files`, `Records of`); each without the ending of a plural or a possessive.
    private static func telling(_ name: String, lot: String) -> Set<String> {
        var name = name.lowercased().replacingOccurrences(of: #"['’]s?\b"#, with: "", options: .regularExpression)
        if !lot.isEmpty {
            let number = lot.lowercased().map(String.init).joined(separator: #"[\s–—-]*"#)
            name = name.replacingOccurrences(of: #"\blots?\b(?:\s+files?)?(?:\s+nos?\.?)?\s*"# + number, with: " ", options: .regularExpression)
        }
        let said = name.split { !$0.isLetter && !$0.isNumber }.map(String.init).filter {
            !untelling.contains($0) && $0.range(of: #"^(?:1[89]|20)?\d?\d$"#, options: .regularExpression) == nil
        }
        return Set(said.map { $0.count > 3 && $0.hasSuffix("s") && !$0.hasSuffix("ss") ? String($0.dropLast()) : $0 })
    }

    /// Whether each word of `one` is one of `other`'s, or a shortening of one: `Sub` and `Subj` (`frus1917-72PubDipv06`).
    private static func isWithin(_ one: Set<String>, _ other: Set<String>) -> Bool {
        one.allSatisfy { word in
            other.contains(word) || other.contains { min(word.count, $0.count) > 2 && (word.hasPrefix($0) || $0.hasPrefix(word)) }
        }
    }

    private static let untelling: Set = [
        "the", "of", "a", "an", "and", "for", "in", "on", "to", "file", "files", "record", "records",
        "january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december",
    ]

    /// `words` with the last year of each span in full: "1973–77" as "1973–1977".
    private static func yearsWrittenOut(_ words: String) -> String {
        var written = "", from = words.startIndex
        for span in yearSpan.matches(in: words) {
            guard let first = span[1], let last = span[2], let opens = Int(first.text), let closes = Int(last.text) else { continue }
            let century = opens / 100 + (closes < opens % 100 ? 1 : 0)
            written += words[from..<last.range.lowerBound] + "\(century)" + last.text
            from = last.range.upperBound
        }
        return written + words[from...]
    }

    /// The words that more than half of `wordings` open with, up to a comma, a colon or a semicolon, in their commonest
    /// spelling, or none: what a list says once for boxes whose notes word their place differently. Of "Policy Planning Staff
    /// Files, 1947–53" and "Policy Planning Staff Files 1947–53, Pol & Psych Warfare 1948–50", both in lot 64 D 563, it is the
    /// first.
    public static func sharedWords(of wordings: [String]) -> String {
        var openings: [String: [String]] = [:]
        for words in wordings where !words.isEmpty {
            let ends = clauseEnd.ranges(in: words).map(\.lowerBound) + [words.endIndex]
            var seen = Set<String>()
            for end in ends {
                let opening = String(words[..<end]), compared = compared(opening)
                if !compared.isEmpty, seen.insert(compared).inserted { openings[compared, default: []].append(opening) }
            }
        }
        guard let shared = openings.filter({ $0.value.count * 2 > wordings.count }).max(by: { $0.key.count < $1.key.count })
        else { return "" }
        return commonest(shared.value) ?? ""
    }

    /// The value most of `values` are, and of two as common the first in order, so that the order they come in never decides.
    public static func commonest(_ values: [String]) -> String? {
        Dictionary(grouping: values, by: { $0 }).mapValues(\.count).min { ($1.value, $0.key) < ($0.value, $1.key) }?.key
    }

    // MARK: Which boxes are numbered together

    /// The number the National Archives' finding aid lists the series by, where the note prints it before the box, compared
    /// as ``compared(_:)`` compares: "5403" of "1973–77, Entry 5403" and of "E5403". Boxes are numbered within an entry.
    public var entryNumber: String? { Self.entry(in: wordsBeforeBox)?.number }

    /// An entry number that `words` print: as ``entryNumber`` compares it, and as they print it, "Entry 5403".
    public static func entry(in words: String) -> (number: String, printed: String)? {
        guard let match = entry.groups(in: words), let whole = match[0], let digits = match[1] ?? match[2] else { return nil }
        let number = compared(digits.text)
        return number.contains(where: \.isNumber) && number.count <= 16 ? (number, withoutMarks(whole.text)) : nil
    }

    /// ``wordsBeforeBox`` without the lot `lot`, which a list gives apart: "Subject Files, 1961–1962: Lot 63D135, Entry
    /// A1–5072" is "Subject Files, 1961–1962, Entry A1–5072".
    public func wordsBeforeBox(withoutLot lot: String?) -> String {
        guard let lot = lot?.trimmingCharacters(in: .whitespaces), !lot.isEmpty,
              let printed = Pattern(#"(?i)\bLots?(?:\s+Files?)?,?(?:\s+Nos?\.?)?\s*"# + NSRegularExpression.escapedPattern(for: lot) + #"(?![A-Za-z0-9])"#)
                .ranges(in: wordsBeforeBox).first
        else { return wordsBeforeBox }
        return [wordsBeforeBox[..<printed.lowerBound], wordsBeforeBox[printed.upperBound...]]
            .map { Self.withoutMarks(String($0)) }.filter { !$0.isEmpty }.joined(separator: ", ")
    }

    /// `words` without the spaces and marks that part them from what stands on either side, a bracket closed before them or
    /// opened after them included.
    static func withoutMarks(_ words: String) -> String {
        func parts(_ character: Character, _ bracket: String) -> Bool {
            character.isWhitespace || ",;:.–—-".contains(character) || bracket.contains(character)
        }
        let opened = words.drop { parts($0, ")]") }
        return String(opened.reversed().drop { parts($0, "([") }.reversed())
    }

    /// The record group that a name ends in where two share the name.
    private static let named = Pattern(#", RG (\d+)$"#)
    /// A span of years whose second is cut short. No space may part it from the word before: "Central Files1970-73".
    private static let yearSpan = Pattern(#"(?<!\d)(1[89]\d\d|20\d\d)\s*[–—-]\s*(\d\d)(?!\d)"#)
    private static let clauseEnd = Pattern(#"[,:;]\s+"#)
    private static let entry = Pattern(#"\bEntry(?:\s+No\.)?\s*((?:(?!\s+Lots?\b)[^,;:])+)|\bE\s?(\d{4})\b"#)
}

// MARK: - SourceNoteParser.place

extension SourceNoteParser {

    /// Where `sourceNote` says its document is, as an Archives Visit lists it (``ArchivalPlace``), or `nil` for a note that is
    /// neither the National Archives' with a record group nor the Central Intelligence Agency's.
    ///
    /// - Parameters:
    ///   - sourceNote: The note as the index stores it.
    ///   - parsed: Its parse, whose series and box it takes where the parse has them.
    public static func place(of sourceNote: String, parsed: ParsedSourceNote) -> ArchivalPlace? {
        if case .ciaCollection(_, let box, _) = parsed { return intelligencePlace(of: sourceNote, box: box) }
        guard case .naraCollection(let recordGroup, let series, _, let box) = parsed else { return nil }
        let text = archiveClaim(of: citationText(of: sourceNote)).text
        let unit: ArchivalPlace.Unit, end: String.Index
        var office = ""
        let group = recordGroupEnd(recordGroup, in: text)
        if let (accession, range) = RecordsCenterAccession.first(in: text, recordGroup: recordGroup),
           !namesPost(String(text[..<range.lowerBound])) {
            unit = .accession(accession)
            end = range.upperBound
            // Past the record group, or past the archive where the number itself gives the group.
            let start = group.flatMap { $0 <= range.lowerBound ? $0 : nil } ?? archive.ranges(in: text).first?.upperBound ?? text.startIndex
            office = start <= range.lowerBound ? ArchivalPlace.withoutMarks(String(text[start..<range.lowerBound])) : ""
        } else if let named = seriesName(stored: series, from: group ?? text.startIndex, in: text) {
            unit = .series(named.name)
            end = named.end
        } else {
            unit = .recordGroup
            end = group ?? text.startIndex
        }
        var words = ""
        if box != nil, let printed = boxNumberRegex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(printed.range, in: text), end <= range.lowerBound {
            words = ArchivalPlace.withoutMarks(String(text[end..<range.lowerBound]))
        }
        return ArchivalPlace(unit: unit, recordGroup: recordGroup, box: box, wordsBeforeBox: words, wordsBeforeNumber: office)
    }

    /// Where a note of the Central Intelligence Agency's says its document is: in a job, by its number, or in none that it prints.
    ///
    /// The number is looked for outside parentheses, as the parse looks for it, since a copy's can stand in them, and the words around
    /// it are read with theirs: "DCI (McCone) Files".
    private static func intelligencePlace(of sourceNote: String, box: String?) -> ArchivalPlace {
        let claim = archiveClaim(of: citationText(of: sourceNote)), text = claim.text
        let agency = intelligenceAgency.ranges(in: text).first?.upperBound ?? text.startIndex
        let found = IntelligenceJob.first(in: claim.searched)
        let cited = found.flatMap { text.range(of: $0.cited) }
        var office = "", words = ""
        if let cited {
            office = ArchivalPlace.withoutMarks(String(text[(agency <= cited.lowerBound ? agency : text.startIndex)..<cited.lowerBound]))
        }
        let end = cited?.upperBound ?? agency
        if box != nil, let printed = boxNumberRegex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(printed.range, in: text), end <= range.lowerBound {
            words = ArchivalPlace.withoutMarks(String(text[end..<range.lowerBound]))
        }
        return ArchivalPlace(unit: found.map { .job($0.job) } ?? .agency, recordGroup: "", box: box, wordsBeforeBox: words, wordsBeforeNumber: office)
    }

    /// Whether `sourceNote` puts its document at the Washington National Records Center, in Suitland, Maryland, which keeps agencies'
    /// boxes until they pass to the National Archives: its own citation opens with the center's name. Most such notes are the
    /// National Archives' in the index, 1,683 of them; 19 cite a lot, and 122 have no archive there. A note that says further on
    /// that a copy is at the center doesn't put its document there.
    public static func isAtRecordsCenter(_ sourceNote: String) -> Bool {
        recordsCenter.matches(archiveClaim(of: citationText(of: sourceNote)).text)
    }

    /// Where a note of an agency's own files says its document is, where it puts it at the Washington National Records Center
    /// (``isAtRecordsCenter(_:)``) and prints a shipment's number there: in that shipment (row L182, the owner's answer 965). `nil` for
    /// any other note.
    ///
    /// Such a note prints no record group, so the parse gives it no archive, and its files' name stands for it: "Washington National
    /// Records Center, OSD Files: FRC 330–780002, Box 6" (`frus1969-76ve09p1` d10) is *OSD Files*. 112 notes of a full index at version
    /// 81 open so, in 38 volumes. All but two are read here: `FRC 330–4–083` is a misprint (`frus1969-76v24` d157), and *Bangkok
    /// Embassy Files* keep the embassy's name (`frus1961-63v24` d13), as every post's do (``ArchivalPlace``).
    ///
    /// - Parameters:
    ///   - sourceNote: The note as the index stores it.
    ///   - parsed: Its parse.
    public static func shipment(of sourceNote: String, parsed: ParsedSourceNote) -> ArchivalPlace? {
        guard case .namedFileSeries = parsed, isAtRecordsCenter(sourceNote) else { return nil }
        let text = archiveClaim(of: citationText(of: sourceNote)).text
        guard let (accession, range) = RecordsCenterAccession.first(in: text, recordGroup: "") else { return nil }
        let before = String(text[(archive.ranges(in: text).first?.upperBound ?? text.startIndex)..<range.lowerBound])
        guard !namesPost(before) else { return nil }
        // Three of them print the box before the number: "OASD/ISA Files, Box 24, FRC 73-A-1975".
        let files = before.replacingOccurrences(of: #"[\s,:;]+Box(?:es)?\s.*$"#, with: "", options: .regularExpression)
        let numbers = boxes(of: sourceNote, parsed: parsed)?.numbers ?? []
        return ArchivalPlace(unit: .accession(accession), recordGroup: "", box: numbers.isEmpty ? nil : numbers.joined(separator: " and "),
                             wordsBeforeBox: "", wordsBeforeNumber: ArchivalPlace.withoutMarks(files))
    }

    /// Where the record group ends in `text`, past a repeat of it ("RG 306, RG 306, DIRCTR Sub Files", `frus1917-72PubDipv06`),
    /// or `nil` where the number was read from an accession's.
    private static func recordGroupEnd(_ recordGroup: String, in text: String) -> String.Index? {
        let mention = Pattern(#"(?i)(?:\bRG[,.]?\s*-?|\bRecord Group\s+)"# + NSRegularExpression.escapedPattern(for: recordGroup) + #"\b"#)
        var end: String.Index?
        for range in mention.ranges(in: text) {
            if let past = end, text[past..<range.lowerBound].contains(where: { $0.isLetter || $0.isNumber }) { break }
            end = range.upperBound
        }
        return end
    }

    /// The name the note gives its series after `start`, and where it ends: the parse's, or, where the parse has none, the
    /// words up to a comma, a lot or a box.
    private static func seriesName(stored: String?, from start: String.Index, in text: String) -> (name: String, end: String.Index)? {
        let stored = stored?.trimmingCharacters(in: CharacterSet(charactersIn: ",;:").union(.whitespaces)) ?? ""
        if !stored.isEmpty, !groupAlone.matches(stored) {
            return (stored, (text.range(of: stored, range: start..<text.endIndex) ?? text.range(of: stored))?.upperBound ?? start)
        }
        guard start > text.startIndex else { return nil }
        // Past the marks after the record group, and past a lot that stands before the name: "RG 59, Lot 72 D 320: Presidential
        // and Secretary of State Correspondence with Heads of State" (`frus1969-76ve10` d161).
        var rest = String(text[start...]), passed = 0
        for lead in [marksBefore, lotBefore] {
            guard let range = lead.ranges(in: rest).first else { continue }
            passed += rest.distance(from: rest.startIndex, to: range.upperBound)
            rest = String(rest[range.upperBound...])
        }
        var depth = 0
        let end = rest.indices.first { index in
            switch rest[index] {
            case "(", "[": depth += 1
            case ")", "]": depth = max(0, depth - 1)
            default: return depth == 0 && nameEnd.matches(String(rest[index...].prefix(12)))
            }
            return false
        } ?? rest.endIndex
        let name = ArchivalPlace.withoutMarks(String(rest[..<end]))
        guard name.count <= 200, name.contains(where: \.isLetter) else { return nil }
        return (name, text.index(start, offsetBy: passed + rest.distance(from: rest.startIndex, to: end)))
    }

    /// Whether `words` name a post abroad, whose files keep its name.
    static func namesPost(_ words: String) -> Bool { post.matches(words) }

    private static let post = Pattern(#"\b(?:Embassy|Consulate|Legation)\b"#)
    private static let intelligenceAgency = Pattern(#"\bCentral Intelligence Agency\b|\bCIA\b"#)
    /// "Washington National Records Center" at the head of a citation, with the forms it is misprinted in: "Record Center",
    /// "Federal Records Center".
    private static let recordsCenter = Pattern(#"^(?i:(?:Washington\s+)?(?:National|Federal)\s+Records?\s+Center\b|WNRC\b)"#)
    /// The archive a citation opens with, the center or the National Archives.
    private static let archive = Pattern(
        #"^(?i:(?:Washington\s+)?(?:National|Federal)\s+Records?\s+Center\b|WNRC\b|National\s+Archives\b(?:\s+and\s+Records\s+Administration\b)?)"#)
    private static let groupAlone = Pattern(#"^(?:RG|Record Group)\s*\d+$"#)
    private static let marksBefore = Pattern(#"^[\s,.:;)\]]+"#)
    private static let lotBefore = Pattern(#"^(?i:Lots?)(?:\s+(?i:Files?))?(?:\s+Nos?\.?)?\s*\d[\w –—-]*?[:,]\s*"#)
    /// A comma, but not one before "Jr."; or a lot or a box, with the mark before it.
    private static let nameEnd = Pattern(#"^(?:,(?!\s+Jr\b)|[:;.,]?\s+(?:Lots?\b|Box(?:es)?\s))"#)
}

// MARK: - PrintedBoxes

/// The boxes a source note puts its document in, and what it prints before them, as an Archives Visit lists them (row L182, the
/// owner's answer 949): of "Carter Library, National Security Affairs, Brzezinski Material, Subject File, Box 38, …", box 38, under
/// "Brzezinski Material, Subject File". A library's note is read so, and one that cites a lot through the Department of State or an
/// agency's own files. The National Archives' notes are ``ArchivalPlace``'s.
///
/// The words are what tell two boxes of one number apart. In *China, 1977–1980*, box 38 is the Trip File's (`frus1977-80v13`
/// d106), the Oksenberg Subject File's (d201) and the Subject File's (d311).
public struct PrintedBoxes: Equatable, Sendable {
    /// The boxes, as the note prints them: `38`, `H–116`, `CL 344`, `94E`. Two for "Boxes H–67 and H–68", and one for a span,
    /// `570–573`. Empty where the note prints none.
    public let numbers: [String]
    /// What the note prints between the name its entry goes by, a collection's or a lot's or its files', and the first box. Empty where
    /// it prints nothing there, or no box.
    public let wordsBefore: String

    /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
    public init(numbers: [String], wordsBefore: String) {
        self.numbers = numbers
        self.wordsBefore = wordsBefore
    }

    /// The boxes `text` prints after `start`, outside parentheses, where a note names a copy: the first "Box", with any joined to
    /// it by "and".
    static func first(in text: String, after start: String.Index) -> PrintedBoxes {
        for match in printed.matches(in: text) {
            guard let whole = match[0], whole.range.lowerBound >= start, !isInParentheses(whole.range.lowerBound, in: text),
                  let named = match[1] ?? match[2] else { continue }
            return PrintedBoxes(numbers: match[1] == nil ? [ArchivalPlace.withoutMarks(named.text)] : eachNumber(in: named.text),
                                wordsBefore: ArchivalPlace.withoutMarks(String(text[start..<whole.range.lowerBound])))
        }
        return PrintedBoxes(numbers: [], wordsBefore: "")
    }

    /// Each number of "H–67 and Box H–68" or "H–176 and 177". One printed without the letters of the first takes them.
    private static func eachNumber(in list: String) -> [String] {
        var parts: [String] = [], from = list.startIndex
        for gap in joint.ranges(in: list) + [list.endIndex..<list.endIndex] {
            parts.append(String(list[from..<gap.lowerBound]))
            from = gap.upperBound
        }
        let letters = parts.first.flatMap { lettersBefore.groups(in: $0)?[0]?.text } ?? ""
        return parts.map { part in
            (part.first?.isLetter == true ? part : letters + part)
                .replacingOccurrences(of: #"\s*([–—-])\s*"#, with: "$1", options: .regularExpression)
        }
    }

    /// One box's number: letters before it, in as many as three groups (`TS SCI 17`), after it (`94E`, `17 cl`), and a second number
    /// where it is a span (`83–87`). `CL 2 04` is how `frus1969-76v22` d63 prints CL 204.
    private static let number = #"(?:[A-Z]{1,4}(?:\s?[–—-]\s?|\s)?){0,3}\d+(?:\s\d{2,3}(?=\s*(?:[,.;:]|$)))?(?:\s?cl\b|[A-Za-z]{1,2}(?![A-Za-z0-9]))?"#
        + #"(?:\s?[–—-]\s?(?:[A-Z]{1,3}[–—-])?\d+)?(?![A-Za-z0-9])"#
    private static let word = #"[Bb]ox(?:es)?(?:\s+|[–—-])"#
    /// The word and its numbers; or, where a box has a name instead, the name: "Box President’s Evening Reading" (`frus1981-88v24`
    /// d322).
    private static let printed = Pattern(#"\b\#(word)(?:(\#(number)(?:\s(?:and|&)\s(?:\#(word))?\#(number))*)|([A-Z][^,.;:]*))"#)
    private static let joint = Pattern(#"\s(?:and|&)\s(?:\#(word))?"#)
    private static let lettersBefore = Pattern(#"^\D*"#)
}

extension SourceNoteParser {

    /// The boxes that a note puts its document in, where the entry it's listed under is a library's collection, a lot cited through
    /// the Department of State, or an agency's own files; `nil` for every other note.
    ///
    /// The note gives them after the entry's name, and none where the name is the box: "Nixon Presidential Materials, Box 1039, Files
    /// for the President" (`frus1969-76v07` d254).
    ///
    /// - Parameters:
    ///   - sourceNote: The note as the index stores it.
    ///   - parsed: Its parse, whose collection, lot or files it reads after.
    public static func boxes(of sourceNote: String, parsed: ParsedSourceNote) -> PrintedBoxes? {
        let library: String?, name: String
        switch parsed {
        case .presidentialLibrary(let holder, let collection, _): (library, name) = (holder, collection)
        // The number alone, where the parse has the box in it: "Lot 55F–139 Box 2" (`frus1945v04` d733).
        case .lotFile(_, let lot, _): (library, name) = (nil, lot.range(of: " Box").map { String(lot[..<$0.lowerBound]) } ?? lot)
        case .namedFileSeries(let files, _): (library, name) = (nil, files)
        default: return nil
        }
        let text = archiveClaim(of: citationText(of: sourceNote)).text
        // The parse gives some libraries one name for the several that the notes print.
        let holder = library.flatMap { text.range(of: $0) ?? nixonMaterialsRange(in: text) ?? earliestLibraryKeyword(in: text)?.range }
        let start = holder?.upperBound ?? text.startIndex
        var end = text.range(of: name, range: start..<text.endIndex)?.upperBound ?? start
        // Past the rest of a lot's misprinted number: "Lot 57D2S4", which the parse reads as 57D2S (`frus1950v01` d246).
        while end < text.endIndex, text[end].isNumber { end = text.index(after: end) }
        return PrintedBoxes.first(in: text, after: end)
    }
}

/// Whether `index` stands inside parentheses in `text`, where a note names a copy of its document.
private func isInParentheses(_ index: String.Index, in text: String) -> Bool {
    let before = text[..<index]
    return before.filter { $0 == "(" }.count > before.filter { $0 == ")" }.count
}

// MARK: - Pattern

/// A pattern these readers read a note by, compiled once.
private struct Pattern: Sendable {
    /// One group of a match: its text and its place.
    struct Group { let text: String, range: Range<String.Index> }

    private let regex: NSRegularExpression?

    init(_ pattern: String) { regex = try? NSRegularExpression(pattern: pattern) }

    /// Every match in `text`, each with its groups, the whole match first.
    func matches(in text: String) -> [[Group?]] {
        (regex?.matches(in: text, range: NSRange(text.startIndex..., in: text)) ?? []).map { match in
            (0..<match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { Group(text: String(text[$0]), range: $0) } }
        }
    }

    /// The first match's groups, the whole match first.
    func groups(in text: String) -> [Group?]? { matches(in: text).first }

    /// Every match's place in `text`.
    func ranges(in text: String) -> [Range<String.Index>] { matches(in: text).compactMap { $0[0]?.range } }

    /// Whether `text` holds a match.
    func matches(_ text: String) -> Bool { regex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil }
}
