// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ArchivalAnalyticsMode

/// The modes of ``ArchivalAnalyticsView``, in picker order.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1 (Collections + Your Library)
///   1.1 — Session 2026-08-09: #765 stage 2 adds Network and Flows
///   1.2 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
public enum ArchivalAnalyticsMode: String, CaseIterable, Identifiable, Sendable {
    /// Corpus-wide era × archival-unit rankings.
    case collections
    /// The co-citation neighbourhood of one collection, drawn in custodian sectors.
    case network
    /// Where the editors sent the reader when they cross-referenced one document from another.
    case flows
    /// The archival profile of the volumes this user has indexed.
    case yourLibrary

    public var id: String { rawValue }

    /// Whether the mode draws a full-frame `Canvas` that owns its own gestures.
    ///
    /// The two chart modes scroll; Network pans and zooms. Nesting a pinch-and-pan canvas inside
    /// the shell's `ScrollView` would make the two gesture recognisers fight, so the shell
    /// branches on this rather than wrapping every mode the same way.
    public var isFullFrameCanvas: Bool { self == .network }

    /// Segment label.
    public var title: String {
        switch self {
        case .collections:
            return String(localized: "archival.mode.collections", defaultValue: "Collections")
        case .network:
            return String(localized: "archival.mode.network", defaultValue: "Network")
        case .flows:
            return String(localized: "archival.mode.flows", defaultValue: "Flows")
        case .yourLibrary:
            return String(localized: "archival.mode.yourLibrary", defaultValue: "Your Library")
        }
    }
}

// MARK: - ArchivalEdgeMeasure

/// What a Network edge measures — the design's "edge weighting" toggle, with both options
/// replaced after measurement.
///
/// ## The overlap coefficient does not work here, and the threshold slider cannot save it
/// The approved design weights edges by the overlap coefficient (shared ÷ the *smaller* of the
/// two citing-volume lists) and offers a threshold slider defaulting to 0.25. Measured on the
/// shipped authority, that produces a hairball the slider cannot thin: the median focus has
/// **35 partners at ≥ 0.25**, and `Central Files` has **1,000** — still **810** at ≥ 0.75. The
/// coefficient saturates at exactly 1.000 for *any* partner whose volume list is a subset of the
/// focus's, and 2,852 of the 4,432 shipped records cite exactly one volume. So the top eight
/// neighbours of the `Whitman File` under that weighting are two-to-seven-volume lot files
/// scoring 1.000 with between zero and ten documents in common — noise that outranks the Dulles
/// Papers, and noise a higher threshold *keeps*.
///
/// #762's Related Collections list is unaffected and keeps the coefficient: it shows five rows
/// with three tie-breaks under them, and that ranking was measured for that job. A graph with a
/// strength axis is a different job.
///
/// ## What replaced it
/// Both cases below were checked against the same three foci. They rank differently and both
/// rank *well* — for `NSC Files`, shared volumes surfaces Central Files 1970–73, the White House
/// Tapes and Special Files, and Kissinger's papers; shared documents surfaces Central Files
/// 1970–73, the Ford Library's National Security Adviser file, and Kissinger's papers. Those are
/// the Nixon documentary complex, which is what the graph is for.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
///   1.1 — 2026-09-25 (#1467): `detail(shared:documents:)` takes an optional count and says an
///          unknown one is not counted
///   1.2 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
///   1.3 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
public enum ArchivalEdgeMeasure: String, CaseIterable, Identifiable, Sendable {
    /// Jaccard over citing volumes: shared ÷ the volumes citing **either**. Unlike the overlap
    /// coefficient this cannot be won by being small, because a partner's own breadth is in the
    /// denominator.
    case sharedVolumes
    /// The two collections' shared documents: for each volume that cites both, the smaller of their two document counts,
    /// summed. No document is counted for both. Needs the usage index.
    case sharedDocuments

    public var id: String { rawValue }

    /// Menu label.
    public var title: String {
        switch self {
        case .sharedVolumes:
            return String(localized: "archival.measure.sharedVolumes",
                          defaultValue: "Shared volumes")
        case .sharedDocuments:
            return String(localized: "archival.measure.sharedDocuments",
                          defaultValue: "Shared documents")
        }
    }

