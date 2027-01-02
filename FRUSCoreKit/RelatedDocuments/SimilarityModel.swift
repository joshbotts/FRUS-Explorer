// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SimilarityAxis

/// One dimension of document-to-document proximity in the #308 find-related model.
///
/// Axes split into two roles (design §6.2). **Generators** produce a *bounded* candidate
/// set (genuinely `O(neighbours)`, a keyed lookup) — archival provenance and cross-references.
/// **Scorers** only *rank* the already-generated candidates and never enumerate — date,
/// subseries, shared persons, and (Phase 3) shared subjects. The split exists because three of
/// the "live" signals map to huge sets (a head-of-state person rollup is tens of thousands of
/// documents), so unioning every axis's enumeration would approach the whole corpus for a
/// prominent anchor; scorers dodge that by batch-scoring the bounded candidate set instead.
///
/// Version history:
///   1.0 — #308 Phase 2: initial six-axis model (the shared-subjects scorer is inert until the
///          Phase 3 document-grain data drop; the cross-reference generator landed in Phase 2b)
///   1.1 — #562: `ProximityMath.narrowing` / `.printAdjacency` and `VolumeArrangement` added for the
///          corpus-proximity axis; `.subseries` renamed in display only (its rawValue is persisted)
///   1.2 — 2026-11-08: FRUS Explorer Light's S23a — the model is FRUSCoreKit's, and what a host
///          calls is public; the axes' SF Symbols (`systemImage`) stay in the app
///          (`SimilarityModel+App.swift`), since the semantic axis's is the app's `SemanticGlyph`
///   1.3 — 2026-11-15: #1905 (L15) — the shared-subjects axis is *Shared subjects*
public enum SimilarityAxis: String, CaseIterable, Codable, Hashable, Sendable, Identifiable {
    /// Same original archival provenance — lot file, central decimal file, record-group series,
    /// or presidential-library collection (`IndexingPipeline.archivalNeighbors`). A generator.
    case archivalProvenance
    /// Directly cited by or citing the anchor (`CrossReferenceStore` edges). A generator.
    case crossReference
    /// Nearness of editorial coverage dates (`|Δyear|` decay). A scorer.
    case dateProximity
    /// Where the editors placed the two documents relative to each other: how narrowly the volume's
    /// own arrangement contains them both, whether they were printed side by side, and failing both,
    /// whether they share a subseries (`VolumeManifestEntry.subseries`). A scorer.
    ///
    /// **The rawValue is a persistence token — do not rename this case.** It is the key in the
    /// UserDefaults axis-weight string, in the CloudKit-mirrored `Project.leadAxisWeights`, and in
    /// the `Hashable` identity of every find-related window. `AxisWeights.init?(rawValue:)` skips
    /// tokens it does not recognise and no read path merges defaults, so a rename ships as a silent
    /// weight of 0 for every user who has ever moved the slider — and compiles clean.
    case subseries
    /// Overlap of the mentioned people, resolved through the cross-corpus person rollup. A scorer.
    case sharedPersons
    /// Overlap of detected subject topics (Phase 3 document-grain data; inert until then). A scorer.
    case sharedSubjects
    /// Nearness in the corpus's embedding space (`SemanticVectorsKit`, V-1/V-2 artifacts). A
    /// generator, and the only axis that can reach a document with no archival key and no citation —
    /// **45,030 of 316,839 documents whose Related list is empty (re-measured 2026-09-06; the
    /// predicate and the axis's 96.7% reach over them are stated on
    /// `SemanticSimilarityGenerator`).** This comment previously said 46,234, a figure inherited
    /// from the lexical-neighbours assessment without the rule that produced it.
    ///
    /// **Ships at weight 0.5 — raised from 0 by owner decision 2026-09-10**, following the
    /// `sharedSubjects` precedent, and following the plan of record's D-A: the clusters and Meaning
    /// search came back valuable from use, so the axis stops being scoped as though it were on
    /// probation. **"Experimental" stays in its name** — that is a statement about maturity and
    /// about what a similarity ranking can promise, not a hedge about whether it is worth having.
    ///
    /// 0.5 is deliberately below `archivalProvenance` and `crossReference` (1.0) and below
    /// `sharedPersons` (0.7), for the same reason `sharedSubjects` sits there: the axis shapes
    /// results without dominating them, and the reader can still move the slider either way.
    ///
    /// What has NOT changed is the evidence: the blind panel that would have graded pre-1900
    /// quality was retired as a gate in favour of tester feedback (owner decision 2026-08-12), so
    /// early-era quality here is a declared unknown rather than a measured pass, and the
    /// corpus-scale automatic gate reaches only 572 pre-1900 queries because the citation idiom it
    /// needs postdates 1945. The default moved on a verdict from use, which is what D-A says it is.
    case semanticSimilarity
    /// Nearness of wording, computed live from the local FTS5 index (W-17: the approved
    /// query-time variant of the withdrawn lexical-neighbors artifact). The anchor's most
    /// distinctive terms run as a `body_text`-restricted BM25 OR-query, and each candidate
    /// is scored by the `bm25(candidate)/bm25(anchor)` self-ratio — absolute in `[0, 1]`
    /// by construction. A generator, and the second axis (after semantic) that can reach a
    /// document with no archival key and no citation; its addressable market is measured
    /// at 32,956 documents (`Planning/Lexical-Axis-Addressable-Market-2026-08-27.md`).
    ///
    /// **Ships experimental and opt-in at weight 0.** Its evaluation pairs with W-9's
    /// instrument (the PoR's "never ship un-compared" instruction), so until that runs
    /// this is a slider a researcher may raise, not a graded feature — the V-3 precedent.
    case lexicalSimilarity

    public var id: String { rawValue }

    /// Whether this axis *produces* candidates (bounded enumeration) rather than only scoring
    /// them. Generators drive the candidate universe; scorers rank it (design §6.2).
    public var isGenerator: Bool {
        switch self {
        case .archivalProvenance, .crossReference, .semanticSimilarity,
             .lexicalSimilarity: return true
        case .dateProximity, .subseries, .sharedPersons, .sharedSubjects: return false
        }
    }

