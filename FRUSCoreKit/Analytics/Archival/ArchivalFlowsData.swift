// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// SourceNoteKit is a module of its own in a package; Xcode compiles its sources into the app target (project.yml), where
// its types are already in this module and the import is compiled out.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - ArchivalFlowDirection

/// Which way a focused hand-off runs.
public enum ArchivalFlowDirection: String, CaseIterable, Identifiable, Sendable {
    /// References *out of* documents drawn from the focus.
    case outgoing
    /// References *into* documents drawn from the focus.
    case incoming

    public var id: String { rawValue }

    /// Segment label.
    public var title: String {
        switch self {
        case .outgoing:
            return String(localized: "archival.flows.outgoing", defaultValue: "Outgoing")
        case .incoming:
            return String(localized: "archival.flows.incoming", defaultValue: "Incoming")
        }
    }
}

// MARK: - ArchivalFlowLayer

/// Which body of references the Flows diagram is drawing (#784), and between what: the four entries of its one menu.
///
/// The layers are the same claim shape — *the editors, annotating material from this
/// collection, sent the reader to that one* — over two different bodies of evidence, and they must
/// never be added together:
///
/// - ``betweenPrinted``, ``betweenCentralFiles`` and ``betweenCollectionsAndFiles`` count references from one **printed**
///   document to another (`provenance-flow-index.json`, #764), by its number or by its page. The first draws them between the
///   collections the two documents came from, the second between the State Department's central files, and the third from one
///   kind to the other. Of the volumes that cover the years before 1945 most have none from one collection to another, because
///   their source notes name no collection. Those notes give a file's number, so their references are in the second. From 1950
///   on, most notes that give a number name the Department's Central Files too. The first counts such a document under the
///   Central Files, and the third under its file, so a reference can be in both.
/// - ``toUnprinted`` counts references to material FRUS **did not print**
///   (`external-citation-index.json`, #784) — the third body of archival evidence, and the one
///   thing the Flows mode could not previously show. It draws collections alone: citations to a central file are counted by
///   volume, and not by the file that cites them.
///
/// Version history:
///   1.1 — 2026-12-29 (row L188, the owner's answer 947): ``betweenCentralFiles``
///   1.2 — 2026-12-30 (row L208, the owner's answers 969, 1003 and 1011): ``betweenCollectionsAndFiles``
public enum ArchivalFlowLayer: String, CaseIterable, Identifiable, Sendable {
    /// References between two printed documents, by the collections they came from.
    case betweenPrinted
    /// References between two printed documents, by the State Department's central files they came from.
    case betweenCentralFiles
    /// References between two printed documents, one from a collection and one from a central file.
    case betweenCollectionsAndFiles
    /// References to archival material the volume did not print.
    case toUnprinted

    public var id: String { rawValue }

    /// Whether central files are at an end of what it draws.
    public var hasFiles: Bool { self == .betweenCentralFiles || self == .betweenCollectionsAndFiles }

    /// Segment label.
    public var title: String {
        switch self {
        case .betweenPrinted:
            return String(localized: "archival.flows.layer.collections",
                          defaultValue: "Between collections")
        case .betweenCentralFiles:
            return String(localized: "archival.flows.layer.centralFiles",
                          defaultValue: "Between central files")
        case .betweenCollectionsAndFiles:
            return String(localized: "archival.flows.layer.crossing",
                          defaultValue: "Between collections and central files")
        case .toUnprinted:
            return String(localized: "archival.flows.layer.unprinted",
                          defaultValue: "To unprinted material")
        }
    }
}

// MARK: - CentralFile

/// One of the State Department's central files, as FRUS's source notes cite it: a number of the decimal file (`793.94`), or a
/// designation of the Subject-Numeric File with its country (`POL 27 VIET S`).
///
/// It is the grain a reader asks for at the National Archives. The Collections ranking folds a designation to its group
/// (`POL 27`), so that a chart of twelve bars can rank it; a diagram of what leads where has no need to, and folding would
/// turn every reference from the war's file to Vietnam's elections into one from a group to itself.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188, the owner's answer 947)
///   1.1 — 2026-12-31 (row L209, the owner's answer 976): the names a search finds it by, ``searchNames``
///   1.2 — 2026-12-31 (row L214, the owner's answer 1102): the number its other places are filed under, ``countryNumber``
///   1.3 — 2026-12-31 (row L215, the owner's answer 1122): a number that the Department gave two meanings is two files, each with its
///          own ``years``
public struct CentralFile: Identifiable, Hashable, Sendable {
    /// The number, as a source note writes it and a pull slip needs it.
    public let key: String
    /// What the Department's filing manuals say the number means ("China and Japan"), or `nil` where the app can't say. It ends with
    /// the file's ``years`` where it has them: "Greece — Political affairs (1910–1949)".
    public let name: String?
    /// The other places the number's country code also names, alphabetically (#1257): Thailand, for `892.00`'s Siam.
    public let otherNames: [String]
    /// The country's number that ``otherNames`` are filed under (`92`), or `nil` where there are none (row L214).
    public var countryNumber: String? = nil
    /// The other names a search finds the file by, which aren't other places: what *FRUS* prints for a World War's file, "European War
    /// 1939" for `740.0011-EW`, and the two countries of a number whose name has them in other words (row L209).
    public var searchNames: [String] = []
    /// The years the number had this meaning, where it had another too, or `nil`: `868.00` is Greece's until 1949, and Yugoslavia's from
    /// 1950 (row L215, the owner's answer 1122).
    public var years: ClosedRange<Int>? = nil

    /// The file, told apart from another with its number: `868.00|1910-1949` (``CentralFileID``).
    public var id: String { CentralFileID(number: key, years: years).text }

    /// The number for a sentence with no room for the name: "793.94", or "868.00 (1910–1949)" where another file has it too.
    public var numberInWords: String { years.map { DecimalClassLabelTable.dated(key, $0) } ?? key }

    /// The number and its meaning on one line: "793.94, China and Japan".
    public var title: String {
        guard let name else { return key }
        return String(format: String(localized: "archival.flows.file.title %@ %@", defaultValue: "%1$@, %2$@"), key, name)
    }
}

// MARK: - CentralFileNames

/// What each of the central files is called over the whole series.
///
/// A file's meaning comes from the years of the volumes whose source notes cite it, as the Collections ranking's does
/// (`ArchivalCollectionsData`), since the Department gave its numbers new meanings in 1950. The ranking asks within one era,
/// and this asks of every volume, so many of the largest files are cited on both sides of 1950. `893.00`, the largest of
/// those, is in volumes from 1910 to 1960. **A number that had two meanings is two files** (the owner's answer 1122), and the flow index
/// says which of them each document is from: `893.00` is "China — Political affairs (1910–1949)" and "China — Economic matters
/// (1950–1963)". A number cited on both sides whose manuals agree is one, and so is one that only some of them can read
/// (`DecimalClassLabelTable.file(_:citedIn:)`).
///
/// Version history:
///   1.0 — 2026-12-29 (row L188, the owner's answer 947)
///   1.1 — 2026-12-31 (row L215, the owner's answer 1113): a file's years carry its documents in each volume's, which decide where
///          the manuals differ
///   1.2 — 2026-12-31 (row L215, the owner's answer 1122): a file with years of its own is named by the manuals of those
public struct CentralFileNames: Sendable {

    /// The years of the volumes that cite each file, with its documents in each.
    private let years: [String: FileYears]
    /// The decimal file's manuals.
    private let labels: DecimalClassLabelTable?
    /// The Subject-Numeric File's handbooks.
    private let subjectNumericLabels: SubjectNumericLabelTable?

    /// Reads the years each file is cited in.
    ///
    /// - Parameters:
    ///   - usage: The usage index, whose class keys are the files, or `nil` when it failed to load, which names none.
    ///   - coverage: The volumes' years, by id. A volume that isn't there adds nothing.
    ///   - labels: The decimal file's label table, or `nil`, which leaves its files as numbers.
    ///   - subjectNumericLabels: The Subject-Numeric File's, or `nil`, which leaves its files as they are cited.
    public init(usage: CollectionUsageIndex?, coverage: [String: ArchivalVolumeCoverage],
                labels: DecimalClassLabelTable?, subjectNumericLabels: SubjectNumericLabelTable?) {
        var years: [String: FileYears] = [:]
        if let usage {
            let spans = usage.volumes.map { coverage[$0].map { $0.firstYear...$0.lastYear } }
            years.reserveCapacity(usage.classKeys.count)
            for row in usage.classes where usage.classKeys.indices.contains(row.key) {
                var cited = FileYears()
                for (volume, documents) in zip(row.volumes, row.counts) where spans.indices.contains(volume) {
                    if let span = spans[volume] { cited.add(documents, in: span) }
                }
                if cited.span != nil { years[usage.classKeys[row.key]] = cited }
            }
        }
        self.years = years
        self.labels = labels
        self.subjectNumericLabels = subjectNumericLabels
    }

    /// A file with its meaning, where the manuals of its years give one.
    ///
    /// - Parameter id: The file, as the flow index writes it: its number, with its years where another file has the number too
    ///   (``CentralFileID``).
    /// - Returns: The file.
    public func file(_ id: String) -> CentralFile {
        let id = CentralFileID(id), key = id.number
        if let own = id.years {
            let named = labels?.file(key, in: own) ?? .init()
            return CentralFile(key: key, name: named.name.map { DecimalClassLabelTable.dated($0, own) }, otherNames: named.otherNames,
                               countryNumber: named.countryNumber, searchNames: named.searchNames, years: own)
        }
        guard let years = years[key], let span = years.span else { return CentralFile(key: key, name: nil, otherNames: []) }
        if CollectionKeying.isSubjectNumericClass(key) {
            // The country is part of the file here, so the reading is the leaf's, not the ranking's group's. A category cited
            // alone has only the group's: "Files with no subject number".
            let name = subjectNumericLabels?.leafGloss(for: key, coveringYears: span)
                ?? subjectNumericLabels?.gloss(for: key, coveringYears: span)
            return CentralFile(key: key, name: name, otherNames: [])
        }
        let named = labels?.file(key, citedIn: years) ?? .init()
        return CentralFile(key: key, name: named.name, otherNames: named.otherNames, countryNumber: named.countryNumber,
                           searchNames: named.searchNames)
    }
}