    /// How the info dock and a node's accessibility value word one edge's strength.
    ///
    /// The `nil` branch is defensive and, today, never reaches the screen: a node whose count is
    /// unknown has a shared-documents strength of zero, so `ArchivalNetworkBuilder` drops it from
    /// the graph under this measure, and under `.sharedVolumes` the count is not read at all. It is
    /// kept so no future caller can word an unknown count as zero (#1467).
    ///
    /// - Parameters:
    ///   - shared: Volumes citing both.
    ///   - documents: The joint document count, `nil` when it is unknown because one side has no
    ///     usage row (#1467) — worded as not known, never as zero.
    public func detail(shared: Int, documents: Int?) -> String {
        switch self {
        case .sharedVolumes:
            return CountCopy.phrase(shared,
                                    one: String(localized: "archival.measure.detail.volumes.one",
                                                defaultValue: "%@ volume cites both"),
                                    many: String(localized: "archival.measure.detail.volumes.many",
                                                 defaultValue: "%@ volumes cite both"))
        case .sharedDocuments:
            guard let documents else {
                return String(localized: "archival.measure.detail.documents.uncounted",
                              defaultValue: "shared documents not known")
            }
            return CountCopy.phrase(documents,
                                    one: String(localized: "archival.measure.detail.documents.one",
                                                defaultValue: "%@ shared document"),
                                    many: String(localized: "archival.measure.detail.documents.many",
                                                 defaultValue: "%@ shared documents"))
        }
    }
}

// MARK: - ArchivalUmbrellaExpansion

/// How the `Central Files` node is drawn in the Network — the design's umbrella chip.
///
/// Central Files is cited by 157 volumes and is therefore a neighbour of almost every early
/// collection, where it says little more than "this is a State Department volume". Expanding it
/// into the **classes** actually co-cited with the focus is what makes the pre-1963 graph
/// legible.
///
/// Classes are drawn as rounded squares inside a dashed hull, never as circles: a class is a
/// subject heading inside one of the central filing systems, not a body of records with a custodian, and the two
/// must not be able to be mistaken for each other (feasibility §4-I rider b).
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
///   1.2 — 2026-12-23 (row L176, the owner's answer 834): "Subject-numeric classes", where the menu said families
public enum ArchivalUmbrellaExpansion: String, CaseIterable, Identifiable, Sendable {
    /// One `Central Files` node, like any other collection.
    case collapsed
    /// Replaced by the decimal classes (`763.72`) co-cited with the focus.
    case decimalClasses
    /// Replaced by the subject-numeric groups (`POL 27`) co-cited with the focus.
    ///
    /// Folded to **category + number**, not the raw leaf: measured under #763, 691 of the 1,362
    /// subject-numeric leaf keys carry a single document, and only eight pass a hundred. Folded,
    /// it is 326 groups with thirteen past a hundred. `CollectionKeying.subjectNumericGroup` is
    /// the fold, shared with the generator so the two cannot disagree. A file with no subject
    /// number (`POL US-USSR`, a class key since index version 69) folds to its category alone,
    /// so `POL` is a node beside `POL 27`.
    case subjectNumeric

    public var id: String { rawValue }

    /// Menu label.
    public var title: String {
        switch self {
        case .collapsed:
            return String(localized: "archival.umbrella.collapsed", defaultValue: "Collapsed")
        case .decimalClasses:
            return String(localized: "archival.umbrella.decimal",
                          defaultValue: "Decimal classes")
        case .subjectNumeric:
            // Classes, as the decimal ones beside them are, and as the ranking calls both (row L176, the owner's answer 834).
            // They were "families" (#838) while the ranking's list was headed "Inside These Families".
            return String(localized: "archival.umbrella.subjectNumeric",
                          defaultValue: "Subject-numeric classes")
        }
    }
}

// MARK: - ArchivalRepositoryCategory

