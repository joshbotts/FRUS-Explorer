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

import Testing
import Foundation
import SQLite3
import SwiftData
@testable import FRUSExplorer

// MARK: - Fixtures

/// A stub data source for the derivation tests — the same seam `TripPacketBuilderTests`
/// drives, redeclared here because that suite's stub is private to it.
@MainActor
private struct DerivationStub: TripPacketReferenceDataSource {
    var sources: [CollectionGeneratedBlocks.SourceRecord] = []
    var citations: [String: [ExternalCitation]] = [:]

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId)/\(documentId)"
    }
    func dateMetadata(for documents: [(volumeId: String, documentId: String)])
        async -> [String: DocumentDateMetadata] { [:] }
    func documentNumbers(for documents: [(volumeId: String, documentId: String)])
        async -> [String: String] { [:] }
    func documentSources(for documents: [(volumeId: String, documentId: String)])
        async -> [CollectionGeneratedBlocks.SourceRecord] {
        // Honor the request list — the two-list seam is the thing under test, and a stub
        // that ignored its argument would pass whatever the builder asked for.
        let requested = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return sources.filter { requested.contains("\($0.volumeId)/\($0.documentId)") }
    }
    func externalCitations(for documents: [(volumeId: String, documentId: String)])
        async -> [String: [ExternalCitation]] {
        let requested = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return citations.filter { requested.contains($0.key) }
    }
    func archivalResolution(recordGroup: String?, lotFile: String?)
        -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)])
        async -> [CollectionGeneratedBlocks.PersonMention] { [] }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

private func lotRecord(_ volume: String, _ document: String,
                       lot: String) -> CollectionGeneratedBlocks.SourceRecord {
    .init(volumeId: volume, documentId: document, repository: nil,
          recordGroup: "59", lotFile: lot, seriesName: nil,
          rawText: "Department of State, Lot \(lot)", citationEra: "lot_file")
}

private func lotCitation(lot: String, norm: String) -> ExternalCitation {
    ExternalCitation(anchor: "lotFile", repository: "Department of State", collection: nil,
                     lotFile: lot, lotFileNorm: norm, fileId: nil, inherited: false,
                     rawText: "Not printed. (Lot \(lot))", noteOrdinal: 0)
}

// MARK: - ArchiveVisitDerivationTests

/// Pins the plan → packet derivation (Phase 3): the §5 two-list projection, the overlay
/// join, and the seed-coverage numbers — the ONE path the editor, the list row, and the
/// export sheet all render from.
///
/// Version history:
///   1.0 — Archive Visits Phase 3: initial implementation
@Suite("Archive Visit derivation (Phase 3)")
struct ArchiveVisitDerivationTests {

    @MainActor
    private func makePlan(in context: ModelContext) -> ArchiveVisitPlan {
        let plan = ArchiveVisitPlan(name: "P")
        context.insert(plan)
        return plan
    }

    /// **The §5 seam.** A document's contribution flags decide which CHANNEL it feeds —
    /// resolved at the boundary, never inside the build loops.
    @MainActor
    @Test("Contribution flags project into the two channels")
    func flagsProjectIntoChannels() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = makePlan(in: context)
        // A: source only. B: refs only. C: both. All three carry a source note AND a
        // footnote citation in the stub, so any leakage across the seam is visible.
        plan.addSeeds([("v1", "dA")], includeSource: true, includeExternalRefs: false,
                      in: context)
        plan.addSeeds([("v1", "dB")], includeSource: false, includeExternalRefs: true,
                      in: context)
        plan.addSeeds([("v1", "dC")], includeSource: true, includeExternalRefs: true,
                      in: context)
        try context.save()