// MARK: - ArchivalFlowChoice

/// One line of the list that Flows' focus is chosen from: a central file, or a collection beside the files, how many
/// references it is at an end of, and the other name a search found it by, where it did.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188, the owner's answer 947), as `CentralFileChoice`
///   1.1 — 2026-12-30 (row L208, the owner's answer 1012): a collection too, found by its name, by who holds it, or by its lot's
///          number, in the one list for Flows between collections and central files
///   1.2 — 2026-12-31 (row L209): a file is found by its ``CentralFile/searchNames`` too
///   1.3 — 2026-12-31 (row L214, the owner's answer 1103): and by a country's other spelling
///   1.4 — 2026-12-31 (row L215, the owner's answer 1122): a number that is two files has a line for each, and finds both (``listedName``)
public struct ArchivalFlowChoice: Identifiable, Equatable, Sendable {

    /// What a line is of.
    public enum Subject: Equatable, Sendable {
        /// A collection, by its record.
        case collection(AuthorityCollectionRecord)
        /// A central file.
        case file(CentralFile)
    }

    /// The collection or the file.
    public let subject: Subject
    /// The references it is at an end of, on the layer the list is for.
    public let references: Int
    /// The file's other name that the search matched, where that matches better than its number and its name do: "Thailand",
    /// for Siam's, and "European War 1939", for the Second World War's in Europe.
    public var foundBy: String? = nil
    /// The number, the name and each other name, as a search compares them. A collection's number is its lot's, and its name has
    /// who holds it beside it.
    private let number: String, name: SearchText, others: [SearchText]
    /// The other names as they are written, in ``others``' order: what *FRUS* prints for a file, its country's other spellings, then the
    /// other places of its number.
    private let otherNames: [String]

    /// The file (``CentralFile/id``), or the collection's id.
    public var id: String {
        switch subject {
        case .collection(let record): record.id
        case .file(let file): file.id
        }
    }

    /// The file, or `nil` for a collection.
    public var file: CentralFile? { if case .file(let file) = subject { file } else { nil } }

    /// The collection, or `nil` for a file.
    public var collection: AuthorityCollectionRecord? { if case .collection(let record) = subject { record } else { nil } }

    /// A file in the list, with what a search of it compares made once.
    ///
    /// - Parameters:
    ///   - file: The file.
    ///   - references: The references it is at an end of.
    public init(file: CentralFile, references: Int) {
        subject = .file(file)
        self.references = references
        number = SearchText(file.key).together
        name = SearchText(file.name ?? "")
        // A country's other spelling finds the file with its subject too, and is all that the list says: "(also Roumania)".
        let spelled = ([file.name].compactMap(\.self) + file.searchNames).flatMap(DecimalClassLabelTable.inOtherSpellings)
        otherNames = file.searchNames + spelled.map(\.spelling) + file.otherNames
        others = (file.searchNames + spelled.map(\.name) + file.otherNames).map(SearchText.init)
    }

    /// A collection in the list, the same way.
    ///
    /// - Parameters:
    ///   - collection: The collection's record.
    ///   - references: The references it is at an end of.
    public init(collection: AuthorityCollectionRecord, references: Int) {
        subject = .collection(collection)
        self.references = references
        number = SearchText(collection.lotFileNorm ?? "").together
        name = SearchText([collection.name, collection.repositoryName].compactMap(\.self).joined(separator: " "))
        otherNames = []
        others = []
    }

    /// The choices a search finds, the closest first: the file with that number, then those that begin with it, then those
    /// with each word typed as a word of their name or of an other name, then those that hold it as a part of one. Each group
    /// keeps the list's order, so "russia" opens with 861.00, which the manuals also list as Russia's, and Sakhalin Island's
    /// "Russian portion" comes after.
    ///
    /// Spaces, case and accents don't count, so `pol27` finds `POL 27 VIET S` and "indochina" finds Indo China. Words may be
    /// in any order and in either the number or the name: "china financial". A document's whole number finds its file, since
    /// what follows the slash in `793.94/7465` numbers the document inside it. An office's symbol has a slash and no number
    /// before it, so `S/S` is looked for whole.
    ///
    /// A lot is found by its number however FRUS prints it: `54 D 270`, "Lot 54D270" and `54-D270` each find `Lot 54–D270`.
    ///
    /// - Parameters:
    ///   - query: What the reader typed.
    ///   - choices: The list, in the order to keep.
    /// - Returns: The choices found, or all of them when nothing was typed.
    public static func matching(_ query: String, among choices: [ArchivalFlowChoice]) -> [ArchivalFlowChoice] {
        let beforeSlash = query.prefix { $0 != "/" }
        let typed = beforeSlash.contains(where: \.isNumber) ? String(beforeSlash) : query
        let wanted = SearchText(typed).together
        guard !wanted.isEmpty else { return choices }
        let digits = wanted.filter { $0.isLetter || $0.isNumber }
        let lot = digits.hasPrefix("lot") ? String(digits.dropFirst(3)) : digits
        let parts = typed.split(whereSeparator: \.isWhitespace).map { SearchText(String($0)) }
        var found: [[ArchivalFlowChoice]] = [[], [], [], []]
        for choice in choices {
            // A lot's number is compared without the dashes and the "Lot" that FRUS prints or leaves out.
            let number = choice.file == nil ? lot : wanted
            func hasWords(_ text: SearchText) -> Bool {
                parts.allSatisfy {
                    // The letters of `S/S` are words of "President’s Secretary’s File" too.
                    $0.together == choice.number || (!$0.words.isEmpty && $0.words.isSubset(of: text.words)
                                                     && (!$0.together.contains("/") || text.together.contains($0.together)))
                }
            }
            func holds(_ text: SearchText) -> Bool {
                let line = choice.number + "\n" + text.together
                return line.contains(wanted) || parts.allSatisfy { line.contains($0.together) }
            }
            func find(_ group: Int, where matches: (SearchText) -> Bool) -> Bool {
                var match = choice
                if !matches(choice.name) {
                    guard let other = choice.others.firstIndex(where: matches) else { return false }
                    match.foundBy = choice.otherNames[other]
                }
                found[group].append(match)
                return true
            }
            if !number.isEmpty, choice.number == number {
                found[0].append(choice)
            } else if !number.isEmpty, choice.number.hasPrefix(number) {
                found[1].append(choice)
            } else if !find(2, where: hasWords) {
                _ = find(3, where: holds)
            }
        }
        return found.flatMap { $0 }
    }

    /// A text as a search compares it, in one case and with no accents: with nothing between its letters, and word by word.
    private struct SearchText: Hashable, Sendable {
        /// The text without its spaces.
        let together: String
        /// Its words, without the punctuation between them.
        let words: Set<String>

        init(_ text: String) {
            let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            together = folded.filter { !$0.isWhitespace }
            words = Set(folded.split { !$0.isLetter && !$0.isNumber }.map(String.init))
        }
    }
}

// MARK: - ArchivalFlowEndpoint

/// One block in the hand-off diagram.
public struct ArchivalFlowEndpoint: Identifiable, Sendable, Equatable {
    /// Authority collection id, a central file's (``CentralFile/id``), or ``ArchivalFlowsData/remainderId`` for the folded block.
    public let id: String
    /// Display label, disambiguated within the diagram.
    public let label: String
    /// The name of the collection's repository, for the block's caption. `nil` on the remainder block.
    public let repository: String?
    /// Custodian bucket, which colours the block and its ribbon.
    public let category: ArchivalRepositoryCategory
    /// References along this edge.
    public let count: Int
    /// Collections or files folded into this block — zero for a real endpoint.
    public let foldedCount: Int
    /// The central file at this end, or `nil` for a collection and for the remainder block.
    public var file: CentralFile? = nil

    /// Whether this is the folded remainder rather than one collection.
    public var isRemainder: Bool { foldedCount > 0 }

    /// Who holds the collection, for the line under its label; `nil` where the label ends in it already: "NSC Institutional Files · Nixon
    /// Library", where another of the diagram's collections has the first name too (row L209, from L208).
    public var holderUnderLabel: String? { repository.flatMap { label.hasSuffix($0) ? nil : $0 } }

    /// What VoiceOver calls this end: a file by its number and what that means, "893.51, China — Financial conditions", and a collection
    /// by its name and who holds it, "National Security Files, Kennedy Library", which the page has under the name (row L214).
    public var spokenName: String { file?.title ?? [label, holderUnderLabel].compactMap(\.self).joined(separator: ", ") }
}

// MARK: - ArchivalFlowsData