/// The four-way custodial bucket the archival-analytics surfaces colour by — who holds the
/// records an authority collection names.
///
/// ## Why this is not ``SourceProvenanceCategory``
/// SA-3's eleven-way category classifies a **parsed source note**: it can tell a decimal
/// citation from a Subject-Numeric one, and both from a Central Foreign Policy File film number,
/// because it read the citation. This classifies an
/// **authority record**, which has only a repository keyword, a lot key, and a name. The two
/// answer different questions from different inputs, and folding them into one enum would mean
/// one of the two surfaces silently reporting a class it cannot actually distinguish.
///
/// ## What each case really tests
/// The rule is deliberately narrow, and the labels say only what the rule proves. In
/// particular ``stateDepartment`` is *not* "central files": measured over the shipped
/// authority, 395 records reach it, and while the four `Central Files` records carry the bulk
/// of the documents, the tail includes post files (`Accra Consulate Files`) and Department
/// series that are not central filing at all. Calling the bucket "Central Files" would be a
/// claim the data does not support, so it is called what it is.
///
/// Measured on the 2026-08-06 authority (4,423 records): 1,727 lot files, 1,853 other
/// institutions, 451 presidential libraries, 392 Department of State. No record is both
/// lot-keyed and presidential, so the order of the tests below is not load-bearing today —
/// it is fixed anyway, because a future re-clustering could produce one.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public, without `color`, a SwiftUI `Color`, which stays
///          the app's (`FRUSExplorer/Analytics/ArchivalRepositoryCategory+Color.swift`)
public enum ArchivalRepositoryCategory: String, CaseIterable, Identifiable, Sendable, Hashable {
    /// A numbered State Department bureau, office, or post lot file.
    case lotFile
    /// Material the corpus attributes to the Department of State that is not a numbered lot —
    /// the central files above all, plus the Department's own named series.
    case stateDepartment
    /// A presidential library or the Nixon presidential materials.
    case presidentialLibrary
    /// Every other custodian: NARA record groups, the Washington National Records Center, CIA,
    /// Defense, the Library of Congress, universities, and records the corpus leaves
    /// unattributed.
    case otherInstitution

    public var id: String { rawValue }

    /// Display order — heaviest and most specific first, "other" last, matching the legend.
    public static let ordered: [ArchivalRepositoryCategory] = [
        .stateDepartment, .lotFile, .presidentialLibrary, .otherInstitution,
    ]

    /// Repository keywords that name a presidential library but do not end in `" Library"`.
    ///
    /// One entry, and it is not an edge case: `Nixon` is how the corpus cites the Nixon
    /// presidential materials, and it carries `NSC Files` — 7,062 documents, the second-largest
    /// collection in the series. Dropping it would put the single biggest bar of the 1969–1976
    /// era in the wrong colour.
    private static let presidentialRepositories: Set<String> = ["Nixon"]

    /// The bucket for one authority record.
    ///
    /// Presidential custody is tested first because it is a statement about *who holds the
    /// paper*, which outranks the filing system it was once part of.
    public static func from(_ record: AuthorityCollectionRecord) -> ArchivalRepositoryCategory {
        if let repository = record.repository,
           repository.hasSuffix(" Library") || presidentialRepositories.contains(repository) {
            return .presidentialLibrary
        }
        if record.lotFileNorm != nil { return .lotFile }
        if record.repository == "Department of State" { return .stateDepartment }
        return .otherInstitution
    }

    /// Legend and axis label.
    public var displayName: String {
        switch self {
        case .stateDepartment:
            return String(localized: "archival.category.stateDepartment",
                          defaultValue: "Department of State")
        case .lotFile:
            return String(localized: "archival.category.lotFile", defaultValue: "State lot files")
        case .presidentialLibrary:
            return String(localized: "archival.category.presidentialLibrary",
                          defaultValue: "Presidential libraries")
        case .otherInstitution:
            return String(localized: "archival.category.otherInstitution",
                          defaultValue: "Other institutions")
        }
    }
}

// MARK: - ArchivalEraBand

/// A span of coverage years the Collections mode ranks within — a **rollup of contiguous
/// ``CollectionRelations/coverageEras`` buckets**, never a second set of boundaries.
///
/// The app has one era axis on purpose. #762's collection timeline draws the 19 `coverageEras`
/// buckets; ranking within all 19 would give bands of a dozen volumes, so these five group
/// them. Because each band is stored as a *range of era indices* rather than a pair of years,
/// its own start and end years are read back off the eras it contains and the two surfaces
/// cannot drift apart. ``ArchivalEraBandTests`` pins that the five ranges tile the axis exactly
/// once, with no gap and no overlap.
///
/// ## Why five, and why not the mock's four
/// The approved mock's Card-1 segmented control names 1946–60 / 1961–68 / 1969–76 / 1977–88.
/// Three of those four are exact unions of existing eras; `1946` is not — the axis runs
/// `1941–1947` as one war-years bucket, so a band starting in 1946 would have to split it.
/// More importantly, the four bands leave out everything before 1946. The band that holds it, through
/// 1947, has **259 of the 553 volumes**. Those volumes are nearly absent from the named-collection lens (169
/// collections reached, the largest supplying 1,063 documents) and dominant in the class lens
/// (`793.94` alone supplies 4,959). That asymmetry is the thing the mock's own "unit-switch
/// pointer" footnote is about, so the band exists and the footnote points at it.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — Session 2026-08-11: #833 — `bandHoldingMost(of:)`, so a scope arriving from a topic
///         or a search lands on an era its volumes actually occupy, and so that decision can be
///         tested against real spans rather than asserted by name in a source scan
///   1.2 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
///   1.3 — 2026-12-23 (L176, the owner's answer 793): the bands' counts, now that a volume stands by the years in its title
///   1.4 — 2026-12-23 (L176, the owner's answer 834): ``inSentence``
public struct ArchivalEraBand: Identifiable, Sendable, Equatable, Hashable {