    /// The user-facing axis name.
    public var displayName: String {
        switch self {
        case .archivalProvenance:
            return String(localized: "related.axis.archival", defaultValue: "Archival provenance")
        case .crossReference:
            return String(localized: "related.axis.crossReference", defaultValue: "Cross-references")
        case .dateProximity:
            return String(localized: "related.axis.date", defaultValue: "Close in date")
        case .subseries:
            // Renamed from "Same volume or subseries" in #562: the axis now grades placement inside
            // a volume, so a same-volume row reads 60–100% rather than a flat 100%, and the old
            // name made a 73% look like a bug. The `case` keeps its rawValue — see above.
            return String(localized: "related.axis.corpusProximity", defaultValue: "Corpus proximity")
        case .sharedPersons:
            return String(localized: "related.axis.persons", defaultValue: "Shared people")
        case .sharedSubjects:
            return String(localized: "related.axis.subjects", defaultValue: "Shared subjects")
        case .semanticSimilarity:
            // "Experimental" is in the NAME, not only in a tooltip: the axis ships without the
            // quality gate its own design specified, and a user moving this slider is the
            // instrument that replaced it. Saying so where the slider is is the least this owes.
            return String(localized: "related.axis.semantic",
                          defaultValue: "Semantically similar (experimental)")
        case .lexicalSimilarity:
            // "Experimental" in the name for the same reason the semantic axis carries it:
            // the shared evaluation (W-9 step 2 / W-17 session 3) has not run yet.
            return String(localized: "related.axis.lexical",
                          defaultValue: "Similar wording (experimental)")
        }
    }

    /// Whether this axis's raw strengths are already an absolute similarity in [0, 1], and must
    /// therefore bypass the ranker's per-axis max-normalisation.
    ///
    /// **This exists because of #643.** `RelatedDocumentsRanker.rank` step 2 divides every generator
    /// axis's strengths by that axis's own max, which is right for a count (citations, archival
    /// adjacency) and destructive for a similarity: a cosine of 0.55 becomes 1.0 whenever it happens
    /// to be the best of a weak field, so a document's *only* semantic neighbour always reads as a
    /// perfect match. The lexical-similarity assessment documented that as a way to weaponise a thin
    /// axis, and proposed exactly this escape.
    ///
    /// Scorers already enter the ranker raw and absolute; this gives a generator the same contract.
    /// The lexical axis joined the semantic one here (W-17 session 2), on the same #643
    /// argument: its `bm25(candidate)/bm25(anchor)` ratio is already absolute in `[0, 1]`,
    /// and dividing it by this list's own max would hand a document's only lexical
    /// neighbour a 1.0 however weak the overlap — normalising destroys exactly the
    /// information the query paid for. `SemanticAxisTests` pins this as a two-axis
    /// allowlist, so a third axis has to argue its way in rather than drift in.
    public var isSelfNormalising: Bool {
        switch self {
        case .semanticSimilarity, .lexicalSimilarity: return true
        case .archivalProvenance, .crossReference, .dateProximity, .subseries,
             .sharedPersons, .sharedSubjects: return false
        }
    }

    /// Whether this axis's generator should be skipped entirely when the user's weight is 0.
    ///
    /// The engine deliberately runs generators regardless of weight, because a candidate one axis
    /// produced can still be ranked by another — narrowing that would change results for every
    /// existing user. The semantic axis is the exception, and for a reason no other axis has: its
    /// generation can trigger a **network fetch** of the Tier-2 shards it scores with, so a reader
    /// who takes the slider back to 0 must get no fetch at all — that is what the rule is for now
    /// that the default is 0.5 (2026-09-10). It was written when the default was 0 and the sentence
    /// was "spending the bandwidth of a user who never opted in"; the mechanism is unchanged and
    /// the population it protects is now the reader who opted OUT.
    /// The lexical axis also skips at weight 0, for a different reason than the semantic
    /// one's network fetch: running its FTS5 query for a user who left the default 0 would
    /// add candidate rows other axes then rank — CHANGING the default results of every
    /// existing user for a feature nobody opted into. **That contract still binds `lexical`,
    /// whose default is still 0**; the semantic axis is out from under it by the owner decision
    /// recorded on the case above, which is precisely a decision to change default results.
    public var skipsGenerationAtZeroWeight: Bool {
        switch self {
        case .semanticSimilarity, .lexicalSimilarity: return true
        case .archivalProvenance, .crossReference, .dateProximity, .subseries,
             .sharedPersons, .sharedSubjects: return false
        }
    }

    /// The out-of-the-box weight for this axis. Generators and shared people start meaningful;
    /// date and subseries are mild refinements; **shared subjects defaults to 0.5** — raised from
    /// 0 by owner decision 2026-08-21, now that the axis has data and a scorer that discriminates.
    /// **Semantic similarity was raised the same way on 2026-09-10**, to the same 0.5 and for a
    /// structurally similar reason; see that case for the decision.
    ///
    /// It was 0 because the index was never bundled (#308 Phase 3 gated on #261) and the scorer was
    /// plain Jaccard over subject sets, which counts a shared `War` — 58,480 documents — exactly as
    /// it counts a subject appearing on one. Phase 3 bundles the index and weights the overlap by
    /// IDF with a co-occurrence (PMI) term, so a shared subject now carries evidence proportional
    /// to how much it narrows the corpus.
    ///
    /// 0.5 is deliberately below `archivalProvenance` and `crossReference` (1.0) and below
    /// `sharedPersons` (0.7): these are **machine-detected topics from string matching**, not
    /// editorial metadata, and upstream's own KNOWN-ISSUES says to treat them as recall-oriented
    /// candidates. The axis shapes results without dominating them, and the reader can still move
    /// the slider either way.
    public var defaultWeight: Double {
        switch self {
        case .archivalProvenance: return 1.0
        case .crossReference:     return 1.0
        case .dateProximity:      return 0.5
        case .subseries:          return 0.3
        case .sharedPersons:      return 0.7
        case .sharedSubjects:     return 0.5
        case .semanticSimilarity: return 0.5
        case .lexicalSimilarity:  return 0.0
        }
    }
}

// MARK: - AxisWeights

/// The user-tunable weight vector over the similarity axes — per-request state (it rides the
/// `Codable` window payload so a restored macOS window recovers the exact tuning, design §6.3),
/// not a property of the stateless axis types.
///
/// A candidate's total proximity is `Σ weight[axis] × axisScore[axis]` (`RelatedDocumentsRanker`).
public struct AxisWeights: Codable, Hashable, Sendable {

    /// Weight per axis; a missing axis reads as 0 through the subscript.
    public private(set) var weights: [SimilarityAxis: Double]

    /// Creates a weight vector from an explicit per-axis map.
    public init(weights: [SimilarityAxis: Double]) {
        self.weights = weights
    }