/// The Flows mode's derivation over the bundled `provenance-flow-index.json` (#764).
///
/// ## Read this before rendering a ribbon
/// **94.6% of these references are footnotes** — 152,349 of 161,107 on the shipped artifact. A
/// ribbon therefore says *the editors, annotating material from this collection, sent the reader
/// to material from that one*. It does **not** say the two archives cite each other. The
/// percentage is recomputed from the artifact's own `coverage` block rather than written down
/// here, so the disclosure cannot go stale against a regenerated index.
///
/// ## Three things the approved design asks for that this data cannot support
/// 1. **The year-range chip.** Verified twice: the artifact's only volume-shaped fields are the
///    two scalars `volumesScanned` and `volumesWithEdges`, and the generator aggregates into a
///    `Pair(from:to:)` that carries the two unit ids and nothing else. A time filter needs a
///    schema-2 regeneration; it is not a view-layer omission.
/// 2. **A diagram that mixes the two axes.** The approved design had a class focus beside the collections'. Files are drawn since
///    row L188 (the owner's answer 947), as a layer of their own, and row L208 (969) draws what runs from one kind to the other.
///    In every diagram the blocks at one side are all collections or all files. The file axis is thin, 28,092 references over
///    15,085 pairs, and two pairs in three rest on one.
/// 3. **"Browse these citations in your library."** No query joins `cross_references` to
///    `document_sources`, and `cross_references.reference_type` defaults body-text references to
///    `"footnote"`, so a local browse could not reproduce the split this whole surface is framed
///    around. The flow card offers Archival Neighbors on either endpoint instead — a route that
///    exists and answers a question this data really does support.
///
/// ## Between central files (row L188)
/// `ArchivalFlowLayer.betweenCentralFiles` runs the same diagram over the index's other axis. A file is drawn as it is cited
/// (``CentralFile``), and never folded. 39,832 of that axis's references stay inside one file, more than run between two, so
/// the page gives both numbers. A number that had two meanings is two files (row L215, the owner's answer 1122), and no reference in the
/// series runs from one of them to the other.
///
/// ## Between collections and central files (row L208)
/// `ArchivalFlowLayer.betweenCollectionsAndFiles` has a collection at one end and a file at the other: 16,307 references over 6,715
/// pairs. The focus is either, and the blocks are the other kind. A document whose note gives a number counts under its file,
/// though most such notes from 1950 on name the Central Files too, so 7,558 of these references are also in the layer between
/// collections, and the page says so (``CrossingFacts``).
///
/// ## The unprinted layer (#784)
/// `ArchivalFlowLayer.toUnprinted` runs the same diagram over `external-citation-index.json` —
/// footnote citations of material FRUS did not print. It answers limitation 1 above only in part:
/// that artifact *is* per-volume, so an era statement is possible, and ``ExternalFacts/eraSpan``
/// makes it. What it cannot do is claim the pre-war reach #784 predicted; see
/// `ExternalCitationIndex`'s own note for the measurement that refutes it.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
///   1.1 — Session 2026-08-10 (#784): the unprinted layer and its disclosures
///   1.2 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
///   1.3 — 2026-12-06 (row L118, the owner's answer 260): `seriesCount`, the count and the day of the layer's file
///   1.4 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.5 — 2026-12-22 (row L171, the owner's answer 798): `volumesBetweenCollections`, which the captions and the export state
///   1.6 — 2026-12-23 (row L176, the owner's answer 834): the unprinted layer's facts count the volumes whose citations it
///          can draw (``ExternalFacts/volumesMatched``), and its years are theirs
///   1.7 — 2026-12-29 (row L188, the owner's answer 947): the layer between central files
///          (``corpusWideFiles(index:names:)``, ``focused(onFile:direction:index:names:)``)
///   1.8 — 2026-12-30 (row L208, the owner's answers 969 and 1003): the layer between collections and central files
///          (``corpusWideCrossing(index:authority:names:)``, ``focusedCrossing(on:direction:index:names:)``,
///          ``focusedCrossing(onFile:direction:index:authority:names:)``), and the block that folds the rest is named by what it folds
///   1.9 — 2026-12-30 (row L208, the owner's answer 1071): a block has its repository's name, where two of them had the keyword
///          the authority is built on ("Nixon", "Naval Historical")
///   1.10 — 2026-12-31 (row L209, from L208): a block whose label has the holder doesn't say it again
///          (``ArchivalFlowEndpoint/holderUnderLabel``)
///   1.11 — 2026-12-31 (row L214): VoiceOver says who holds a collection, as its block shows it (``ArchivalFlowEndpoint/spokenName``)
///   1.12 — 2026-12-31 (row L215, the owner's answer 1122): a file is asked for by its ``CentralFile/id``, since a number can be two
public struct ArchivalFlowsData: Sendable, Equatable {

    /// The id of the folded remainder block.
    public static let remainderId = "archival.flows.remainder"

    /// Endpoint blocks drawn before folding begins.
    public static let endpointCap = 10

    /// Corpus-wide pairs listed when nothing is focused.
    public static let topPairCap = 15

    /// The focused collection, or `nil` for the corpus-wide view and for a file's.
    public let focus: AuthorityCollectionRecord?
    /// The focus's own custodian bucket.
    public let focusCategory: ArchivalRepositoryCategory?
    /// Destination (or origin) blocks, heaviest first, with the tail folded into one remainder.
    public let endpoints: [ArchivalFlowEndpoint]
    /// Every endpoint, unfolded — what the remainder block expands to.
    public let allEndpoints: [ArchivalFlowEndpoint]
    /// References along the drawn edges, remainder included.
    public let totalReferences: Int
    /// References from the focus to itself, which the diagram excludes.
    public let sameUnitReferences: Int
    /// The corpus-wide heaviest pairs, for the unfocused state.
    public let topPairs: [(source: ArchivalFlowEndpoint, target: ArchivalFlowEndpoint)]
    /// Footnote share of all document-to-document references, `0...1`.
    public let footnoteShare: Double
    /// Volumes contributing at least one reference.
    public let volumesWithEdges: Int
    /// Volumes scanned.
    public let volumesScanned: Int
    /// References between two *different* central files across the whole series.
    ///
    /// Read off the artifact rather than written into the caveat, for the same reason the
    /// footnote share is: a regenerated index that changed either figure would leave a
    /// hard-coded sentence quietly wrong.
    public let classBetweenReferences: Int
    /// Distinct pairs those references spread over.
    public let classBetweenPairs: Int
    /// References that stay inside one central file, across the whole series, which the layer between files leaves out.
    /// `nil` on the other layers.
    public var classSameUnitReferences: Int? = nil
    /// The focused central file, or `nil` for a collection's view and for the corpus-wide one.
    public var focusFile: CentralFile? = nil
    /// Which body of references this is (#784). Defaults to the printed layer, so every existing
    /// construction keeps its meaning.
    public var layer: ArchivalFlowLayer = .betweenPrinted
    /// The disclosures the unprinted layer owes, or `nil` on the printed layer.
    public var externalFacts: ExternalFacts?
    /// What the layer between collections and central files draws from, across the whole series. `nil` on the other layers, and over
    /// a file made before row L208.
    public var crossingFacts: CrossingFacts? = nil
    /// Volumes with a reference from one collection to a different one, which is what the layer between collections draws (the
    /// owner's answer 798). `nil` on the other layers, and over a file made before index version 81, which doesn't say.
    public var volumesBetweenCollections: Int?
    /// Volumes with a reference from one central file to a different one, which is what the layer between files draws. `nil` on
    /// the other layers, and over a file made before index version 81.
    public var volumesBetweenFiles: Int? = nil
    /// How many volumes the layer's file counted, and the day it counted them: the flow index's on the printed
    /// layer, the external-citation index's on the unprinted one (row L118, the owner's answer 260).
    ///
    /// The two files are counted on different days, so each layer names its own. An export's corpus line reads it
    /// (`ArchivalAnalyticsExport.flows`); `nil` names no count and claims no whole series.
    public var seriesCount: AnalyticsProvenance.SeriesCount? = nil

    /// What the unprinted layer has to say about itself (#784).
    ///
    /// Every field is read off the artifact rather than written into a sentence, so a regenerated
    /// index cannot leave the copy quietly wrong.
    public struct ExternalFacts: Sendable, Equatable {
        /// Archival units named in footnotes, before the authority join.
        public let referencesFound: Int
        /// Of those, the ones that resolved to a collection — what the diagram can draw from.
        public let referencesJoined: Int
        /// Volumes with one of those (`ExternalCitationIndex.volumesCitingCollections`).
        public let volumesMatched: Int
        /// Share whose unit came from an `Ibid.` rather than a phrase of its own, `0...1`.
        public let inheritedShare: Double
        /// The years those volumes cover, from the first to the last, when the manifest supplies them.
        ///
        /// This exists because #784's headline claim — that footnote citations reach 1910–1945 —
        /// **does not survive its own scope**. See `ExternalCitationIndex`'s note: the pre-war
        /// signal is entirely in the decimal-file channel the issue defers. The surface states the
        /// span the data has instead of the one that was predicted.
        public let eraSpan: ClosedRange<Int>?
    }

    /// What the layer between collections and central files counts across the whole series (row L208), read off the artifact.
    public struct CrossingFacts: Sendable, Equatable {
        /// References between a collection and a central file, both ways.
        public let references: Int
        /// The pairs they run over, each way counted by itself.
        public let pairs: Int
        /// Volumes with such a reference.
        public let volumes: Int
        /// Of the references, those that the layer between collections counts too: the file's document is of the Department's
        /// Central Files there. All but 48 of the 7,558 name those files; the rest are under "Records of the Department of State".
        public let alsoBetweenCollections: Int
    }

    public static func == (lhs: ArchivalFlowsData, rhs: ArchivalFlowsData) -> Bool {
        lhs.focus == rhs.focus && lhs.endpoints == rhs.endpoints
            && lhs.allEndpoints == rhs.allEndpoints && lhs.totalReferences == rhs.totalReferences
            && lhs.sameUnitReferences == rhs.sameUnitReferences
            && lhs.topPairs.map(\.source) == rhs.topPairs.map(\.source)
            && lhs.topPairs.map(\.target) == rhs.topPairs.map(\.target)
            && lhs.footnoteShare == rhs.footnoteShare
            && lhs.layer == rhs.layer && lhs.externalFacts == rhs.externalFacts
            && lhs.volumesBetweenCollections == rhs.volumesBetweenCollections
            && lhs.focusFile == rhs.focusFile && lhs.volumesBetweenFiles == rhs.volumesBetweenFiles
            && lhs.classSameUnitReferences == rhs.classSameUnitReferences && lhs.crossingFacts == rhs.crossingFacts
    }

