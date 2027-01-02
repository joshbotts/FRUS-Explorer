// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - ArchiveVisitDerivation

/// Derives the rendered state of an Archives Visit plan: the packet model from its seeds
/// through the §5 two-list seam, plus the state overlay and the seed-coverage numbers.
///
/// ONE derivation path — the editor's target list, the export sheet, and the list row's
/// summary all read this, so no two surfaces can disagree about what a plan's targets are.
///
/// **It reads the plan as the research export's records** (`ArchiveVisitPlanExport`, with its
/// `ArchiveVisitDocumentExport` seeds and `ArchiveVisitTargetExport` stored targets), which carry
/// every field it reads. The app maps its SwiftData rows to them (`ArchiveVisitDerivation+App.swift`,
/// whose forms over `ArchiveVisitPlan` its views and tests call), and a host that keeps the records'
/// fields in tables of its own, as FRUS Explorer Light does, reads them as the export does.
///
/// Version history:
///   1.0 — Archive Visits Phase 3: initial implementation
///   1.1 — #1366: the always-`nil` `projectResearchQuestionSeed` is retired; the topic sentence
///         is the plan's own `inquiryText`, seeded at creation and refreshed by Re-seed from
///         Project, and nothing seeds it at render time
///   1.2 — #1366 review: Re-seed from Project against a project that no longer exists adds no
///         documents and reports `.unchanged` (the editor no longer offers it then)
///   1.3 — #1421 review: the overlay joins stored rows through `ArchiveVisitTargetKeys.resolve`,
///         so a row whose key the v59 re-index re-spelled is not an orphan; and `targetState`
///         resolves a write through the rendered overlay
///   1.4 — #1421 review, round 2: `targetState`'s `resolvedBy` has no default, so a write site
///         cannot drop it and still compile
///   1.5 — #1456: `inputSignature(plan:indexedVolumeIds:)`, what ``derive(plan:indexedVolumeIds:dataSource:indexes:)``
///         reads from the plan and which of its seeds' volumes are indexed, as one value, so the editor
///         re-derives when a write from anywhere else changes it
///   1.6 — #1456 review, round 1: the signature's doc names what it does not carry (the index's
///         content, so a re-index of a volume already indexed does not move it) and what it costs; the
///         Archives Visits list's row keys its summary on it too; and Re-seed from Project saves before
///         it gathers, as Project Home's engaged set does (#1457)
///   1.7 — decision 62 (A15): the overlay joins a key on a note's text to the target the note sits
///         in now, and a target several stored rows answer for shows one of them and keeps the rest
///         as `superseded`; the signature carries each row's creation date and id, which that choice
///         reads
///   1.8 — 2026-11-23 (FRUS Explorer Light, S30a): `ArchiveVisitOverlay` moved into FRUSCoreKit
///         (`TripPacket/ArchiveVisitOverlay.swift`) with the exporter that reads it, and `derive` calls
///         the app's overload of the builder, over its stores (`TripPacket+App.swift`); nothing changes
///   1.9 — 2026-11-24 (FRUS Explorer Light, S30b): moved into FRUSCoreKit, public, over the research
///         export's records of a plan, its documents and its targets where it read the SwiftData rows,
///         which the app maps to them; `derive` takes the bundled indexes the builder reads and is the
///         one `@MainActor` member, as the builder is; the overlay's join is
///         ``overlay(for:over:)``, and the signature is counted by
///         ``inputSignature(seeds:inquiryText:tiers:targets:indexedVolumeIds:)``, which both forms
///         call; `ArchiveVisitTargetKeys` and `ArchiveVisitTopicReseed` moved with them, and the plan's
///         writes are `ArchiveVisitPlanWrites`'; nothing changes in what derives
///   1.10 — 2026-12-23 (row L175, the owner's answer 856): a plan's documents go by volume and number (`DocumentPlace`), where they
///         went by the letters of their ids: 1, 10, 100, 2
///   1.11 — 2026-12-28 (row L182, the owner's answer 930): the overlay shows a series the row that was set on one of its boxes,
///         but not that row's exclusion unless every box of it was excluded, and names the targets that a row's documents
///         are in now where they are in several
public enum ArchiveVisitDerivation {

    /// Everything a surface needs to render a plan.
    public struct Derived: Equatable, Sendable {
        /// The packet model, built from the plan's seeds under its contribution flags, with
        /// the plan's edited inquiry text applied to the topic sentence.
        public let model: TripPacketModel
        /// The plan's stored state, joined at render time.
        public let overlay: ArchiveVisitOverlay
        /// How many documents seed the plan.
        public let seededDocumentCount: Int
        /// How many of those seeds live in volumes indexed on this device — the
        /// `WorkingCorpusResolver` membership rule (by volume, one set lookup per key).
        public let indexedDocumentCount: Int

        /// The memberwise initialiser, spelled out because a synthesized one is never `public`.
        public init(model: TripPacketModel, overlay: ArchiveVisitOverlay,
                    seededDocumentCount: Int, indexedDocumentCount: Int) {
            self.model = model
            self.overlay = overlay
            self.seededDocumentCount = seededDocumentCount
            self.indexedDocumentCount = indexedDocumentCount
        }
    }

    /// What ``derive(plan:indexedVolumeIds:dataSource:indexes:)`` reads from the plan, and which of the plan's
    /// seed volumes are indexed on this device, as one value (#1456).
    ///
    /// The editor keys its derivation on this, and the Archives Visits list's row its summary, so a
    /// write they did not make re-derives them: seeds added from another window through
    /// `PlanPickerSheet.add(to:)`, a seed's flag turned off, and a seed's volume that finishes
    /// indexing while the screen is open. The editor's own counter moved only on its own writes, so
    /// its list stayed on the derivation of the plan as it was — reading "No targets derive from
    /// these documents" over a plan with six. A write that arrives through iCloud moves the signature
    /// too, but a screen reads it only if SwiftData's model observation reports the merged rows to the
    /// view's body, and nothing here has checked that it does.
    ///
    /// **Everything the derivation reads from the plan, and nothing it does not.** A field left out
    /// is a write that leaves the screen stale; a field put in re-derives for nothing. The plan's name
    /// is not here because the derivation never reads it, and neither is an indexed volume no seed is
    /// in, because a volume only changes what derives when a seed lives in it. Change the two
    /// together: a new read of the plan in `derive` belongs here in the same commit.
    ///
    /// **What it does not carry is the index's content.** `derive` also reads each seed's source
    /// note and footnotes through its data source, and the caller's data source reads the manifest.
    /// The one index change the signature sees is a seed's volume joining or leaving the indexed set.
    /// A volume indexed AGAIN while it is already in the set — a volume update, say — leaves the set
    /// as it was (`AppState` inserts an id already present), so the signature does not move. A screen
    /// that can be open across that re-index keys on the passes finished over ``indexedSeedVolumes``
    /// as well, as the app's editor and list do (row L162).
    public struct InputSignature: Hashable, Sendable {

