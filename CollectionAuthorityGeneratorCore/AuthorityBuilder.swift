// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SourceNoteKit
import VolumeSourcesIndexGeneratorCore

/// Merges `CollectionReference`s corpus-wide into two-level authority records under the
/// conservative-merge rules:
///
/// - the **same normalized lot key always merges** (`lot_file_norm` is a corpus-unique
///   identifier, so formatting variants and grain mismatches collapse safely);
/// - **textual merges require normalized equality of the leading segment *within the
///   same repository bucket*** — never across repositories, and an unattributed
///   reference (no repository) merges only with other unattributed references;
/// - a leading segment whose normalized form appears in two or more repository buckets
///   is reported as an **ambiguous cluster left unmerged** (the records stay separate);
/// - an unattributed name that the volumes themselves give as one lot's joins that lot
///   (`joinNamesToTheirLots(_:lotsByName:)`).
///
/// Output is deterministic: records sort by `id`, children by class/name, aliases and
/// volume lists lexicographically; every vote tie breaks lexicographically.
public enum AuthorityBuilder {

    /// A leading segment that recurs under multiple repository buckets — deliberately
    /// left unmerged, and reported for the regeneration log.
    public struct AmbiguousCluster: Sendable, Equatable {
        /// The normalized leading segment.
        public let segment: String
        /// The distinct repository buckets it appears under (sorted; `"(unattributed)"`
        /// for the no-repository bucket).
        public let repositories: [String]
    }

    /// The clustering output: the artifact records plus the ambiguity report.
    public struct BuildResult: Sendable {
        /// Final records, sorted by `id`.
        public let collections: [AuthorityCollection]
        /// Ambiguous leading segments left unmerged.
        public let ambiguous: [AmbiguousCluster]
        /// References that carried no clusterable key (for the report).
        public let unclusterableCount: Int
        /// The key of each name that joined its lot, with the lot's key (`"txt:|cfm file"`: `"lot:M88"`).
        public let joinedNames: [String: String]
        /// The names whose volume's list prints a mark of its own after them, as printed (`Rusk Files:`). The records leave it out.
        public let markedNames: [String]
    }

    /// Inclusion thresholds (documented size discipline — the schema-v2 trim lesson):
    /// a record or sub-series cited by front matter always ships; a doc-note-only
    /// textual record ships when it recurs across at least this many volumes.
    static let docNoteOnlyVolumeThreshold = 2

    /// Alias-list cap per record / sub-series. A shortened name's full text is kept past it (#1468,
    /// `cappedAliases(_:excludingName:exempt:)`).
    static let aliasCap = 12

    // MARK: - Aggregation state

    private struct ChildAgg {
        var decimalClass: String?
        /// Front-matter name votes (the curated outline names — preferred).
        var fmNameVotes: [String: Int] = [:]
        /// Doc-note name votes (fallback).
        var docNameVotes: [String: Int] = [:]
        var aliases: Set<String> = []
        var fmVolumes: Set<String> = []
        var docVolumes: Set<String> = []
    }

    private struct Agg {
        var lotFileNorm: String?
        var repoVotes: [String: Int] = [:]
        var rgVotes: [String: Int] = [:]
        /// Front-matter display-name votes (preferred canonical names).
        var fmNameVotes: [String: Int] = [:]
        /// Doc-note name votes (fallback canonical names).
        var docNameVotes: [String: Int] = [:]
        var aliases: Set<String> = []
        /// Front-matter name votes as they were cast before the printed-title rule (#1468): an
        /// item named by its title votes its whole text. Their winner is the name the record
        /// carried before the rule, which the alias cap never drops; every whole text is an alias
        /// like any other.
        var formerNameVotes: [String: Int] = [:]
        var fmVolumes: Set<String> = []
        var docVolumes: Set<String> = []
        var children: [String: ChildAgg] = [:]
        /// A lot's names that volumes also print alone, which the alias cap never drops: the app finds the lot by them.
        var namesAlone: Set<String> = []