    /// Whether there is anything to draw.
    public var isEmpty: Bool { endpoints.isEmpty && topPairs.isEmpty }

    /// Whether the diagram is of one collection or file, and not of the whole series.
    public var isFocused: Bool { focus != nil || focusFile != nil }

    /// What the diagram is of: the collection's name, or the file's number and meaning; `nil` for the whole series.
    public var focusTitle: String? { focus?.name ?? focusFile?.title }

    /// Whether the blocks beside the focus are central files, and not collections: by the layer and the focus, so that a diagram
    /// with nothing in it answers too.
    public var leadsToFiles: Bool {
        layer == .betweenCentralFiles || (layer == .betweenCollectionsAndFiles && focus != nil)
    }

    // MARK: - Building

    /// Builds the corpus-wide view — the heaviest hand-offs in the series.
    public static func corpusWide(index: ProvenanceFlowIndex,
                                  authority: CollectionAuthorityIndex) -> ArchivalFlowsData {
        let pairs = index.collectionFlows
            .filter { !$0.isSameUnit }
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                if a.source != b.source { return a.source < b.source }
                return a.target < b.target
            }
            .prefix(topPairCap)
            .compactMap { flow -> (ArchivalFlowEndpoint, ArchivalFlowEndpoint)? in
                guard index.collectionIds.indices.contains(flow.source),
                      index.collectionIds.indices.contains(flow.target),
                      let source = authority.record(id: index.collectionIds[flow.source]),
                      let target = authority.record(id: index.collectionIds[flow.target])
                else { return nil }
                return (endpoint(source, count: flow.count),
                        endpoint(target, count: flow.count))
            }

