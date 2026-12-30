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

/// Which body of references the Flows diagram is drawing (#784), and between what: the three entries of its one menu.
///
/// The layers are the same claim shape — *the editors, annotating material from this
/// collection, sent the reader to that one* — over two different bodies of evidence, and they must
/// never be added together:
///
/// - ``betweenPrinted`` and ``betweenCentralFiles`` count references from one **printed** document to another
///   (`provenance-flow-index.json`, #764), by its number or by its page. The first draws them between the collections the two
///   documents came from, and the second between the State Department's central files. Of the volumes that cover the years
///   before 1945 most have none from one collection to another, because their source notes name no collection. Those notes
///   give a file's number, so their references are in the second. A reference from a collection to a central file, or the
///   other way, is in neither.
/// - ``toUnprinted`` counts references to material FRUS **did not print**
///   (`external-citation-index.json`, #784) — the third body of archival evidence, and the one
///   thing the Flows mode could not previously show. It draws collections alone: citations to a central file are counted by
///   volume, and not by the file that cites them.
///
/// Version history:
///   1.1 — 2026-12-29 (row L188, the owner's answer 947): ``betweenCentralFiles``
public enum ArchivalFlowLayer: String, CaseIterable, Identifiable, Sendable {
    /// References between two printed documents, by the collections they came from.
    case betweenPrinted
    /// References between two printed documents, by the State Department's central files they came from.
    case betweenCentralFiles
    /// References to archival material the volume did not print.
    case toUnprinted

    public var id: String { rawValue }