    /// The default tuning — each axis's `defaultWeight`.
    ///
    /// Shared subjects sits at 0.5, raised from the design's Q4 recommendation of 0 once the
    /// document-grain index shipped. This default now reaches every reader, not only those who
    /// never opened "Adjust weights": since #1021 a persisted tuning stores only its DEPARTURES
    /// from the defaults, and `init?(rawValue:)` refills the rest — see the conformance in
    /// `AxisWeights+RawRepresentable.swift`. Note this is the only place `subscript`'s missing-reads-0
    /// rule is bypassed, and deliberately so; a programmatic `AxisWeights(weights:)` still reads
    /// an absent axis as 0.
    public static let `default` = AxisWeights(
        weights: Dictionary(uniqueKeysWithValues: SimilarityAxis.allCases.map { ($0, $0.defaultWeight) }))

    /// The weight for `axis` (**0** when unset). Assigning updates the vector.
    ///
    /// Missing-reads-zero is the rule everywhere except the persistence boundary, where
    /// `init?(rawValue:)` refills absent axes from `defaultWeight` (#1021). Keep them distinct: a
    /// partial `AxisWeights(weights:)` built in engine code or a test means "these axes and
    /// nothing else", while a partial STORED string means "these departures, defaults elsewhere".
    public subscript(_ axis: SimilarityAxis) -> Double {
        get { weights[axis] ?? 0 }
        set { weights[axis] = newValue }
    }
}

// MARK: - WhyRelatedChip

/// What one "why related" chip says.
///
/// A percentage is the right thing to show for a **scorer** axis, whose score is an absolute
/// `[0, 1]` measure. It is misleading for a **generator** axis, whose score is normalised by that
/// anchor's own strongest candidate — so identical evidence reads differently depending on the
/// company it keeps, and a lone candidate always reads 100%.
///
/// Measured on the owner's index: `archivalProvenance` emits a constant strength, so its chip has
/// read exactly "100%" on every row it has ever rendered — it carries no information at all.
/// `crossReference` reads 100% for the 54.98% of anchors that have one candidate, while an
/// identical single citation reads as low as 21% beside a 48×-cited neighbour.
///
/// So generator axes state their evidence and scorer axes state their score.
///
/// Version history:
///   1.0 — cross-reference chip honesty: initial implementation
///   1.1 — 2026-10-09: #1586 — `displayText(locale:)`, the chip's words, moved out of
///          `RelatedDocumentsContent.whyRelated` so a test reads them; the archival chip groups
///          its container's size
///   1.2 — 2026-11-15: #1905 (L15) — the shared-subjects chip reads *subjects: …*
public enum WhyRelatedChip: Hashable, Sendable {
    /// A cross-reference axis, stating the citation multiplicity it actually found.
    case citations(Int)
    /// An archival axis: the container the two documents share, and how many documents are in it.
    ///
    /// Replaces a bare "same provenance" (#644). That phrase rendered identically for a lot file
    /// holding two documents and for Nixon's NSC Files holding 7,056 — and the difference is
    /// exactly what tells a researcher whether sharing it is a finding or a filing-cabinet
    /// coincidence. The strength stays constant, correctly: every candidate in a pool shares one
    /// container, so there is nothing to grade *within* a pool. What was missing was legibility
    /// *across* anchors.
    case cohort(container: String, size: Int)

    /// A generator axis whose evidence is binary and unnamed — the chip states presence only.
    /// The fallback when a match path produced no human-readable container name.
    case presence
    /// A semantic axis, naming the distinctive vocabulary the two documents share.
    ///
    /// A cosine explains nothing, and every other generator axis names its evidence. The terms are
    /// display forms taken from the anchor's own text, never lemmas or stems, and they are ranked by
    /// corpus rarity — "government" is shared by everything and says nothing. When no distinctive
    /// overlap survives, the axis states its percentage instead, which is honest about having found
    /// a resemblance it cannot put into words.
    case sharedTerms([String])
    /// A subject axis, naming the detected topics the two documents share.
    ///
    /// The same argument as ``sharedTerms``, one axis over: a scorer that raised a row deserves to
    /// say why it did. Names are ranked by corpus rarity, so the chip shows the topics that
    /// actually discriminate — sharing *Berlin blockade* is evidence, sharing *War* is not. These
    /// are DETECTED topics, matched by name against the text, not editorial subject headings; the
    /// surrounding panel carries that caveat and the chip inherits it.
    case sharedSubjects([String])
    /// A scorer axis, whose `[0, 1]` score is an absolute measure and rounds to a percent.
    case percent(Int)

    /// The chip's words, which are also what VoiceOver reads after the axis's name: one string
    /// for both, so the two cannot disagree.
    ///
    /// - Parameter locale: The locale that groups the archival chip's count; the user's own
    ///   unless a test passes one.
    /// - Returns: The text beside the axis's glyph.
    public func displayText(locale: Locale = .autoupdatingCurrent) -> String {
        switch self {
        case .citations(let count):
            return String(format: String(localized: "related.why.cited %lld",
                                         defaultValue: "cited %lld×"), Int64(count))
        case .cohort(let container, let size):
            // Names the container and how big it is: sharing a 6-document lot is a finding,
            // sharing one of 7,056 is a filing-cabinet coincidence, and "same provenance" said
            // the same thing for both (#644).
            return RelatedDocumentsCounts.cohort(container: container, size: size, locale: locale)
        case .presence:
            return String(localized: "related.why.sameProvenance",
                          defaultValue: "same provenance")
        case .sharedTerms(let terms):
            // The anchor's own spelling, never a lemma — see SemanticSharedTerms.
            return String(format: String(localized: "related.why.sharedTerms %@",
                                         defaultValue: "shares: %@"),
                          terms.joined(separator: ", "))
        case .sharedSubjects(let names):
            // "subjects", not "shares" — the semantic chip already owns that verb on the same
            // row, and these are matched subjects rather than the document's own words (#1905).
            return String(format: String(localized: "related.why.sharedSubjects %@",
                                         defaultValue: "subjects: %@"),
                          names.joined(separator: ", "))
        case .percent(let pct):
            // A real but sub-1% contribution reads as "<1%", never "0%".
            return pct == 0
                ? String(localized: "related.why.subOnePercent", defaultValue: "<1%")
                : String(format: String(localized: "related.why.percent %lld",
                                        defaultValue: "%lld%%"), Int64(pct))
        }
    }
}