        /// One seed as the derivation reads it: its key and its two contribution flags.
        public struct Seed: Hashable, Sendable {
            /// The seed's `"volumeId/documentId"` key.
            public let documentKey: String
            /// Whether its own source note contributes (the drawn-from channel).
            public let includeSource: Bool
            /// Whether its footnotes' citations contribute (the pointed-at channel).
            public let includeExternalRefs: Bool

            /// The memberwise initialiser, spelled out because a synthesized one is never `public`.
            public init(documentKey: String, includeSource: Bool, includeExternalRefs: Bool) {
                self.documentKey = documentKey
                self.includeSource = includeSource
                self.includeExternalRefs = includeExternalRefs
            }
        }

        /// One stored state row as the overlay reads it.
        public struct StoredTarget: Hashable, Sendable {
            /// The key the row was minted under.
            public let targetKey: String
            /// The tier it is assigned to, or `nil`.
            public let tierId: UUID?
            /// Whether the target stays in the packet.
            public let included: Bool
            /// The researcher's note.
            public let userNote: String?
            /// When the row was created, and its id: which of several rows answering for one
            /// target the target shows (`ArchiveVisitTargetKeys.shownRow`, decision 62).
            public let createdAt: Date?
            public let id: UUID

            /// The memberwise initialiser, spelled out because a synthesized one is never `public`.
            public init(targetKey: String, tierId: UUID?, included: Bool, userNote: String?,
                        createdAt: Date?, id: UUID) {
                self.targetKey = targetKey
                self.tierId = tierId
                self.included = included
                self.userNote = userNote
                self.createdAt = createdAt
                self.id = id
            }
        }

        /// The plan's seed rows, each with how many rows carry it. Counted rather than a set, since
        /// the derivation counts rows (`seededDocumentCount`) and two devices minting one seed leave
        /// two until the pair collapses; unordered, since the derivation sorts them itself.
        public let seeds: [Seed: Int]
        /// The plan's inquiry text, as stored.
        public let inquiryText: String?
        /// The plan's tiers, in order: the overlay takes the list whole.
        public let tiers: [ArchiveVisitTier]
        /// The plan's stored state rows, counted for the same reason as ``seeds``: the overlay
        /// reports how many rows the plan stores (`storedKeyCount`).
        public let targets: [StoredTarget: Int]
        /// The volumes the seeds live in that are indexed on this device — the indexed set
        /// intersected with the seeds' own volumes, never the whole set.
        public let indexedSeedVolumes: Set<String>

        /// The memberwise initialiser, spelled out because a synthesized one is never `public`.
        public init(seeds: [Seed: Int], inquiryText: String?, tiers: [ArchiveVisitTier],
                    targets: [StoredTarget: Int], indexedSeedVolumes: Set<String>) {
            self.seeds = seeds
            self.inquiryText = inquiryText
            self.tiers = tiers
            self.targets = targets
            self.indexedSeedVolumes = indexedSeedVolumes
        }
    }

    /// The ``InputSignature`` of `plan` on a device whose indexed volumes are `indexedVolumeIds`.
    ///
    /// Computed in a view body, on every pass of it: the editor's and each Archives Visits list
    /// row's. Linear in the plan's rows — one pass reading three attributes of every seed row and
    /// six of every state row (four when the timings below were taken; A15 added the row's
    /// creation date and id), one decode of the tier list, and two dictionaries, which SwiftUI
    /// then compares with the previous key's. On the Targets tab this is more than the body read
    /// before: it walked the seeds only when no target derived. Measured on the iPhone 17 simulator
    /// (iOS 26.4) over an in-memory store, the median of ten passes after the first: 1.6 ms for 500
    /// seeds and 50 state rows, 11.9 ms for 5,000 and 200, and 45 ms for 20,000 and 500 — the size a
    /// unit-grain seed can reach — plus 0.06, 0.41 and 2.2 ms for the comparison. So a plan of a few
    /// hundred seeds costs a millisecond or two a pass, and one of 20,000 costs about three frames at
    /// 60 Hz on every pass, which on iOS includes each keystroke in the editor's name field. A device
    /// and an on-disk store were not measured.
    ///
    /// The app's views pass its rows through its own form over `ArchiveVisitPlan`, which reads those
    /// attributes of the rows themselves; both forms count through
    /// ``inputSignature(seeds:inquiryText:tiers:targets:indexedVolumeIds:)``.
    ///
    /// - Parameters:
    ///   - plan: the plan.
    ///   - indexedVolumeIds: the device's indexed volumes — the set ``derive(plan:indexedVolumeIds:dataSource:indexes:)`` is passed.
    public static func inputSignature(plan: ArchiveVisitPlanExport,
                                      indexedVolumeIds: Set<String>) -> InputSignature {
        inputSignature(
            seeds: plan.documents.lazy.map {
                InputSignature.Seed(documentKey: $0.documentKey, includeSource: $0.includeSource,
                                    includeExternalRefs: $0.includeExternalRefs)
            },
            inquiryText: plan.inquiryText, tiers: plan.tiers,
            targets: plan.targets.lazy.map {
                InputSignature.StoredTarget(targetKey: $0.targetKey, tierId: $0.tierId,
                                            included: $0.included, userNote: $0.userNote,
                                            createdAt: $0.createdAt, id: $0.id)
            },
            indexedVolumeIds: indexedVolumeIds)
    }

    /// The ``InputSignature`` of a plan given as the values the derivation reads: each seed row and
    /// each stored state row as it reads them, the inquiry text and the tiers as stored. The rule
    /// both `inputSignature(plan:indexedVolumeIds:)` and the app's form over its rows count by.
    ///
    /// - Parameters:
    ///   - seeds: every seed row, one entry a row.
    ///   - inquiryText: the plan's inquiry text, as stored.
    ///   - tiers: the plan's tiers, in order.
    ///   - targets: every stored state row, one entry a row.
    ///   - indexedVolumeIds: the device's indexed volumes.
    public static func inputSignature(
        seeds: some Sequence<InputSignature.Seed>,
        inquiryText: String?,
        tiers: [ArchiveVisitTier],
        targets: some Sequence<InputSignature.StoredTarget>,
        indexedVolumeIds: Set<String>
    ) -> InputSignature {
        var counted: [InputSignature.Seed: Int] = [:]
        var seedVolumes = Set<String>()
        for seed in seeds {
            counted[seed, default: 0] += 1
            if let volumeId = volumeId(ofSeedKey: seed.documentKey) { seedVolumes.insert(volumeId) }
        }
        var stored: [InputSignature.StoredTarget: Int] = [:]
        for target in targets {
            stored[target, default: 0] += 1
        }
        return InputSignature(seeds: counted, inquiryText: inquiryText, tiers: tiers,
                              targets: stored, indexedSeedVolumes: seedVolumes.intersection(indexedVolumeIds))
    }

    /// The volume a seed's `"volumeId/documentId"` key lives in — the one rule both the derivation's
    /// seed coverage and `inputSignature(plan:indexedVolumeIds:)` read a seed's volume by, so the
    /// two cannot disagree about which indexed volumes a plan depends on.
    public static func volumeId(ofSeedKey key: String) -> String? {
        key.split(separator: "/").first.map(String.init)
    }