        /// Whether the cluster is a record of the artifact: a lot, a collection some volume's list names, or one the source
        /// notes of two volumes name.
        var ships: Bool {
            lotFileNorm != nil || !fmVolumes.isEmpty || docVolumes.count >= docNoteOnlyVolumeThreshold
        }
    }

    /// The level-1 merge key for a reference, or `nil` when it carries no clusterable
    /// identity (`"lot:64D199"` / `"txt:<repoNorm>|<segmentNorm>"`).
    public static func level1Key(for ref: CollectionReference) -> String? {
        CollectionKeying.level1Key(lotFileNorm: ref.lotFileNorm,
                                   repository: ref.repository,
                                   leadingSegment: ref.leadingSegment)
    }

    // MARK: - Build

    /// Clusters `references` into the final authority records.
    ///
    /// - Parameters:
    ///   - references: All corpus references (any order — output is order-independent).
    ///   - resolver: Offline NAID resolution for lot-keyed records.
    public static func build(references: [CollectionReference],
                             resolver: OfflineNAIDResolver?) -> BuildResult {
        var aggs: [String: Agg] = [:]
        var unclusterable = 0
        /// For each name the volumes print before a lot's number, the volumes that print it before each lot's.
        var lotsByName: [String: [String: Set<String>]] = [:]

        for ref in references {
            guard let key = level1Key(for: ref) else {
                unclusterable += 1
                continue
            }
            var agg = aggs[key] ?? Agg()
            agg.lotFileNorm = agg.lotFileNorm ?? ref.lotFileNorm
            if let repo = ref.repository { agg.repoVotes[repo, default: 0] += 1 }
            if let rg = ref.recordGroup { agg.rgVotes[rg, default: 0] += 1 }
            switch ref.origin {
            case .frontMatter:
                agg.fmVolumes.insert(ref.volumeId)
                if let name = ref.displayName { agg.fmNameVotes[name, default: 0] += 1 }
                if let former = ref.fullTextAlias ?? ref.displayName {
                    agg.formerNameVotes[former, default: 0] += 1
                }
            case .documentNote:
                agg.docVolumes.insert(ref.volumeId)
                if let name = ref.displayName ?? ref.leadingSegment
                    ?? ref.rawLot.map({ "Lot \($0)" }) {
                    agg.docNameVotes[name, default: 0] += 1
                }
            }
            if let raw = ref.rawLot { agg.aliases.insert(raw) }
            if let alias = ref.seriesAlias {
                agg.aliases.insert(alias)
                lotsByName[CollectionKeying.segmentNorm(alias), default: [:]][key, default: []].insert(ref.volumeId)
            }
            if let segment = ref.leadingSegment { agg.aliases.insert(segment) }
            if let name = ref.displayName { agg.aliases.insert(name) }
            if let text = ref.fullTextAlias { agg.aliases.insert(text) }

            // Level 2. Textual children merge on the plural-folded segment form,
            // like level-1 keys ("Country File" ≡ "Country Files").
            if let childKey = ref.subDecimalClass
                ?? ref.subSegment.map({ CollectionKeying.segmentNorm($0) }) {
                var child = agg.children[childKey] ?? ChildAgg()
                child.decimalClass = child.decimalClass ?? ref.subDecimalClass
                let childName = ref.subDecimalClass ?? ref.subSegment ?? childKey
                if let sub = ref.subSegment { child.aliases.insert(sub) }
                switch ref.origin {
                case .frontMatter:
                    child.fmVolumes.insert(ref.volumeId)
                    child.fmNameVotes[childName, default: 0] += 1
                case .documentNote:
                    child.docVolumes.insert(ref.volumeId)
                    child.docNameVotes[childName, default: 0] += 1
                }
                agg.children[childKey] = child
            }
            aggs[key] = agg
        }

        let joinedNames = joinNamesToTheirLots(&aggs, lotsByName: lotsByName)

        // Ambiguity report: normalized leading segments recurring across repository
        // buckets (textual keys only) — kept unmerged by construction, logged here.
        var segmentBuckets: [String: Set<String>] = [:]
        for key in aggs.keys where key.hasPrefix("txt:") {
            let body = String(key.dropFirst("txt:".count))
            guard let bar = body.firstIndex(of: "|") else { continue }
            let repo = String(body[..<bar])
            let segment = String(body[body.index(after: bar)...])
            segmentBuckets[segment, default: []]
                .insert(repo.isEmpty ? "(unattributed)" : repo)
        }
        let ambiguous = segmentBuckets
            .filter { $0.value.count >= 2 }
            .map { AmbiguousCluster(segment: $0.key, repositories: $0.value.sorted()) }
            .sorted { $0.segment < $1.segment }

        // Materialize records under the inclusion thresholds.
        var collections: [AuthorityCollection] = []
        var markedNames: [String] = []
        for (key, agg) in aggs {
            guard agg.ships else { continue }

            // The mark goes after the vote, so that it can't change which of the printed forms wins (decision 1154).
            let printedName = topVote(agg.fmNameVotes) ?? topVote(agg.docNameVotes)
                ?? agg.lotFileNorm.map { "Lot \($0)" } ?? key
            let name = CollectionNameMarks.inSentence(printedName)
            if name != printedName { markedNames.append(printedName) }
            let repository = topVote(agg.repoVotes)
            let recordGroup = topVote(agg.rgVotes)
            let resolved = agg.lotFileNorm.flatMap { resolver?.resolve(lotNorm: $0) }

            var children: [AuthoritySubSeries] = []
            for (childKey, child) in agg.children {
                let isClass = child.decimalClass != nil
                // Class children ship only when front matter cites them (their citing
                // documents are recomputed locally from `decimal_class` — S5); textual
                // children ship when front-matter-cited or recurring across volumes.
                if isClass {
                    guard !child.fmVolumes.isEmpty else { continue }
                } else {
                    guard !child.fmVolumes.isEmpty
                            || child.docVolumes.count >= docNoteOnlyVolumeThreshold
                    else { continue }
                }
                let childName = topVote(child.fmNameVotes) ?? topVote(child.docNameVotes)
                    ?? childKey
                let volumes = isClass ? child.fmVolumes
                    : child.fmVolumes.union(child.docVolumes)
                children.append(AuthoritySubSeries(
                    name: childName,
                    decimalClass: child.decimalClass,
                    aliases: cappedAliases(child.aliases, excludingName: childName),
                    volumeIds: volumes.sorted()))
            }
            children.sort {
                ($0.decimalClass ?? $0.name, $0.name) < ($1.decimalClass ?? $1.name, $1.name)
            }

            collections.append(AuthorityCollection(
                id: key, name: name, repository: repository, recordGroup: recordGroup,
                lotFileNorm: agg.lotFileNorm,
                naId: resolved?.naId, catalogURL: resolved?.catalogURL,
                aliases: cappedAliases(agg.aliases, excludingName: name,
                                       exempt: agg.namesAlone.union(topVote(agg.formerNameVotes).map { [$0] } ?? [])),
                volumeIds: agg.fmVolumes.union(agg.docVolumes).sorted(),
                children: children))
        }
        collections.sort { $0.id < $1.id }

        return BuildResult(collections: collections, ambiguous: ambiguous,
                           unclusterableCount: unclusterable, joinedNames: joinedNames,
                           markedNames: markedNames.sorted())
    }