        return ArchivalFlowsData(
            focus: nil, focusCategory: nil, endpoints: [], allEndpoints: [],
            totalReferences: pairs.reduce(0) { $0 + $1.0.count }, sameUnitReferences: 0,
            topPairs: Array(pairs),
            footnoteShare: footnoteShare(index), volumesWithEdges: index.coverage.volumesWithEdges,
            volumesScanned: index.coverage.volumesScanned,
            classBetweenReferences: index.coverage.classes.betweenUnitReferences,
            classBetweenPairs: index.classFlows.count { !$0.isSameUnit },
            volumesBetweenCollections: index.coverage.collections.volumesBetweenUnits,
            seriesCount: index.seriesCount)
    }

    /// Builds the focused view.
    public static func focused(on focus: AuthorityCollectionRecord, direction: ArchivalFlowDirection,
                               index: ProvenanceFlowIndex,
                               authority: CollectionAuthorityIndex) -> ArchivalFlowsData {
        let raw = direction == .outgoing
            ? index.outgoingFlows(fromCollectionId: focus.id)
            : index.incomingFlows(toCollectionId: focus.id)
        let resolved = raw
            .compactMap { flow -> ArchivalFlowEndpoint? in
                guard let record = authority.record(id: flow.collectionId) else { return nil }
                return endpoint(record, count: flow.count)
            }
        // `outgoingFlows` already sorts heaviest-first, but the id tie-break is what makes the
        // fold reproducible: without it two equal-weight endpoints could swap places between
        // launches and the remainder would hold different collections each time.
        let ordered = disambiguate(resolved.sorted { a, b in
            if a.count != b.count { return a.count > b.count }
            return a.id < b.id
        })

        return ArchivalFlowsData(
            focus: focus, focusCategory: ArchivalRepositoryCategory.from(focus),
            endpoints: fold(ordered), allEndpoints: ordered,
            totalReferences: ordered.reduce(0) { $0 + $1.count },
            sameUnitReferences: index.sameUnitReferences(forCollectionId: focus.id),
            topPairs: [], footnoteShare: footnoteShare(index),
            volumesWithEdges: index.coverage.volumesWithEdges,
            volumesScanned: index.coverage.volumesScanned,
            classBetweenReferences: index.coverage.classes.betweenUnitReferences,
            classBetweenPairs: index.classFlows.count { !$0.isSameUnit },
            volumesBetweenCollections: index.coverage.collections.volumesBetweenUnits,
            seriesCount: index.seriesCount)
    }

    /// Collections that appear at either end of any between-unit flow, for the focus search.
    ///
    /// Sorted by total references so the search's unfiltered state opens on collections that
    /// actually have something to show, rather than alphabetically on a collection with one
    /// reference.
    public static func focusCandidates(index: ProvenanceFlowIndex,
                                       authority: CollectionAuthorityIndex)
        -> [(record: AuthorityCollectionRecord, references: Int)] {
        var totals: [Int: Int] = [:]
        for flow in index.collectionFlows where !flow.isSameUnit {
            totals[flow.source, default: 0] += flow.count
            totals[flow.target, default: 0] += flow.count
        }
        return totals
            .compactMap { position, count -> (AuthorityCollectionRecord, Int)? in
                guard index.collectionIds.indices.contains(position),
                      let record = authority.record(id: index.collectionIds[position])
                else { return nil }
                return (record, count)
            }
            .sorted { a, b in
                if a.1 != b.1 { return a.1 > b.1 }
                return a.0.id < b.0.id
            }
    }

    // MARK: - Between central files (row L188)

    /// The whole series between central files: the pairs with the most references.
    ///
    /// - Parameters:
    ///   - index: The flow index.
    ///   - names: What the files are called.
    /// - Returns: The view.
    public static func corpusWideFiles(index: ProvenanceFlowIndex, names: CentralFileNames) -> ArchivalFlowsData {
        let pairs = index.classFlows
            .filter { !$0.isSameUnit }
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                if a.source != b.source { return a.source < b.source }
                return a.target < b.target
            }
            .prefix(topPairCap)
            .compactMap { flow -> (ArchivalFlowEndpoint, ArchivalFlowEndpoint)? in
                guard index.classKeys.indices.contains(flow.source),
                      index.classKeys.indices.contains(flow.target) else { return nil }
                return (endpoint(names.file(index.classKeys[flow.source]), count: flow.count),
                        endpoint(names.file(index.classKeys[flow.target]), count: flow.count))
            }
        return files(focus: nil, endpoints: [], totalReferences: pairs.reduce(0) { $0 + $1.0.count },
                     sameUnitReferences: 0, topPairs: Array(pairs), index: index)
    }

    /// One central file: where its documents point, or what points at them.
    ///
    /// - Parameters:
    ///   - key: The file (``CentralFile/id``).
    ///   - direction: Which way.
    ///   - index: The flow index.
    ///   - names: What the files are called.
    /// - Returns: The view.
    public static func focused(onFile key: String, direction: ArchivalFlowDirection,
                               index: ProvenanceFlowIndex, names: CentralFileNames) -> ArchivalFlowsData {
        let flows = direction == .outgoing ? index.outgoingFlows(fromClassKey: key) : index.incomingFlows(toClassKey: key)
        let ordered = flows
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                return a.key < b.key
            }
            .map { endpoint(names.file($0.key), count: $0.count) }
        return files(focus: names.file(key), endpoints: ordered, totalReferences: ordered.reduce(0) { $0 + $1.count },
                     sameUnitReferences: index.sameUnitReferences(forClassKey: key), topPairs: [], index: index)
    }

    /// The central files at either end of a reference to another file, for the list the focus is chosen from: those with the
    /// most references first, then by number.
    ///
    /// - Parameters:
    ///   - index: The flow index.
    ///   - names: What the files are called.
    /// - Returns: The files.
    public static func fileChoices(index: ProvenanceFlowIndex, names: CentralFileNames) -> [ArchivalFlowChoice] {
        var totals: [Int: Int] = [:]
        for flow in index.classFlows where !flow.isSameUnit {
            totals[flow.source, default: 0] += flow.count
            totals[flow.target, default: 0] += flow.count
        }
        return totals
            .filter { index.classKeys.indices.contains($0.key) }
            .map { ArchivalFlowChoice(file: names.file(index.classKeys[$0.key]), references: $0.value) }
            .sorted { a, b in
                if a.references != b.references { return a.references > b.references }
                return a.id < b.id
            }
    }

    /// Assembles a view between files, so that both read what the index says of the axis the same way.
    private static func files(focus: CentralFile?, endpoints: [ArchivalFlowEndpoint], totalReferences: Int,
                              sameUnitReferences: Int, topPairs: [(ArchivalFlowEndpoint, ArchivalFlowEndpoint)],
                              index: ProvenanceFlowIndex) -> ArchivalFlowsData {
        ArchivalFlowsData(
            focus: nil, focusCategory: focus == nil ? nil : .stateDepartment,
            endpoints: fold(endpoints), allEndpoints: endpoints,
            totalReferences: totalReferences, sameUnitReferences: sameUnitReferences, topPairs: topPairs,
            footnoteShare: footnoteShare(index), volumesWithEdges: index.coverage.volumesWithEdges,
            volumesScanned: index.coverage.volumesScanned,
            classBetweenReferences: index.coverage.classes.betweenUnitReferences,
            classBetweenPairs: index.classFlows.count { !$0.isSameUnit },
            classSameUnitReferences: index.coverage.classes.sameUnitReferences, focusFile: focus,
            layer: .betweenCentralFiles, volumesBetweenFiles: index.coverage.classes.volumesBetweenUnits,
            seriesCount: index.seriesCount)
    }

    // MARK: - Between collections and central files (row L208)

    /// The whole series between collections and central files: the pairs with the most references, each way by itself.
    ///
    /// - Parameters:
    ///   - index: The flow index.
    ///   - authority: The collections' names and holders.
    ///   - names: What the files are called.
    /// - Returns: The view.
    public static func corpusWideCrossing(index: ProvenanceFlowIndex, authority: CollectionAuthorityIndex,
                                          names: CentralFileNames) -> ArchivalFlowsData {
        guard let crossing = index.crossing else {
            return Self.crossing(focus: nil, focusFile: nil, endpoints: [], topPairs: [], index: index)
        }
        func named(_ links: [ProvenanceFlowIndex.Crossing.Link], leadingToFile: Bool)
            -> [(collection: String, file: String, count: Int, leadsToFile: Bool)] {
            links.filter { crossing.collectionIds.indices.contains($0.collection) && crossing.classKeys.indices.contains($0.file) }
                .map { (crossing.collectionIds[$0.collection], crossing.classKeys[$0.file], $0.count, leadingToFile) }
        }
        let pairs = (named(crossing.toFiles, leadingToFile: true) + named(crossing.fromFiles, leadingToFile: false))
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                return (a.leadsToFile ? a.collection : a.file, a.leadsToFile ? a.file : a.collection)
                    < (b.leadsToFile ? b.collection : b.file, b.leadsToFile ? b.file : b.collection)
            }
            .prefix(topPairCap)
            .compactMap { pair -> (ArchivalFlowEndpoint, ArchivalFlowEndpoint)? in
                guard let record = authority.record(id: pair.collection) else { return nil }
                let collection = endpoint(record, count: pair.count), file = endpoint(names.file(pair.file), count: pair.count)
                return pair.leadsToFile ? (collection, file) : (file, collection)
            }
        return Self.crossing(focus: nil, focusFile: nil, endpoints: [], topPairs: Array(pairs), index: index)
    }

    /// One collection: the central files its documents point to, or the ones whose documents point to it.
    ///
    /// - Parameters:
    ///   - focus: The collection.
    ///   - direction: Which way.
    ///   - index: The flow index.
    ///   - names: What the files are called.
    /// - Returns: The view.
    public static func focusedCrossing(on focus: AuthorityCollectionRecord, direction: ArchivalFlowDirection,
                                       index: ProvenanceFlowIndex, names: CentralFileNames) -> ArchivalFlowsData {
        let files = (index.crossing?.files(ofCollection: focus.id, direction) ?? [])
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                return a.key < b.key
            }
            .map { endpoint(names.file($0.key), count: $0.count) }
        return crossing(focus: focus, focusFile: nil, endpoints: files, topPairs: [], index: index)
    }

    /// One central file: the collections its documents point to, or the ones whose documents point to it.
    ///
    /// - Parameters:
    ///   - key: The file (``CentralFile/id``).
    ///   - direction: Which way.
    ///   - index: The flow index.
    ///   - authority: The collections' names and holders.
    ///   - names: What the files are called.
    /// - Returns: The view.
    public static func focusedCrossing(onFile key: String, direction: ArchivalFlowDirection, index: ProvenanceFlowIndex,
                                       authority: CollectionAuthorityIndex, names: CentralFileNames) -> ArchivalFlowsData {
        let collections = (index.crossing?.collections(ofFile: key, direction) ?? [])
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                return a.id < b.id
            }
            .compactMap { flow in authority.record(id: flow.id).map { endpoint($0, count: flow.count) } }
        return crossing(focus: nil, focusFile: names.file(key), endpoints: disambiguate(collections), topPairs: [], index: index)
    }

    /// The collections and the central files at an end of a reference from one kind to the other, for the one list the focus is
    /// chosen from: those with the most references first.
    ///
    /// - Parameters:
    ///   - index: The flow index.
    ///   - authority: The collections' names and holders.
    ///   - names: What the files are called.
    /// - Returns: The collections and the files.
    public static func crossingChoices(index: ProvenanceFlowIndex, authority: CollectionAuthorityIndex,
                                       names: CentralFileNames) -> [ArchivalFlowChoice] {
        guard let crossing = index.crossing else { return [] }
        var collections: [Int: Int] = [:], files: [Int: Int] = [:]
        for link in crossing.toFiles + crossing.fromFiles {
            collections[link.collection, default: 0] += link.count
            files[link.file, default: 0] += link.count
        }
        let ofCollections = collections.compactMap { position, count -> ArchivalFlowChoice? in
            guard crossing.collectionIds.indices.contains(position),
                  let record = authority.record(id: crossing.collectionIds[position]) else { return nil }
            return ArchivalFlowChoice(collection: record, references: count)
        }
        let ofFiles = files.filter { crossing.classKeys.indices.contains($0.key) }
            .map { ArchivalFlowChoice(file: names.file(crossing.classKeys[$0.key]), references: $0.value) }
        return (ofCollections + ofFiles).sorted { a, b in
            if a.references != b.references { return a.references > b.references }
            return a.id < b.id
        }
    }

    /// Assembles a view between collections and files, so that each reads what the index says of them the same way.
    private static func crossing(focus: AuthorityCollectionRecord?, focusFile: CentralFile?, endpoints: [ArchivalFlowEndpoint],
                                 topPairs: [(ArchivalFlowEndpoint, ArchivalFlowEndpoint)],
                                 index: ProvenanceFlowIndex) -> ArchivalFlowsData {
        ArchivalFlowsData(
            focus: focus,
            focusCategory: focus.map(ArchivalRepositoryCategory.from) ?? (focusFile == nil ? nil : .stateDepartment),
            endpoints: fold(endpoints), allEndpoints: endpoints,
            totalReferences: endpoints.reduce(0) { $0 + $1.count } + topPairs.reduce(0) { $0 + $1.0.count },
            // A reference from a document to another of the same collection or file is in the layer for that kind.
            sameUnitReferences: 0, topPairs: topPairs,
            footnoteShare: footnoteShare(index), volumesWithEdges: index.coverage.volumesWithEdges,
            volumesScanned: index.coverage.volumesScanned,
            classBetweenReferences: index.coverage.classes.betweenUnitReferences,
            classBetweenPairs: index.classFlows.count { !$0.isSameUnit }, focusFile: focusFile,
            layer: .betweenCollectionsAndFiles,
            crossingFacts: index.crossing.map {
                CrossingFacts(references: $0.references, pairs: $0.pairCount, volumes: $0.volumes,
                              alsoBetweenCollections: $0.alsoBetweenCollections)
            },
            seriesCount: index.seriesCount)
    }

    // MARK: - The unprinted layer (#784)

    /// The corpus-wide view over footnote citations of material FRUS did not print.
    public static func corpusWideExternal(index: ExternalCitationIndex,
                                          authority: CollectionAuthorityIndex,
                                          entriesById: [String: VolumeManifestEntry]) -> ArchivalFlowsData {
        let pairs = index.heaviestPairs(limit: topPairCap)
            .compactMap { pair -> (ArchivalFlowEndpoint, ArchivalFlowEndpoint)? in
                guard let source = authority.record(id: pair.sourceId),
                      let target = authority.record(id: pair.targetId) else { return nil }
                return (endpoint(source, count: pair.count), endpoint(target, count: pair.count))
            }
        return external(focus: nil, endpoints: [], allEndpoints: [],
                        totalReferences: pairs.reduce(0) { $0 + $1.0.count },
                        sameUnitReferences: 0, topPairs: pairs,
                        index: index, entriesById: entriesById)
    }

    /// The focused view over footnote citations.
    public static func focusedExternal(on focus: AuthorityCollectionRecord,
                                       direction: ArchivalFlowDirection,
                                       index: ExternalCitationIndex,
                                       authority: CollectionAuthorityIndex,
                                       entriesById: [String: VolumeManifestEntry]) -> ArchivalFlowsData {
        let raw = direction == .outgoing
            ? index.outgoingReferences(fromCollectionId: focus.id)
            : index.incomingReferences(toCollectionId: focus.id)
        let ordered = disambiguate(raw
            .compactMap { reference -> ArchivalFlowEndpoint? in
                guard let record = authority.record(id: reference.collectionId) else { return nil }
                return endpoint(record, count: reference.count)
            }
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                return a.id < b.id
            })
        return external(focus: focus, endpoints: fold(ordered), allEndpoints: ordered,
                        totalReferences: ordered.reduce(0) { $0 + $1.count },
                        sameUnitReferences: index.sameUnitReferences(forCollectionId: focus.id),
                        topPairs: [], index: index, entriesById: entriesById)
    }

    /// Collections that appear at either end of any between-unit footnote citation.
    public static func externalFocusCandidates(index: ExternalCitationIndex,
                                               authority: CollectionAuthorityIndex)
        -> [(record: AuthorityCollectionRecord, references: Int)] {
        var totals: [String: Int] = [:]
        for pair in index.pairs {
            let sourceId = index.sourceIds[pair.source]
            let targetId = index.targetIds[pair.target]
            guard sourceId != targetId else { continue }
            totals[sourceId, default: 0] += pair.count
            totals[targetId, default: 0] += pair.count
        }
        return totals
            .compactMap { id, count in authority.record(id: id).map { ($0, count) } }
            .sorted { a, b in
                if a.1 != b.1 { return a.1 > b.1 }
                return a.0.id < b.0.id
            }
    }

    /// Assembles an unprinted-layer value, so both builders read their disclosures the same way.
    private static func external(focus: AuthorityCollectionRecord?,
                                 endpoints: [ArchivalFlowEndpoint],
                                 allEndpoints: [ArchivalFlowEndpoint],
                                 totalReferences: Int, sameUnitReferences: Int,
                                 topPairs: [(ArchivalFlowEndpoint, ArchivalFlowEndpoint)],
                                 index: ExternalCitationIndex,
                                 entriesById: [String: VolumeManifestEntry]) -> ArchivalFlowsData {
        ArchivalFlowsData(
            focus: focus, focusCategory: focus.map { ArchivalRepositoryCategory.from($0) },
            endpoints: endpoints, allEndpoints: allEndpoints,
            totalReferences: totalReferences, sameUnitReferences: sameUnitReferences,
            topPairs: topPairs,
            // Every reference on this layer is by definition an editor's footnote, so the printed
            // layer's "94.6% are footnotes" caveat does not apply — it is 100% and saying so adds
            // nothing. Zero here means "not the disclosure this layer owes", and the view branches
            // on `layer` rather than on this number.
            footnoteShare: 0,
            volumesWithEdges: index.coverage.volumesWithReferences,
            volumesScanned: index.coverage.volumesScanned,
            classBetweenReferences: 0, classBetweenPairs: 0,
            layer: .toUnprinted,
            externalFacts: ExternalFacts(
                referencesFound: index.coverage.referencesFound,
                referencesJoined: index.coverage.referencesJoined,
                volumesMatched: index.volumesCitingCollections.count,
                inheritedShare: index.coverage.inheritedShare,
                eraSpan: index.eraSpan(entriesById: entriesById)),
            seriesCount: index.seriesCount)
    }

    // MARK: - Helpers

    /// Draws the ten heaviest endpoints and folds the rest into one counted remainder block.
    ///
    /// Shared by every layer, because "no silent truncation" is a property of the diagram, not of
    /// the data behind it. The block says whether it folds collections or files by what it folds.
    ///
    /// - Parameter ordered: Every endpoint, heaviest first.
    /// - Returns: The blocks to draw.
    public static func fold(_ ordered: [ArchivalFlowEndpoint]) -> [ArchivalFlowEndpoint] {
        var drawn = Array(ordered.prefix(endpointCap))
        if ordered.count > endpointCap {
            let tail = ordered.dropFirst(endpointCap)
            drawn.append(ArchivalFlowEndpoint(
                id: remainderId,
                label: tail.first?.file != nil
                    ? CountCopy.phrase(tail.count,
                                       one: String(localized: "archival.flows.remainder.files.one",
                                                   defaultValue: "%@ more file"),
                                       many: String(localized: "archival.flows.remainder.files.many",
                                                    defaultValue: "%@ more files"))
                    : CountCopy.phrase(tail.count,
                                       one: String(localized: "archival.flows.remainder.one",
                                                   defaultValue: "%@ more collection"),
                                       many: String(localized: "archival.flows.remainder.many",
                                                    defaultValue: "%@ more collections")),
                repository: nil, category: .otherInstitution,
                count: tail.reduce(0) { $0 + $1.count }, foldedCount: tail.count))
        }
        return drawn
    }

    private static func endpoint(_ record: AuthorityCollectionRecord,
                                 count: Int) -> ArchivalFlowEndpoint {
        ArchivalFlowEndpoint(id: record.id, label: record.name, repository: record.repositoryName,
                             category: ArchivalRepositoryCategory.from(record),
                             count: count, foldedCount: 0)
    }

    /// A central file as a block: its number is the label, and its meaning goes under it, which tells two files of one number apart.
    private static func endpoint(_ file: CentralFile, count: Int) -> ArchivalFlowEndpoint {
        ArchivalFlowEndpoint(id: file.id, label: file.key, repository: nil, category: .stateDepartment,
                             count: count, foldedCount: 0, file: file)
    }

    /// Makes block labels unique, for the same reason the Network and the Collections ranking do.
    ///
    /// Measured over the 1,108 collections that appear in the flow vocabulary: 17 names are
    /// carried by more than one record, covering 40 nodes. `White House Central Files` is six
    /// distinct blocks, one per repository.
    public static func disambiguate(_ endpoints: [ArchivalFlowEndpoint]) -> [ArchivalFlowEndpoint] {
        var seen = Set<String>()
        var repeated = Set<String>()
        for endpoint in endpoints where !seen.insert(endpoint.label).inserted {
            repeated.insert(endpoint.label)
        }
        guard !repeated.isEmpty else { return endpoints }
        var used = Set<String>()
        return endpoints.map { endpoint in
            guard repeated.contains(endpoint.label) else {
                used.insert(endpoint.label)
                return endpoint
            }
            var label = endpoint.label
            if let repository = endpoint.repository { label = "\(endpoint.label) · \(repository)" }
            if used.contains(label) { label = "\(endpoint.label) · \(endpoint.id)" }
            used.insert(label)
            return ArchivalFlowEndpoint(id: endpoint.id, label: label,
                                        repository: endpoint.repository,
                                        category: endpoint.category, count: endpoint.count,
                                        foldedCount: endpoint.foldedCount)
        }
    }

    /// The footnote share, read off the artifact so the disclosure cannot go stale.
    private static func footnoteShare(_ index: ProvenanceFlowIndex) -> Double {
        guard index.coverage.documentEdges > 0 else { return 0 }
        return Double(index.coverage.footnoteEdges) / Double(index.coverage.documentEdges)
    }
}