    /// Splits a `"volumeId/documentId"` key into the tuple every pipeline call takes.
    public static func documentTuple(fromKey key: String) -> (volumeId: String, documentId: String)? {
        guard let slash = key.firstIndex(of: "/") else { return nil }
        let volumeId = String(key[..<slash])
        let documentId = String(key[key.index(after: slash)...])
        guard !volumeId.isEmpty, !documentId.isEmpty else { return nil }
        return (volumeId: volumeId, documentId: documentId)
    }

    /// Derives a plan's rendered state.
    ///
    /// Everything this reads from the plan, and which seed volumes are indexed, is in
    /// ``InputSignature``, which the editor and the list's row key their derivation on (#1456); a new
    /// read of the plan here belongs there too. What it reads from the index through `dataSource` is
    /// not in it (see there).
    ///
    /// `@MainActor`, as the builder and its data source are.
    ///
    /// - Parameters:
    ///   - plan: the plan, with its seeds and its stored targets.
    ///   - indexedVolumeIds: the device's indexed volumes, for the seed-coverage numbers.
    ///   - dataSource: the packet's pipeline seam.
    ///   - indexes: the bundled indexes the packet reads, as the host loaded them; the app passes its
    ///     stores' (`TripPacketIndexes.bundled`, through its form over `ArchiveVisitPlan`).
    @MainActor
    public static func derive(
        plan: ArchiveVisitPlanExport,
        indexedVolumeIds: Set<String>,
        dataSource: some TripPacketReferenceDataSource,
        indexes: TripPacketIndexes
    ) async -> Derived {
        // The seeds, by volume and number, which two devices derive identically.
        let seeds = DocumentPlace.sorted(plan.documents, byKey: \.documentKey)

        // The §5 projection: contribution flags become two lists AT THE SEAM, and are never
        // threaded through the build loops.
        let sourceDocuments = seeds.filter(\.includeSource)
            .compactMap { documentTuple(fromKey: $0.documentKey) }
        let referenceDocuments = seeds.filter(\.includeExternalRefs)
            .compactMap { documentTuple(fromKey: $0.documentKey) }

        // No seed: a plan's topic is its own `inquiryText`, copied from the project's research
        // question when the plan was made (`ArchiveVisitPlan.make`) and refreshed only by the
        // editor's Re-seed from Project (#1366). Seeding here too would print a question the
        // sheet's field does not show, and would follow a project edit the reader never accepted.
        var model = await TripPacketBuilder.build(
            sourceDocuments: sourceDocuments,
            referenceDocuments: referenceDocuments,
            researchQuestion: nil,
            dataSource: dataSource,
            indexes: indexes,
            indexedVolumeIds: indexedVolumeIds)
        // The plan's persistent inquiry text is the edited topic sentence — the same slot the
        // packet sheet's field writes, so the exporter's forExport rule needs no second reader.
        if let inquiryText = plan.inquiryText,
           !inquiryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            model.topicSentence.edited = inquiryText
        }

        let overlay = overlay(for: plan, over: model)

        let indexed = seeds.filter { seed in
            guard let volumeId = volumeId(ofSeedKey: seed.documentKey) else { return false }
            return indexedVolumeIds.contains(volumeId)
        }.count

        return Derived(model: model, overlay: overlay,
                       seededDocumentCount: seeds.count, indexedDocumentCount: indexed)
    }

    /// The overlay of `plan`'s stored state on `model`, the packet derived from its seeds: the
    /// tiers, the stored rows joined to the derived targets, the orphans and the superseded rows.
    /// What ``derive(plan:indexedVolumeIds:dataSource:indexes:)`` applies, and what a host reads
    /// again after a write that changes only the stored state, which leaves the model as it was.
    ///
    /// **A row set on one box of a series shows on the series** (row L182, the owner's answer 930), its tier and its note, which
    /// then opens with the box: "Box 29: Ask for this one first".
    /// Its exclusion doesn't, unless every box of the series that the visit reaches was excluded: it would take the other
    /// boxes out of the packet too, some of which the reader may have given a tier. Such a row is kept and listed under
    /// Stored targets with its exclusion, unapplied.
    ///
    /// - Parameters:
    ///   - plan: the plan; its tiers and its stored targets are read.
    ///   - model: the packet derived from the plan's seeds.
    public static func overlay(for plan: ArchiveVisitPlanExport,
                               over model: TripPacketModel) -> ArchiveVisitOverlay {
        // The overlay: stored rows joined by key; a stored key with no derived target is an
        // orphan — kept and disclosed, never deleted. A stored key the re-index re-spelled joins
        // the target it was minted for, under the target's key (#1421 review), and a key on a
        // note's text joins the target the note sits in now (decision 62). A target several rows
        // answer for shows one (`ArchiveVisitTargetKeys.shownRow`); the others are kept, listed
        // and written by their own keys (`ArchiveVisitOverlay.superseded`).
        let derivedKeys = Set(model.targets.map(\.key))
        var overlay = ArchiveVisitOverlay(tiers: plan.tiers)
        let storedRows = plan.targets.sorted(by: { $0.targetKey < $1.targetKey })
        overlay.storedKeyCount = storedRows.count
        let textKeys = ArchiveVisitTargetKeys.textKeys(of: model.targets)
        let resolution = ArchiveVisitTargetKeys.resolve(
            storedKeys: Set(storedRows.map(\.targetKey)), derivedKeys: derivedKeys, textKeys: textKeys)
        let formerKeys = Dictionary(model.targets.map { ($0.key, $0.formerKeys) }, uniquingKeysWith: { $0.union($1) })
        func apply(_ row: ArchiveVisitTargetExport, under key: String, excluding: Bool) {
            if let tierId = row.tierId { overlay.tierAssignments[key] = tierId }
            if excluding, !row.included { overlay.excludedKeys.insert(key) }
            if let note = row.userNote, !note.isEmpty { overlay.notes[key] = note }
        }
        var answering: [String: [ArchiveVisitTargetExport]] = [:]
        for row in storedRows {
            guard let key = resolution[row.targetKey] else {
                // Documents now in several targets (row L182): the row is kept and listed as an orphan is, with their names.
                let holders = ArchiveVisitTargetKeys.holders(ofKey: row.targetKey, in: textKeys)
                if holders.count > 1 {
                    overlay.divided[row.targetKey] = .init(targetKeys: holders.sorted(), excluded: !row.included)
                }
                apply(row, under: row.targetKey, excluding: holders.count < 2)
                overlay.orphanKeys.append(row.targetKey)
                continue
            }
            answering[key, default: []].append(row)
        }
        for (key, rows) in answering {
            // The keys the target's documents had while each box was a target of its own; none for any other target. A row set on
            // the one key that all of them had speaks for the whole target, and one set on any other for a part of it, unless it was
            // set on the shipment itself, before a note with its record group joined the visit.
            let parts = formerKeys[key] ?? []
            func isPart(_ row: ArchiveVisitTargetExport) -> Bool {
                row.targetKey != key && !parts.isEmpty && parts != Set([row.targetKey]) && !ArchiveVisitTargetKeys.isShipmentKey(row.targetKey)
            }
            let everyPartExcluded = !parts.isEmpty && parts.isSubset(of: rows.filter { !$0.included }.map(\.targetKey))
            let shown = ArchiveVisitTargetKeys.shownRow(
                among: rows.filter { $0.included || !isPart($0) || everyPartExcluded }, answeringFor: key)
            if let shown {
                apply(shown, under: key, excluding: true)
                if isPart(shown), let note = overlay.notes[key], let box = ArchiveVisitTargetKeys.box(ofKey: shown.targetKey),
                   !ArchiveVisitTargetKeys.names(box, in: note) {
                    // The reader wrote it of one box, and it stands on the whole series now.
                    overlay.notes[key] = "\(box): \(note)"
                }
                if shown.targetKey != key {
                    if isPart(shown) || ArchiveVisitTargetKeys.isRetired(shown.targetKey, on: key) {
                        overlay.inheritedKeys[key] = shown.targetKey
                    } else {
                        overlay.storedKeys[key] = shown.targetKey
                    }
                }
            }
            // A copy of the shown row's own key (two devices' rows, before the duplicate cleanup
            // collapses them) is the same row, and is neither applied nor listed.
            for row in rows where row.targetKey != shown?.targetKey {
                apply(row, under: row.targetKey, excluding: false)
                overlay.superseded[row.targetKey] = .init(targetKey: key, excluded: !row.included)
            }
        }
        return overlay
    }
}