// MARK: - RelatedDocumentsCounts

/// Related Documents' two lines that say how many documents share the anchor's archival
/// container, with their numbers grouped (#1586), and the four counts of its Beyond your library
/// section, grouped and with a form for one (#1618).
///
/// Both were `String(format:)` over `%lld`, which does not group, so the container the chip
/// exists to size read "1 of 1063" once it passed 999, and the footer "the first 120 of 1063".
/// `CodingStandardsAuditTests.countsGoThroughCountCopy` listed the footer in its baseline and
/// could not see the chip at all: its rule needs a noun after the placeholder, and "1 of %lld"
/// ends the string. So the two are here, where `CountCopySiteTests` reads them.
///
/// Beyond your library's four were `%lld` too, and each stood before a noun with no singular:
/// "At least 4096 documents", "1 documents in 1 volumes … read as close", "1 matching documents"
/// and "and 1 more volumes". The view built them in two private places no test could call.
///
/// Version history:
///   1.0 — 2026-10-09: #1586 — initial implementation
///   1.1 — 2026-10-11: #1618 — Beyond your library's opening sentence, a volume's count and
///          the line for the volumes it does not name
///   1.2 — 2026-11-23: FRUS Explorer Light's S26a — Beyond your library's three lines are public
///   1.3 — 2026-12-19 (#2197): Beyond your library's opening sentence in a server's words, for the web edition
///          (`offIndexCaption(documents:volumes:isCapped:place:locale:)`)
public enum RelatedDocumentsCounts {

    /// The archival chip: "Lot 54 D 270 · 1 of 1,063".
    ///
    /// - Parameters:
    ///   - container: The container's name.
    ///   - size: How many documents the live index holds in it, the anchor included.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The chip's text.
    public static func cohort(container: String, size: Int,
                       locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "related.why.cohort %@ %@",
                              defaultValue: "%1$@ · 1 of %2$@"),
               container, size.formatted(.number.locale(locale)))
    }

    /// The footer under a list whose candidate pool was cut: "Ranked from the first 120 of 1,063
    /// documents that share this anchor’s archival container. …"
    ///
    /// The second number is always larger than the pool, so the sentence has no singular form.
    ///
    /// - Parameters:
    ///   - ranked: How many documents the scorers saw.
    ///   - total: How many share the container.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func poolCut(ranked: Int, of total: Int,
                        locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "related.poolCut %@ %@",
                              defaultValue: "Ranked from the first %1$@ of %2$@ documents that share this anchor’s archival container. The rest were not scored. Narrow the scope to reach them."),
               ranked.formatted(.number.locale(locale)), total.formatted(.number.locale(locale)))
    }

    // MARK: Beyond your library (#1618)

    /// The section's opening sentence: "94 documents in 19 volumes you have not downloaded read
    /// as close to this one as the matches ranked above."
    ///
    /// One document is in one volume, and the verb agrees with it: "1 document in 1 volume you
    /// have not downloaded reads as close …". When the scan stopped at its cap the count is a
    /// floor and the sentence opens "At least"; a capped scan kept every row it took, 4,096 of
    /// them (`SemanticSimilarityGenerator.offIndexScanCap`), so that form has no singular.
    ///
    /// - Parameters:
    ///   - documents: How many documents cleared the anchor's cut.
    ///   - volumes: How many volumes hold them.
    ///   - isCapped: Whether the scan stopped at its cap.
    ///   - matchesAbove: Whether the list has matches over the section. Without any, as where the library has none or
    ///     couldn't be looked in, there is nothing to compare with, and the sentence says only that the documents may be
    ///     related (row L218). It doesn't call them close: a small library's own best can be far from the document.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func offIndexCaption(documents: Int, volumes: Int, isCapped: Bool, matchesAbove: Bool = true,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        let inVolumes = CountCopy.volumes(volumes, locale: locale)
        guard matchesAbove else {
            if isCapped {
                return String(format: String(localized: "related.offIndex.caption.alone.capped %@ %@",
                                             defaultValue: "At least %1$@ documents in %2$@ you haven’t downloaded may be related to this one."),
                              documents.formatted(.number.locale(locale)), inVolumes)
            }
            return CountCopy.phrase(
                documents,
                one: String(localized: "related.offIndex.caption.alone.one %@ %@",
                            defaultValue: "%1$@ document in %2$@ you haven’t downloaded may be related to this one."),
                many: String(localized: "related.offIndex.caption.alone.many %@ %@",
                             defaultValue: "%1$@ documents in %2$@ you haven’t downloaded may be related to this one."),
                then: [inVolumes], locale: locale)
        }
        if isCapped {
            return String(format: String(localized: "related.offIndex.caption.capped %@ %@",
                                         defaultValue: "At least %1$@ documents in %2$@ you have not downloaded read as close to this one as the matches ranked above."),
                          documents.formatted(.number.locale(locale)), inVolumes)
        }
        return CountCopy.phrase(
            documents,
            one: String(localized: "related.offIndex.caption.one %@ %@",
                        defaultValue: "%1$@ document in %2$@ you have not downloaded reads as close to this one as the matches ranked above."),
            many: String(localized: "related.offIndex.caption.many %@ %@",
                         defaultValue: "%1$@ documents in %2$@ you have not downloaded read as close to this one as the matches ranked above."),
            then: [inVolumes], locale: locale)
    }

    /// The section's opening sentence where the host's volumes are (#2197): on the reader's device, the sentence
    /// above; on a server, "94 documents in 19 volumes this server does not serve read as close to this one as the
    /// matches ranked above." A server holds every volume it serves, so the volumes beyond it are the ones it does not
    /// serve, where a device's are the ones the reader has not downloaded. The counts, the verb's agreement and the
    /// capped form are the device's.
    ///
    /// - Parameters:
    ///   - documents: How many documents cleared the anchor's cut.
    ///   - volumes: How many volumes hold them.
    ///   - isCapped: Whether the scan stopped at its cap.
    ///   - place: Where the host's volumes are. `.device` gives ``offIndexCaption(documents:volumes:isCapped:locale:)``.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func offIndexCaption(documents: Int, volumes: Int, isCapped: Bool, place: LibraryPlace,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard place == .server else {
            return offIndexCaption(documents: documents, volumes: volumes, isCapped: isCapped, locale: locale)
        }
        let inVolumes = CountCopy.volumes(volumes, locale: locale)
        if isCapped {
            return String(format: String(localized: "related.offIndex.caption.capped.server %@ %@",
                                         defaultValue: "At least %1$@ documents in %2$@ this server does not serve read as close to this one as the matches ranked above."),
                          documents.formatted(.number.locale(locale)), inVolumes)
        }
        return CountCopy.phrase(
            documents,
            one: String(localized: "related.offIndex.caption.one.server %@ %@",
                        defaultValue: "%1$@ document in %2$@ this server does not serve reads as close to this one as the matches ranked above."),
            many: String(localized: "related.offIndex.caption.many.server %@ %@",
                         defaultValue: "%1$@ documents in %2$@ this server does not serve read as close to this one as the matches ranked above."),
            then: [inVolumes], locale: locale)
    }

    /// The count under a volume the section names: "14 matching documents", "1 matching document".
    ///
    /// - Parameters:
    ///   - count: How many of the volume's documents cleared the anchor's cut.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The phrase.
    public static func offIndexVolumeCount(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "related.offIndex.volumeCount.one %@",
                                     defaultValue: "%@ matching document"),
                         many: String(localized: "related.offIndex.volumeCount.many %@",
                                      defaultValue: "%@ matching documents"),
                         locale: locale)
    }

    /// The line under the last volume the section names: "and 14 more volumes", "and 1 more volume".
    ///
    /// - Parameters:
    ///   - count: How many volumes the section does not name.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func offIndexMoreVolumes(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "related.offIndex.moreVolumes.one %@",
                                     defaultValue: "and %@ more volume"),
                         many: String(localized: "related.offIndex.moreVolumes.many %@",
                                      defaultValue: "and %@ more volumes"),
                         locale: locale)
    }
}