    /// Position in ``all``; also `id`.
    public let index: Int
    /// Indices into ``CollectionRelations/coverageEras``, contiguous and ascending.
    public let eraIndices: ClosedRange<Int>

    public var id: Int { index }

    /// The band's first coverage year, read off its first era.
    public var startYear: Int { CollectionRelations.coverageEras[eraIndices.lowerBound].startYear }
    /// The band's last coverage year, read off its last era.
    public var endYear: Int { CollectionRelations.coverageEras[eraIndices.upperBound].endYear }

    /// Segment label — `1961–1968`, or `Through 1947` for the open-ended first band.
    ///
    /// The first band opens at 1861 only because that is where the *series* opens; writing
    /// `1861–1947` on a segment would imply an evenly covered span, when in fact it holds four
    /// nineteenth-century decades of retrospective compilations alongside the war years.
    public var title: String {
        if index == 0 {
            return String(format: String(localized: "archival.band.through %lld",
                                         defaultValue: "Through %lld"), Int64(endYear))
        }
        return "\(startYear)–\(endYear)"
    }

    /// The era inside a sentence, after "the volumes for": "1948–1960", and "1947 or earlier" for the open-ended first
    /// one, whose ``title`` can't stand there ("source notes in Through 1947").
    public var inSentence: String {
        index == 0
            ? String(format: String(localized: "archival.plate.ranking.era.first %@",
                                    defaultValue: "%@ or earlier"), String(endYear))
            : title
    }

    /// Whether a coverage midpoint falls inside this band.
    public func contains(midpointYear: Int) -> Bool {
        eraIndices.contains(CollectionRelations.eraIndex(forMidpointYear: midpointYear))
    }

    /// The bands a year range OVERLAPS (#835).
    ///
    /// Overlap, not containment: the first band runs 1861–1947 and holds 259 of the 553 volumes,
    /// so "the band starts inside the range" would drop it for any range beginning after 1861 —
    /// silently discarding almost half the series.
    ///
    /// Lives on the axis rather than on the card that uses it for two reasons: it is a fact about
    /// the axis, and a `View` is `@MainActor`-isolated in Swift 6, so a static declared there
    /// could not be called from a plain test without tripping the actor check.
    ///
    /// - Parameters:
    ///   - start: The range's first year.
    ///   - end: The range's last year. Endpoints order themselves.
    /// - Returns: The overlapping bands, earliest first; empty when the range lies entirely
    ///   outside the axis, which a caller must report as a fact about the RANGE.
    public static func bands(overlapping start: Int, through end: Int) -> [ArchivalEraBand] {
        let low = min(start, end)
        let high = max(start, end)
        return all.filter { $0.startYear <= high && $0.endYear >= low }
    }

    /// The band holding the most of `coverage`, or `nil` when none of it lands in any band.
    ///
    /// The era-band control opens on 1948–1960 and is otherwise moved only by the reader, which
    /// is right for a scope they picked while looking at the chart and wrong for one arriving
    /// from a topic or a search: a 1970s subject would open on an empty chart under its own name,
    /// which reads as "FRUS cites no archives for this" rather than "wrong decade" (#833).
    ///
    /// A free function on the axis rather than a view method so the decision — the plurality, the
    /// tie-break, and the empty case — can be tested against real spans instead of asserted by
    /// name in a source scan.
    ///
    /// - Parameter coverage: The scoped volumes' coverage spans, keyed by volume id.
    /// - Returns: The band containing the most volumes, ties going to the EARLIER band so the
    ///   answer is stable rather than dictionary-ordered; `nil` for empty coverage.
    public static func bandHoldingMost(of coverage: [String: ArchivalVolumeCoverage]) -> ArchivalEraBand? {
        var counts: [Int: Int] = [:]
        for span in coverage.values {
            let midpoint = span.midpointYear
            if let band = all.first(where: { $0.contains(midpointYear: midpoint) }) {
                counts[band.index, default: 0] += 1
            }
        }
        guard let best = counts.max(by: { ($0.value, -$0.key) < ($1.value, -$1.key) })?.key
        else { return nil }
        return all.first { $0.index == best }
    }