// MARK: - ArchiveVisitTargetKeys

/// Which derived target a stored target key was minted for, when the index's text or the rule that
/// keys a note moved under the key (#1421 review, index version 69, decision 62).
///
/// A target key is built from the stored source-note and footnote text (`TripPacketBuilder`'s
/// `targetKey(for:category:)` and `referenceKey(for:)`: `r|<raw text>`, `coll|<repository>|<series>`,
/// the rest from parsed numbers). The v59 re-index removed spaces from that text and nothing else,
/// so a row minted on v58 carries a key the re-indexed plan no longer derives. Measured over the
/// 553 manifest volumes, by replaying both builds' keys for every note the change touched: of 46,049
/// changed source notes, **5,238 move their key only by spaces** (5,014 `r|`, 224 `coll|`), 5 more
/// are foreign-archive series cut at ``IndexingPipeline/foreignArchiveSeriesLength`` characters
/// (the shorter cut is a prefix of the longer), and in the footnote channel 6 `coll|` keys move by
/// spaces alone. 40,690 keep their key.
///
/// **What does not match, on purpose.** 116 notes change target, not spelling: 108 NARA notes whose
/// series the parser can now read (`coll|National Archives|Box 720` becomes the Kissinger staff
/// meeting transcripts' own series), 7 whose subject-numeric class it can now read (`r|…` becomes
/// `class|DEF (MLF) 9-5`), and `frus1964-68v02` d268's RG 330 note, a central-files note the
/// index keyed `330` (its record group's number) until the parser read the records centre's
/// citation. A `coll|` or `class|` key names a bucket of notes, and where the new key names another
/// bucket, attaching the old one's tier to it would be a guess, so the 108 rows and d268's stay
/// orphans — kept and disclosed, as a row whose target stopped deriving always has been. The 7
/// were orphans by the same rule until decision 62 (below), and join.
///
/// Keys are never rewritten: a stored row keeps the key it was minted under, and the overlay joins
/// it to the target it names. That is what lets a device still on the older index, or one the row
/// syncs back to, keep finding it, and what keeps the row's derived id stable.
///
/// **Index version 69 moved 437 more keys**, by a change of grammar and not of text (measured over
/// the 198,347 stored notes this builder keys as a central file, each read by the kit before the
/// change and after it; no key went from `class|` to `r|`):
/// - **27 are the same file with its dash back** (`class|POL 1 US USSR` is `class|POL 1 US-USSR`;
///   13 files). The class grammar had dropped a dash that a space followed. They join, by
///   ``sameTarget(stored:derived:)``'s third rule.
/// - **410 gain a class** (`r|Source: Department of State, Central Files, PR 11 Saigon. …` becomes
///   `class|PR 11 SAIGON`; 151 files in 33 volumes). They were orphans until decision 62, and join
///   by their notes' text.
///
/// **A key on a note's text follows the note (decision 62, A15).** An `r|` key names one source
/// note or footnote citation by its text, so where that text sits in a target keyed otherwise now
/// — the note gives a class the packet once could not read, or a lot or a place — the row answers
/// for that target (``textKeys(of:)``), read exactly and then once spaces are removed, as the first
/// rule reads keys. A15 keys a Department-worded central file by the class the index stores for it,
/// which moves the keys of 688 notes the citation scan reads no class from, in 39 volumes (files
/// with no subject number, and classifications run on; measured over a full v69 index, 2026-10-20,
/// where no other key moved); a later index version that stores a class for more notes moves their
/// keys the same way. Index version 77 is one (#2079): 824 source notes the Department words keyed
/// `r|` on their text now key `class|` (a qualifier glued to the class, a colon after it, a bare
/// *File* or a doubled *No.*, a class spaced after its dot), 747 of them a class other notes stored
/// already, and a row on such a note's text follows it there; one key goes the other way, `frus1908`
/// d724's `class|352`, a Numerical File case number the scan had read as a class, which no other note
/// stores, so its row, if a plan holds one, is an orphan. A class whose own spelling changes is
/// followed by two rules: index version 69's dash, and version 77's one spelling (the owner's answer
/// "As proposed": `760d.61` is `760D.61`, `462.00-R` is `462.00R`), which `sameTarget(stored:derived:)`
/// reads a stored `class|` key under. Since L105 (#2073) it reads it under the class's fold
/// (``classFold(_:)``), which holds the one spelling and the spellings it leaves apart, and a class the
/// packet's rows print two ways is one target (``sharedClassKeys(_:)``).
///
/// **Index version 80 moves 7,093 keys, each from one class to another** (L159, the owner's answer 704; every source
/// note read before the change and after it): a source note's class is read as a footnote's, so a qualifier printed
/// after the class in initials or in words is part of it. *740.0011 European War 1939/10905* is `class|740.0011-EW`,
/// where it was `class|740.0011`, and *740.0011 P. W./79* is `class|740.0011-PW`, where it was `class|740.0011P`. No
/// rule here joins an old key to a new one, since the classes have other folds: `class|740.0011` held the European
/// War's file, the Pacific War's and others. Of the 346 buckets that move (a volume's notes of one key), 262 move
/// whole, and a row stored on their key is an orphan; in the other 84 some notes stay, and the row answers for them
/// (1 of the 288 notes of `frus1941v01` under `740.0011`). A choice a plan stored on a key that moves stays on the
/// file it was set on (the owner's answer 731): the new file starts with none, and the old choice answers for the
/// notes left under the old key.
///
/// **Index version 81 moves the keys of the files FRUS prints with a mark** (L171, the owner's answer 766): a mark, a
/// letter or two and a number after the class, is part of its file's key however it is spaced, so `800.51 W 89/—` is
/// `class|800.51W89`, where it was `class|800.51W`, and `352.1153 St 2/1` is `class|352.1153St2`, where it was
/// `class|352.1153`. **A row follows the visit's own notes, not the key's letters**: a row stored on the class a
/// target's notes gave before their marks were joined (`SourceNoteParser.decimalClassWithoutItsMark(inCitation:volumeYear:)`,
/// read in ``textKeys(of:)``) answers for that target, where no note of the visit still gives the class. Letters alone
/// would not do: `683.84A` and `683.84A322` are two files, whose notes were never cut. Where the notes of one old class
/// went to two files or more, as `class|462.00R`'s do in a visit of `462.00 R 29` and `462.00 R 294`, the row answers
/// for none, and is kept with its tier, note and exclusion under Stored targets. Measured over a visit of each whole
/// volume with a row on every class 1.1 gave: 347 rows follow their notes to one file, 28 stay with a class that keeps
/// notes of its own, and 16 answer for none.
///
/// **A row on one box follows it to its series** (row L182, the owner's answer 930). Until then a National Archives note keyed on
/// the series and the box as the index stores them, in one name (`coll|National Archives|Tehran Embassy Files, Box 29`), and
/// notes that name no series shared a key (`coll|National Archives|`, or `…|Box 70`). Each target keeps the keys its documents
/// had (`TripPacketModel.Target.formerKeys`), and a row stored on one answers for the target that all of its documents are in
/// now. Where they are in several, as "Box 70"'s can be in several accessions, it answers for none
/// (``ArchiveVisitOverlay/divided``). A row on a box whose documents have left the visit still answers for its series, which its
/// key names (``sameTarget(stored:derived:)``).
///
/// **So does a row on the Central Intelligence Agency's records** (the owner's answer 950). They had one key, `coll|Central
/// Intelligence Agency|`, whichever jobs they were from, and each job has its own now. A row on the old key answers for the one
/// target where a visit's notes cite one job, and for none where they cite two or more, or print no number in some: of the 138 volumes
/// with such notes, 108 have more than one target.
///
/// **And a row on an agency's own files** (the owner's answer 965). A note that names the Washington National Records Center and no
/// record group keyed on its files' name (`coll||OSD Files`), whichever shipments it was from, and one that prints a shipment's
/// number goes by the number now: to the National Archives' entry that has it, where the visit has one, and to one of its own
/// (`coll||FRC 330–780002`) where it hasn't. A row on the files' name answers for the one target its documents are in, and for none
/// where they are in several: ten of the 55 such entries over a visit of each whole volume. Where some of the visit's documents still
/// go by the files' name, the row stays with them.
///
/// **Several rows can answer for one target** since decision 62: a target that had a row of its
/// own and a note whose row now follows it there, two notes of one file that each had a row, or a
/// re-spelled row beside one minted on the new spelling. The target shows one of them
/// (``shownRow(among:answeringFor:)``), and the others are kept with their tier, note and exclusion,
/// unapplied, listed under Stored targets (``ArchiveVisitOverlay/superseded``), never deleted.
///
/// Version history:
///   1.0 — #1421 review: initial implementation
///   1.1 — index version 69: a class key that got its dash back joins the key that had lost it
///   1.2 — decision 62 (A15): a key on a note's text joins the target the note sits in now
///          (``textKeys(of:)``), several stored keys may resolve to one derived key, and the target
///          shows one row of them (``shownRow(among:answeringFor:)``)
///   1.3 — 2026-11-24 (FRUS Explorer Light, S30b): moved into FRUSCoreKit with the derivation,
///          public; ``shownRow(among:answeringFor:)`` reads the export's records of the stored rows,
///          and the earliest-created order it keeps by is ``DuplicateRecordOrder``'s; unchanged
///   1.4 — 2026-11-29 (L72, index version 77, the owner's answer "As proposed"): a stored `class|`
///          key joins the class's one spelling (`SourceNoteParser.canonicalDecimalSpelling(_:)`)
///   1.5 — 2026-12-05 (L105, #2073): a class is one target however its rows print it (``classFold(_:)``):
///          ``sharedClassKeys(_:)`` gives the packet one key for a class printed two ways, and a stored
///          `class|` key joins any spelling of its class
///   1.6 — 2026-12-21 (L159, index version 80): the keys index version 80 moves, measured; no rule changes (the
///          owner's answer 731)
///   1.7 — 2026-12-22 (L171, index version 81, the owner's answer 766): a row on the class a target's notes gave before
///          their file's mark was joined follows them there (``textKeys(of:)``)
///   1.8 — 2026-12-28 (row L182, the owner's answer 930, "By series"): the National Archives' targets are its series
///          (``entryKeys(_:)``), and a row stored on a box follows its documents to theirs
///   1.9 — 2026-12-28 (row L182, the owner's answer 950, "An entry per job"): and the Central Intelligence Agency's are its jobs
///   1.10 — 2026-12-28 (row L182, the owner's answer 965, "By number"): and a shipment an agency's own files are cited in is one
///          target with the National Archives' notes of its number (``entryKeys(_:)``)
///   1.11 — 2026-12-31 (row L214, the owner's answer 1100): and so is a series that its notes name two ways and give one number for
public enum ArchiveVisitTargetKeys {