// MARK: - Candidate + result value types
//
// `CandidateRecord`, the display fields for one row, moved to FRUSCoreKit in part 2
// (`FRUSCoreKit/RelatedDocuments/CandidateRecord.swift`), since the indexing pipeline builds it.

/// One candidate a generator produced: its key, display record, and a **raw** (pre-normalisation)
/// strength for its generating axis. The engine normalises each axis's strengths to `[0, 1]`.
public struct GeneratedCandidate: Sendable {
    /// The candidate document.
    public let key: DocumentKey
    /// The candidate's display fields.
    public let record: CandidateRecord
    /// The generator's raw strength for this candidate (`≥ 0`), normalised per axis by the engine.
    public let strength: Double

    /// The countable evidence behind this candidate, when the axis has one worth stating — the
    /// citation multiplicity for cross-references. `nil` where the evidence is binary (archival
    /// adjacency) or where there is nothing countable to report.
    ///
    /// Carried separately from ``strength`` because strength is damped and then normalised, so by
    /// the time the ranker is done the original count is unrecoverable — and the count is the thing
    /// worth showing a researcher.
    public let evidenceCount: Int?

    /// The human-readable name of whatever the count counts — "Lot 54 D 270", "NSC Files",
    /// "893.51 Manchuria". `nil` where the axis has no container to name.
    public let evidenceLabel: String?

    /// Creates a generated candidate.
    public init(key: DocumentKey, record: CandidateRecord, strength: Double,
         evidenceCount: Int? = nil, evidenceLabel: String? = nil) {
        self.key = key
        self.record = record
        self.strength = strength
        self.evidenceCount = evidenceCount
        self.evidenceLabel = evidenceLabel
    }
}

/// One ranked related-document result: the document, its display record, its total proximity, and
/// the per-axis breakdown of *nonzero* contributions (the "why related" affordance).
public struct RelatedDocumentRow: Identifiable, Sendable, Hashable {
    /// The related document.
    public let key: DocumentKey
    /// Display fields for the row.
    public let record: CandidateRecord
    /// The weighted total proximity `Σ weight[axis] × axisScore[axis]`.
    public let totalScore: Double
    /// The nonzero per-axis contributions — the **pre-weight** `axisScore`, not the weighted
    /// product — for the "why related" chips.
    ///
    /// A researcher who sets an axis to weight 0.1 still sees its chip at up to 100%: the chip
    /// states how strong the signal is, not how much it influenced the ranking.
    public let axisScores: [SimilarityAxis: Double]
    /// A short context snippet (on-device summary or a leading body excerpt), filled by the engine
    /// for the shown rows so a researcher can judge relevance (#362); `nil` when the document has no
    /// indexed text. Not a designated-init parameter — the ranker builds rows without it and the
    /// engine fills it post-rank.
    public var snippet: String? = nil

    /// Countable evidence per generator axis, filled by the engine after ranking — the same
    /// non-designated-`var` shape as ``snippet``, and for the same reason: it keeps
    /// `RelatedDocumentsRanker.rank` a pure function of its inputs, so the ranking itself is
    /// provably unchanged by this being here.
    public var axisEvidence: [SimilarityAxis: Int] = [:]

    /// The container name behind ``axisEvidence``, per axis. Filled by the engine after ranking,
    /// for the same reason and in the same place.
    public var axisEvidenceLabel: [SimilarityAxis: String] = [:]

    public var id: DocumentKey { key }
    /// The related document's volume.
    public var volumeId: String { key.volumeId }
    /// The related document's id.
    public var documentId: String { key.documentId }