    /// Segment label.
    public var title: String {
        switch self {
        case .betweenPrinted:
            return String(localized: "archival.flows.layer.collections",
                          defaultValue: "Between collections")
        case .betweenCentralFiles:
            return String(localized: "archival.flows.layer.centralFiles",
                          defaultValue: "Between central files")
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
public struct CentralFile: Identifiable, Hashable, Sendable {
    /// The number, as a source note writes it and a pull slip needs it.
    public let key: String
    /// What the Department's filing manuals say the number means ("China and Japan"), or `nil` where the app can't say.
    public let name: String?
    /// The other places the number's country code also names, alphabetically (#1257): Thailand, for `892.00`'s Siam.
    public let otherNames: [String]

    public var id: String { key }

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
/// those, is in volumes from 1910 to 1960. There it says what the manuals agree on
/// (`DecimalClassLabelTable.agreedGloss(for:coveringYears:)`), which is at least the country for nearly all of them.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188, the owner's answer 947)
public struct CentralFileNames: Sendable {

    /// The years of the volumes that cite each file, from the first to the last.
    private let years: [String: ClosedRange<Int>]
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
        var years: [String: ClosedRange<Int>] = [:]
        if let usage {
            let spans = usage.volumes.map { coverage[$0] }
            years.reserveCapacity(usage.classKeys.count)
            for row in usage.classes where usage.classKeys.indices.contains(row.key) {
                let cited = row.volumes.compactMap { spans.indices.contains($0) ? spans[$0] : nil }
                guard let first = cited.map(\.firstYear).min(), let last = cited.map(\.lastYear).max() else { continue }
                years[usage.classKeys[row.key]] = first...last
            }
        }
        self.years = years
        self.labels = labels
        self.subjectNumericLabels = subjectNumericLabels
    }

    /// A file with its meaning, where the manuals of its years give one.
    ///
    /// - Parameter key: The file's number, as the usage index and the flow index write it.
    /// - Returns: The file.
    public func file(_ key: String) -> CentralFile {
        guard let span = years[key] else { return CentralFile(key: key, name: nil, otherNames: []) }
        if CollectionKeying.isSubjectNumericClass(key) {
            // The country is part of the file here, so the reading is the leaf's, not the ranking's group's. A category cited
            // alone has only the group's: "Files with no subject number".
            let name = subjectNumericLabels?.leafGloss(for: key, coveringYears: span)
                ?? subjectNumericLabels?.gloss(for: key, coveringYears: span)
            return CentralFile(key: key, name: name, otherNames: [])
        }
        if let name = labels?.gloss(for: key, coveringYears: span) {
            return CentralFile(key: key, name: name, otherNames: labels?.alternates(for: key, coveringYears: span) ?? [])
        }
        return CentralFile(key: key, name: labels?.agreedGloss(for: key, coveringYears: span),
                           otherNames: labels?.agreedAlternates(for: key, coveringYears: span) ?? [])
    }
}

// MARK: - CentralFileChoice

/// One line of the list that Flows' focus is chosen from between central files: a file, how many references it is at an end
/// of, and the other name a search found it by, where it did.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188, the owner's answer 947)
public struct CentralFileChoice: Identifiable, Hashable, Sendable {
    /// The file.
    public let file: CentralFile
    /// The references to and from other files.
    public let references: Int
    /// The file's other name that the search matched, where that matches better than its number and its name do: "Thailand",
    /// for Siam's.
    public var foundBy: String? = nil
    /// The number, the name and each other name, as a search compares them.
    private let number: String, name: SearchText, others: [SearchText]

    public var id: String { file.key }

    /// A file in the list, with what a search of it compares made once.
    ///
    /// - Parameters:
    ///   - file: The file.
    ///   - references: The references to and from other files.
    public init(file: CentralFile, references: Int) {
        self.file = file
        self.references = references
        number = SearchText(file.key).together
        name = SearchText(file.name ?? "")
        others = file.otherNames.map(SearchText.init)
    }

    /// The choices a search finds, the closest first: the file with that number, then those that begin with it, then those
    /// with each word typed as a word of their name or of an other name, then those that hold it as a part of one. Each group
    /// keeps the list's order, so "russia" opens with 861.00, which the manuals also list as Russia's, and Sakhalin Island's
    /// "Russian portion" comes after.
    ///
    /// Spaces, case and accents don't count, so `pol27` finds `POL 27 VIET S` and "indochina" finds Indo China. Words may be
    /// in any order and in either the number or the name: "china financial". A document's whole number finds its file, since
    /// what follows the slash in `793.94/7465` numbers the document inside it.
    ///
    /// - Parameters:
    ///   - query: What the reader typed.
    ///   - choices: The list, in the order to keep.
    /// - Returns: The choices found, or all of them when nothing was typed.
    public static func matching(_ query: String, among choices: [CentralFileChoice]) -> [CentralFileChoice] {
        let typed = String(query.split(separator: "/", omittingEmptySubsequences: false).first ?? "")
        let wanted = SearchText(typed).together
        guard !wanted.isEmpty else { return choices }
        let parts = typed.split(whereSeparator: \.isWhitespace).map { SearchText(String($0)) }
        var found: [[CentralFileChoice]] = [[], [], [], []]
        for choice in choices {
            func hasWords(_ text: SearchText) -> Bool {
                parts.allSatisfy { $0.together == choice.number || (!$0.words.isEmpty && $0.words.isSubset(of: text.words)) }
            }
            func holds(_ text: SearchText) -> Bool {
                let line = choice.number + "\n" + text.together
                return line.contains(wanted) || parts.allSatisfy { line.contains($0.together) }
            }
            func find(_ group: Int, where matches: (SearchText) -> Bool) -> Bool {
                var match = choice
                if !matches(choice.name) {
                    guard let other = choice.others.firstIndex(where: matches) else { return false }
                    match.foundBy = choice.file.otherNames[other]
                }
                found[group].append(match)
                return true
            }
            if choice.number == wanted {
                found[0].append(choice)
            } else if choice.number.hasPrefix(wanted) {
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
    /// Authority collection id, a central file's number, or ``ArchivalFlowsData/remainderId`` for the folded block.
    public let id: String
    /// Display label, disambiguated within the diagram.
    public let label: String
    /// The collection's repository, for the block's caption. `nil` on the remainder block.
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
///    row L188 (the owner's answer 947), as a layer of their own: an endpoint is a collection or a file, and never one of each,
///    since the index has no reference that crosses. The file axis is thin, 28,092 references over 15,079 pairs, and two pairs
///    in three rest on one.
/// 3. **"Browse these citations in your library."** No query joins `cross_references` to
///    `document_sources`, and `cross_references.reference_type` defaults body-text references to
///    `"footnote"`, so a local browse could not reproduce the split this whole surface is framed
///    around. The flow card offers Archival Neighbors on either endpoint instead — a route that
///    exists and answers a question this data really does support.
///
/// ## Between central files (row L188)
/// `ArchivalFlowLayer.betweenCentralFiles` runs the same diagram over the index's other axis. A file is drawn as it is cited
/// (``CentralFile``), and never folded. 39,832 of that axis's references stay inside one file, more than run between two, so
/// the page gives both numbers.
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
            && lhs.classSameUnitReferences == rhs.classSameUnitReferences
    }

    /// Whether there is anything to draw.
    public var isEmpty: Bool { endpoints.isEmpty && topPairs.isEmpty }

    /// Whether the diagram is of one collection or file, and not of the whole series.
    public var isFocused: Bool { focus != nil || focusFile != nil }

    /// What the diagram is of: the collection's name, or the file's number and meaning; `nil` for the whole series.
    public var focusTitle: String? { focus?.name ?? focusFile?.title }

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
    ///   - key: The file's number.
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
    public static func fileChoices(index: ProvenanceFlowIndex, names: CentralFileNames) -> [CentralFileChoice] {
        var totals: [Int: Int] = [:]
        for flow in index.classFlows where !flow.isSameUnit {
            totals[flow.source, default: 0] += flow.count
            totals[flow.target, default: 0] += flow.count
        }
        return totals
            .filter { index.classKeys.indices.contains($0.key) }
            .map { CentralFileChoice(file: names.file(index.classKeys[$0.key]), references: $0.value) }
            .sorted { a, b in
                if a.references != b.references { return a.references > b.references }
                return a.file.key < b.file.key
            }
    }

    /// Assembles a view between files, so that both read what the index says of the axis the same way.
    private static func files(focus: CentralFile?, endpoints: [ArchivalFlowEndpoint], totalReferences: Int,
                              sameUnitReferences: Int, topPairs: [(ArchivalFlowEndpoint, ArchivalFlowEndpoint)],
                              index: ProvenanceFlowIndex) -> ArchivalFlowsData {
        ArchivalFlowsData(
            focus: nil, focusCategory: focus == nil ? nil : .stateDepartment,
            endpoints: fold(endpoints, layer: .betweenCentralFiles), allEndpoints: endpoints,
            totalReferences: totalReferences, sameUnitReferences: sameUnitReferences, topPairs: topPairs,
            footnoteShare: footnoteShare(index), volumesWithEdges: index.coverage.volumesWithEdges,
            volumesScanned: index.coverage.volumesScanned,
            classBetweenReferences: index.coverage.classes.betweenUnitReferences,
            classBetweenPairs: index.classFlows.count { !$0.isSameUnit },
            classSameUnitReferences: index.coverage.classes.sameUnitReferences, focusFile: focus,
            layer: .betweenCentralFiles, volumesBetweenFiles: index.coverage.classes.volumesBetweenUnits,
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
    /// the data behind it.
    ///
    /// - Parameters:
    ///   - ordered: Every endpoint, heaviest first.
    ///   - layer: The layer drawn, which says whether the block folds collections or files.
    /// - Returns: The blocks to draw.
    public static func fold(_ ordered: [ArchivalFlowEndpoint],
                            layer: ArchivalFlowLayer = .betweenPrinted) -> [ArchivalFlowEndpoint] {
        var drawn = Array(ordered.prefix(endpointCap))
        if ordered.count > endpointCap {
            let tail = ordered.dropFirst(endpointCap)
            drawn.append(ArchivalFlowEndpoint(
                id: remainderId,
                label: layer == .betweenCentralFiles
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
        ArchivalFlowEndpoint(id: record.id, label: record.name, repository: record.repository,
                             category: ArchivalRepositoryCategory.from(record),
                             count: count, foldedCount: 0)
    }

    /// A central file as a block: its number is the label, which no other file has, and its meaning goes under it.
    private static func endpoint(_ file: CentralFile, count: Int) -> ArchivalFlowEndpoint {
        ArchivalFlowEndpoint(id: file.key, label: file.key, repository: nil, category: .stateDepartment,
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
        }
        guard data.sameUnitReferences > 0 else { return counted }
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

    /// A flow's card: how many references it is, and what share of the ones the diagram counts.
    ///
    /// The share was cut short instead of rounded, so 461 of 1,774 read 25%, and four of 426 read 0% (row L176, the owner's
    /// answer 834).
    ///
    /// - Parameters:
    ///   - count: The flow's references.
    ///   - total: The diagram's (``ArchivalFlowsData/totalReferences``).
    ///   - layer: The layer drawn, whose references are citations when they are to unprinted material.
    ///   - direction: Which way the diagram runs.
    ///   - locale: The locale the counts are written in, the reader's own by default.
    /// - Returns: The card's sentence.
    public static func card(_ count: Int, of total: Int, layer: ArchivalFlowLayer, direction: ArchivalFlowDirection,
                            locale: Locale = .autoupdatingCurrent) -> String {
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