    /// Joins a name to the lot it stands for, where the volumes say so themselves (L171, the owner's answer 739).
    ///
    /// In the volumes for 1946 to 1950 a file is often given with its lot's number once, in a footnote (`CFM Files`, and then
    /// `Lot M–88`), and by its name alone after that. The list then held the file twice, once as the lot and once as a
    /// collection with no repository.
    ///
    /// A name joins a lot when two volumes or more print it both ways, and nothing says that it may be another file: no volume
    /// prints it before another lot's number, no volume's list of sources has it as a collection of its own, and no repository
    /// holds a collection of that name. So `Secretariat Files`, which one volume gives as Lot 122, stays apart. So does
    /// `Matthews Files`: it's Lot 5 in the volumes for 1944 and 1946, and Lot 53 D 413 in those for the Korean armistice.
    ///
    /// The lot keeps its own name.
    /// - Returns: The key of each name that joined, with its lot's key.
    private static func joinNamesToTheirLots(_ aggs: inout [String: Agg],
                                             lotsByName: [String: [String: Set<String>]]) -> [String: String] {
        var joined: [String: String] = [:]
        for (name, lots) in lotsByName.sorted(by: { $0.key < $1.key }) {
            let key = "txt:|" + name
            guard let (lotKey, volumes) = lots.first, lots.count == 1, !CollectionKeying.isGenericLead(name),
                  let alone = aggs[key], alone.fmVolumes.isEmpty,
                  volumes.intersection(alone.docVolumes).count >= docNoteOnlyVolumeThreshold,
                  !aggs.contains(where: { $0.key != key && $0.key.hasSuffix("|" + name) && $0.value.ships }),
                  var lot = aggs[lotKey] else { continue }
            lot.docVolumes.formUnion(alone.docVolumes)
            lot.aliases.formUnion(alone.aliases)
            lot.namesAlone.formUnion(alone.aliases.filter { CollectionKeying.segmentNorm($0) == name })
            for (childKey, child) in alone.children {
                var both = lot.children[childKey] ?? ChildAgg()
                both.decimalClass = both.decimalClass ?? child.decimalClass
                both.docNameVotes.merge(child.docNameVotes, uniquingKeysWith: +)
                both.aliases.formUnion(child.aliases)
                both.docVolumes.formUnion(child.docVolumes)
                lot.children[childKey] = both
            }
            aggs[lotKey] = lot
            aggs[key] = nil
            joined[key] = lotKey
        }
        return joined
    }