        let stub = DerivationStub(
            sources: [lotRecord("v1", "dA", lot: "60 D 1"),
                      lotRecord("v1", "dB", lot: "60 D 1"),
                      lotRecord("v1", "dC", lot: "60 D 1")],
            citations: ["v1/dA": [lotCitation(lot: "60 D 2", norm: "60D2")],
                        "v1/dB": [lotCitation(lot: "60 D 2", norm: "60D2")],
                        "v1/dC": [lotCitation(lot: "60 D 2", norm: "60D2")]])
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: ["v1"], dataSource: stub)

        let drawn = derived.model.targets.first { $0.key == "lot|60D1" }
        #expect(drawn?.drawnFrom.map(\.documentId).sorted() == ["dA", "dC"], """
            The drawn-from channel must hold exactly the includeSource documents — dB's
            source note exists in the stub, and only the flag keeps it out.
            """)
        let pointed = derived.model.targets.first { $0.key == "lot|60D2" }
        #expect(pointed?.pointedAt.map(\.documentId).sorted() == ["dB", "dC"], """
            The pointed-at channel must hold exactly the includeExternalRefs documents.
            """)
        #expect(derived.model.referenceCoverage.documentsScanned == 2,
                "refs are scanned over the refs list only — dA was never scanned")
    }

    @MainActor
    @Test("The overlay joins stored state and detects orphans")
    func overlayJoinsStoredState() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = makePlan(in: context)
        plan.addSeeds([("v1", "d1")], includeSource: true, includeExternalRefs: false,
                      in: context)
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        plan.tiers = [tier]

        let state = ArchiveVisitTarget(planId: plan.id, targetKey: "lot|60D1")
        state.plan = plan
        state.tierId = tier.id
        state.userNote = "Ask first"
        context.insert(state)
        let excluded = ArchiveVisitTarget(planId: plan.id, targetKey: "lot|60D1X")
        excluded.plan = plan
        excluded.included = false
        context.insert(excluded)
        // An orphan by construction: nothing derives this key.
        let orphan = ArchiveVisitTarget(planId: plan.id, targetKey: "lot|99Z999")
        orphan.plan = plan
        context.insert(orphan)
        try context.save()

        let stub = DerivationStub(sources: [lotRecord("v1", "d1", lot: "60 D 1")])
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: ["v1"], dataSource: stub)

        #expect(derived.overlay.tierAssignments["lot|60D1"] == tier.id)
        #expect(derived.overlay.notes["lot|60D1"] == "Ask first")
        #expect(derived.overlay.excludedKeys.contains("lot|60D1X"))
        #expect(derived.overlay.storedKeyCount == 3)
        #expect(derived.overlay.orphanKeys.contains("lot|99Z999"), """
            A stored key that no longer derives is an ORPHAN — kept and disclosed; only
            the derived-key set decides, never deletion.
            """)
        #expect(!derived.overlay.orphanKeys.contains("lot|60D1"),
                "a deriving key is not an orphan")
    }

    @MainActor
    @Test("The plan's inquiry text becomes the edited topic sentence")
    func inquiryTextBecomesEditedTopic() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = makePlan(in: context)
        plan.inquiryText = "The airlift's supply arithmetic."
        plan.addSeeds([("v1", "d1")], includeSource: true, includeExternalRefs: false,
                      in: context)
        try context.save()
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: [], dataSource: DerivationStub())
        #expect(derived.model.topicSentence.forExport == "The airlift's supply arithmetic.")
    }

    @MainActor
    @Test("Seed coverage counts by indexed volume")
    func seedCoverageCountsByVolume() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = makePlan(in: context)
        plan.addSeeds([("v1", "d1"), ("v2", "d1"), ("v2", "d2")],
                      includeSource: true, includeExternalRefs: true, in: context)
        try context.save()
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: ["v2"], dataSource: DerivationStub())
        #expect(derived.seededDocumentCount == 3)
        #expect(derived.indexedDocumentCount == 2,
                "coverage is by VOLUME membership — the WorkingCorpusResolver rule")
    }

    @MainActor
    @Test("documentTuple parses composite keys and refuses malformed ones")
    func documentTupleParses() {
        let tuple = ArchiveVisitDerivation.documentTuple(fromKey: "frus1948v02/d3")
        #expect(tuple?.volumeId == "frus1948v02")
        #expect(tuple?.documentId == "d3")
        #expect(ArchiveVisitDerivation.documentTuple(fromKey: "nokey") == nil)
        #expect(ArchiveVisitDerivation.documentTuple(fromKey: "/d3") == nil)
        #expect(ArchiveVisitDerivation.documentTuple(fromKey: "v1/") == nil)
    }

    // MARK: - addSeeds (the one write path)

    @MainActor
    @Test("addSeeds unions flags and never switches one off")
    func addSeedsUnionsFlags() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = makePlan(in: context)

        let minted = plan.addSeeds([("v1", "d1")], includeSource: true,
                                   includeExternalRefs: false, in: context)
        #expect(minted == 1)
        let seed = try #require(plan.documents?.first)
        #expect(seed.includeSource && !seed.includeExternalRefs)

        // A second surface adds the OTHER claim: union, not overwrite.
        let mintedAgain = plan.addSeeds([("v1", "d1")], includeSource: false,
                                        includeExternalRefs: true, in: context)
        #expect(mintedAgain == 0, "an existing seed is upserted, never duplicated")
        #expect(plan.documents?.count == 1)
        #expect(seed.includeSource, """
            Adding references must NOT switch off the source contribution another surface
            added — flags turn on through this path, never off.
            """)
        #expect(seed.includeExternalRefs)

        // A no-claims add writes nothing.
        let none = plan.addSeeds([("v1", "d2")], includeSource: false,
                                 includeExternalRefs: false, in: context)
        #expect(none == 0)
        #expect(plan.documents?.count == 1)
    }
}

// MARK: - ArchiveVisitKeyStabilityTests (#1421 review)

/// A plan made before the v59 re-index still finds its targets after it (#1421 review).
///
/// `r|` and `coll|` target keys carry the stored note text, and v59 removed spaces from that text:
/// measured over the corpus, it re-spelled the key of 5,243 source notes and 6 footnote citations.
/// Each fixture below is one of those measured notes, given as the two SOURCE RECORDS the index
/// stores before and after — the stored row's key is minted from the v58 record by the builder's
/// own `targetKey(for:category:)`, and the plan derives from the v59 record, so neither key is typed
/// by hand. One fixture per way a key moves: an `r|` key, a `coll|` series, a foreign-archive
/// series cut at 80 characters, and a footnote citation's collection. The subject-numeric note's
/// target really changed (`r|…` to `class|…`). It was the control the other way, an orphan that
/// must not lend its tier to a unit it never named, until decision 62 (A15): a key on a note's
/// text follows the note, so its row answers for the class target, by the note's text read with
/// its spaces removed, since the v58 text had them.
///
/// Version history:
///   1.0 — #1421 review: initial implementation
///   1.1 — index version 69: the control's v58 key is written out (`mintedOnV58`), since the
///          builder reads its class from either record now and mints one key for both
///   1.2 — decision 62 (A15): the subject-numeric note joins its class target, and several stored
///          keys may answer for one derived key
@Suite("Archive Visit keys across the v59 re-index (#1421 review)")
struct ArchiveVisitKeyStabilityTests {

    /// One source note as the index stores it before (v58) and after (v59) the re-index.
    struct Note {
        let document: String
        let v58: CollectionGeneratedBlocks.SourceRecord
        let v59: CollectionGeneratedBlocks.SourceRecord
        /// Whether the plan must still find the row minted under the v58 key.
        let joins: Bool
        /// The key the v58 build minted, where today's builder no longer mints it from the v58
        /// record: since index version 69 the class grammar reads `DEF ( MLF ) 9–5`, spaces and
        /// all, so the builder gives the control's two records one key.
        var mintedOnV58: String?
    }

    /// The key a row minted on v58 carries.
    @MainActor
    private static func storedKey(_ note: Note) -> String {
        note.mintedOnV58 ?? key(note.v58)
    }

    private static func record(_ document: String, raw: String, era: String,
                               repository: String? = nil,
                               series: String? = nil) -> CollectionGeneratedBlocks.SourceRecord {
        let parts = document.split(separator: "/").map(String.init)
        return .init(volumeId: parts[0], documentId: parts[1], repository: repository,
                     recordGroup: nil, lotFile: nil, seriesName: series, rawText: raw,
                     citationEra: era)
    }

    /// `frus1964-68v11` d1's note, as the parser hands it to the foreign-archive row.
    private static let seaborgV58 = "Glenn T. Seaborg , Journal of Glenn T. Seaborg , Chairman, U.S. Atomic "
        + "Energy Commission, 1961-1971 , Vol. 7, pp. 187-188."
    private static let seaborgV59 = "Glenn T. Seaborg, Journal of Glenn T. Seaborg, Chairman, U.S. Atomic "
        + "Energy Commission, 1961-1971, Vol. 7, pp. 187-188."

    /// The measured notes, one per way a key moves, and the control that must not join.
    static let notes: [Note] = [
        // `r|` — an unparsed pre-1906 serial.
        Note(document: "frus1866p1/d153",
             v58: record("frus1866p1/d153", raw: "No . 1259.]", era: "unrecognized"),
             v59: record("frus1866p1/d153", raw: "No. 1259.]", era: "unrecognized"),
             joins: true),
        // `coll|` — a named file series.
        Note(document: "frus1918Supp01v01/d119",
             v58: record("frus1918Supp01v01/d119", raw: "President Wilson ’s Files",
                         era: "named_series", series: "President Wilson ’s Files"),
             v59: record("frus1918Supp01v01/d119", raw: "President Wilson’s Files",
                         era: "named_series", series: "President Wilson’s Files"),
             joins: true),
        // `coll||<80 characters>` — a foreign-archive series, cut after the spaces went.
        Note(document: "frus1964-68v11/d1",
             v58: record("frus1964-68v11/d1", raw: "Source: " + seaborgV58, era: "foreign",
                         series: String(seaborgV58.prefix(IndexingPipeline.foreignArchiveSeriesLength))),
             v59: record("frus1964-68v11/d1", raw: "Source: " + seaborgV59, era: "foreign",
                         series: String(seaborgV59.prefix(IndexingPipeline.foreignArchiveSeriesLength))),
             joins: true),
        // The class the v58 text hid is readable now, so the TARGET changed, and the row follows
        // its note to it by the note's text (decision 62). Until A15 it stayed an orphan.
        Note(document: "frus1964-68v13/d4",
             v58: record("frus1964-68v13/d4",
                         raw: "Source: Department of State, Central Files, DEF ( MLF ) 9–5. Confidential.",
                         era: "decimal", repository: "Department of State"),
             v59: record("frus1964-68v13/d4",
                         raw: "Source: Department of State, Central Files, DEF (MLF) 9–5. Confidential.",
                         era: "decimal", repository: "Department of State"),
             joins: true,
             mintedOnV58: "r|Source: Department of State, Central Files, DEF ( MLF ) 9–5. Confidential."),
    ]

    /// `frus1964-68v06` d147's footnote citation of the Johnson Library, before and after.
    private static func johnsonCitation(_ collection: String) -> ExternalCitation {
        ExternalCitation(anchor: "presidentialLibrary", repository: "Johnson Library",
                         collection: collection, lotFile: nil, lotFileNorm: nil, fileId: nil,
                         inherited: false, rawText: "Johnson Library, \(collection)", noteOrdinal: 1)
    }

    /// The key the builder mints for `record`.
    @MainActor
    private static func key(_ record: CollectionGeneratedBlocks.SourceRecord) -> String {
        TripPacketBuilder.targetKey(
            for: record,
            category: record.citationEra.map {
                SourceProvenanceCategory.from(citationEra: $0, repository: record.repository)
            }).key
    }

    private struct Built {
        let plan: ArchiveVisitPlan
        let tier: ArchiveVisitTier
        let stub: DerivationStub
    }

    /// A plan seeded with every fixture, whose stored rows were minted under the v58 keys, and a
    /// data source that answers with the v59 records.
    @MainActor
    private func planMadeBeforeTheReindex(in context: ModelContext) throws -> Built {
        let plan = ArchiveVisitPlan(name: "Made on v58")
        context.insert(plan)
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        plan.tiers = [tier]
        for note in Self.notes {
            let parts = note.document.split(separator: "/").map(String.init)
            plan.addSeeds([(parts[0], parts[1])], includeSource: true, includeExternalRefs: false,
                          in: context)
            let row = ArchiveVisitTarget(planId: plan.id, targetKey: Self.storedKey(note))
            row.plan = plan
            row.tierId = tier.id
            row.userNote = "note for \(note.document)"
            context.insert(row)
        }
        plan.addSeeds([("frus1964-68v06", "d147")], includeSource: false, includeExternalRefs: true,
                      in: context)
        let citationRow = ArchiveVisitTarget(
            planId: plan.id,
            targetKey: TripPacketBuilder.referenceKey(
                for: Self.johnsonCitation("Tom Johnson ’s Notes of Meetings")).key)
        citationRow.plan = plan
        citationRow.included = false
        context.insert(citationRow)
        try context.save()
        let stub = DerivationStub(
            sources: Self.notes.map(\.v59),
            citations: ["frus1964-68v06/d147": [Self.johnsonCitation("Tom Johnson’s Notes of Meetings")]])
        return Built(plan: plan, tier: tier, stub: stub)
    }

    @MainActor
    @Test("A plan made before the v59 re-index keeps each target's tier, note and exclusion after it")
    func planFromBeforeTheReindexFindsItsTargets() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let built = try planMadeBeforeTheReindex(in: context)
        let derived = await ArchiveVisitDerivation.derive(
            plan: built.plan, indexedVolumeIds: [], dataSource: built.stub)

        for note in Self.notes {
            let old = Self.storedKey(note), new = Self.key(note.v59)
            #expect(old != new, "\(note.document): the fixture no longer moves its key, so it proves nothing")
            #expect(derived.model.targets.contains { $0.key == new },
                    "\(note.document): the plan does not derive «\(new)»")
            if note.joins {
                #expect(derived.overlay.tierAssignments[new] == built.tier.id,
                        "\(note.document): the tier set on «\(old)» did not reach «\(new)»")
                #expect(derived.overlay.notes[new] == "note for \(note.document)")
                #expect(!derived.overlay.orphanKeys.contains(old), "\(note.document) was orphaned")
                #expect(derived.overlay.storedKey(for: new) == old)
            } else {
                #expect(derived.overlay.orphanKeys.contains(old),
                        "\(note.document): a row whose target changed must stay an orphan, not lend its tier")
                #expect(derived.overlay.tierAssignments[new] == nil)
            }
        }
        let citationKey = TripPacketBuilder.referenceKey(
            for: Self.johnsonCitation("Tom Johnson’s Notes of Meetings")).key
        #expect(derived.overlay.excludedKeys.contains(citationKey),
                "the exclusion set on the footnote citation's v58 key did not reach its v59 key")
        #expect(derived.overlay.orphanKeys.isEmpty,
                "since decision 62 the re-grouped note follows its note too: \(derived.overlay.orphanKeys)")
        #expect(derived.overlay.storedKeyCount == Self.notes.count + 1)
    }

    /// The editor's write path: a tier set on a target whose row was minted under the v58 key
    /// updates THAT row. Resolved without the overlay, the lookup found no row with the v59 key and
    /// minted a second one, leaving the target's note behind on the first.
    @MainActor
    @Test("Setting a tier after the re-index updates the row minted before it, and mints nothing")
    func writeAfterTheReindexUpdatesTheOldRow() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let built = try planMadeBeforeTheReindex(in: context)
        let derived = await ArchiveVisitDerivation.derive(
            plan: built.plan, indexedVolumeIds: [], dataSource: built.stub)
        let note = Self.notes[0]
        let rowsBefore = built.plan.targets?.count ?? 0
        let later = ArchiveVisitTier(label: "If time allows", order: 1)
        built.plan.tiers = [built.tier, later]

        let row = try #require(built.plan.targetState(forKey: Self.key(note.v59),
                                                      resolvedBy: derived.overlay,
                                                      mintIfMissing: true, in: context))
        #expect(row.targetKey == Self.storedKey(note), "the write reached a row other than the one minted on v58")
        row.tierId = later.id
        try context.save()
        #expect(built.plan.targets?.count == rowsBefore, "a second row was minted beside the v58 one")

        let again = await ArchiveVisitDerivation.derive(
            plan: built.plan, indexedVolumeIds: [], dataSource: built.stub)
        #expect(again.overlay.tierAssignments[Self.key(note.v59)] == later.id)
        #expect(again.overlay.notes[Self.key(note.v59)] == "note for \(note.document)")
    }

    /// The resolution rule's conjuncts, one fixture each.
    ///
    /// Since decision 62 several stored keys may answer for one derived key, and the target shows
    /// one of their rows (`ArchiveVisitTargetKeys.shownRow`, pinned by
    /// `ArchiveVisitStoredClassKeyTests`). Until A15 the second and fourth cases below resolved the
    /// re-spelled row for nothing, an orphan.
    @Test("A stored key joins exactly one derived key, never by a guess")
    func resolutionRefusesAmbiguity() {
        typealias K = ArchiveVisitTargetKeys
        // Spaces only: joins.
        #expect(K.resolve(storedKeys: ["r|No . 1259.]"], derivedKeys: ["r|No. 1259.]"])
                == ["r|No . 1259.]": "r|No. 1259.]"])
        // An exact match resolves, and the re-spelled row answers for the same target.
        #expect(K.resolve(storedKeys: ["r|No. 1259.]", "r|No . 1259.]"], derivedKeys: ["r|No. 1259.]"])
                == ["r|No. 1259.]": "r|No. 1259.]", "r|No . 1259.]": "r|No. 1259.]"])
        // One stored key, two derived keys it could name: neither.
        #expect(K.resolve(storedKeys: ["r|No . 1259.]"],
                          derivedKeys: ["r|No. 1259.]", "r|No .1259.]"]).isEmpty)
        // Two stored keys, one derived key both name: both answer for it.
        #expect(K.resolve(storedKeys: ["r|No . 1259.]", "r|No. 1259 .]"],
                          derivedKeys: ["r|No. 1259.]"])
                == ["r|No . 1259.]": "r|No. 1259.]", "r|No. 1259 .]": "r|No. 1259.]"])
        // A different note does not join because it merely shares a prefix.
        #expect(K.resolve(storedKeys: ["r|No . 1259.]"], derivedKeys: ["r|No. 1260.]"]).isEmpty)
    }

    /// The foreign-archive cut, one fixture per conjunct: both `coll|`, the shorter series exactly
    /// the cut's length, and the longer beginning with the shorter once spaces are removed.
    @Test("A series cut at 80 characters joins the longer cut it begins, and nothing else does")
    func truncatedSeriesJoinsOnlyAtTheCut() {
        typealias K = ArchiveVisitTargetKeys
        let cut = IndexingPipeline.foreignArchiveSeriesLength
        let old = "coll||" + String(Self.seaborgV58.prefix(cut))
        let new = "coll||" + String(Self.seaborgV59.prefix(cut))
        #expect(old != new && K.spacingInsensitive(old) != K.spacingInsensitive(new),
                "the fixture must be a cut, not a spacing-only change")
        #expect(K.sameTarget(stored: old, derived: new))
        #expect(K.sameTarget(stored: new, derived: old), "a row minted on v59, read on v58")
        // Shorter than the cut: the series is whole, so a prefix is a different series.
        let whole = "coll||" + String(Self.seaborgV58.prefix(cut - 1))
        #expect(!K.sameTarget(stored: whole, derived: new))
        // Not a `coll|` key: a raw note with a bar in it has a third component of the cut's length
        // too, and it is not a series.
        #expect(!K.sameTarget(stored: "r|Filed|" + String(Self.seaborgV58.prefix(cut)),
                              derived: "r|Filed|" + String(Self.seaborgV59.prefix(cut))))
        // The cut, but a different series.
        #expect(!K.sameTarget(stored: old, derived: "coll||" + String(("Glenn T. Seaborg, Diary "
            + Self.seaborgV59).prefix(cut))))
    }
}

// MARK: - ArchiveVisitKeysAcrossVersion69Tests

/// A plan made before index version 69 and the target keys that version moves.
///
/// Version 69 changed the class grammar and no stored text, so a note has one record before it and
/// after it, and the key a row was minted under cannot be had from today's builder. Each stored
/// key below is written as the builds through version 68 minted it: `class|` and the class the
/// index stored then, or `r|` and the note's text where it stored none. Measured over the 198,347
/// stored notes the builder keys as a central file, 27 keys are a file that got its dash back and
/// 410 are a note whose class is now read. The first join by the dash rule; the second stayed
/// orphans until decision 62 (A15), and join by their notes' text (`ArchiveVisitTargetKeys`).
///
/// Version history:
///   1.0 — index version 69
///   1.1 — decision 62 (A15): the note whose class is now read follows its note to the file
@Suite("Archive Visit keys across index version 69")
struct ArchiveVisitKeysAcrossVersion69Tests {

    private static func record(_ document: String, series: String?, raw: String) -> CollectionGeneratedBlocks.SourceRecord {
        let parts = document.split(separator: "/").map(String.init)
        return .init(volumeId: parts[0], documentId: parts[1], repository: "Department of State",
                     recordGroup: nil, lotFile: nil, seriesName: series, rawText: raw,
                     citationEra: "subject_numeric")
    }

    /// `frus1961-63v05` d321. Version 68 stored its class as `POL 17 US USSR`.
    private static let respelled = record(
        "frus1961-63v05/d321", series: "POL 17 US- USSR",
        raw: "Source: Department of State, Central Files, POL 17 US- USSR. Limited Official Use. Drafted by Guthrie and Owen, cleared by Thompson, and approved by Davis.")
    /// `frus1961-63v04` d198. Version 68 stored no class for it.
    private static let newlyRead = record(
        "frus1961-63v04/d198", series: "POL 27 S Viet",
        raw: "Source: Department of State, Central Files, POL 27 S Viet. Secret; Priority. Repeated to CINCPAC. Received at 6:44 a.m. and passed to the White House, CIA, and Office of the Secretary of Defense.")

    @MainActor
    private static func key(_ record: CollectionGeneratedBlocks.SourceRecord) -> String {
        TripPacketBuilder.targetKey(
            for: record,
            category: SourceProvenanceCategory.from(citationEra: "subject_numeric",
                                                    repository: record.repository)).key
    }

    @MainActor
    @Test("The builder keys each note by the class it now stores")
    func todaysKeys() {
        #expect(Self.key(Self.respelled) == "class|POL 17 US-USSR")
        #expect(Self.key(Self.newlyRead) == "class|POL 27 S VIET")
    }

    @MainActor
    @Test("A row on a file that got its dash back keeps its tier and note, and a row on a note whose class is now read follows it to the file")
    func planFromBeforeVersion69() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = ArchiveVisitPlan(name: "Made on version 68")
        context.insert(plan)
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        plan.tiers = [tier]
        let minted = "r|" + Self.newlyRead.rawText
        for (document, key) in [("frus1961-63v05/d321", "class|POL 17 US USSR"),
                                ("frus1961-63v04/d198", minted)] {
            let parts = document.split(separator: "/").map(String.init)
            plan.addSeeds([(parts[0], parts[1])], includeSource: true, includeExternalRefs: false,
                          in: context)
            let row = ArchiveVisitTarget(planId: plan.id, targetKey: key)
            row.plan = plan
            row.tierId = tier.id
            row.userNote = "note for \(document)"
            context.insert(row)
        }
        try context.save()
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: [],
            dataSource: DerivationStub(sources: [Self.respelled, Self.newlyRead]))

        // The same file, spelled with its dash: the row answers for it under the new key, and
        // keeps its own.
        let joined = "class|POL 17 US-USSR"
        #expect(derived.model.targets.contains { $0.key == joined })
        #expect(derived.overlay.tierAssignments[joined] == tier.id)
        #expect(derived.overlay.notes[joined] == "note for frus1961-63v05/d321")
        #expect(derived.overlay.storedKey(for: joined) == "class|POL 17 US USSR")

        // One note's own target has become a file's, and the row follows the note there
        // (decision 62); until A15 it stayed an orphan, its tier not lent to the file.
        let read = "class|POL 27 S VIET"
        #expect(derived.model.targets.contains { $0.key == read })
        #expect(derived.overlay.tierAssignments[read] == tier.id)
        #expect(derived.overlay.notes[read] == "note for frus1961-63v04/d198")
        #expect(derived.overlay.storedKey(for: read) == minted)
        #expect(derived.overlay.orphanKeys.isEmpty, "\(derived.overlay.orphanKeys)")
        #expect(derived.overlay.storedKeyCount == 2)
    }

    // MARK: Index version 70 (A18)

    /// `frus1961-63v05` d374. Version 69 stored no class: the name after the pair of countries kept
    /// the designation unread. Version 70 drops it (decision 77), so the note is the file's.
    private static let nameDropped = record(
        "frus1961-63v05/d374", series: "PS 7-1 US- USSR Barghoorn",
        raw: "Source: Department of State, Central Files, PS 7-1 US- USSR Barghoorn. Confidential; Flash.")
    /// `frus1961-63v13` d76. Version 69 stored `POL 7 US KENNEDY`, the name read as a place; version
    /// 70 stores `POL 7 US`.
    private static let respelledClass = record(
        "frus1961-63v13/d76", series: "Pol 7 US Kennedy",
        raw: "Source: Department of State, Central Files, Pol 7 US Kennedy. Confidential. The source text was transmitted as enclosure 2 to airgram 2465, May 22.")

    @MainActor
    @Test("Version 70 keys a note whose name is dropped by the country's file")
    func version70Keys() {
        #expect(Self.key(Self.nameDropped) == "class|PS 7-1 US-USSR")
        #expect(Self.key(Self.respelledClass) == "class|POL 7 US")
    }

    /// A18 measured the rule over the two full indexes: of the notes whose class version 70 moves,
    /// a Department-worded note that gains a class follows its text to the file (as decision 62's
    /// 410 did), a note worded through the National Archives keys on its block of years and moves
    /// no key, and a row minted on a class the grammar now spells otherwise is an orphan, kept and
    /// disclosed, as `ArchiveVisitTargetKeys` says of a class whose own spelling changes.
    @MainActor
    @Test("A plan made before version 70: a row on a note whose name is now dropped follows it to the file, and a row minted on the name's own class is an orphan")
    func planFromBeforeVersion70() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = ArchiveVisitPlan(name: "Made on version 69")
        context.insert(plan)
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        plan.tiers = [tier]
        let minted = "r|" + Self.nameDropped.rawText
        for (document, key) in [("frus1961-63v05/d374", minted),
                                ("frus1961-63v13/d76", "class|POL 7 US KENNEDY")] {
            let parts = document.split(separator: "/").map(String.init)
            plan.addSeeds([(parts[0], parts[1])], includeSource: true, includeExternalRefs: false,
                          in: context)
            let row = ArchiveVisitTarget(planId: plan.id, targetKey: key)
            row.plan = plan
            row.tierId = tier.id
            row.userNote = "note for \(document)"
            context.insert(row)
        }
        try context.save()
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: [],
            dataSource: DerivationStub(sources: [Self.nameDropped, Self.respelledClass]))

        let file = "class|PS 7-1 US-USSR"
        #expect(derived.model.targets.contains { $0.key == file })
        #expect(derived.overlay.tierAssignments[file] == tier.id)
        #expect(derived.overlay.notes[file] == "note for frus1961-63v05/d374")
        #expect(derived.overlay.storedKey(for: file) == minted)

        let visits = "class|POL 7 US"
        #expect(derived.model.targets.contains { $0.key == visits })
        #expect(derived.overlay.tierAssignments[visits] == nil, "no note's text names the old class, so nothing joins it")
        #expect(derived.overlay.orphanKeys == ["class|POL 7 US KENNEDY"])
        #expect(derived.overlay.storedKeyCount == 2)
    }

    /// The rule's conjuncts, one fixture each.
    @Test("Two class keys join only where one has a hyphen for the other's space")
    func theDashRule() {
        typealias K = ArchiveVisitTargetKeys
        #expect(K.sameTarget(stored: "class|POL 1 US USSR", derived: "class|POL 1 US-USSR"))
        #expect(K.sameTarget(stored: "class|POL 1 US-USSR", derived: "class|POL 1 US USSR"),
                "a row minted on version 69, read on 68")
        #expect(K.sameTarget(stored: "class|POL 1 EUR E GER W", derived: "class|POL 1 EUR E-GER W"))
        // Different lengths: two classes, however alike once their marks are gone, and a key
        // that only begins another.
        #expect(!K.sameTarget(stored: "class|DEF 1-1 US", derived: "class|DEF 11 US"))
        #expect(!K.sameTarget(stored: "class|POL 1 US", derived: "class|POL 1 US-USSR"))
        #expect(!K.sameTarget(stored: "class|POL 1 US-USSR", derived: "class|POL 1 US"))
        // Another character differs.
        #expect(!K.sameTarget(stored: "class|POL 1 US USSR", derived: "class|POL 7 US-USSR"))
        #expect(!K.sameTarget(stored: "class|POL 1 US.USSR", derived: "class|POL 1 US-USSR"))
        // The keys must be a class's: two notes whose texts differ the same way are two notes.
        // One fixture, because the rule has one prefix test. A class key against any other kind
        // fails character for character before the prefix is asked.
        #expect(!K.sameTarget(stored: "r|POL 1 US USSR", derived: "r|POL 1 US-USSR"))
        #expect(!K.sameTarget(stored: "r|POL 1 US-USSR", derived: "r|POL 1 US USSR"))
        // And through the resolution: joined when it is the one candidate, not when there are two.
        #expect(K.resolve(storedKeys: ["class|POL 1 US USSR"], derivedKeys: ["class|POL 1 US-USSR"])
                == ["class|POL 1 US USSR": "class|POL 1 US-USSR"])
        #expect(K.resolve(storedKeys: ["class|POL 1 US USSR"],
                          derivedKeys: ["class|POL 1 US-USSR", "class|POL 1-US USSR"]).isEmpty)
    }
}

// MARK: - ArchiveVisitTopicSeedingTests

/// Pins #1366's rule for the inquiry topic sentence: **seeded at creation on every path, refreshed
/// only by an explicit Re-seed from Project** — never read from the project at render time.
///
/// Every test drives the real paths: plans come out of `ArchiveVisitPlan.make` (the factory all
/// four creation sites call — `TripPacketEntryPointParityTests` pins that no site bypasses it),
/// Re-seed runs `ArchiveVisitPlan.reseed(fromProject:in:)` against a saved project in a real
/// container, and what the plan would print is read from `ArchiveVisitDerivation.derive` and
/// `TripPacketExporter.inquiryDrafts` — the same two calls the packet sheet makes. Before #1366
/// three of the four creation sites passed a bare name, so a plan made under a project with a
/// research question exported the placeholder and carried no project at all.
///
/// Version history:
///   1.0 — #1366: initial implementation
///   1.1 — #1366 review: the render-time rule is pinned where it can fail (an empty topic under a
///         project whose question is set), and a project merge and delete are driven through
///         `ProjectAdminService` — a merged project's plans follow it, a deleted one's offer no
///         Re-seed and Re-seed against it changes nothing
///   1.2 — #1366 review, round 2: the merge fixture gains the one plan whose order tells in-place
///         re-pointing from filter-then-append, and the render-time rule is pinned on the packet
///         sheet's path too, through `TripPacketTopicSentence.openPlanDraft`
///   1.3 — #1377: the packet sheet's Done commits a topic the debounce has not yet taken, through
///         `TripPacketTopicSentence.isUncommitted`
///   1.4 — #1377 review, round 1: the predicate test's comment names what it does not pin — the
///         commit inside `finish()`, which `tripPacketSheetFinishCommitsBeforeClosing` now pins
///   1.5 — #1457 review, round 1: Re-seed seeds from an attach not yet saved
///         (``reseedSeesAnUnsavedAttach()``), since it now saves before it gathers
@Suite("Archives Visit topic seeding (#1366)")
@MainActor
struct ArchiveVisitTopicSeedingTests {

    /// A question long enough that a substring match could not come from anything else.
    private static let question = "How did the airlift's tonnage targets change over 1948?"
    /// A second question — the project's question after the plan was made.
    private static let laterQuestion = "Who in Washington set the airlift's winter tonnage target?"

    /// Inserts and SAVES a project: `ProjectLeadsService.gatherSeed` reads through a fresh
    /// context, which sees only saved rows.
    private func makeProject(question: String?, in context: ModelContext) throws -> Project {
        let project = Project(name: "Berlin", researchQuestion: question)
        context.insert(project)
        try context.save()
        return project
    }

    /// The plan's packet model, derived the way the packet sheet derives it — through
    /// `ArchiveVisitDerivation` — over one RG 59 lot seed so a facility draft exists.
    private func derivedModel(_ plan: ArchiveVisitPlan,
                              in context: ModelContext) async throws -> TripPacketModel {
        plan.addSeeds([("v1", "d1")], includeSource: true, includeExternalRefs: false,
                      in: context)
        try context.save()
        return await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: ["v1"],
            dataSource: DerivationStub(sources: [lotRecord("v1", "d1", lot: "60 D 1")])).model
    }

    /// What the plan's inquiry drafts print as their topic, and the drafts themselves, over
    /// ``derivedModel(_:in:)``.
    private func export(_ plan: ArchiveVisitPlan,
                        in context: ModelContext) async throws -> (topic: String, drafts: String) {
        let model = try await derivedModel(plan, in: context)
        let drafts = TripPacketExporter(model: model, projectName: plan.displayName)
            .inquiryDrafts
        #expect(drafts.contains("Topic: "), """
            Fixture guard: the lot seed must place at a facility, or there is no draft whose \
            topic line this suite could read.
            """)
        return (model.topicSentence.forExport, drafts)
    }

    // MARK: - Creation

    /// **The issue's own failure.** A plan created under a project whose research question is set
    /// must export that question — not the placeholder — and belong to the project.
    @Test("A plan made under a project exports the project's question")
    func planMadeUnderAProjectExportsItsQuestion() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: Self.question, in: context)

        // The form the list, the Mac window and the picker call.
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        #expect(plan.projectIds == [project.id], """
            A plan made under the active project must belong to it, as collections and notes do — \
            without the id, Re-seed from Project is never offered and Project Home cannot find it.
            """)
        #expect(plan.inquiryText == Self.question,
                "the question is copied into the plan at creation, so the sheet's field shows it")
        let exported = try await export(plan, in: context)
        #expect(exported.topic == Self.question)
        #expect(exported.drafts.contains("Topic: \(Self.question)"))
        #expect(!exported.drafts.contains(TripPacketTopicSentence.placeholder), """
            The draft printed the placeholder under a project with a research question — #1366.
            """)

        // Project Home's form, over the project it shows, seeds the same two fields.
        let home = ArchiveVisitPlan.make(name: project.name, activeProject: project)
        #expect(home.projectIds == [project.id])
        #expect(home.inquiryText == Self.question)
        #expect(home.name == "Berlin")
    }

    /// With no active project there is nothing to copy: the placeholder, and no project.
    @Test("A plan made in the global context exports the placeholder and has no project")
    func planMadeWithNoProjectExportsThePlaceholder() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        _ = try makeProject(question: Self.question, in: context)   // exists, but is not active

        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: nil, in: context)
        context.insert(plan)
        #expect(plan.projectIds.isEmpty)
        #expect(plan.inquiryText == nil)
        let exported = try await export(plan, in: context)
        #expect(exported.topic == TripPacketTopicSentence.placeholder)
        #expect(!exported.drafts.contains(Self.question),
                "a project that is not active must not reach the plan")
    }

    /// An active id whose project no longer exists (deleted on another device) attaches nothing —
    /// the `flatMap` branch of `make(name:activeProjectId:in:)`.
    @Test("An active project id that no longer resolves attaches nothing")
    func unresolvedProjectIdAttachesNothing() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        _ = try makeProject(question: Self.question, in: context)

        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: UUID(), in: context)
        context.insert(plan)
        #expect(plan.projectIds.isEmpty, """
            A dangling id must not be attached: no Project Home can open the plan through it, and \
            Re-seed from Project would find no question behind it.
            """)
        #expect(plan.inquiryText == nil)
        #expect(try await export(plan, in: context).topic == TripPacketTopicSentence.placeholder)
    }

    /// A project with no question, and one whose question is only whitespace, each copy nothing —
    /// one fixture per half of `TripPacketTopicSentence.written`'s guard. The plan still belongs to
    /// the project, which is what later lets Re-seed from Project offer a question written after.
    @Test("A project with a nil or blank question copies no topic")
    func nilOrBlankQuestionCopiesNothing() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        for question in [nil, "  \n\t "] as [String?] {
            let project = try makeProject(question: question, in: context)
            let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
            context.insert(plan)
            #expect(plan.projectIds == [project.id])
            #expect(plan.inquiryText == nil, """
                A \(question == nil ? "nil" : "blank") question was stored as the topic — an empty \
                field would then look like a written topic.
                """)
            #expect(try await export(plan, in: context).topic
                    == TripPacketTopicSentence.placeholder)
        }
    }

    // MARK: - Re-seed from Project

    /// **The explicit refresh.** The project's question changes after the plan was made: Re-seed
    /// offers the new question and writes nothing until the reader confirms; confirming exports it.
    @Test("Re-seed after the question changes offers the new one and waits for confirmation")
    func reseedOffersTheChangedQuestion() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: Self.question, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        try context.save()

        project.researchQuestion = Self.laterQuestion
        try context.save()

        // The stored topic stands until the reader asks. This cannot tell a render-time seed from
        // none — a stored topic wins over any seed — so that rule is pinned where the topic is
        // empty, in `reseedFillsAnEmptyTopic`.
        #expect(try await export(plan, in: context).topic == Self.question)

        let outcome = await plan.reseed(fromProject: project.id, in: context)
        #expect(outcome == .needsConfirmation(question: Self.laterQuestion,
                                              current: Self.question), """
            Re-seed must offer the project's CURRENT question — before #1366 it moved documents \
            only, so a changed question could never reach the plan.
            """)
        #expect(plan.inquiryText == Self.question, "nothing is written before the reader confirms")

        plan.replaceInquiryTopic(with: Self.laterQuestion)
        #expect(try await export(plan, in: context).topic == Self.laterQuestion)
    }

    /// Re-seed reads what the editor's context holds, saved or not (#1457 review, round 1). The
    /// project's seed is gathered on a fresh context, which sees only saved data, so `reseed` saves
    /// first — as Project Home's engaged set and `ProjectLeadsService.recompute` do. Without it a
    /// collection attached, or a note written, moments before Re-seed from Project was missed.
    /// Autosave is off, so the save under test is the only one that can happen before the gather.
    @Test("Re-seed seeds from a collection attached and not yet saved")
    func reseedSeesAnUnsavedAttach() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        let project = try makeProject(question: nil, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        let collection = Collection(name: "C", projectIds: [])
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
        entry.collection = collection
        context.insert(entry)
        try context.save()
        #expect((plan.documents ?? []).isEmpty, "fixture guard: the plan starts with no seeds")

        collection.projectIds = ProjectCollectionsEditor.toggledMembership(project.id, in: collection.projectIds)
        _ = await plan.reseed(fromProject: project.id, in: context)
        try context.save()   // the editor's own save, after the call
        #expect((plan.documents ?? []).map(\.documentKey) == ["v1/d1"], """
            Re-seed missed the collection attached just before it. The seed is gathered on a fresh \
            context, which reads only saved data, so reseed must save first.
            """)
    }

    /// A topic the reader wrote is never replaced without confirmation.
    @Test("Re-seed never overwrites an edited topic without confirmation")
    func reseedNeverOverwritesAnEditedTopic() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: Self.question, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        let mine = "Tonnage figures in the 1948 airlift planning papers."
        plan.inquiryText = mine
        try context.save()

        let outcome = await plan.reseed(fromProject: project.id, in: context)
        #expect(outcome == .needsConfirmation(question: Self.question, current: mine))
        #expect(plan.inquiryText == mine)
        #expect(try await export(plan, in: context).topic == mine)
    }

    /// A question written AFTER the plan was made reaches an empty topic in one tap — the fill
    /// branch, which asks nothing because there is nothing to lose.
    ///
    /// It is also where **"never seeded at render time"** is pinned for the export, because it is
    /// the one state that can fail it: no stored topic, under a project whose question is set.
    /// Before the Re-seed, the drafts must print the placeholder; a derivation that read the
    /// project's question at render time — the fallback the model's old comment promised — would
    /// print it. The packet sheet's field is pinned in the same state by
    /// `packetSheetOpensThePlansOwnTopic`.
    @Test("Re-seed fills an empty topic with a question written after the plan")
    func reseedFillsAnEmptyTopic() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: nil, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        try context.save()
        #expect(plan.inquiryText == nil, "fixture guard: the plan starts with no topic")

        project.researchQuestion = Self.laterQuestion
        try context.save()
        #expect(try await export(plan, in: context).topic == TripPacketTopicSentence.placeholder, """
            The project's question reached an empty topic before any Re-seed — the derivation \
            seeded it at render time, which the owner's rule (#1366, §4 item 1) refuses: the \
            packet sheet's field would be empty while the drafts printed the question.
            """)
        let outcome = await plan.reseed(fromProject: project.id, in: context)
        #expect(outcome == .filled(question: Self.laterQuestion))
        #expect(plan.inquiryText == Self.laterQuestion)
        #expect(try await export(plan, in: context).topic == Self.laterQuestion)
    }

    /// A topic that already reads the question — including one differing only in surrounding
    /// whitespace — is left alone, and nothing is asked.
    @Test("Re-seed leaves a topic that already reads the question")
    func reseedLeavesAMatchingTopic() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: Self.question, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        try context.save()
        #expect(await plan.reseed(fromProject: project.id, in: context) == .unchanged)

        plan.inquiryText = "  \(Self.question)\n"
        #expect(await plan.reseed(fromProject: project.id, in: context) == .unchanged, """
            A topic that differs from the question only by surrounding whitespace says the same \
            thing — asking would offer the reader a replacement that changes nothing.
            """)
        #expect(plan.inquiryText == "  \(Self.question)\n")
    }

    /// No question to offer — the project has none, or no longer exists — changes nothing. One
    /// fixture per way `reseedTopic`'s first guard is reached.
    @Test("Re-seed with no question to offer changes nothing")
    func reseedWithNoQuestionChangesNothing() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: nil, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        plan.inquiryText = "Mine."
        try context.save()

        #expect(await plan.reseed(fromProject: project.id, in: context) == .unchanged)
        #expect(plan.inquiryText == "Mine.")
        #expect(await plan.reseed(fromProject: UUID(), in: context) == .unchanged,
                "a project that no longer exists offers nothing")
        #expect(plan.inquiryText == "Mine.")
    }

    // MARK: - A project merged or deleted (#1366 review)

    /// **A merged project's plans follow it.** `ProjectAdminService.merge` re-pointed notes,
    /// collections, summaries and history but never a plan, so after a merge a plan still named
    /// the deleted source: the target's Project Home could not find it, and Re-seed from Project
    /// was offered with nothing behind it. Since #1366 every plan made under a project carries its
    /// id, so a merge would have stranded far more of them.
    @Test("A merged project's plans follow it, and Re-seed offers the target's question")
    func mergedProjectsPlansFollowIt() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let appState = AppState()
        let source = try makeProject(question: Self.question, in: context)
        let target = Project(name: "Airlift", researchQuestion: Self.laterQuestion)
        let bystander = Project(name: "Occupation")
        context.insert(target)
        context.insert(bystander)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: source.id, in: context)
        // A plan naming another project FIRST: re-pointed in place, so its owner stays the same.
        let shared = ArchiveVisitPlan(name: "Shared", projectIds: [bystander.id, source.id])
        // A plan already naming the target: re-pointed without a duplicate.
        let both = ArchiveVisitPlan(name: "Both", projectIds: [source.id, target.id])
        // A plan owned by the SOURCE that also names another project: the one fixture where
        // in-place re-pointing ([target, bystander]) and the Collection rule's
        // filter-then-append ([bystander, target]) disagree (#1366 round 2). The other three get
        // the same answer under either rule, so without this one the order is claimed, not tested.
        let owned = ArchiveVisitPlan(name: "Owned", projectIds: [source.id, bystander.id])
        for made in [plan, shared, both, owned] { context.insert(made) }
        try context.save()

        ProjectAdminService.merge(source, into: target, context: context, appState: appState)
        try context.save()

        #expect(plan.projectIds == [target.id], """
            A merge must move the plan to the target, as it moves collections — left on the deleted \
            source's id, the target's Project Home cannot find it.
            """)
        #expect(shared.projectIds == [bystander.id, target.id],
                "re-pointed in place: the first id — the plan's owning project — must not change")
        #expect(both.projectIds == [target.id], "the target must not be named twice")
        #expect(owned.projectIds == [target.id, bystander.id], """
            The source's place must go to the target — filtering the source out and appending the \
            target (the rule notes and collections follow) hands the plan to the bystander, the \
            project it named second.
            """)
        let projects = try context.fetch(FetchDescriptor<Project>())
        #expect(owned.owningProject(among: projects)?.id == target.id,
                "Re-seed from Project must offer the target's question, not the bystander's")
        #expect(plan.owningProject(among: projects)?.id == target.id,
                "the editor's gate: Re-seed from Project stays offered, now for the target")
        #expect(plan.owningProject(in: context)?.id == target.id)
        #expect(plan.inquiryText == Self.question, "the topic text survives the merge")
        #expect(await plan.reseed(fromProject: target.id, in: context)
                == .needsConfirmation(question: Self.laterQuestion, current: Self.question))
    }

    /// **A deleted project's plans offer no Re-seed.** A delete keeps the id on the plan, as it
    /// keeps notes' and collections' ("kept but unlinked from this project"), so the editor used to
    /// offer Re-seed from Project with no question behind it. The gate resolves the id instead, and
    /// Re-seed against it changes nothing — not even documents from the deleted project's notes,
    /// which the reader was told had left it. The bystander project makes the id match
    /// load-bearing: a gate that took any project would find one.
    @Test("A deleted project's plans keep its id but offer no Re-seed, and Re-seed changes nothing")
    func deletedProjectsPlansOfferNoReseed() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let appState = AppState()
        let project = try makeProject(question: Self.question, in: context)
        context.insert(Project(name: "Occupation", researchQuestion: Self.laterQuestion))
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        context.insert(ResearchNote(documentId: "d7", volumeId: "v2", bodyText: "n",
                                    projectIds: [project.id]))
        try context.save()
        let projectId = project.id
        #expect(plan.owningProject(among: try context.fetch(FetchDescriptor<Project>()))?.id
                == projectId, "fixture guard: Re-seed is offered before the delete")

        ProjectAdminService.delete(project, context: context, appState: appState)
        try context.save()

        #expect(plan.projectIds == [projectId],
                "a delete keeps the plan's id, as it keeps notes' and collections'")
        #expect(plan.owningProject(among: try context.fetch(FetchDescriptor<Project>())) == nil,
                "the editor's gate: no Re-seed from Project once the project is gone")
        #expect(plan.owningProject(in: context) == nil)
        #expect(await plan.reseed(fromProject: projectId, in: context) == .unchanged)
        #expect((plan.documents ?? []).isEmpty, """
            Re-seed against a deleted project seeded its orphaned note's document — records the \
            reader was told had left the project.
            """)
        #expect(plan.inquiryText == Self.question)
    }

    /// Moving Re-seed into the model kept its first half: the project's engaged documents still
    /// arrive as seeds, both contributions on.
    @Test("Re-seed still adds the project's engaged documents")
    func reseedStillAddsEngagedDocuments() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: Self.question, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        context.insert(ResearchNote(documentId: "d7", volumeId: "v2", bodyText: "n",
                                    projectIds: [project.id]))
        try context.save()

        _ = await plan.reseed(fromProject: project.id, in: context)
        let seed = try #require(plan.documents?.first { $0.documentKey == "v2/d7" },
                                "the noted document must be seeded by Re-seed from Project")
        #expect(seed.includeSource && seed.includeExternalRefs)
    }

    // MARK: - The packet sheet's caption

    /// The caption says "Seeded from your project's research question" only while the field
    /// still reads it — before #1366 it tested the question alone, which was always `nil`.
    @Test("The seeded caption shows only while the field reads the project's question")
    func seededCaptionFollowsTheField() {
        #expect(TripPacketTopicSentence.showsSeededCaption(draft: Self.question,
                                                           researchQuestion: Self.question))
        #expect(TripPacketTopicSentence.showsSeededCaption(draft: "\(Self.question)\n",
                                                           researchQuestion: Self.question),
                "a trailing newline from the vertical field does not un-seed the topic")
        #expect(!TripPacketTopicSentence.showsSeededCaption(draft: "My own topic.",
                                                            researchQuestion: Self.question),
                "a rewritten topic is the reader's, not the project's")
        #expect(!TripPacketTopicSentence.showsSeededCaption(draft: "",
                                                            researchQuestion: Self.question),
                "an empty field exports the placeholder, not the question")
        #expect(!TripPacketTopicSentence.showsSeededCaption(draft: Self.question,
                                                            researchQuestion: nil))
        #expect(!TripPacketTopicSentence.showsSeededCaption(draft: "", researchQuestion: " "),
                "two blanks are not a match: neither says anything")
    }

    /// **The packet sheet opens the plan's own topic, never the project's question** (#1366
    /// review, round 2). The editor hands the sheet the project's question for its caption, so the
    /// sheet's `.plan` rebuild could fill an empty field from it: a render-time seed on the sheet's
    /// path, which `reseedFillsAnEmptyTopic` cannot see, because it reads the export and not the
    /// field. The rule is `TripPacketTopicSentence.openPlanDraft`, driven here over the sheet's own
    /// derivation. That the sheet calls it with the plan's stored topic, and names the question
    /// nowhere else, is `TripPacketEntryPointParityTests.packetSheetOpensThePlansOwnTopic`'s.
    @Test("The packet sheet opens an empty topic empty, whatever the project's question")
    func packetSheetOpensThePlansOwnTopic() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let project = try makeProject(question: nil, in: context)
        let plan = ArchiveVisitPlan.make(name: "", activeProjectId: project.id, in: context)
        context.insert(plan)
        try context.save()
        project.researchQuestion = Self.laterQuestion
        try context.save()

        var opened = try await derivedModel(plan, in: context)
        let field = opened.topicSentence.openPlanDraft(draft: "", stored: plan.inquiryText)
        #expect(field.isEmpty, """
            The sheet's topic field opened with "\(field)" over a plan whose topic is empty — the \
            project's question reached it at render time, which the owner's rule (#1366, §4 \
            item 1) refuses. Only creation and Re-seed from Project copy it.
            """)
        #expect(opened.topicSentence.forExport == TripPacketTopicSentence.placeholder,
                "the drafts must print the placeholder while the field is empty")
        #expect(!TripPacketTopicSentence.showsSeededCaption(draft: field,
                                                            researchQuestion: project.researchQuestion))

        #expect(await plan.reseed(fromProject: project.id, in: context)
                == .filled(question: Self.laterQuestion))
        var reseeded = try await derivedModel(plan, in: context)
        let filled = reseeded.topicSentence.openPlanDraft(draft: "", stored: plan.inquiryText)
        #expect(filled == Self.laterQuestion,
                "with no live draft the field mirrors the plan's stored topic")
        #expect(reseeded.topicSentence.forExport == Self.laterQuestion)
        #expect(TripPacketTopicSentence.showsSeededCaption(draft: filled,
                                                           researchQuestion: project.researchQuestion))

        let mine = "Tonnage figures in the 1948 airlift planning papers."
        let live = reseeded.topicSentence.openPlanDraft(draft: mine, stored: plan.inquiryText)
        #expect(live == mine, "a rebuild must not replace a live draft with the stored topic")
        #expect(reseeded.topicSentence.forExport == mine,
                "a live draft is what the drafts send until it is committed")
    }

    // MARK: - Done commits the field (#1377)

    /// **Done commits a topic the debounce has not yet taken** (#1377). The sheet commits its topic
    /// field half a second after typing stops. On the Mac, Done became the sheet's default button,
    /// so Return in the field can reach it sooner, and `TripPacketSheet.commitTopic()` asks this as
    /// the packet closes: by Done on the Mac, and by Back on iPhone and iPad, where it's a page of the
    /// visit's own sheet (row L200). `edited` is what the packet last committed: `nil` for a blank
    /// field, the text as typed otherwise. This pins the predicate only. That each platform reaches
    /// the commit is `MacSheetToolbarPlacementAuditTests.tripPacketSheetMacBodyHoldsItsControls`'s,
    /// and that it cancels the debounce and commits when this says so, before the Mac's sheet
    /// dismisses, is `tripPacketSheetFinishCommitsBeforeClosing`'s.
    @Test("Done commits the topic field only when it holds an edit the model has not taken")
    func doneCommitsOnlyAnUncommittedTopic() {
        #expect(!TripPacketTopicSentence.isUncommitted(draft: "", edited: nil),
                "nothing typed, nothing to commit")
        #expect(!TripPacketTopicSentence.isUncommitted(draft: "  \n", edited: nil),
                "a blank field commits as nil, which the model already holds")
        #expect(!TripPacketTopicSentence.isUncommitted(draft: " ", edited: "  "),
                "two blanks say the same nothing")
        #expect(!TripPacketTopicSentence.isUncommitted(draft: Self.question, edited: Self.question),
                "a field the model already took")
        #expect(TripPacketTopicSentence.isUncommitted(draft: Self.question, edited: nil),
                "a first topic, typed and not yet taken")
        #expect(TripPacketTopicSentence.isUncommitted(draft: Self.laterQuestion, edited: Self.question),
                "a rewritten topic")
        #expect(TripPacketTopicSentence.isUncommitted(draft: "", edited: Self.question),
                "a cleared field, whose drafts must go back to the placeholder")
        #expect(TripPacketTopicSentence.isUncommitted(draft: "\(Self.question) ", edited: Self.question),
                "the drafts send the field as typed, trailing space and all")
    }
}

// MARK: - ArchiveVisitExporterOverlayTests

/// Pins the exporter's plan-state rendering (Phase 3): exclusions, tier grouping, notes,
/// the stored-rows coverage line, and the §3b deliverable gating.
///
/// Version history:
///   1.0 — Archive Visits Phase 3: initial implementation
@Suite("Archive Visit exporter overlay (Phase 3)")
struct ArchiveVisitExporterOverlayTests {

    /// A two-lot model at one facility, for tier and exclusion rules.
    private func model() -> TripPacketModel {
        TripPacketModel.build(
            groups: [
                (key: "lot|60D1", label: "Lot 60 D 1", category: .lotFile,
                 repository: nil, lotAsPrinted: "60 D 1", resolution: nil,
                 documents: TripPacketExporterTests.refs(2, note: "Lot 60 D 1 note")),
                (key: "lot|60D2", label: "Lot 60 D 2", category: .lotFile,
                 repository: nil, lotAsPrinted: "60 D 2", resolution: nil,
                 documents: TripPacketExporterTests.refs(2, volume: "frus1948v03",
                                                         note: "Lot 60 D 2 note")),
            ],
            documentYears: [1950], unresolvedLotCount: 2, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
    }

    private func overlay() -> ArchiveVisitOverlay {
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        var overlay = ArchiveVisitOverlay(tiers: [tier])
        // The LATER-sorting lot gets the tier, so tier order must beat label order.
        overlay.tierAssignments["lot|60D2"] = tier.id
        overlay.notes["lot|60D2"] = "Ask about the folder list."
        overlay.storedKeyCount = 3
        overlay.orphanKeys = ["lot|99Z999"]
        return overlay
    }

    @Test("Tier assignments prefix the heading and order targets within a facility")
    func tierOrdersAndPrefixes() throws {
        var exporter = TripPacketExporter(model: model(), projectName: "P")
        exporter.overlay = overlay()
        let text = exporter.export()
        #expect(text.contains("### [Day one] Lot 60 D 2"),
                "the assigned tier rides the heading as the 1g bracket prefix")
        let d2 = try #require(text.range(of: "### [Day one] Lot 60 D 2"))
        let d1 = try #require(text.range(of: "### Lot 60 D 1"))
        #expect(d2.lowerBound < d1.lowerBound, """
            Within a repository the tiered target must render BEFORE the unprioritized one
            (§5: repository → priority; Unprioritized always last) — label order alone would
            put Lot 60 D 1 first, which is what makes this fixture a real test.
            """)
        #expect(text.contains("Note: Ask about the folder list."),
                "the researcher's note rides the target row")
    }

    @Test("An excluded target leaves the export, and the coverage report says so")
    func exclusionFiltersAndDiscloses() {
        var exporter = TripPacketExporter(model: model(), projectName: "P")
        var state = overlay()
        state.excludedKeys = ["lot|60D1"]
        exporter.overlay = state
        let text = exporter.export()
        #expect(!text.contains("### Lot 60 D 1"), "the excluded target must not render")
        #expect(text.contains("### [Day one] Lot 60 D 2"))
        #expect(text.contains("You excluded 1 target from this export."),
                "an exclusion is disclosed, never silently applied")
    }

    @Test("The stored-rows coverage line uses the 1h both-numbers grammar")
    func storedRowsCoverageLine() {
        var exporter = TripPacketExporter(model: model(), projectName: "P")
        exporter.overlay = overlay()
        let text = exporter.export()
        #expect(text.contains("This plan keeps your tiers, notes, and exclusions for 3 targets. Of these targets, 1 comes from "
                              + "none of the plan's indexed documents. FRUS Explorer keeps it, labeled, and never deletes it."), """
            The coverage report owes the stored-row accounting: 3 stored, 1 orphan.
            """)
    }

    /// The same line where the one stored target is the one that comes from nowhere, and where all of several do. It said that they
    /// "no longer" came from the plan's documents, which a volume that isn't indexed on this device may still lead to (row L175).
    @Test("The stored-rows line where every stored target is one the plan doesn't lead to here", arguments: [
        (1, 1, "for 1 target. That target comes from none of the plan's indexed documents. FRUS Explorer keeps it, labeled, and never deletes it."),
        (2, 2, "for 2 targets. None of these targets comes from the plan's indexed documents. FRUS Explorer keeps them, labeled, and never deletes them."),
        (5, 2, "for 5 targets. Of these targets, 2 come from none of the plan's indexed documents. FRUS Explorer keeps them, labeled, and never deletes them."),
    ])
    func storedRowsAllOrphans(_ stored: Int, _ orphans: Int, _ expected: String) {
        var exporter = TripPacketExporter(model: model(), projectName: "P")
        var state = ArchiveVisitOverlay()
        state.storedKeyCount = stored
        state.orphanKeys = (0..<orphans).map { "lot|99Z\($0)" }
        exporter.overlay = state
        let text = exporter.export()
        #expect(text.contains("This plan keeps your tiers, notes, and exclusions " + expected), "\(text)")
        #expect(!text.contains("no longer"), "\(text)")
    }

    @Test("Deliverable toggles gate their sections, and the honesty block never goes")
    func deliverablesGateSections() {
        var exporter = TripPacketExporter(model: model(), projectName: "P")
        exporter.deliverables = ArchiveVisitDeliverables(
            includeLinks: false, includeTargets: false,
            includeInquiry: false, includeCitationCrib: false)
        let text = exporter.export()
        #expect(!text.contains("### Lot"), "targets off → no target rows")
        #expect(!text.contains("## Advance inquiry"), "inquiry off → no drafts")
        #expect(!text.contains("Plan your visit:"), "links off → no link block")
        #expect(text.contains("## What this packet covers"), """
            The coverage report is NOT a deliverable and renders whatever is toggled off —
            the honesty block is not optional (§3c).
            """)
        #expect(text.hasPrefix("# Archives Visit packet: P\n"))

        var linksOnly = TripPacketExporter(model: model(), projectName: "P")
        linksOnly.deliverables = ArchiveVisitDeliverables(
            includeLinks: true, includeTargets: false,
            includeInquiry: false, includeCitationCrib: false)
        let linksText = linksOnly.export()
        #expect(linksText.contains("## National Archives at College Park"),
                "links on → the repository sections render for their link blocks")
        #expect(!linksText.contains("### Lot"), "…without target rows")
    }
}

// MARK: - ArchiveVisitSeedingListTests

/// A target's documents, and its citations, past the first eight (row L175, the owner's answer 819). The plan listed eight and said
/// that the packet has the same short list, while the packet said that the plan lists the rest.
///
/// Version history:
///   1.0 — 2026-12-23: row L175
///   1.1 — 2026-12-28: row L182 (the owner's answer 949) — a target's lines of boxes, which open on six
@Suite("Archives Visit lists behind a target (L175)")
struct ArchiveVisitSeedingListTests {

    private typealias Lists = ArchiveVisitEditorView.SeedingLists

    @Test("A long list opens on the packet's eight, and lists everything once asked")
    func longListOpensOnEight() {
        var lists = Lists()
        let documents = Array(1...74)
        #expect(Array(lists.shown(of: documents, .documents, target: "lot|54D423").entries) == Array(1...8))
        #expect(lists.shown(of: documents, .documents, target: "lot|54D423").hasMore)
        lists.showAll(.documents, target: "lot|54D423")
        #expect(Array(lists.shown(of: documents, .documents, target: "lot|54D423").entries) == documents, "all 74, in their order")
        #expect(!lists.shown(of: documents, .documents, target: "lot|54D423").hasMore, "nothing is left for a button to offer")
        // One list was asked for: the same target's citations, and another target's documents, still open on eight.
        #expect(lists.shown(of: documents, .citations, target: "lot|54D423").entries.count == 8)
        #expect(lists.shown(of: documents, .documents, target: "lot|60D627").entries.count == 8)
    }

    /// Eight entries are the whole list, so no button stands under them.
    @Test("A list of eight or fewer has no button", arguments: [0, 1, 8])
    func shortListHasNoButton(_ count: Int) {
        let shown = Lists().shown(of: Array(0..<count), .documents, target: "lot|54D423")
        #expect(shown.entries.count == count && !shown.hasMore)
        #expect(Lists().shown(of: Array(0..<9), .documents, target: "lot|54D423").hasMore, "the ninth is what a button offers")
    }

    /// The Johnson Library's *National Security File* has 54 lines in a visit of one volume, `frus1964-68v11`.
    @Test("A target's lines of boxes open on six, apart from its documents")
    func boxesOpenOnSix() {
        var lists = Lists()
        let lines = Array(1...54), target = "coll|Johnson Library|National Security File"
        #expect(Array(lists.shown(of: lines, .boxes, target: target).entries) == Array(1...6))
        #expect(lists.shown(of: lines, .boxes, target: target).hasMore)
        #expect(!lists.shown(of: Array(1...6), .boxes, target: target).hasMore, "six are the whole list")
        lists.showAll(.boxes, target: target)
        #expect(Array(lists.shown(of: lines, .boxes, target: target).entries) == lines)
        #expect(lists.shown(of: lines, .documents, target: target).entries.count == 8, "its documents still open on eight")
    }
}

// MARK: - ArchiveVisitUnreadDocumentTests

/// A plan syncs to every device, and each has its own volumes: what the plan says of a document whose volume isn't indexed here, in
/// its own row, in the counts, and in the question that removes a target such a document may still lead to (row L175, the owner's
/// answer 816).
///
/// Version history:
///   1.0 — 2026-12-23: row L175
@Suite("Archives Visit documents this device can't read (L175)")
@MainActor
struct ArchiveVisitUnreadDocumentTests {

    private typealias Facts = ArchiveVisitEditorView.SeedFacts

    /// The row said "This document carries no source note" and "No unprinted references in this document’s footnotes", with neither
    /// switch, of a document that has both on another device.
    @Test("A document whose volume isn't indexed keeps both switches, and says why nothing is known of it")
    func unindexedDocument() {
        let facts = Facts(hasSourceNote: false, referenceCount: 0, isIndexed: false)
        #expect(facts.unread == "This volume isn’t indexed on this device, so the app can’t read this document’s notes")
        #expect(facts.source == .offered("Archival source"))
        #expect(facts.references == .offered("Unprinted references"), "no count: the footnotes weren't read")
    }

    /// The controls: each half of a document that was read is a switch where it offers something, and a sentence where it doesn't.
    @Test("A document that was read offers what its notes hold")
    func indexedDocument() {
        let both = Facts(hasSourceNote: true, referenceCount: 3, isIndexed: true)
        #expect(both.unread == nil)
        #expect(both.source == .offered("Archival source"))
        #expect(both.references == .offered("Unprinted references · 3"))
        let neither = Facts(hasSourceNote: false, referenceCount: 0, isIndexed: true)
        #expect(neither.unread == nil)
        #expect(neither.source == .nothing("This document carries no source note"))
        #expect(neither.references
                == .nothing("This document’s footnotes cite no unprinted records that the app can list as targets"))
    }

    /// With no head to read, the row's first line was the document's key, `frus1958-60v16/d114`.
    @Test("A document with no head to read is called by its number", arguments: [
        ("frus1958-60v16/d114", "Document 114"), ("frus1958-60v16/ch8", "ch8"), ("no key of a document", "no key of a document"),
    ])
    func documentLabel(_ key: String, _ expected: String) {
        #expect(ArchiveVisitEditorView.documentLabel(forKey: key) == expected)
    }

    /// The question told a reader that "Nothing else in the plan changes", and left an exclusion out of what goes.
    @Test("Removing a stored target says what goes, and what stays")
    func removeStoredMessages() {
        #expect(ArchiveVisitCopy.removeStoredMessage(nowPartOf: nil)
                == "This deletes its tier, note, or exclusion, from your other devices too, after sync. If the plan still leads to this "
                + "target on another device, it stays there without them.")
        #expect(ArchiveVisitCopy.removeStoredMessage(nowPartOf: "Lot 63 D 351")
                == "This deletes its tier, note, or exclusion, from your other devices too, after sync. “Lot 63 D 351” keeps its own.")
    }

    /// The derivation hands the builder the volumes this device has indexed, so the packet counts no document it couldn't read as
    /// one with no source note, or as one whose footnotes it read.
    @Test("The derivation counts what was read over the indexed volumes alone")
    func derivationCountsIndexedVolumes() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = ArchiveVisitPlan(name: "P")
        context.insert(plan)
        plan.addSeeds([("v1", "d1"), ("v1", "d2"), ("v2", "d1")], includeSource: true, includeExternalRefs: true, in: context)
        try context.save()
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: ["v1"],
            dataSource: DerivationStub(sources: [lotRecord("v1", "d1", lot: "60 D 1")], citations: [:]))
        #expect(derived.indexedDocumentCount == 2 && derived.seededDocumentCount == 3)
        #expect(derived.model.triage.unresolvedDocumentCount == 1, "v1's d2 alone is known to print no source note")
        #expect(derived.model.referenceCoverage.documentsScanned == 2)
    }
}

// MARK: - ArchiveVisitInputSignatureTests (#1456)

/// The open editor re-derives when its plan changes from outside (#1456).
///
/// The editor keyed its derivation on a counter only its own writes moved, so seeds added from the
/// Collections window, a flag or tier that arrived through iCloud, and a seed's volume finishing
/// indexing all left it on the derivation of the plan as it had been. Seen on the Mac by-eye check:
/// "0 targets" and "No targets derive from these documents on this device" over a plan that derived
/// six once the window was reopened. The key is now
/// ``ArchiveVisitDerivation/inputSignature(plan:indexedVolumeIds:)`` beside that counter, so this
/// suite pins what moves the signature: one case per input the derivation reads, each through the
/// write the app itself makes, and the two changes it must NOT re-derive for.
///
/// Where it can fail: anywhere. It drives the real function over an in-memory container, so it gives
/// the same answer on every test destination. That the editor, and the Archives Visits list's row, are
/// keyed on this function is pinned separately, by `TripPacketEntryPointParityTests`'
/// `editorDerivationIsKeyedOnItsInputs()` and `listRowSummaryIsKeyedOnItsInputs()`.
///
/// Version history:
///   1.0 — #1456: initial implementation
///   1.1 — #1456 review, round 1: `duplicateTargetRow`'s twin carries the original's state, so only
///         the row count tells the two apart; and `swapSeedRow` and `swapTargetRow` replace a row
///         with one differing in its key alone. The old twin differed in its note, so a signature that
///         stored rows as a set, or dropped a row's key, passed every case
///   1.2 — decision 62 (A15): `earlierCopyOfTargetRow`, a row whose creation date alone differs,
///         which the derivation now reads to choose the row a target shows
///   1.3 — row L162 (the owner's answer 732): a seed's volume indexed again, which leaves the signature as it was
///         and moves the passes the editor and the list key on beside it
@Suite("Archive Visit derivation input signature (#1456)")
@MainActor
struct ArchiveVisitInputSignatureTests {

    /// A plan with one seed in `v1`, an inquiry topic, one tier and one stored state row: the
    /// baseline each edit changes.
    private func makePlan(in context: ModelContext) throws -> ArchiveVisitPlan {
        let plan = ArchiveVisitPlan(name: "P")
        context.insert(plan)
        plan.addSeeds([("v1", "d1")], includeSource: true, includeExternalRefs: true, in: context)
        plan.inquiryText = "The airlift"
        plan.tiers = [ArchiveVisitTier(label: "Must see", order: 0)]
        let row = try #require(plan.targetState(forKey: "lot|60D1", resolvedBy: nil,
                                                mintIfMissing: true, in: context))
        row.userNote = "Box 3"
        try context.save()
        return plan
    }

    /// One write to a plan that the derivation reads, made the way the app makes it.
    enum Edit: String, CaseIterable, Sendable, CustomTestStringConvertible {
        /// `PlanPickerSheet.add(to:)`'s own call: a new seed.
        case addSeeds
        /// The Documents tab's Archival source switch.
        case flipIncludeSource
        /// The Documents tab's Unprinted references switch.
        case flipIncludeExternalRefs
        /// The packet sheet's inquiry topic.
        case editInquiryText
        /// The tier sheet: a tier renamed.
        case renameTier
        /// The tier sheet: a tier added.
        case addTier
        /// A target given a tier.
        case assignTier
        /// A target excluded from the packet.
        case excludeTarget
        /// A target's note edited.
        case editNote
        /// A target given state for the first time, which mints its row.
        case mintTargetRow
        /// A seed removed.
        case removeSeed
        /// A second row for a seeded document — what two devices minting the same seed leave until
        /// the pair collapses. The derivation counts every row (`seededDocumentCount`).
        case duplicateSeedRow
        /// A second state row for a stored key, the same way, carrying the first row's state. The
        /// overlay counts every row (`storedKeyCount`).
        case duplicateTargetRow
        /// A seed replaced by one in the same volume with the same flags: only its key differs.
        case swapSeedRow
        /// A state row replaced by one under another key with the same tier, inclusion and note:
        /// only its key differs.
        case swapTargetRow
        /// A state row replaced by its copy as another device minted it a day earlier, which is how
        /// iCloud can deliver it: only its creation date differs. Which of several rows answering
        /// for one target the target shows reads it (decision 62).
        case earlierCopyOfTargetRow

        /// The case's name, for the test report.
        var testDescription: String { rawValue }

        /// Applies the edit to `plan` and saves.
        @MainActor
        func apply(to plan: ArchiveVisitPlan, in context: ModelContext) throws {
            let seed = try #require(plan.documents?.first)
            let row = try #require(plan.targets?.first)
            switch self {
            case .addSeeds:
                plan.addSeeds([("v2", "d9")], includeSource: true, includeExternalRefs: true, in: context)
            case .flipIncludeSource:
                seed.includeSource = false
            case .flipIncludeExternalRefs:
                seed.includeExternalRefs = false
            case .editInquiryText:
                plan.inquiryText = "The airlift's supply arithmetic"
            case .renameTier:
                var tiers = plan.tiers
                tiers[0].label = "If time allows"
                plan.tiers = tiers
            case .addTier:
                plan.tiers += [ArchiveVisitTier(label: nil, order: 1)]
            case .assignTier:
                row.tierId = plan.tiers.first?.id
            case .excludeTarget:
                row.included = false
            case .editNote:
                row.userNote = "Box 4"
            case .mintTargetRow:
                _ = plan.targetState(forKey: "lot|60D2", resolvedBy: nil, mintIfMissing: true, in: context)
            case .removeSeed:
                context.delete(seed)
            case .duplicateSeedRow:
                let twin = ArchiveVisitDocument(planId: plan.id, documentKey: seed.documentKey)
                twin.plan = plan
                context.insert(twin)
            case .duplicateTargetRow:
                // The original's state, so the two rows are equal in everything the signature
                // reads, and only their count can move it.
                let twin = ArchiveVisitTarget(planId: plan.id, targetKey: row.targetKey)
                twin.tierId = row.tierId
                twin.included = row.included
                twin.userNote = row.userNote
                twin.plan = plan
                context.insert(twin)
            case .swapSeedRow:
                let (includeSource, includeExternalRefs) = (seed.includeSource, seed.includeExternalRefs)
                context.delete(seed)
                plan.addSeeds([("v1", "d2")], includeSource: includeSource,
                              includeExternalRefs: includeExternalRefs, in: context)
            case .swapTargetRow:
                let (tierId, included, userNote) = (row.tierId, row.included, row.userNote)
                context.delete(row)
                let swapped = ArchiveVisitTarget(planId: plan.id, targetKey: "lot|60D2")
                swapped.tierId = tierId
                swapped.included = included
                swapped.userNote = userNote
                swapped.plan = plan
                context.insert(swapped)
            case .earlierCopyOfTargetRow:
                let (key, tierId, included, userNote) = (row.targetKey, row.tierId, row.included,
                                                         row.userNote)
                let created = try #require(row.createdAt)
                context.delete(row)
                let copy = ArchiveVisitTarget(planId: plan.id, targetKey: key)
                copy.tierId = tierId
                copy.included = included
                copy.userNote = userNote
                copy.createdAt = created.addingTimeInterval(-86_400)
                copy.plan = plan
                context.insert(copy)
            }
            try context.save()
        }
    }

    /// `signature` with every row's key removed: each row's remaining fields and how many rows
    /// carry them, in a stable order. Two signatures equal here differ, if at all, in keys alone.
    private func rowsWithoutKeys(_ signature: ArchiveVisitDerivation.InputSignature) -> [String] {
        let seeds = signature.seeds.map { "seed \($0.key.includeSource) \($0.key.includeExternalRefs) ×\($0.value)" }
        let targets = signature.targets.map { target in
            "target \(target.key.tierId?.uuidString ?? "-") \(target.key.included) \(target.key.userNote ?? "-") ×\(target.value)"
        }
        return (seeds + targets).sorted()
    }

    @Test("Every write the derivation reads moves the signature", arguments: Edit.allCases)
    func everyReadInputMovesTheSignature(_ edit: Edit) throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = try makePlan(in: context)
        let before = ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: ["v1"])
        try edit.apply(to: plan, in: context)
        let after = ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: ["v1"])
        if edit == .swapSeedRow || edit == .swapTargetRow {
            // Fixture guard: the swap changes a key and nothing else, or it pins nothing about keys.
            #expect(rowsWithoutKeys(before) == rowsWithoutKeys(after),
                    "\(edit) changed more than a row's key, so it cannot show the key is read")
            #expect(before.indexedSeedVolumes == after.indexedSeedVolumes)
        }
        if edit == .earlierCopyOfTargetRow {
            // Fixture guard: the copy keeps the row's key and state, and so its id.
            #expect(rowsWithoutKeys(before) == rowsWithoutKeys(after))
            #expect(before.targets.keys.map(\.targetKey) == after.targets.keys.map(\.targetKey))
            #expect(before.targets.keys.map(\.id) == after.targets.keys.map(\.id))
        }
        #expect(before != after, """
            \(edit) changes what ArchiveVisitDerivation.derive reads, and the signature did not move, \
            so an editor open on this plan would keep the derivation from before the write.
            """)
    }

    @Test("A seed's volume joining the indexed set moves the signature")
    func aSeedsVolumeBeingIndexedMovesTheSignature() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = try makePlan(in: context)
        let before = ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: [])
        let after = ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: ["v1"])
        #expect(before != after, "v1 holds the plan's seed; indexing it changes what derives")
        #expect(after.indexedSeedVolumes == ["v1"])
    }

    @Test("An unrelated volume joining the indexed set does not move the signature")
    func anUnrelatedVolumeBeingIndexedDoesNotMoveIt() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = try makePlan(in: context)
        let seedIndexed = ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: ["v1"])
        let alsoUnrelated = ArchiveVisitDerivation.inputSignature(plan: plan,
                                                                  indexedVolumeIds: ["v1", "frus1950v01"])
        // The positive half first, so this test cannot pass on a signature that reads nothing.
        #expect(seedIndexed.indexedSeedVolumes == ["v1"],
                "the signature does not record the seed's own indexed volume, so the check below proves nothing")
        #expect(seedIndexed == alsoUnrelated, """
            Indexing a volume no seed lives in moved the signature: the indexed set must be \
            intersected with the seeds' own volumes, or every volume a download finishes \
            re-derives every open plan for nothing.
            """)
    }

    @Test("A seed's volume indexed again moves the passes a screen keys on, where the signature stays")
    func aSeedsVolumeIndexedAgainMovesThePasses() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = try makePlan(in: context)
        plan.addSeeds([("v2", "d9")], includeSource: true, includeExternalRefs: true, in: context)
        let appState = AppState()
        func signature() -> ArchiveVisitDerivation.InputSignature {
            ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: appState.indexedVolumeIds)
        }
        func passes() -> [String: Int] { signature().indexPasses(in: appState.finishedIndexingPasses) }

        appState.markVolumeIndexed("v1")
        let first = signature()
        #expect(passes() == ["v1": 1])
        appState.markVolumeIndexed("v1")
        #expect(signature() == first, "the volume was indexed before and is now: the signature has nothing to say")
        #expect(passes() == ["v1": 2], """
            v1 holds a seed and was indexed again, as after an update, and the passes did not move, so an open \
            visit keeps the targets of the file before it.
            """)
        appState.markVolumeIndexed("frus1950v01")
        #expect(passes() == ["v1": 2], "indexing a volume no seed is in derives every open plan again for nothing")
        // v2 has a pass to its name and has been removed since. The signature says so itself, so the passes keep to
        // the volumes that derive.
        appState.markVolumeIndexed("v2")
        #expect(passes() == ["v1": 2, "v2": 1])
        appState.markVolumeUnindexed("v2")
        #expect(signature() == first)
        #expect(passes() == ["v1": 2])
    }

    @Test("Renaming the plan does not move the signature, since the derivation never reads the name")
    func renamingDoesNotMoveIt() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let plan = try makePlan(in: context)
        let before = ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: ["v1"])
        #expect(before.seeds.keys.map(\.documentKey) == ["v1/d1"],
                "the signature does not record the plan's seed, so the check below proves nothing")
        plan.rename(to: "Q")
        try context.save()
        #expect(before == ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: ["v1"]))
    }
}

// MARK: - ArchiveVisitWindowHandoffTests (#1462)

/// The Mac Archives Visits window takes a plan handed to it by Project Home's Plan a Visit and by
/// Review Changes' Open the plan (#1462), which used to open the editor in a sheet that a Mac drew
/// as a strip holding only Done.
///
/// Where it can fail: anywhere; the rule and its application are pure. That the window hands its own
/// selection and the request to ``ArchiveVisitWindowHandoff/take(request:selection:planIds:)`` is
/// pinned by `ArchiveVisitMacEntryPointTests.theWindowTakesTheRequest()`, and whether the window
/// comes forward on the plan is the owner's check on a Mac.
///
/// Version history:
///   1.0 — #1462: initial implementation
///   1.1 — #1462 review, round 1: `take` applies an outcome to the selection and the request, and
///         is driven here; the window used to make both writes itself, untested
@Suite("Archives Visits window hand-off (#1462)")
struct ArchiveVisitWindowHandoffTests {

    /// The plan the window shows before the request.
    private let current = UUID()
    /// The plan the request names.
    private let requested = UUID()

    @Test("A request for a plan the window lists selects it and is spent")
    func aListedPlanIsSelected() {
        let outcome = ArchiveVisitWindowHandoff.resolve(
            request: requested, selection: current, planIds: [current, requested])
        #expect(outcome == .init(selection: requested, consumed: true))
    }

    @Test("A request selects its plan when the window has nothing selected")
    func aRequestFillsAnEmptySelection() {
        let outcome = ArchiveVisitWindowHandoff.resolve(
            request: requested, selection: nil, planIds: [requested])
        #expect(outcome == .init(selection: requested, consumed: true))
    }

    @Test("A request for a plan the window does not list yet keeps the selection and stays pending")
    func anUnlistedPlanWaits() {
        let outcome = ArchiveVisitWindowHandoff.resolve(
            request: requested, selection: current, planIds: [current])
        #expect(outcome == .init(selection: current, consumed: false))
    }

    @Test("No request leaves the selection as it is")
    func noRequestChangesNothing() {
        let outcome = ArchiveVisitWindowHandoff.resolve(
            request: nil, selection: current, planIds: [current, requested])
        #expect(outcome == .init(selection: current, consumed: false))
    }

    @Test("take shows a listed plan and clears the request")
    func takeShowsAListedPlanAndClearsTheRequest() {
        var request: UUID? = requested
        var selection: UUID? = current
        ArchiveVisitWindowHandoff.take(request: &request, selection: &selection,
                                       planIds: [current, requested])
        #expect(selection == requested,
                "the window stayed on the plan it was on, so Plan a Visit and Open the plan changed nothing")
        #expect(request == nil, """
            The request outlived the plan it named being shown. The next change to the window's plan \
            list would snap it back to that plan, and a second request for it would change nothing.
            """)
    }

    @Test("take leaves a request for an unlisted plan pending, and the selection as it is")
    func takeKeepsAnUnlistedRequestPending() {
        var request: UUID? = requested
        var selection: UUID? = current
        ArchiveVisitWindowHandoff.take(request: &request, selection: &selection, planIds: [current])
        #expect(selection == current)
        #expect(request == requested,
                "a request for a plan the window does not list yet was dropped, so it is never shown")
    }

    @Test("take with no request changes nothing")
    func takeWithNoRequestChangesNothing() {
        var request: UUID?
        var selection: UUID? = current
        ArchiveVisitWindowHandoff.take(request: &request, selection: &selection,
                                       planIds: [current, requested])
        #expect(selection == current)
        #expect(request == nil)
    }
}

// MARK: - ArchiveVisitStoredClassKeyTests (decision 62)

/// Decision 62 (A15, #1691's second line): a central file worded through the Department keys on the
/// class the index stores for it, and a tier, note or exclusion set under its old key, the note's
/// text, follows to the class target.
///
/// Every note below is the stored note of the document named beside it, read from a full v69 index,
/// and each but the control stores a class the kit's citation scan does not read: `POL CHICOM -US`
/// and `POL CHINAT -US` are files with no subject number, and `SOC 14-1 S VIET Secret;` runs its
/// classification on. Until A15 each keyed on its text, which is what a stored row's old key is
/// written as. `UN 6 ChiCom` stores no class and still keys on its text.
///
/// Version history:
///   1.0 — decision 62 (A15): initial implementation
///   1.1 — 2026-11-26 (#1989): a duplicate shows the row its original shows
@Suite("Archive Visit keys on the stored class, with a join (decision 62)")
@MainActor
struct ArchiveVisitStoredClassKeyTests {

    private static func record(_ document: String, series: String,
                               raw: String) -> CollectionGeneratedBlocks.SourceRecord {
        let parts = document.split(separator: "/").map(String.init)
        return .init(volumeId: parts[0], documentId: parts[1], repository: "Department of State",
                     recordGroup: "59", lotFile: nil, seriesName: series, rawText: raw,
                     citationEra: "subject_numeric")
    }

    /// `frus1964-68v30` d137: a file with no subject number; the index stores `POL CHICOM-US`.
    static let d137 = record("frus1964-68v30/d137", series: "POL CHICOM -US", raw: "Source: Department of State, Central Files, POL CHICOM -US. Confidential; Immediate; Limdis. Repeated to Taipei and Hong Kong and passed to the White House.")
    /// `frus1964-68v30` d148: the same file, in another note.
    static let d148 = record("frus1964-68v30/d148", series: "POL CHICOM -US", raw: "Source: Department of State, Central Files, POL CHICOM -US. Top Secret; Exdis. Drafted by Dean on May 13. Bundy did not initial the memorandum, but it bears notations indicating that it was received in the Executive Secretariat, and Document 152 indicates that it was discussed with Rusk. The date is handwritten on the source text.")
    /// `frus1964-68v30` d103: `POL CHINAT-US`.
    static let d103 = record("frus1964-68v30/d103", series: "POL CHINAT -US", raw: "Source: Department of State, Central Files, POL CHINAT -US. Secret; Exdis. Drafted by Ambassador Wright and approved in S on September 30. The conversation took place at a dinner given by Rusk for Madame Chiang. Ambassador Chow called on Chief of Protocol Lloyd Nelson Hand on September 9 to state that Madame Chiang’s visit, although private, was to be considered a return visit for President Johnson’s 1961 visit to Taipei. Hand stated that since the Department had been notified that her visit was private, it had made arrangements accordingly, but that the arrangements that were made for a White House tea on September 14 and the Rusk dinner were beyond those normally made for private visits. (Telegram 239 to Taipei, September 18; ibid., POL 7 CHINAT)")
    /// `frus1964-68v30` d170: `UN 6 ChiCom`, which stores no class: the control.
    static let d170 = record("frus1964-68v30/d170", series: "UN 6 ChiCom", raw: "Source: Department of State, Central Files, UN 6 ChiCom. Secret; Priority; Exdis. Drafted by Bundy on July 23, cleared by Deputy Assistant Secretary for IO William B. Buffum, and approved by Rusk. Also sent to Geneva for Goldberg and repeated to Taipei, USUN, Tokyo, and London.")
    /// `frus1961-63v03` d151: a classification run on after `SOC 14-1 S VIET`.
    static let d151 = record("frus1961-63v03/d151", series: "SOC 14-1 S VIET", raw: "Source: Department of State, Central Files, SOC 14-1 S VIET Secret; Operational Immediate; Limit Distribution. Repeated to CINCPAC. A note on another copy of this telegram indicates that the President was briefed on its contents. (Kennedy Library, National Security Files, Vietnam Country Series, 6/63)")
    /// `frus1961-63v03` d116: the same file, which the scan reads.
    static let d116 = record("frus1961-63v03/d116", series: "SOC 14-1 S VIET", raw: "Source: Department of State, Central Files, SOC 14-1 S VIET. Secret; Operational Immediate. Also sent to Saigon.")

    static let all = [d137, d148, d103, d170, d151, d116]
    static let chicom = "class|POL CHICOM-US"
    static let chinat = "class|POL CHINAT-US"
    static let soc = "class|SOC 14-1 S VIET"

    /// The key a build before A15 minted for a note the scan reads no class from: its text.
    static func oldKey(_ record: CollectionGeneratedBlocks.SourceRecord) -> String {
        "r|" + record.rawText
    }

    /// A plan seeded with `records`' documents for their source notes.
    private func plan(seeding records: [CollectionGeneratedBlocks.SourceRecord],
                      in context: ModelContext) -> ArchiveVisitPlan {
        let plan = ArchiveVisitPlan(name: "Made before A15")
        context.insert(plan)
        plan.addSeeds(records.map { ($0.volumeId, $0.documentId) }, includeSource: true,
                      includeExternalRefs: false, in: context)
        return plan
    }

    /// A stored row under `key`, created at `created` seconds past a fixed date.
    @discardableResult
    private func row(_ key: String, of plan: ArchiveVisitPlan, created: TimeInterval,
                     tier: ArchiveVisitTier? = nil, note: String? = nil, included: Bool = true,
                     in context: ModelContext) -> ArchiveVisitTarget {
        let row = ArchiveVisitTarget(planId: plan.id, targetKey: key)
        row.plan = plan
        row.tierId = tier?.id
        row.userNote = note
        row.included = included
        row.createdAt = Date(timeIntervalSince1970: 1_790_000_000 + created)
        context.insert(row)
        return row
    }

    /// The keys as the app derives them: the notes indexed through the pipeline's own store pass,
    /// read back through the packet's own data source, and each key held to the class the index
    /// stored for its note, read straight from `document_sources`.
    @Test("A note the citation scan reads no class from keys on the class the index stores for it")
    func notesKeyOnTheClassTheIndexStores() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("A15-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let byVolume = Dictionary(grouping: Self.all, by: \.volumeId)
        for (volumeId, records) in byVolume {
            let documents = records.map { record in
                "<div type=\"document\" xml:id=\"\(record.documentId)\" n=\"\(record.documentId.dropFirst())\">"
                    + "<note type=\"source\">\(record.rawText)</note>"
                    + "<head>A telegram</head><p>Body.</p></div>"
            }.joined()
            try Data(("<TEI xmlns:frus=\"http://history.state.gov/frus/ns/1.0\"><text><body>"
                      + documents + "</body></text></TEI>").utf8)
                .write(to: volumes.appendingPathComponent("\(volumeId).xml"))
        }
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let pipeline = try IndexingPipeline(fts5Store: FTS5Store(databaseURL: dbURL),
                                            databaseURL: dbURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        for volumeId in byVolume.keys.sorted() { try await pipeline.indexVolume(volumeId) }
        let stored = try Self.storedSources(at: dbURL)
        // Fixture guard: the store pass stores what the full index does for these notes.
        #expect(stored["frus1964-68v30/d137"]?.decimalClass == "POL CHICOM-US")
        #expect(stored["frus1961-63v03/d151"]?.decimalClass == "SOC 14-1 S VIET")
        #expect(stored["frus1964-68v30/d170"].map { $0.decimalClass == nil } == true,
                "the control must store a note and no class")

        let model = await TripPacketBuilder.build(
            documents: Self.all.map { ($0.volumeId, $0.documentId) }, researchQuestion: nil,
            dataSource: TripPacketDataSource(pipeline: pipeline))
        let keyByDocument = Dictionary(uniqueKeysWithValues: model.targets.flatMap { target in
            target.drawnFrom.map { ($0.id, target.key) }
        })
        for record in Self.all {
            let document = "\(record.volumeId)/\(record.documentId)"
            let source = try #require(stored[document], "\(document) stored no source note")
            let expected = source.decimalClass.map { "class|\($0)" } ?? "r|\(source.rawText)"
            #expect(keyByDocument[document] == expected, "\(document): «\(keyByDocument[document] ?? "none")»")
        }
        // Two notes of one file are one target, and the run-on note is the file the scan reads.
        #expect(model.targets.first { $0.key == Self.chicom }?.drawnFrom.count == 2)
        #expect(model.targets.first { $0.key == Self.soc }?.drawnFrom.count == 2)
        #expect(model.targets.first { $0.key == Self.chicom }?.label
                == "Subject-Numeric File POL CHICOM-US")
    }

    /// What `document_sources` stores for each document: its class and its note's text.
    private static func storedSources(at url: URL) throws
        -> [String: (decimalClass: String?, rawText: String)] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let handle = db else {
            sqlite3_close(db)
            throw NSError(domain: "ArchiveVisitStoredClassKeyTests", code: 1)
        }
        defer { sqlite3_close_v2(handle) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(handle, """
            SELECT volume_id || '/' || document_id, decimal_class, raw_text FROM document_sources
            """, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "ArchiveVisitStoredClassKeyTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        var rows: [String: (decimalClass: String?, rawText: String)] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let key = sqlite3_column_text(stmt, 0).map({ String(cString: $0) }) else { continue }
            rows[key] = (sqlite3_column_text(stmt, 1).map { String(cString: $0) },
                         sqlite3_column_text(stmt, 2).map { String(cString: $0) } ?? "")
        }
        return rows
    }

    @Test("A tier, note and exclusion set under a note's old key follow it to its class target")
    func stateFollowsTheNoteToItsClass() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let records = [Self.d137, Self.d148, Self.d103, Self.d170]
        let plan = plan(seeding: records, in: context)
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        plan.tiers = [tier]
        row(Self.oldKey(Self.d137), of: plan, created: 0, tier: tier, note: "Warsaw talks", in: context)
        row(Self.oldKey(Self.d103), of: plan, created: 1, included: false, in: context)
        row(Self.oldKey(Self.d170), of: plan, created: 2, note: "still its own", in: context)
        try context.save()
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan, indexedVolumeIds: [], dataSource: DerivationStub(sources: records))

        #expect(Set(derived.model.targets.map(\.key))
                == [Self.chicom, Self.chinat, Self.oldKey(Self.d170)])
        #expect(derived.overlay.tierAssignments[Self.chicom] == tier.id)
        #expect(derived.overlay.notes[Self.chicom] == "Warsaw talks")
        #expect(derived.overlay.excludedKeys.contains(Self.chinat))
        #expect(derived.overlay.notes[Self.oldKey(Self.d170)] == "still its own")
        #expect(derived.overlay.storedKey(for: Self.chicom) == Self.oldKey(Self.d137))
        #expect(derived.overlay.orphanKeys.isEmpty, "\(derived.overlay.orphanKeys)")
        #expect(derived.overlay.superseded.isEmpty)

        // The editor's write path updates the old row, and mints none.
        let rows = plan.targets?.count
        let written = try #require(plan.targetState(forKey: Self.chicom, resolvedBy: derived.overlay,
                                                    mintIfMissing: true, in: context))
        #expect(written.targetKey == Self.oldKey(Self.d137))
        #expect(plan.targets?.count == rows)
    }

    /// The collision rule, both halves: two notes of one file with a row each, and a file with a
    /// row of its own beside a note whose row now follows it there.
    @Test("A target several rows answer for shows its own key's row, else the first created, and lists the rest")
    func severalRowsShowOneAndListTheRest() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let dayOne = ArchiveVisitTier(label: "Day one", order: 0)
        let dayTwo = ArchiveVisitTier(label: "Day two", order: 1)

        // Two notes' rows and no row of the target's own: the earlier created is shown, though
        // its key sorts after the other's.
        let notes = plan(seeding: [Self.d137, Self.d148], in: context)
        notes.tiers = [dayOne, dayTwo]
        try #require(Self.oldKey(Self.d137) < Self.oldKey(Self.d148),
                     "fixture guard: the later row must sort first, or key order would pass for the rule")
        row(Self.oldKey(Self.d137), of: notes, created: 100, tier: dayTwo, note: "second", in: context)
        row(Self.oldKey(Self.d148), of: notes, created: 0, tier: dayOne, note: "first",
            included: false, in: context)
        try context.save()
        let first = await ArchiveVisitDerivation.derive(
            plan: notes, indexedVolumeIds: [],
            dataSource: DerivationStub(sources: [Self.d137, Self.d148]))
        #expect(first.overlay.tierAssignments[Self.chicom] == dayOne.id)
        #expect(first.overlay.notes[Self.chicom] == "first")
        #expect(first.overlay.excludedKeys.contains(Self.chicom))
        #expect(first.overlay.storedKey(for: Self.chicom) == Self.oldKey(Self.d148))
        #expect(first.overlay.superseded
                == [Self.oldKey(Self.d137): .init(targetKey: Self.chicom, excluded: false)])
        #expect(first.overlay.tierAssignments[Self.oldKey(Self.d137)] == dayTwo.id)
        #expect(first.overlay.notes[Self.oldKey(Self.d137)] == "second")
        #expect(!first.overlay.excludedKeys.contains(Self.oldKey(Self.d137)))
        #expect(first.overlay.orphanKeys.isEmpty)

        // The target's own row and a note's: the target's own is shown, though created later,
        // and the note's exclusion is kept with its row, unapplied.
        let file = plan(seeding: [Self.d116, Self.d151], in: context)
        file.tiers = [dayOne, dayTwo]
        row(Self.soc, of: file, created: 100, tier: dayOne, in: context)
        row(Self.oldKey(Self.d151), of: file, created: 0, tier: dayTwo, note: "Hue", included: false,
            in: context)
        try context.save()
        let derived = await ArchiveVisitDerivation.derive(
            plan: file, indexedVolumeIds: [],
            dataSource: DerivationStub(sources: [Self.d116, Self.d151]))
        #expect(derived.model.targets.map(\.key) == [Self.soc])
        #expect(derived.overlay.tierAssignments[Self.soc] == dayOne.id)
        #expect(derived.overlay.notes[Self.soc] == nil)
        #expect(!derived.overlay.excludedKeys.contains(Self.soc))
        #expect(derived.overlay.storedKey(for: Self.soc) == Self.soc)
        #expect(derived.overlay.superseded
                == [Self.oldKey(Self.d151): .init(targetKey: Self.soc, excluded: true)])
        #expect(derived.overlay.notes[Self.oldKey(Self.d151)] == "Hue")

        // Both are kept and labeled, and the export says so.
        let line = TripPacketExporter(model: derived.model, projectName: "P", overlay: derived.overlay)
            .coverageReport.components(separatedBy: "\n").first { $0.hasPrefix("This plan keeps your tiers") }
        #expect(line == "This plan keeps your tiers, notes, and exclusions for 2 targets. Both still come from "
                + "the documents the plan is built from. 1 of these targets is now part of another target, which "
                + "shows its own tier and note. FRUS Explorer keeps it, labeled, and never deletes it.",
                "\(line ?? "no line")")

        // Each is written by its own key: the target's tier goes to its own row, the listed row's
        // note to the listed row, and nothing is minted.
        let rows = file.targets?.count
        let shown = try #require(file.targetState(forKey: Self.soc, resolvedBy: derived.overlay,
                                                  mintIfMissing: true, in: context))
        #expect(shown.targetKey == Self.soc)
        let listed = try #require(file.targetState(forKey: Self.oldKey(Self.d151),
                                                   resolvedBy: derived.overlay,
                                                   mintIfMissing: true, in: context))
        #expect(listed.userNote == "Hue")
        #expect(file.targets?.count == rows)
    }

    /// #1989: Duplicate copies every stored target so that the copy reads as the original does. A target two notes'
    /// rows answer for shows the earlier created of them, so a copy whose rows were all dated at the copy showed
    /// whichever row the copy made first, in the order the plan's targets came, which a to-many relationship does
    /// not fix. Each copied row now keeps its source's creation date; its modification date is the copy's.
    @Test("A duplicate shows the row its original shows on a target several rows answer for, each row keeping its creation date (#1989)")
    func aDuplicateShowsItsOriginalsRow() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let dayOne = ArchiveVisitTier(label: "Day one", order: 0)
        let dayTwo = ArchiveVisitTier(label: "Day two", order: 1)
        let notes = plan(seeding: [Self.d137, Self.d148], in: context)
        notes.tiers = [dayOne, dayTwo]
        row(Self.oldKey(Self.d137), of: notes, created: 100, tier: dayTwo, note: "second", in: context)
        row(Self.oldKey(Self.d148), of: notes, created: 0, tier: dayOne, note: "first",
            included: false, in: context)
        try context.save()

        let copy = notes.duplicate(in: context)
        try context.save()
        let created: [String: Date] = Dictionary(uniqueKeysWithValues: (notes.targets ?? []).compactMap { row in
            row.createdAt.map { (row.targetKey, $0) }
        })
        let copied = copy.targets ?? []
        #expect(copied.count == 2 && created.count == 2)
        for row in copied {
            #expect(row.createdAt == created[row.targetKey], "\(row.targetKey.prefix(60))")
        }

        let stub = DerivationStub(sources: [Self.d137, Self.d148])
        let original = await ArchiveVisitDerivation.derive(plan: notes, indexedVolumeIds: [], dataSource: stub)
        let duplicated = await ArchiveVisitDerivation.derive(plan: copy, indexedVolumeIds: [], dataSource: stub)
        #expect(duplicated.overlay.notes[Self.chicom] == "first")
        #expect(duplicated.overlay.tierAssignments[Self.chicom] == dayOne.id)
        #expect(duplicated.overlay.excludedKeys.contains(Self.chicom))
        #expect(duplicated.overlay.storedKey(for: Self.chicom) == original.overlay.storedKey(for: Self.chicom))
        #expect(duplicated.overlay.superseded == original.overlay.superseded)
    }

    /// The text rule's conjuncts, one fixture each, read by `resolve` alone.
    @Test("A key on a note's text follows wherever the note sits, and never by a guess")
    func theTextRuleIsGeneral() {
        typealias K = ArchiveVisitTargetKeys
        // The rule reads the note, not the kind of key it moved to: a note that came to name a lot.
        #expect(K.resolve(storedKeys: ["r|Note"], derivedKeys: ["lot|64D199"],
                          textKeys: ["r|Note": ["lot|64D199"]]) == ["r|Note": "lot|64D199"])
        // Its text in two targets: neither.
        #expect(K.resolve(storedKeys: ["r|Note"], derivedKeys: ["class|A", "class|B"],
                          textKeys: ["r|Note": ["class|A", "class|B"]]).isEmpty)
        // Read exactly first: the exact text's target, though a spacing variant sits in another.
        #expect(K.resolve(storedKeys: ["r|A B"], derivedKeys: ["class|X", "class|Y"],
                          textKeys: ["r|A B": ["class|X"], "r|AB": ["class|Y"]])
                == ["r|A B": "class|X"])
        // Then with spaces removed: a row minted before v59 on a note that has since gained a class.
        #expect(K.resolve(storedKeys: ["r|A B"], derivedKeys: ["class|X"],
                          textKeys: ["r|AB": ["class|X"]]) == ["r|A B": "class|X"])
        // Only a key on a note's text reads the notes.
        #expect(K.resolve(storedKeys: ["coll|A B"], derivedKeys: ["class|X"],
                          textKeys: ["coll|A B": ["class|X"]]).isEmpty)
        // Two notes' keys may answer for one target.
        #expect(K.resolve(storedKeys: ["r|A", "r|B"], derivedKeys: ["class|X"],
                          textKeys: ["r|A": ["class|X"], "r|B": ["class|X"]])
                == ["r|A": "class|X", "r|B": "class|X"])
    }

    /// `textKeys(of:)` reads both channels: a drawn-from document's note and a footnote citation.
    @Test("The text keys come from the targets' notes and footnote citations")
    func textKeysReadBothChannels() {
        let model = TripPacketModel.build(
            groups: [(key: Self.chicom, label: "Subject-Numeric File POL CHICOM-US",
                      category: .subjectNumericFile, repository: "Department of State",
                      lotAsPrinted: nil, resolution: nil,
                      documents: [.init(volumeId: "frus1964-68v30", documentId: "d137",
                                        citation: "c", fileDesignation: nil, documentDay: nil,
                                        sourceNote: Self.d137.rawText)])],
            documentYears: [], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil },
            references: [(key: "lot|64D199", form: .lotFile, label: "Lot 64 D 199",
                          repository: "Department of State", lotAsPrinted: "64 D 199",
                          seedings: [.init(volumeId: "frus1964-68v30", documentId: "d1", noteOrdinal: 1,
                                           citation: "c", footnoteLabel: "2",
                                           rawText: "Not printed. (Lot 64 D 199)", inherited: false)])],
            claimants: { _ in nil })
        let keys = ArchiveVisitTargetKeys.textKeys(of: model.targets)
        #expect(keys[Self.oldKey(Self.d137)] == [Self.chicom])
        #expect(keys["r|Not printed. (Lot 64 D 199)"] == ["lot|64D199"])
        #expect(keys.count == 2)
    }
}