    /// The five bands, earliest first.
    ///
    /// Volume counts over the shipped manifest: 259 / 122 / 64 / 66 / 42 (2026-12-23).
    public static let all: [ArchivalEraBand] = [
        ArchivalEraBand(index: 0, eraIndices: 0...8),    // 1861–1947
        ArchivalEraBand(index: 1, eraIndices: 9...12),   // 1948–1960
        ArchivalEraBand(index: 2, eraIndices: 13...14),  // 1961–1968
        ArchivalEraBand(index: 3, eraIndices: 15...15),  // 1969–1976
        ArchivalEraBand(index: 4, eraIndices: 16...18),  // 1977–1992
    ]

    /// The band a coverage midpoint belongs to.
    ///
    /// Never `nil`: ``CollectionRelations/eraIndex(forMidpointYear:)`` is clamped at both ends
    /// and ``all`` tiles the whole era axis, so every year resolves. The band that ends up
    /// holding an out-of-range year is the clamped one, which is what the timeline does too.
    public static func band(forMidpointYear year: Int) -> ArchivalEraBand {
        let era = CollectionRelations.eraIndex(forMidpointYear: year)
        return all.first { $0.eraIndices.contains(era) } ?? all[all.count - 1]
    }
}

// MARK: - ArchivalUnitLens

/// Which kind of archival unit the Collections mode ranks — the design's "Units" chip.
///
/// The two are different kinds of thing and are never mixed in one ranking (feasibility §4-I
/// rider b): a named collection is a body of records with a custodian, a central-file class is
/// a subject heading inside one of the central filing systems (the decimal file or the
/// Subject-Numeric File). Switching the lens replaces the chart.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
public enum ArchivalUnitLens: String, CaseIterable, Identifiable, Sendable {
    /// Authority collections — the 4,432-record cross-volume clustering.
    case namedCollections
    /// Central-file class keys: decimal classes (`763.72`) and the 1963–1973 subject-numeric
    /// designators (`POL 27 VIET S`) the same grammar produces.
    case centralFileClasses

    public var id: String { rawValue }

    /// Menu label.
    public var title: String {
        switch self {
        case .namedCollections:
            return String(localized: "archival.lens.namedCollections",
                          defaultValue: "Named collections")
        case .centralFileClasses:
            return String(localized: "archival.lens.centralFileClasses",
                          defaultValue: "Central-file classes")
        }
    }
}

// MARK: - ArchivalWeight

/// How a ranking counts — the design's Documents | Volumes segmented control.
///
/// The two produce genuinely different lists and both are correct: `lot:54D270` supplies 1,063
/// documents from 5 volumes, `lot:63D351` supplies 636 from 99. Volumes measures how widely
/// the editors drew on a collection; documents measures how deeply.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
public enum ArchivalWeight: String, CaseIterable, Identifiable, Sendable {
    /// Documents drawn from the unit — needs `collection-usage-index.json`.
    case documents
    /// Distinct volumes citing the unit.
    case volumes
    /// Footnote references pointing at unprinted material in the unit — needs
    /// `external-citation-index.json`.
    ///
    /// **A different body of evidence from the other two, not a third way of counting the same
    /// one.** Documents and Volumes both measure where FRUS *drew documents from*; this measures
    /// what its footnotes *pointed at* and FRUS did not print. Selecting it is a swap, never a sum:
    /// the caption says so, and nothing may add a pointer total to a usage count (#783).
    case unprintedPointers

    public var id: String { rawValue }

    /// Segment label.
    public var title: String {
        switch self {
        case .documents:
            return String(localized: "archival.weight.documents", defaultValue: "Documents")
        case .volumes:
            return String(localized: "archival.weight.volumes", defaultValue: "Volumes")
        case .unprintedPointers:
            return String(localized: "archival.weight.unprintedPointers",
                          defaultValue: "Unprinted pointers")
        }
    }

    /// What one unit of this weight is, for a caption or an export's counting-unit stamp.
    public var countingUnit: String {
        switch self {
        case .documents:
            return String(localized: "archival.weight.unit.documents", defaultValue: "documents")
        case .volumes:
            return String(localized: "archival.weight.unit.volumes", defaultValue: "volumes")
        case .unprintedPointers:
            return String(localized: "archival.weight.unit.unprintedPointers",
                          defaultValue: "footnote references")
        }
    }

    /// Whether this weight measures material FRUS **printed**.
    ///
    /// The switch every drawn-from sentence must branch on: a ranking caption that says volumes
    /// "draw on" N collections is false above a pointers chart, which ranks what they pointed *at*.
    public var measuresPrintedMaterial: Bool { self != .unprintedPointers }
}