    /// `key` with every space removed — the form the #1421 re-join cannot change, since it
    /// removed spaces and nothing else.
    public static func spacingInsensitive(_ key: String) -> String {
        String(key.unicodeScalars.filter { $0 != " " }.map(Character.init))
    }

    /// The prefix of a central-file class's key (`TripPacketBuilder.targetKey(for:category:parsed:)`).
    static let classPrefix = "class|"

    /// The prefix of the key of an agency's own files, whose notes name no archive: "coll||OSD Files".
    static let filesPrefix = "coll||"

    /// The prefixes of the keys of targets that go by what their notes say of a place (`ArchivalPlace`): the National Archives'
    /// series and accessions, and the Central Intelligence Agency's jobs.
    static let entryPrefixes = [TripPacketBuilder.nationalArchives, TripPacketBuilder.centralIntelligenceAgency].map { "coll|\($0)|" }

    /// Whether `key` is one of the National Archives' series or accessions, or of a box of one, or a job of the Central
    /// Intelligence Agency's; or a shipment that an agency's own files are cited in, "coll||FRC 330–780002".
    static func isEntryKey(_ key: String) -> Bool { prefix(ofEntry: key) != nil }

    /// Whether `key` is a shipment's that only an agency's own notes cite, "coll||FRC 330–780002". No target had such a key before
    /// row L182, so a row on one was set on the whole shipment.
    static func isShipmentKey(_ key: String) -> Bool { key.hasPrefix(filesPrefix + "FRC ") }