    /// The "why related" chips, strongest first, in a **total** order.
    ///
    /// The tie-break is load-bearing rather than tidy. `axisScores` is a `Dictionary`, whose
    /// iteration order is per-process hash-seeded, and `sorted(by:)` carries no stability
    /// guarantee — so ties render in an order that can differ between launches. Ties are the common
    /// case, not an edge case: archival is exactly 1.0 whenever it fires, the top cross-reference
    /// candidate is exactly 1.0 for 88.38% of firing anchors, and date proximity is exactly 1.0 at
    /// Δyear = 0. Falling back to the `allCases` index makes the order reproducible.
    public var whyRelatedChips: [(axis: SimilarityAxis, chip: WhyRelatedChip)] {
        let order = SimilarityAxis.allCases
        return axisScores
            .sorted {
                $0.value != $1.value
                    ? $0.value > $1.value
                    : (order.firstIndex(of: $0.key) ?? 0) < (order.firstIndex(of: $1.key) ?? 0)
            }
            .map { axis, score in
                switch axis {
                case .crossReference:
                    // Falling back to a percent here would silently restore exactly the misleading
                    // chip this exists to replace, so the absence is made loud in debug builds.
                    if let count = axisEvidence[axis] { return (axis, .citations(count)) }
                    #if DEBUG
                    print("[RelatedDocumentRow] \(key.compositeString) scored on .crossReference with no evidence count")
                    #endif
                    return (axis, .percent(Int((score * 100).rounded())))
                case .archivalProvenance:
                    if let container = axisEvidenceLabel[axis], let size = axisEvidence[axis],
                       size > 0 {
                        return (axis, .cohort(container: container, size: size))
                    }
                    // No recognised container name — presence is still the honest reading, and is
                    // never a percentage for the reason #643 established.
                    return (axis, .presence)
                case .semanticSimilarity, .lexicalSimilarity:
                    // The terms are computed at RENDER time for the displayed rows only and written
                    // back into `axisEvidenceLabel`, so this arm is empty on first paint and fills
                    // in when that pass lands. A percentage is the honest interim reading — and the
                    // permanent one where the two documents share no distinctive vocabulary.
                    // The lexical axis shares the arm AND the render-time pass
                    // (`SemanticSharedTerms`): its evidence is the same thing — the distinctive
                    // vocabulary the pair actually shares, in the anchor's own spelling — and a
                    // second terms machine would be a second vocabulary to drift (W-17 session 2).
                    if let joined = axisEvidenceLabel[axis], !joined.isEmpty {
                        let terms = joined.split(separator: "\u{1F}").map(String.init)
                        if !terms.isEmpty { return (axis, .sharedTerms(terms)) }
                    }
                    return (axis, .percent(Int((score * 100).rounded())))
                case .sharedSubjects:
                    // Filled by the view's evidence pass over displayed rows, exactly as the
                    // semantic arm above is — so this is empty on first paint. A percentage is the
                    // honest interim reading, and the permanent one where the shared subjects
                    // resolve to no name (a vocabulary drop that renamed a ref).
                    if let joined = axisEvidenceLabel[axis], !joined.isEmpty {
                        let names = joined.split(separator: "\u{1F}").map(String.init)
                        if !names.isEmpty { return (axis, .sharedSubjects(names)) }
                    }
                    return (axis, .percent(Int((score * 100).rounded())))
                default:
                    return (axis, .percent(Int((score * 100).rounded())))
                }
            }
    }

    /// Creates a ranked row.
    public init(key: DocumentKey, record: CandidateRecord, totalScore: Double,
                axisScores: [SimilarityAxis: Double]) {
        self.key = key
        self.record = record
        self.totalScore = totalScore
        self.axisScores = axisScores
    }
}

/// The payload a find-related load returns: the ranked rows (already limited) and the number of
/// rankable rows before the limit was applied (drives an "N more" overflow hint).
public struct RelatedDocumentsResult: Sendable {
    /// The ranked, limited rows.
    public let rows: [RelatedDocumentRow]
    /// The count of candidates that scored above 0 *before* the limit — the honest "N more"
    /// denominator (record-less and zero-total candidates are already excluded, so this is `≥ rows.count`).
    ///
    /// **Honest within the pool, not within the corpus.** It counts what scored inside the fetched
    /// candidate pool, and the pool itself may have been cut — see ``poolCutFrom`` (#645).
    public let totalBeforeLimit: Int

    /// When a generator's candidate pool was cut, how many candidates it had (#645).
    ///
    /// `nil` when nothing was truncated *or* when no generator reported a total. The largest
    /// reporting generator wins: the axes overlap, so summing would double-count, and the largest
    /// is the one whose cut actually bounds what a scorer could have surfaced.
    ///
    /// **A surface must attribute this number to the axis that produced it, not to the result as a
    /// whole.** Only the archival generator counts today, so the shipped line names the archival
    /// container — "of 1,063 documents that share this anchor's archival container" — and that is
    /// exact. Phrased as a total over *all* candidates it would be an understatement, because a
    /// generator that reported nothing may also have been cut. If a second generator ever starts
    /// reporting, this field stops identifying which axis it came from and a surface will need
    /// that alongside it.
    public let poolCutFrom: Int?

    /// What the semantic axis can see beyond the reader's library (S-3), or `.none`.
    ///
    /// **A sibling channel rather than more rows, and the type is what forces it.** A
    /// `RelatedDocumentRow` carries a `CandidateRecord` read from `document_cache` — and the
    /// absence of such a row is precisely what makes these documents off-index, so they could
    /// never be ranked beside the others even if a surface wanted to.
    ///
    /// Populated only when the semantic axis carries weight (it ships at 0, so this is a
    /// deliberate opt-OUT since the default went to 0.5 on 2026-09-10), and only for callers that
    /// asked for it.
    public let offIndexLeads: SemanticOffIndexLeads

    /// The axes that couldn't be read for this document (row L210): a read of the index failed, or no index is open.
    ///
    /// Each of them gives no candidates and no scores, so the others' list still stands, but it can be short. An empty list
    /// that names one doesn't say that nothing is related to the document, and a surface says that it couldn't look.
    public let unreadAxes: Set<SimilarityAxis>

    /// The empty result: no candidates.
    public static let empty = RelatedDocumentsResult(rows: [], totalBeforeLimit: 0)

    /// Creates a result.
    public init(rows: [RelatedDocumentRow], totalBeforeLimit: Int, poolCutFrom: Int? = nil,
         offIndexLeads: SemanticOffIndexLeads = .none, unreadAxes: Set<SimilarityAxis> = []) {
        self.rows = rows
        self.totalBeforeLimit = totalBeforeLimit
        self.poolCutFrom = poolCutFrom
        self.offIndexLeads = offIndexLeads
        self.unreadAxes = unreadAxes
    }
}

// MARK: - Axis protocols

/// A bounded candidate producer (design §6.2). Enumerates only `O(neighbours)` documents via a
/// keyed lookup — never a corpus scan. `@MainActor` because it reads its host's
/// `RelatedDocumentsDependencies` there, as it read the app's `AppState`; the actual SQLite work
/// happens inside the awaited actor calls (`IndexingPipeline`, `CrossReferenceStore`), off the main
/// thread.
@MainActor protocol SimilarityGenerator {
    /// The axis this generator produces candidates for.
    var axis: SimilarityAxis { get }
    /// The bounded candidate set for `anchor`, filtered to `scopeVolumeIds` (`nil` = all indexed).
    /// `anchorYear` feeds date-sensitive keyed queries (e.g. decimal-file chronological segmenting).
    /// `limit` is the candidate-pool depth to fetch — the engine sizes it above the display limit so
    /// scoring re-ranks a pool larger than what's shown.
    func candidates(for anchor: DocumentKey, anchorYear: Int?, limit: Int,
                    scopeVolumeIds: Set<String>?,
                    dependencies: RelatedDocumentsDependencies) async throws -> GeneratedPool
}