    /// The marked names whose period follows a word of four letters or fewer. An abbreviation that `CollectionNameMarks`
    /// doesn't know loses its period and shows here, so the report lists them to be read.
    static func shortEndings(_ markedNames: [String]) -> [String] {
        markedNames.filter { name in
            guard name.hasSuffix("."), let last = name.split(whereSeparator: \.isWhitespace).last?.dropLast() else { return false }
            return last.count <= 4 && last.contains(where: \.isLetter)
        }
    }

    /// The most-voted value, ties broken lexicographically (deterministic).
    static func topVote(_ votes: [String: Int]) -> String? {
        votes.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .first?.key
    }

    /// Sorted alias list with the canonical name (and its normal-form duplicates)
    /// removed, capped at `aliasCap` (kept deterministically: shortest-then-lexicographic,
    /// so compact citation forms survive the cap ahead of long descriptive texts).
    ///
    /// `exempt` is kept past the cap (#1468, decision D11): `build` passes the name the record
    /// carried before the printed-title rule — the same front-matter vote, cast with each titled
    /// item's whole text. The cap keeps the shortest forms, so that text — the longest — would be
    /// the first one dropped, and on Indexed Central Files it was: the record already carried
    /// twelve shorter forms. Its other paragraphs compete under the cap as they always did. An
    /// exempt form that duplicates the name or a kept alias (in normal form) is not listed twice,
    /// so a record whose name the rule did not change gains nothing.
    /// - Parameters:
    ///   - aliases: Every alias form observed.
    ///   - name: The record's canonical name, which is never an alias.
    ///   - exempt: Forms kept whatever the cap.
    /// - Returns: The aliases, sorted.
    static func cappedAliases(_ aliases: Set<String>, excludingName name: String,
                              exempt: Set<String> = []) -> [String] {
        let nameNorm = ReferenceBuilder.normalized(name)
        var seen: Set<String> = [nameNorm]
        var distinct: [String] = []
        for alias in aliases.sorted(by: { ($0.count, $0) < ($1.count, $1) }) {
            let norm = ReferenceBuilder.normalized(alias)
            guard !norm.isEmpty, !seen.contains(norm) else { continue }
            seen.insert(norm)
            distinct.append(alias)
        }
        var kept = Array(distinct.prefix(aliasCap))
        var keptNorms = Set(kept.map(ReferenceBuilder.normalized)).union([nameNorm])
        for text in exempt.sorted() {
            let norm = ReferenceBuilder.normalized(text)
            guard !norm.isEmpty, keptNorms.insert(norm).inserted else { continue }
            kept.append(text)
        }
        return kept.sorted()
    }
}