    /// The prefix of an entry's key (``isEntryKey(_:)``), or `nil` for any other.
    private static func prefix(ofEntry key: String) -> String? {
        entryPrefixes.first { key.hasPrefix($0) } ?? (isShipmentKey(key) ? filesPrefix : nil)
    }

    /// The key a packet lists each of the National Archives' and the Central Intelligence Agency's targets under, by what the target's
    /// notes share (`ArchivalPlace.identity`): the key most of its notes give, a tie going to the one that sorts first, as a class
    /// printed two ways is keyed (``sharedClassKeys(_:)``). Over a full index at version 81, a visit of a whole volume listed one
    /// series two ways or more in 26 cases, 21 of them by a dash, a space, a capital or a span of years ("Central Files 1970-73",
    /// "Central Files 1970–1973").
    ///
    /// Where a name is a series of two record groups, each key names its own ("Executive Secretariat, RG 59"): both would
    /// have the one key otherwise, and a row stored on the name alone answers for neither.
    ///
    /// **A shipment's number that a note prints without a record group is the one group's that has it in the visit** (the owner's
    /// answer 965), so its notes join that group's target, and the key is the National Archives' own where any of the target's notes is
    /// its. In a visit of `frus1958-60v01`, seven notes print "OSD/ISA Files: FRC 62 A 1698" or one of two other numbers and no record
    /// group, and seven more give the same three numbers and Record Group 330. Where two groups have the number, or none has, the notes
    /// without one are a target of their own.
    ///
    /// **A series that the notes name two ways is one target** where they give one number for it and the names say the same (row L214,
    /// `ArchivalPlace.namedTwoWays(_:)`): 29 of the 37 numbers that have two names in a visit of a whole volume.
    ///
    /// - Parameter notes: Each note's own key, its place, and the lot it cites or `nil`.
    /// - Returns: What each note's place shares with others (`ArchivalPlace.identity`), to the key its target is listed under.
    public static func entryKeys(_ notes: [(key: String, place: ArchivalPlace, lot: String?)]) -> [String: String] {
        // The shipments of the visit that a record group is given for, by their number alone.
        var shipments: [String: Set<String>] = [:]
        for note in notes {
            guard case .accession(let accession) = note.place.unit, !accession.recordGroup.isEmpty else { continue }
            shipments[accession.number, default: []].insert(note.place.identity)
        }
        let series = ArchivalPlace.namedTwoWays(notes.map { ($0.place, $0.lot) })
        func target(of place: ArchivalPlace) -> String {
            guard case .accession(let accession) = place.unit, accession.recordGroup.isEmpty,
                  let named = shipments[accession.number], named.count == 1 else { return series[place.identity] ?? place.identity }
            return named.first ?? place.identity
        }
        let targets = Dictionary(grouping: notes) { target(of: $0.place) }
        let keys = targets.compactMapValues { notes in
            let archives = notes.filter { !$0.key.hasPrefix(filesPrefix) }
            return ArchivalPlace.commonest((archives.isEmpty ? notes : archives).map(\.key))
        }
        let targetsByKey = Dictionary(grouping: keys, by: \.value)
        return notes.reduce(into: [:]) { listed, note in
            let joined = target(of: note.place)
            guard let key = keys[joined] else { return }
            let recordGroup = targets[joined]?.map(\.place.recordGroup).first { !$0.isEmpty }
            listed[note.place.identity] = (targetsByKey[key]?.count ?? 0) > 1 ? "\(key), RG \(recordGroup ?? "")" : key
        }
    }