// MARK: - GeneratedPool

/// What one generator produced, and how much it had to leave behind (#645).
///
/// The count is the point. A generator returns at most `limit` candidates, and the engine's "N more
/// related" line was computed *inside* that pool — so an anchor with 1,063 archival neighbours and a
/// 120-row pool reported at most 120, presented as a complete total. The repo's own convention
/// (`RecordedCount`, the facet `bounds`) is that a truncated total is never shown as a whole one,
/// and #645 cited that convention against this exact line.
public struct GeneratedPool: Sendable {

    /// The candidates, already cut to the requested pool depth.
    public let candidates: [GeneratedCandidate]

    /// How many candidates existed before the pool depth was applied, when the generator knows.
    ///
    /// `nil` means "not reported" — not "none" and not "no truncation". A caller must treat an
    /// unknown total as unknown rather than folding it to `candidates.count`, or a generator that
    /// simply does not count would silently assert completeness on behalf of one that does.
    public let availableTotal: Int?

    /// Whether the generator had more than it returned.
    public var isTruncated: Bool {
        guard let availableTotal else { return false }
        return availableTotal > candidates.count
    }

    /// Creates a pool.
    public init(candidates: [GeneratedCandidate], availableTotal: Int? = nil) {
        self.candidates = candidates
        self.availableTotal = availableTotal
    }

    /// The empty pool.
    public static let empty = GeneratedPool(candidates: [])
}

/// A ranker over an already-generated candidate set (design §6.2). Produces a `[0, 1]` score per
/// candidate via **batch** signature extraction (one chunked query, never one-per-candidate) and
/// never enumerates. `@MainActor` for the same reason as `SimilarityGenerator`.
@MainActor protocol SimilarityScorer {
    /// The axis this scorer contributes.
    var axis: SimilarityAxis { get }
    /// A `0…1` proximity for each candidate against `anchor`. A candidate absent from the result
    /// (or scored 0) contributes nothing on this axis.
    func scores(anchor: DocumentKey, candidates: [DocumentKey],
                dependencies: RelatedDocumentsDependencies) async throws -> [DocumentKey: Double]
}

// MARK: - ProximityMath

/// The pure scoring arithmetic the scorers share, factored out so the math is unit-testable without a
/// live index (the batch queries around it need one; the arithmetic does not).
enum ProximityMath {

    /// Exponential date-proximity decay `exp(-|Δyear| / tau)` — in `(0, 1]`, exactly 1 at `Δ = 0`,
    /// decreasing with the absolute year gap.
    static func dateDecay(deltaYears: Int, tau: Double) -> Double {
        exp(-abs(Double(deltaYears)) / tau)
    }

    /// The Jaccard index `|A ∩ B| / |A ∪ B|` in `[0, 1]`; `0` when both sets are empty (rather than a
    /// divide-by-zero).
    static func jaccard<Element: Hashable>(_ lhs: Set<Element>, _ rhs: Set<Element>) -> Double {
        let unionCount = lhs.union(rhs).count
        guard unionCount > 0 else { return 0 }
        return Double(lhs.intersection(rhs).count) / Double(unionCount)
    }

    /// Log damping for a citation multiplicity: `1 + ln(max(count, 1))` (#356). Maps `1×` → `1.0`;
    /// `count ≤ 0` clamps to `1.0`.
    ///
    /// ## What it actually buys, measured
    /// On the owner's 552-volume / 316,839-document index (2026-08-02; population = anchors that are
    /// themselves indexed documents, 88,940 of them, over 180,504 distinct pairs) the largest pair
    /// multiplicity is **48** and **92.63%** of pairs are 1×.
    ///
    /// At that 48× worst case the damping lifts a 1×-cited partner from `1/48 = 0.0208` to
    /// `1/(1 + ln 48) = 0.2053` — a 9.85× rescue that *softens* the compression without removing it.
    /// At the modal compressed case, one partner cited twice, every other partner is still cut 40.9%
    /// to `1/(1 + ln 2) = 0.5906`.
    ///
    /// The compression is also rarer than the mechanism suggests: **88.38%** of cross-referenced
    /// anchors have a divisor of exactly 1.0, so no damping happens at all for them.
    ///
    /// The previous version of this comment claimed a maximum of 121× and concluded that a lone
    /// citation therefore "stays visible above the flat archival-provenance bulk". Neither survived
    /// measurement: 121 is not the corpus maximum, and since `ArchivalProvenanceGenerator` emits a
    /// constant 1.0 at the same default weight, a damped cross-reference value can at best **tie**
    /// the archival bulk — never exceed it.
    static func logDampedMultiplicity(_ count: Int) -> Double {
        1 + log(Double(max(count, 1)))
    }

    /// How much of a volume the smallest shared editorial container **excludes**, on a log scale
    /// (#562). `1` when the container holds just the two things being compared; `0` when it is the
    /// whole volume — which says nothing beyond "same volume".
    ///
    /// The measure is *volume-relative*, not depth-based, and that is the whole point. Nesting
    /// practice varies across the series — an early volume's single tier of country compilations
    /// does the work a later volume splits across compilations and chapters — so counting levels
    /// compares incomparable things. Asking "how much did the editors narrow the field?" does not
    /// care how many levels the narrowing took. A single-child wrapper (a compilation holding one
    /// chapter and nothing else) is nearly invisible here; under a depth ratio it is a whole level.
    ///
    /// Units are **sections plus documents**, never documents alone. `frus1919Parisv13` is the
    /// volume that forces this: it has 2 TEI document elements and 176 sections against 153 indexed
    /// documents (170 until index v63 stopped indexing its 17 heading-only containers, #1510), so a
    /// document-only denominator is 2 and every ratio collapses to a flat 1.0.
    ///
    /// The `ln(n / 2)` denominator (rather than `ln(n)`) is what lets a 2-unit container reach
    /// exactly 1 — a container cannot hold fewer than two distinct things, so dividing by `ln(n)`
    /// caps the measure around 0.89 and wastes the top of the range.
    ///
    /// - Parameters:
    ///   - totalUnits: Every section and document in the volume. Returns 0 below 3 — there is no
    ///     room to narrow, and `ln(n / 2)` is 0 at `n == 2`.
    ///   - containerUnits: The shared container's own unit count, clamped into `2...totalUnits`.
    /// - Returns: `[0, 1]`, decreasing as the container widens.
    static func narrowing(totalUnits: Int, containerUnits: Int) -> Double {
        guard totalUnits >= 3 else { return 0 }
        let n = Double(totalUnits)
        let units = Double(min(max(containerUnits, 2), totalUnits))
        return min(1, max(0, log(n / units) / log(n / 2)))
    }