// MARK: - ArchivalFlowGeometry

/// How Flows' diagram divides its width, and where its ribbons run (row L208, the owner's answer 1004): the numbers that every
/// drawing of it shares, on each device and for each layer.
///
/// The focus's block took all the width that the others left but for 48 points, and each ribbon's curve reached 60 points in from
/// both its ends. So the ribbons bent back on themselves, and in a wide window they were a knot at the edge of an empty
/// block. Now the block is as wide as its words, up to a third of the page, and the ribbons have the rest.
///
/// Version history:
///   1.0 — 2026-12-30 (row L208)
public enum ArchivalFlowGeometry {

    /// How wide the blocks beside the focus are: 46% of a narrow page, and in a wide one 260 points or 34%, whichever is more.
    ///
    /// - Parameter width: The diagram's width.
    /// - Returns: The width of each block.
    public static func destinationWidth(in width: Double) -> Double { max(min(width * 0.46, 260), width * 0.34) }

    /// How wide the focus's block is: as wide as its words, up to a third of the page.
    ///
    /// - Parameters:
    ///   - words: How wide its longest line is, with the space around it.
    ///   - width: The diagram's width.
    /// - Returns: The block's width.
    public static func focusWidth(forWords words: Double, in width: Double) -> Double { min(max(words, 60), width / 3) }

    /// Where a ribbon leaves the focus's block, and how thick it is all along.
    public struct Ribbon: Sendable, Equatable {
        /// The middle of the ribbon at the block's edge.
        public let y: Double
        /// How thick it is.
        public let thickness: Double
    }

    /// The ribbons in their blocks' order: 22 points thick for the most references and the others in proportion, never under 2.
    /// They leave the focus's block one under another, 1.5 points apart, where they all left from one point and covered each other.
    ///
    /// - Parameters:
    ///   - counts: Each block's references, in order.
    ///   - middle: The middle of the focus's block.
    /// - Returns: The ribbons, in the same order.
    public static func ribbons(for counts: [Int], middle: Double) -> [Ribbon] {
        let most = Double(max(counts.max() ?? 1, 1)), gap = 1.5
        let thicknesses = counts.map { max(2, Double($0) / most * 22) }
        var top = middle - (thicknesses.reduce(0, +) + gap * Double(max(counts.count - 1, 0))) / 2
        return thicknesses.map { thickness in
            defer { top += thickness + gap }
            return Ribbon(y: top + thickness / 2, thickness: thickness)
        }
    }
}

// MARK: - ArchivalFlowsCopy

/// Flows' sentences that carry a count: a diagram's caption, a flow's card, and what the unprinted layer draws from. They
/// are here, and not on `ArchivalFlowsView`, so that a test can read them, as ``ArchivalCounts`` holds the page's others.
///
/// Version history:
///   1.0 — 2026-12-23 (row L176, the owner's answer 834): out of `ArchivalFlowsView`. The unprinted layer's count citations
///          and no longer footnotes, one of which can make several: 75,512 citations are in 66,142 footnotes. A share is
///          rounded, and names what it is a share of
///   1.1 — 2026-12-29 (row L188, the owner's answer 947): the sentences for the layer between central files, and what that
///          layer measures (``filesMeasured(_:locale:)``)
///   1.2 — 2026-12-30 (row L208, the owner's answer 1013): the sentences for the layer between collections and central files,
///          whose caption and card differ by which of the two the focus is, and ``crossingMeasured(_:volumesScanned:locale:)``
public enum ArchivalFlowsCopy {