    /// The box a key of the National Archives' ends in, where each box was a target of its own: "Box 29".
    static func box(ofKey key: String) -> String? {
        guard isEntryKey(key), let box = key.range(of: #"(?<=\||, )Box [^,|]+$"#, options: .regularExpression) else { return nil }
        return String(key[box])
    }

    /// Whether the stored key `key` is one that no target has for the documents `target` lists, though its row answers for `target`: a
    /// National Archives key that ends in a box, or holds nothing but one ("Box 70") or nothing at all; the one key the Central
    /// Intelligence Agency's records had; and an agency's files' name, where `target` is a shipment of them. A choice the reader makes
    /// on `target` now is kept under its own key, since documents added to the visit can take such a key's to another target.
    static func isRetired(_ key: String, on target: String) -> Bool {
        guard isEntryKey(key) else { return key.hasPrefix(filesPrefix) && isEntryKey(target) }
        return box(ofKey: key) != nil || entry(ofKey: key) == nil
    }

    /// The targets that hold the documents which had the stored key `key` before row L182, or none for a key no document had. It
    /// answers for the keys whose targets the row changed, and for no other: a National Archives key, the Central Intelligence
    /// Agency's, or an agency's files' name.
    static func holders(ofKey key: String, in textKeys: [String: Set<String>]) -> Set<String> {
        isEntryKey(key) || key.hasPrefix(filesPrefix) ? textKeys[key] ?? [] : []
    }

    /// Whether `note` names `box` itself: "After box 101" doesn't name box 10.
    static func names(_ box: String, in note: String) -> Bool {
        note.range(of: NSRegularExpression.escapedPattern(for: box) + #"(?![\p{L}\p{N}]|[–—-]\p{N})"#,
                   options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// The name in such a key, without the box a key could end in, or `nil` where that is all it holds; and whose key it is.
    private static func entry(ofKey key: String) -> (prefix: String, name: String)? {
        guard let prefix = Self.prefix(ofEntry: key) else { return nil }
        let name = key.dropFirst(prefix.count).replacingOccurrences(of: #"(?:^|, )Box [^,]*$"#, with: "", options: .regularExpression)
        return name.isEmpty ? nil : (prefix, name)
    }

    /// A central-file class with what only its printing changes taken out (L105, #2073): the class's one spelling
    /// (`SourceNoteParser.canonicalDecimalSpelling(_:)`), in capitals, with each run of spaces and dashes dropped,
    /// except between two digits, where it is the file's subdivision and reads as one hyphen.
    ///
    /// Two classes with one fold are one file. Measured over a full index at version 77 (2026-12-05): of the classes
    /// the two channels key a target by (a note's not worded through the National Archives, a footnote's outside the
    /// Foreign Policy File), 28 print two or more ways, all one file each time: `123.En3` and `123.EN3`, which L72
    /// left as printed since two letters together keep their case; `740.00112A-EW` and `740.00112-AEW`, where the
    /// one spelling puts the dash after the `A` or before it; `POL 27 VIET S` and `POL 27 VIET-S`; `POL 7 GER W` and
    /// `POL 7 GERW`. A visit of a whole volume listed 15 of them twice, in 14 volumes. A dash between digits is kept:
    /// `POL 1-2 THAI` and `POL 12 THAI` are two files, as are `POL 2-3 INDON` and `POL 23 INDON`, both in the index.
    /// A full stop is kept too (`POL 1 US.USSR`), as index version 69's rule keeps it.
    ///
    /// - Parameter decimalClass: A class, as a `class|` key carries it after its prefix.
    /// - Returns: The class's fold: equal for two spellings of one class.
    public static func classFold(_ decimalClass: String) -> String {
        let characters = Array(SourceNoteParser.canonicalDecimalSpelling(decimalClass).uppercased())
        func isSeparator(_ character: Character) -> Bool {
            character.isWhitespace || character == "-" || character == "\u{2010}" || character == "\u{2011}"
                || character == "\u{2013}"
        }
        func isDigit(_ character: Character?) -> Bool { character.map { $0.isASCII && $0.isNumber } ?? false }
        var folded = ""
        var index = 0
        while index < characters.count {
            guard isSeparator(characters[index]) else {
                folded.append(characters[index])
                index += 1
                continue
            }
            var end = index
            while end < characters.count, isSeparator(characters[end]) { end += 1 }
            if isDigit(index > 0 ? characters[index - 1] : nil), isDigit(end < characters.count ? characters[end] : nil) {
                folded.append("-")
            }
            index = end
        }
        return folded
    }

    /// The key a packet lists each of its `class|` keys under, where its rows print one class two or more ways
    /// (``classFold(_:)``): the spelling more of the rows print, a tie going to the key that sorts first (L105,
    /// #2073). Both channels' rows are counted together, so a class a note prints one way and a footnote the other
    /// is one target with both claims, as a class printed one way always was (L63).
    ///
    /// The key is one the rows print, so a class printed one way keeps the key it had, and a row stored on another
    /// spelling answers for the target (``sameTarget(stored:derived:)``). Where rows had been stored on two spellings,
    /// the target shows the one on its own key and keeps the other (``shownRow(among:answeringFor:)``).
    ///
    /// - Parameter keys: The packet's rows' keys, a key once for each row that carries it: each drawn-from
    ///   document's and each pointed-at citation's.
    /// - Returns: Each `class|` key that another spelling of its class joins, to the key the packet lists the
    ///   class under. A key absent here is listed under itself.
    public static func sharedClassKeys(_ keys: [String]) -> [String: String] {
        var counts: [String: Int] = [:]
        for key in keys where key.hasPrefix(classPrefix) { counts[key, default: 0] += 1 }
        let spellings = Dictionary(grouping: counts.keys) { classFold(String($0.dropFirst(classPrefix.count))) }
        var shared: [String: String] = [:]
        for keys in spellings.values where keys.count > 1 {
            guard let listed = keys.min(by: { one, other in
                let (oneCount, otherCount) = (counts[one] ?? 0, counts[other] ?? 0)
                return oneCount != otherCount ? oneCount > otherCount : one < other
            }) else { continue }
            for key in keys where key != listed { shared[key] = listed }
        }
        return shared
    }

    /// Whether the stored key `stored` names the target derived as `derived`, across a re-index
    /// that only removed spaces from the note both were built from, or a spelling of a class the
    /// packet lists under another.
    ///
    /// Equal keys, two `class|` keys of one class however printed (``classFold(_:)``), keys equal once
    /// spaces are removed, two `class|` keys that differ only where
    /// one has a hyphen and the other a space, or two `coll|` keys whose series were cut
    /// at ``IndexingPipeline/foreignArchiveSeriesLength`` characters where the shorter, once spaces
    /// are removed, begins the longer: the cut takes more of the printed text once its spaces are
    /// gone, so the two agree only as far as the shorter reaches. Or two keys of the National Archives' that name one
    /// series or one accession, either of them with a box, or two of the Central Intelligence Agency's that name one job
    /// (`ArchivalPlace.namesOneEntry(_:_:)`, row L182). Or two that name one shipment, one of them an agency's own files': its target
    /// has the National Archives' key once the visit has a note of theirs with that number, and its own again without one.
    ///
    /// The `class|` rule is index version 69's: `POL 1 US - USSR` was stored as `POL 1 US USSR`
    /// and is `POL 1 US-USSR`. It is read character for character, so two keys of different
    /// lengths never join by it (`DEF 1-1 US` is not `DEF 11 US`), and either way round, for a row
    /// minted on version 69 and read by a device still on 68.
    public static func sameTarget(stored: String, derived: String) -> Bool {
        if stored == derived { return true }
        // A class stored under another of its spellings: an old one (index version 77, the owner's answer "As
        // proposed": `760d.61` is `760D.61`, `462.00-R` is `462.00R`, `740.0011EW` is `740.0011-EW`), or one the
        // packet lists under another its rows print (L105, #2073: `123.EN3` is `123.En3`, `740.00112-AEW` is
        // `740.00112A-EW`). The fold reads the one spelling first, so it holds every class version 77 joined.
        if stored.hasPrefix(classPrefix), derived.hasPrefix(classPrefix),
           classFold(String(stored.dropFirst(classPrefix.count)))
            == classFold(String(derived.dropFirst(classPrefix.count))) {
            return true
        }
        if let one = entry(ofKey: stored), let other = entry(ofKey: derived),
           one.prefix == other.prefix || one.prefix == filesPrefix || other.prefix == filesPrefix,
           ArchivalPlace.namesOneEntry(one.name, other.name) {
            return true
        }
        let a = spacingInsensitive(stored), b = spacingInsensitive(derived)
        if a == b { return true }
        // One prefix test covers both keys: the rule reads character for character and `class|`
        // holds neither mark, so a key that passes against a class key begins as it does.
        if stored.hasPrefix("class|"), stored.count == derived.count,
           zip(stored, derived).allSatisfy({ one, other in
               one == other || (one == " " && other == "-") || (one == "-" && other == " ")
           }) {
            return true
        }
        let (short, long) = a.count <= b.count ? (stored, b) : (derived, a)
        guard short.hasPrefix("coll|"), long.hasPrefix("coll|"),
              let series = short.split(separator: "|", maxSplits: 2,
                                       omittingEmptySubsequences: false).dropFirst(2).first,
              series.count == IndexingPipeline.foreignArchiveSeriesLength else { return false }
        return long.hasPrefix(spacingInsensitive(short))
    }

    /// Each key a target's seedings would carry were they keyed on their text — `r|` and a
    /// drawn-from document's source note, or a footnote citation's text — to the derived targets
    /// holding such a seeding (decision 62). What ``resolve(storedKeys:derivedKeys:textKeys:)``
    /// reads a stored `r|` key's note by.
    ///
    /// And, since index version 81, `class|` and the class a seeding of a class's target gave before its file's mark was
    /// joined (L171, the owner's answer 766): `class|800.51W` for the target `class|800.51W89` that `800.51 W 89/—`
    /// is in. A seeding whose class has not moved gives none.
    ///
    /// And, since row L182, the keys a National Archives target's documents had while each box was a target of its own, the one key
    /// that all of the Central Intelligence Agency's had, and an agency's files' name for a shipment of them.
    public static func textKeys(of targets: [TripPacketModel.Target]) -> [String: Set<String>] {
        var keys: [String: Set<String>] = [:]
        for target in targets {
            for key in target.formerKeys { keys[key, default: []].insert(target.key) }
            func add(_ text: String, volumeId: String) {
                keys["r|" + text, default: []].insert(target.key)
                guard target.key.hasPrefix(classPrefix),
                      let cut = SourceNoteParser.decimalClassWithoutItsMark(
                        inCitation: text, volumeYear: SourceNoteParser.volumeYear(ofVolumeId: volumeId)) else { return }
                keys[classPrefix + cut, default: []].insert(target.key)
            }
            for document in target.drawnFrom { add(document.sourceNote, volumeId: document.volumeId) }
            for seeding in target.pointedAt { add(seeding.rawText, volumeId: seeding.volumeId) }
        }
        return keys
    }

    /// Each stored key's derived target: itself when it still derives; else, for a key on a note's
    /// text, the one target that text sits in now; else the one derived key it
    /// ``sameTarget(stored:derived:)``s or whose seedings' text it equals once spaces are removed; else,
    /// for a class, the one target whose notes gave it before their file's mark was joined (index
    /// version 81) — and nothing when that is ambiguous. A National Archives key, the Central Intelligence Agency's, or an agency's
    /// files' name is read first by where the documents that had it are now (row L182), and nothing else is asked of it when they are
    /// in several targets.
    ///
    /// A stored key that names two derived keys resolves to neither: which target a row's state
    /// lands on must never be a guess, and an unresolved row is an orphan, which the plan
    /// discloses. Several stored keys may resolve to one derived key (decision 62): which of their
    /// rows the target shows is ``shownRow(among:answeringFor:)``'s rule, and the others are kept and
    /// listed. Until A15 a derived key two stored keys matched resolved for neither, and an exact
    /// match took its derived key from every other stored key, so a row re-spelled beside one
    /// minted on the new spelling was an orphan.
    ///
    /// - Parameters:
    ///   - storedKeys: The plan's stored targets' keys (`ArchiveVisitTargetExport.targetKey`).
    ///   - derivedKeys: The keys of the targets the plan derives now.
    ///   - textKeys: ``textKeys(of:)`` over those targets.
    /// - Returns: Stored key → derived key, for every stored key that resolves.
    public static func resolve(storedKeys: Set<String>, derivedKeys: Set<String>,
                               textKeys: [String: Set<String>] = [:]) -> [String: String] {
        let textKeysWithoutSpaces = textKeys.reduce(into: [String: Set<String>]()) { keys, entry in
            keys[spacingInsensitive(entry.key), default: []].formUnion(entry.value)
        }
        // The classes the targets' notes gave before their marks were joined, by their fold: a plan older than index
        // version 77 holds `class|800.51-W`.
        let formerClasses = textKeys.reduce(into: [String: Set<String>]()) { keys, entry in
            guard entry.key.hasPrefix(classPrefix) else { return }
            keys[classFold(String(entry.key.dropFirst(classPrefix.count))), default: []].formUnion(entry.value)
        }
        var resolved: [String: String] = [:]
        for stored in storedKeys {
            if derivedKeys.contains(stored) {
                resolved[stored] = stored
                continue
            }
            let isTextKey = stored.hasPrefix("r|")
            // The note the key names, read exactly: where it sits now (decision 62).
            if isTextKey, let holders = textKeys[stored], holders.count == 1, let holder = holders.first {
                resolved[stored] = holder
                continue
            }
            let holders = Self.holders(ofKey: stored, in: textKeys)
            if !holders.isEmpty {
                if holders.count == 1, let holder = holders.first { resolved[stored] = holder }
                continue
            }
            var matches = derivedKeys.filter { sameTarget(stored: stored, derived: $0) }
            if isTextKey {
                matches.formUnion(textKeysWithoutSpaces[spacingInsensitive(stored)] ?? [])
            }
            // Last, so a class a note of the visit still gives keeps its row (L171, the owner's answer 766).
            if matches.isEmpty, stored.hasPrefix(classPrefix) {
                matches = formerClasses[classFold(String(stored.dropFirst(classPrefix.count)))] ?? []
            }
            if matches.count == 1, let match = matches.first { resolved[stored] = match }
        }
        return resolved
    }

    /// The stored row a derived target shows, of the rows that answer for it (decision 62): the
    /// one minted under the target's own key, when there is one, so a target the reader had set
    /// shows what it showed; otherwise the earliest created, the order `DuplicateRecordCleanup`
    /// keeps one of two copies by (``DuplicateRecordOrder/isKept(_:over:)``), so every device shows
    /// the same row. `nil` only for no rows.
    ///
    /// The rule was chosen in A15, where several rows can first answer for one target: a note
    /// keyed on its text since its row was set now sits in its file's target, beside that
    /// target's own row or another note's. It applies equally to a row re-spelled beside one
    /// minted on the new spelling. The rows it does not show keep their tier, note and exclusion,
    /// unapplied (``ArchiveVisitOverlay/superseded``).
    public static func shownRow(among rows: [ArchiveVisitTargetExport],
                                answeringFor key: String) -> ArchiveVisitTargetExport? {
        let own = rows.filter { $0.targetKey == key }
        return (own.isEmpty ? rows : own).min {
            DuplicateRecordOrder.isKept(($0.createdAt, $0.id), over: ($1.createdAt, $1.id))
        }
    }
}

// MARK: - ArchiveVisitTopicReseed

/// What Re-seed from Project did, or proposes to do, to a plan's inquiry topic (#1366).
///
/// The topic is copied from the project's research question once, when the plan is created
/// (``ArchiveVisitPlanWrites/newPlan(name:projectId:researchQuestion:id:now:)``, which the app's
/// `ArchiveVisitPlan.make(name:activeProject:)` applies); Re-seed from Project is the one explicit way
/// to offer the project's CURRENT question again — "an explicit re-seed, never a live mirror".
/// It fills an empty topic, leaves one that already reads the question, and otherwise asks. It asks
/// even when the topic is only the question as it stood at creation: the plan keeps no record of
/// what it was seeded with, so that topic and one the reader rewrote look the same, and asking is
/// the side of the ambiguity that loses nothing. The rule is
/// ``ArchiveVisitPlanWrites/topicReseed(inquiryText:question:)``.
///
/// Version history:
///   1.0 — #1366: initial implementation, in the app's `ArchiveVisitDerivation.swift`
///   1.1 — 2026-11-24 (FRUS Explorer Light, S30b): moved into FRUSCoreKit with the derivation,
///          public; unchanged
public enum ArchiveVisitTopicReseed: Equatable, Sendable {
    /// Nothing was written: the project has no research question, or the topic already reads
    /// it — or the project no longer exists, when Re-seed adds no documents either.
    case unchanged
    /// The topic was empty, and now holds the project's question.
    case filled(question: String)
    /// The topic holds other text, and nothing was written. The caller asks, and on the reader's
    /// yes writes the question as the topic (the app's `ArchiveVisitPlan.replaceInquiryTopic(with:)`).
    case needsConfirmation(question: String, current: String)
}