    /// Print adjacency over a volume's reading order: a gap of 1 → `1.0`, 2 → `2/3`, 3 → `1/3`,
    /// anything else → `0` (#562).
    ///
    /// Deliberately narrow. Ordinal distance and date distance correlate strongly inside a large
    /// section, and `dateProximity` already ships at a higher default weight — a long ordinal tail
    /// would mostly re-state that axis under a different name. Three positions is enough to say
    /// "printed side by side" and no more.
    ///
    /// - Parameter ordinalGap: Signed difference of two reading-order positions; the sign is ignored.
    static func printAdjacency(ordinalGap: Int) -> Double {
        let distance = abs(ordinalGap)
        guard distance >= 1, distance <= 3 else { return 0 }
        return Double(4 - distance) / 3
    }
}

// MARK: - VolumeArrangement

/// A volume's editorial arrangement, flattened once into the lookups the corpus-proximity axis
/// needs: which section holds a given document, how much of the volume that section spans, and
/// where the document falls in the volume's reading order (#562).
///
/// Built from the `VolumeStructure` already stored in `volume_structures` at index time, so this
/// reads existing data and needs no re-parse, no `currentDateIndexVersion` bump, and no schema
/// change.
///
/// ## What it deliberately does not read
/// Only `sectionId`, `documentIds`, and `subsections`. **Never `divType`, never `title`.** The live
/// corpus carries 47 distinct `divType` values, and `VolumeSection.frontMatterKinds` contains
/// `"section"`, which is also a body div type in nine volumes — so any kind-keyed filter
/// misclassifies real content. There is no front/back-matter exclusion and no era rule: the
/// synthetic `front` / `back` wrappers are just sections, counted like any other.
///
/// ## Documents that are really sections
/// 2,356 rows in `document_cache` (0.74%) are container quasi-documents whose id is a *section*
/// id — whole prose sections the app presents as readable documents. Mapping section ids into the
/// same table alongside document ids lifts placement coverage from 99.26% to 99.9987%, leaving
/// exactly four unplaceable documents corpus-wide. Those quasi-documents get a containment score
/// but no reading-order position, since they are containers rather than entries in the sequence.
///
/// ## Reading order
/// A depth-first walk: a section's own documents, then its subsections, each in stored order. 267
/// sections (1.06%, across 73 volumes) hold both documents and subsections, and in 23 of them the
/// documents are not a strict prefix — so for those the walk is a close approximation of the
/// printed order rather than an exact reproduction. `VolumeSection` stores documents and
/// subsections as two separate arrays, which is what loses the interleaving; recovering it exactly
/// would mean changing parse output, and that is a full-corpus re-parse for every user to correct
/// the ordering of 23 sections.
///
/// Version history:
///   1.0 — #562: initial implementation
struct VolumeArrangement {

    /// Section index → parent section index; `-1` for a top-level section.
    private let parents: [Int]
    /// Section index → nesting depth; `0` for a top-level section.
    private let depths: [Int]
    /// Section index → unit count: itself, plus its direct documents, plus its subsections' units.
    private let units: [Int]
    /// Document id **or** section id → the section index that holds it.
    private let holders: [String: Int]
    /// Document id → reading-order position. Sections are absent by design.
    private let ordinals: [String: Int]

    /// Every section and document in the volume. The denominator for ``ProximityMath/narrowing(totalUnits:containerUnits:)``.
    let totalUnits: Int

    /// Flattens a stored volume structure. One depth-first pass; `O(units)`.
    init(_ structure: VolumeStructure) {
        var parents: [Int] = []
        var depths: [Int] = []
        var units: [Int] = []
        var holders: [String: Int] = [:]
        var ordinals: [String: Int] = [:]
        var nextOrdinal = 0

        /// Walks `section`, returning its unit count.
        func walk(_ section: VolumeSection, parent: Int, depth: Int) -> Int {
            let index = parents.count
            parents.append(parent)
            depths.append(depth)
            units.append(0)

            // Sections are registered first and only when the id is free, so a document of the same
            // name wins the mapping below. No such collision exists in the corpus today; the order
            // is here so that if one ever appears it degrades toward the real document.
            if !section.sectionId.isEmpty, holders[section.sectionId] == nil {
                holders[section.sectionId] = index
            }
            for documentId in section.documentIds {
                holders[documentId] = index
                ordinals[documentId] = nextOrdinal
                nextOrdinal += 1
            }

            var total = 1 + section.documentIds.count
            for subsection in section.subsections {
                total += walk(subsection, parent: index, depth: depth + 1)
            }
            units[index] = total
            return total
        }

        var total = 0
        for section in structure.sections {
            total += walk(section, parent: -1, depth: 0)
        }

        self.parents = parents
        self.depths = depths
        self.units = units
        self.holders = holders
        self.ordinals = ordinals
        self.totalUnits = total
    }

    /// The section holding `id` — a document id or a container quasi-document's section id — or
    /// `nil` when the volume's structure does not place it.
    func section(holding id: String) -> Int? { holders[id] }

    /// `id`'s position in the volume's reading order, or `nil` for a container quasi-document.
    func ordinal(of id: String) -> Int? { ordinals[id] }

    /// The unit count of the lowest section containing both, or ``totalUnits`` when they share no
    /// section below the volume itself.
    ///
    /// Climbs the deeper side to the shallower, then climbs together. At most eight steps — the
    /// deepest body nesting measured in the corpus is seven, plus the synthetic wrapper.
    func containerUnits(_ lhs: Int, _ rhs: Int) -> Int {
        var left = lhs
        var right = rhs
        guard parents.indices.contains(left), parents.indices.contains(right) else { return totalUnits }
        while depths[left] > depths[right] { left = parents[left] }
        while depths[right] > depths[left] { right = parents[right] }
        while left != right {
            left = parents[left]
            right = parents[right]
            guard left >= 0, right >= 0 else { return totalUnits }
        }
        return units[left]
    }
}