    /// A diagram's caption: what it counts, then what it leaves out, where it leaves anything out. "A further 0" stood in
    /// more than half of them.
    ///
    /// It carries Markdown on the unprinted layer, for the *away* of the owner's sentence.
    ///
    /// - Parameters:
    ///   - data: The diagram.
    ///   - direction: Which way it runs.
    ///   - locale: The locale the counts are grouped in, the reader's own by default.
    /// - Returns: The caption.
    public static func caption(_ data: ArchivalFlowsData, direction: ArchivalFlowDirection,
                               locale: Locale = .autoupdatingCurrent) -> String {
        let counted = switch (data.layer, direction) {
        case (.toUnprinted, .outgoing):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.unprinted.outgoing.v2.one",
                                         defaultValue: "Footnotes on documents from this collection cite unprinted material in other collections once."),
                             many: String(localized: "archival.flows.caption.unprinted.outgoing.v2.many",
                                          defaultValue: "Footnotes on documents from this collection cite unprinted material in other collections %@ times."),
                             locale: locale)
        case (.toUnprinted, .incoming):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.unprinted.incoming.v2.one",
                                         defaultValue: "Footnotes on documents from other collections cite unprinted material in this one once."),
                             many: String(localized: "archival.flows.caption.unprinted.incoming.v2.many",
                                          defaultValue: "Footnotes on documents from other collections cite unprinted material in this one %@ times."),
                             locale: locale)
        case (.betweenPrinted, .outgoing):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.outgoing.one",
                                         defaultValue: "%@ reference runs from this collection to others."),
                             many: String(localized: "archival.flows.caption.outgoing.many",
                                          defaultValue: "%@ references run from this collection to others."),
                             locale: locale)
        case (.betweenPrinted, .incoming):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.incoming.one",
                                         defaultValue: "%@ reference runs from other collections to this one."),
                             many: String(localized: "archival.flows.caption.incoming.many",
                                          defaultValue: "%@ references run from other collections to this one."),
                             locale: locale)
        case (.betweenCentralFiles, .outgoing):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.files.outgoing.one",
                                         defaultValue: "This file has %@ reference to another."),
                             many: String(localized: "archival.flows.caption.files.outgoing.many",
                                          defaultValue: "This file has %@ references to others."),
                             locale: locale)
        case (.betweenCentralFiles, .incoming):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.files.incoming.one",
                                         defaultValue: "Another file has %@ reference to this one."),
                             many: String(localized: "archival.flows.caption.files.incoming.many",
                                          defaultValue: "Other files have %@ references to this one."),
                             locale: locale)
        case (.betweenCollectionsAndFiles, .outgoing) where data.focusFile == nil:
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.crossing.collection.outgoing.one",
                                         defaultValue: "This collection has %@ reference to a central file."),
                             many: String(localized: "archival.flows.caption.crossing.collection.outgoing.many",
                                          defaultValue: "This collection has %@ references to central files."),
                             locale: locale)
        case (.betweenCollectionsAndFiles, .incoming) where data.focusFile == nil:
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.crossing.collection.incoming.one",
                                         defaultValue: "A central file has %@ reference to this collection."),
                             many: String(localized: "archival.flows.caption.crossing.collection.incoming.many",
                                          defaultValue: "Central files have %@ references to this collection."),
                             locale: locale)
        case (.betweenCollectionsAndFiles, .outgoing):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.crossing.file.outgoing.one",
                                         defaultValue: "This file has %@ reference to a collection."),
                             many: String(localized: "archival.flows.caption.crossing.file.outgoing.many",
                                          defaultValue: "This file has %@ references to collections."),
                             locale: locale)
        case (.betweenCollectionsAndFiles, .incoming):
            CountCopy.phrase(data.totalReferences,
                             one: String(localized: "archival.flows.caption.crossing.file.incoming.one",
                                         defaultValue: "A collection has %@ reference to this file."),
                             many: String(localized: "archival.flows.caption.crossing.file.incoming.many",
                                          defaultValue: "Collections have %@ references to this file."),
                             locale: locale)
        }
        // Between a collection and a file nothing is left out: the two are never the same.
        guard data.sameUnitReferences > 0, data.layer != .betweenCollectionsAndFiles else { return counted }
        let leftOut = switch (data.layer, direction) {
        case (.toUnprinted, .outgoing):
            CountCopy.phrase(data.sameUnitReferences,
                             one: String(localized: "archival.flows.caption.unprinted.outgoing.sameUnit.v2.one",
                                         defaultValue: "Another citation is to unprinted material in this collection itself, and it is left out because the diagram only shows where FRUS editors sent you *away* to."),
                             many: String(localized: "archival.flows.caption.unprinted.outgoing.sameUnit.v2.many",
                                          defaultValue: "Another %@ citations are to unprinted material in this collection itself, and these are left out because the diagram only shows where FRUS editors sent you *away* to."),
                             locale: locale)
        case (.toUnprinted, .incoming):
            CountCopy.phrase(data.sameUnitReferences,
                             one: String(localized: "archival.flows.caption.unprinted.incoming.sameUnit.v2.one",
                                         defaultValue: "Another citation comes from a document already in this collection, and is left out."),
                             many: String(localized: "archival.flows.caption.unprinted.incoming.sameUnit.v2.many",
                                          defaultValue: "Another %@ citations come from documents already in this collection, and are left out."),
                             locale: locale)
        case (.betweenPrinted, _):
            CountCopy.phrase(data.sameUnitReferences,
                             one: String(localized: "archival.flows.caption.sameUnit.one",
                                         defaultValue: "A further %@ stays inside the collection itself and is excluded."),
                             many: String(localized: "archival.flows.caption.sameUnit.many",
                                          defaultValue: "A further %@ stay inside the collection itself and are excluded."),
                             locale: locale)
        case (.betweenCentralFiles, _):
            CountCopy.phrase(data.sameUnitReferences,
                             one: String(localized: "archival.flows.caption.files.sameUnit.one",
                                         defaultValue: "A further %@ stays inside the file itself and is excluded."),
                             many: String(localized: "archival.flows.caption.files.sameUnit.many",
                                          defaultValue: "A further %@ stay inside the file itself and are excluded."),
                             locale: locale)
        case (.betweenCollectionsAndFiles, _): ""
        }
        return "\(counted) \(leftOut)"
    }

    /// What the layer between central files draws from, under *Measured here*: the volumes with such a reference, the
    /// references and the pairs of files, and those that stay inside one file, which it leaves out.
    ///
    /// - Parameters:
    ///   - data: The diagram, on that layer.
    ///   - locale: The locale the counts are grouped in, the reader's own by default.
    /// - Returns: The sentences, or an empty text for a file made before index version 81, which doesn't count the volumes.
    public static func filesMeasured(_ data: ArchivalFlowsData, locale: Locale = .autoupdatingCurrent) -> String {
        guard let volumes = data.volumesBetweenFiles else { return "" }
        let number = { (value: Int) in value.formatted(.number.locale(locale)) }
        let reach = CountCopy.phrase(
            volumes,
            one: String(localized: "archival.flows.files.measured.volumes.one",
                        defaultValue: "Of the series’ %2$@ volumes, %1$@ has a reference from one central file to another."),
            many: String(localized: "archival.flows.files.measured.volumes.many",
                         defaultValue: "Of the series’ %2$@ volumes, %1$@ have a reference from one central file to another."),
            then: [number(data.volumesScanned)], locale: locale)
        let drawn = CountCopy.phrase(
            data.classBetweenReferences,
            one: String(localized: "archival.flows.files.measured.references.one",
                        defaultValue: "There is %1$@ of those references, over %2$@."),
            many: String(localized: "archival.flows.files.measured.references.many",
                         defaultValue: "There are %1$@ of those references, over %2$@."),
            then: [CountCopy.phrase(data.classBetweenPairs,
                                    one: String(localized: "archival.flows.files.measured.pairs.one",
                                                defaultValue: "%@ pair of files"),
                                    many: String(localized: "archival.flows.files.measured.pairs.many",
                                                 defaultValue: "%@ pairs of files"), locale: locale)], locale: locale)
        guard let inside = data.classSameUnitReferences, inside > 0 else { return "\(reach) \(drawn)" }
        let leftOut = CountCopy.phrase(
            inside,
            one: String(localized: "archival.flows.files.measured.inside.one",
                        defaultValue: "Another %@ stays inside one file, and the diagrams leave it out."),
            many: String(localized: "archival.flows.files.measured.inside.many",
                         defaultValue: "Another %@ stay inside one file, and the diagrams leave them out."), locale: locale)
        return "\(reach) \(drawn) \(leftOut)"
    }

    /// What the layer between collections and central files draws from, under *Measured here*: the volumes with such a reference,
    /// the references and the pairs, and those that *Between collections* counts too.
    ///
    /// It carries Markdown, for the name of that other diagram.
    ///
    /// - Parameters:
    ///   - facts: What the layer counts across the series.
    ///   - volumesScanned: The volumes its file counted.
    ///   - locale: The locale the counts are grouped in, the reader's own by default.
    /// - Returns: The sentences.
    public static func crossingMeasured(_ facts: ArchivalFlowsData.CrossingFacts, volumesScanned: Int,
                                        locale: Locale = .autoupdatingCurrent) -> String {
        let reach = CountCopy.phrase(
            facts.volumes,
            one: String(localized: "archival.flows.crossing.measured.volumes.one",
                        defaultValue: "Of the series’ %2$@ volumes, %1$@ has a reference between a collection and a central file."),
            many: String(localized: "archival.flows.crossing.measured.volumes.many",
                         defaultValue: "Of the series’ %2$@ volumes, %1$@ have a reference between a collection and a central file."),
            then: [volumesScanned.formatted(.number.locale(locale))], locale: locale)
        let drawn = CountCopy.phrase(
            facts.references,
            one: String(localized: "archival.flows.files.measured.references.one",
                        defaultValue: "There is %1$@ of those references, over %2$@."),
            many: String(localized: "archival.flows.files.measured.references.many",
                         defaultValue: "There are %1$@ of those references, over %2$@."),
            then: [CountCopy.phrase(facts.pairs,
                                    one: String(localized: "archival.flows.crossing.measured.pairs.one", defaultValue: "%@ pair"),
                                    many: String(localized: "archival.flows.crossing.measured.pairs.many", defaultValue: "%@ pairs"),
                                    locale: locale)], locale: locale)
        guard facts.alsoBetweenCollections > 0 else { return "\(reach) \(drawn)" }
        let twice = CountCopy.phrase(
            facts.alsoBetweenCollections,
            one: String(localized: "archival.flows.crossing.measured.twice.one",
                        defaultValue: "Of them, %@ also counts in **Between collections**, but under the State Department’s Central Files and not under its file."),
            many: String(localized: "archival.flows.crossing.measured.twice.many",
                         defaultValue: "Of them, %@ also count in **Between collections**, but under the State Department’s Central Files and not under each file."),
            locale: locale)
        return "\(reach) \(drawn) \(twice)"
    }

    /// A flow's card: how many references it is, and what share of the ones the diagram counts.
    ///
    /// The share was cut short instead of rounded, so 461 of 1,774 read 25%, and four of 426 read 0% (row L176, the owner's
    /// answer 834).
    ///
    /// - Parameters:
    ///   - count: The flow's references.
    ///   - total: The diagram's (``ArchivalFlowsData/totalReferences``).
    ///   - layer: The layer drawn, whose references are citations when they are to unprinted material.
    ///   - onFile: Whether the diagram's focus is a central file, which only the layer between collections and central files
    ///     needs to be told.
    ///   - direction: Which way the diagram runs.
    ///   - locale: The locale the counts are written in, the reader's own by default.
    /// - Returns: The card's sentence.
    public static func card(_ count: Int, of total: Int, layer: ArchivalFlowLayer, onFile: Bool = false,
                            direction: ArchivalFlowDirection, locale: Locale = .autoupdatingCurrent) -> String {
        let number = { (value: Int) in value.formatted(.number.locale(locale)) }
        // Where the diagram has one reference in all, "100% of the 1" would say nothing. 275 of the 667 collections whose
        // documents' footnotes cite unprinted material elsewhere do it once.
        guard total > 1 else {
            let format = switch (layer, direction) {
            case (.betweenPrinted, .outgoing):
                String(localized: "archival.flows.card.only.outgoing %@",
                       defaultValue: "%@ reference, the only one that runs from this collection to others.")
            case (.betweenPrinted, .incoming):
                String(localized: "archival.flows.card.only.incoming %@",
                       defaultValue: "%@ reference, the only one that runs from other collections to this one.")
            case (.betweenCentralFiles, .outgoing):
                String(localized: "archival.flows.card.only.files.outgoing %@",
                       defaultValue: "%@ reference, the only one that runs from this file to others.")
            case (.betweenCentralFiles, .incoming):
                String(localized: "archival.flows.card.only.files.incoming %@",
                       defaultValue: "%@ reference, the only one that runs from other files to this one.")
            case (.betweenCollectionsAndFiles, .outgoing) where !onFile:
                String(localized: "archival.flows.card.only.crossing.collection.outgoing %@",
                       defaultValue: "%@ reference, the only one that runs from this collection to a central file.")
            case (.betweenCollectionsAndFiles, .incoming) where !onFile:
                String(localized: "archival.flows.card.only.crossing.collection.incoming %@",
                       defaultValue: "%@ reference, the only one that runs from a central file to this collection.")
            case (.betweenCollectionsAndFiles, .outgoing):
                String(localized: "archival.flows.card.only.crossing.file.outgoing %@",
                       defaultValue: "%@ reference, the only one that runs from this file to a collection.")
            case (.betweenCollectionsAndFiles, .incoming):
                String(localized: "archival.flows.card.only.crossing.file.incoming %@",
                       defaultValue: "%@ reference, the only one that runs from a collection to this file.")
            case (.toUnprinted, .outgoing):
                String(localized: "archival.flows.card.only.unprinted.outgoing %@",
                       defaultValue: "%@ citation, the only one that footnotes on this collection’s documents make to others.")
            case (.toUnprinted, .incoming):
                String(localized: "archival.flows.card.only.unprinted.incoming %@",
                       defaultValue: "%@ citation, the only one that footnotes on other collections’ documents make to this one.")
            }
            return String(format: format, number(count))
        }
        let share = ArchivalCounts.shareText(Double(count) / Double(total), locale: locale)
        return switch (layer, direction) {
        case (.betweenPrinted, .outgoing):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.v2.outgoing.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from this collection to others."),
                             many: String(localized: "archival.flows.card.v2.outgoing.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from this collection to others."),
                             then: [share, number(total)], locale: locale)
        case (.betweenPrinted, .incoming):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.v2.incoming.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from other collections to this one."),
                             many: String(localized: "archival.flows.card.v2.incoming.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from other collections to this one."),
                             then: [share, number(total)], locale: locale)
        case (.betweenCentralFiles, .outgoing):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.files.outgoing.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from this file to others."),
                             many: String(localized: "archival.flows.card.files.outgoing.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from this file to others."),
                             then: [share, number(total)], locale: locale)
        case (.betweenCentralFiles, .incoming):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.files.incoming.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from other files to this one."),
                             many: String(localized: "archival.flows.card.files.incoming.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from other files to this one."),
                             then: [share, number(total)], locale: locale)
        case (.betweenCollectionsAndFiles, .outgoing) where !onFile:
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.crossing.collection.outgoing.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from this collection to central files."),
                             many: String(localized: "archival.flows.card.crossing.collection.outgoing.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from this collection to central files."),
                             then: [share, number(total)], locale: locale)
        case (.betweenCollectionsAndFiles, .incoming) where !onFile:
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.crossing.collection.incoming.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from central files to this collection."),
                             many: String(localized: "archival.flows.card.crossing.collection.incoming.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from central files to this collection."),
                             then: [share, number(total)], locale: locale)
        case (.betweenCollectionsAndFiles, .outgoing):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.crossing.file.outgoing.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from this file to collections."),
                             many: String(localized: "archival.flows.card.crossing.file.outgoing.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from this file to collections."),
                             then: [share, number(total)], locale: locale)
        case (.betweenCollectionsAndFiles, .incoming):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.crossing.file.incoming.one",
                                         defaultValue: "%1$@ reference, %2$@ of the %3$@ that run from collections to this file."),
                             many: String(localized: "archival.flows.card.crossing.file.incoming.many",
                                          defaultValue: "%1$@ references, %2$@ of the %3$@ that run from collections to this file."),
                             then: [share, number(total)], locale: locale)
        case (.toUnprinted, .outgoing):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.v2.unprinted.outgoing.one",
                                         defaultValue: "%1$@ citation, %2$@ of the %3$@ that footnotes on this collection’s documents make to others."),
                             many: String(localized: "archival.flows.card.v2.unprinted.outgoing.many",
                                          defaultValue: "%1$@ citations, %2$@ of the %3$@ that footnotes on this collection’s documents make to others."),
                             then: [share, number(total)], locale: locale)
        case (.toUnprinted, .incoming):
            CountCopy.phrase(count,
                             one: String(localized: "archival.flows.card.v2.unprinted.incoming.one",
                                         defaultValue: "%1$@ citation, %2$@ of the %3$@ that footnotes on other collections’ documents make to this one."),
                             many: String(localized: "archival.flows.card.v2.unprinted.incoming.many",
                                          defaultValue: "%1$@ citations, %2$@ of the %3$@ that footnotes on other collections’ documents make to this one."),
                             then: [share, number(total)], locale: locale)
        }
    }

    /// What the unprinted layer draws from: the citations the app found, the ones it matched, and the volumes that have one,
    /// with the years they cover.
    ///
    /// - Parameters:
    ///   - facts: The layer's facts.
    ///   - volumesScanned: The volumes its file counted.
    ///   - locale: The locale the counts are grouped in, the reader's own by default.
    /// - Returns: The sentences.
    public static func unprintedScope(_ facts: ArchivalFlowsData.ExternalFacts, volumesScanned: Int,
                                      locale: Locale = .autoupdatingCurrent) -> String {
        let number = { (value: Int) in value.formatted(.number.locale(locale)) }
        let matched = facts.referencesFound == 1
            ? (facts.referencesJoined == 1
                ? String(localized: "archival.flows.scope.matched", defaultValue: "matched it to a collection it knows")
                : String(localized: "archival.flows.scope.unmatched", defaultValue: "couldn’t match it to a collection it knows"))
            : number(facts.referencesJoined)
        let found = CountCopy.phrase(
            facts.referencesFound,
            one: String(localized: "archival.flows.scope.found.one",
                        defaultValue: "The app found %1$@ citation to lot files and to collections in the presidential libraries, and %2$@."),
            many: String(localized: "archival.flows.scope.found.many",
                         defaultValue: "The app found %1$@ citations to lot files and to collections in the presidential libraries, and matched %2$@ of them to a collection it knows."),
            then: [matched], locale: locale)
        let volumes = if let span = facts.eraSpan {
            CountCopy.phrase(
                facts.volumesMatched,
                one: String(localized: "archival.flows.scope.volumes.one",
                            defaultValue: "Of the series’ %2$@ volumes, %1$@ has a match, and it covers %3$@ to %4$@."),
                many: String(localized: "archival.flows.scope.volumes.many",
                             defaultValue: "Of the series’ %2$@ volumes, %1$@ have a match, and they cover %3$@ to %4$@."),
                then: [number(volumesScanned), String(span.lowerBound), String(span.upperBound)], locale: locale)
        } else {
            CountCopy.phrase(
                facts.volumesMatched,
                one: String(localized: "archival.flows.scope.volumes.undated.one", defaultValue: "Of the series’ %2$@ volumes, %1$@ has a match."),
                many: String(localized: "archival.flows.scope.volumes.undated.many", defaultValue: "Of the series’ %2$@ volumes, %1$@ have a match."),
                then: [number(volumesScanned)], locale: locale)
        }
        let why = String(localized: "archival.flows.scope.why",
                         defaultValue: "The ⓘ says why there’s so little from before 1945.")
        return "\(found) \(volumes) \(why)"
    }
}

// MARK: - What a line of the list says

extension ArchivalFlowChoice {

    /// A file's name under its number, with the other name that a search found it by: "Siam — Political affairs (also Thailand)".
    ///
    /// Where the name has its years, since another file has the number too, the other name goes in with them, as it does in a saved table
    /// (``ArchivalCounts/tableLabel(of:)``): "Union of Soviet Socialist Republics — Political affairs (1910–1949; also Russia)" (row L215).
    /// `nil` for a file with no name, and for a collection, which is never found by another.
    public var listedName: String? {
        guard let file, let name = file.name else { return nil }
        guard let foundBy else { return name }
        let ending = file.years.map { DecimalClassLabelTable.dated("", $0) } ?? ""
        guard let years = file.years, name.hasSuffix(ending) else {
            return String(format: String(localized: "archival.flows.picker.files.alsoNamed %@ %@", defaultValue: "%1$@ (also %2$@)"), name, foundBy)
        }
        return String(format: String(localized: "archival.flows.picker.files.alsoNamed.dated %@ %@ %@", defaultValue: "%1$@ (%2$@; also %3$@)"),
                      String(name.dropLast(ending.count)), DecimalClassLabelTable.inWords(years), foundBy)
    }
}
