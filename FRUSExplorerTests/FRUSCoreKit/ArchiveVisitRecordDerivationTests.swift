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
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - Fixtures

/// A stub data source for the derivation over records — the seam `ArchiveVisitPhase3Tests` drives through
/// the app's rows, redeclared here because that suite's stub is private to it.
@MainActor
private struct RecordDerivationStub: TripPacketReferenceDataSource {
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
        // Honor the request list, so a stub that ignored its argument cannot pass the seam's test.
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

private func rawRecord(_ volume: String, _ document: String, note: String) -> CollectionGeneratedBlocks.SourceRecord {
    .init(volumeId: volume, documentId: document, repository: nil, recordGroup: nil, lotFile: nil,
          seriesName: nil, rawText: note, citationEra: nil)
}

/// A note that is a decimal file number of the Department's, as `document_sources` stores one.
private func fileRecord(_ volume: String, _ document: String,
                        _ note: String) -> CollectionGeneratedBlocks.SourceRecord {
    .init(volumeId: volume, documentId: document, repository: "Department of State", recordGroup: "59", lotFile: nil,
          seriesName: note.split(separator: ":").first.map(String.init), rawText: note, citationEra: "decimal")
}

private func lotCitation(lot: String, norm: String) -> ExternalCitation {
    ExternalCitation(anchor: "lotFile", repository: "Department of State", collection: nil,
                     lotFile: lot, lotFileNorm: norm, fileId: nil, inherited: false,
                     rawText: "Not printed. (Lot \(lot))", noteOrdinal: 0)
}

private let planId = UUID(uuidString: "0B1C2D3E-4F50-4617-8293-A4B5C6D7E8F9")!
private let day = Date(timeIntervalSince1970: 1_780_000_000)

private func seed(_ key: String, source: Bool = true, refs: Bool = true) -> ArchiveVisitDocumentExport {
    ArchiveVisitDocumentExport(id: ArchiveVisitPlanWrites.derivedChildId(planId: planId, key: key), documentKey: key,
                               includeSource: source, includeExternalRefs: refs, createdAt: day, lastModified: day)
}

private func stored(_ key: String, tier: UUID? = nil, included: Bool = true, note: String? = nil,
                    created: Date? = day, id: UUID? = nil) -> ArchiveVisitTargetExport {
    ArchiveVisitTargetExport(id: id ?? ArchiveVisitPlanWrites.derivedChildId(planId: planId, key: key),
                             targetKey: key, tierId: tier, included: included, userNote: note,
                             createdAt: created, lastModified: created)
}

private func plan(inquiry: String? = nil, tiers: [ArchiveVisitTier] = [],
                  documents: [ArchiveVisitDocumentExport], targets: [ArchiveVisitTargetExport] = [])
    -> ArchiveVisitPlanExport {
    ArchiveVisitPlanExport(id: planId, name: "P", inquiryText: inquiry, projectIds: [], tiers: tiers,
                           deliverables: ArchiveVisitDeliverables(), documents: documents, targets: targets,
                           createdAt: day, lastModified: day)
}

// MARK: - ArchiveVisitRecordDerivationTests

/// The plan → packet derivation over the research export's records (Phase 3, as `ArchiveVisitDerivationTests`
/// pins it over the app's rows): the §5 two-list projection, the overlay's join with its orphans and superseded
/// rows, the topic, the seed coverage and the input signature — what a host without SwiftData derives, with no
/// bundled index.
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S30b — the derivation moved into FRUSCoreKit over records
///   1.1 — 2026-12-22: L171, index version 81 — what a row stored on 1.1's key of a file with a mark answers for
///   1.2 — 2026-12-23 (row L175): a plan's documents by volume and number
@Suite("Archive Visit derivation — over the plan's records")
@MainActor
struct ArchiveVisitRecordDerivationTests {

    private func derive(_ plan: ArchiveVisitPlanExport, indexed: Set<String> = ["v1"],
                        stub: RecordDerivationStub) async -> ArchiveVisitDerivation.Derived {
        await ArchiveVisitDerivation.derive(plan: plan, indexedVolumeIds: indexed, dataSource: stub,
                                            indexes: TripPacketIndexes())
    }

    /// **The §5 seam.** A document's contribution flags decide which CHANNEL it feeds.
    @Test("Contribution flags project into the two channels")
    func flagsProjectIntoChannels() async {
        let stub = RecordDerivationStub(
            sources: [lotRecord("v1", "dA", lot: "60 D 1"), lotRecord("v1", "dB", lot: "60 D 1"),
                      lotRecord("v1", "dC", lot: "60 D 1")],
            citations: ["v1/dA": [lotCitation(lot: "60 D 2", norm: "60D2")],
                        "v1/dB": [lotCitation(lot: "60 D 2", norm: "60D2")],
                        "v1/dC": [lotCitation(lot: "60 D 2", norm: "60D2")]])
        let derived = await derive(plan(documents: [seed("v1/dA", refs: false), seed("v1/dB", source: false),
                                                    seed("v1/dC")]), stub: stub)
        #expect(derived.model.targets.first { $0.key == "lot|60D1" }?.drawnFrom.map(\.documentId).sorted()
                == ["dA", "dC"], "the drawn-from channel holds exactly the includeSource documents")
        #expect(derived.model.targets.first { $0.key == "lot|60D2" }?.pointedAt.map(\.documentId).sorted()
                == ["dB", "dC"], "the pointed-at channel holds exactly the includeExternalRefs documents")
        #expect(derived.model.referenceCoverage.documentsScanned == 2,
                "refs are scanned over the refs list only — dA was never scanned")
    }

    /// Until row L175 a plan went by the letters of the ids, so its targets, its packet and its own list read 1, 10, 100, 2.
    @Test("A plan lists its documents by volume, and in a volume by number (row L175)")
    func documentsAreInTheirVolumesOrder() async {
        let given = ["v2/d3", "v1/d10", "v1/d2", "v1/d373a", "v1/d100", "v1/d1", "v1/d373", "v1/d9", "v10/d1", "v1/ch18"]
        let listed = ["v1/ch18", "v1/d1", "v1/d2", "v1/d9", "v1/d10", "v1/d100", "v1/d373", "v1/d373a", "v10/d1", "v2/d3"]
        #expect(DocumentPlace.sorted(given, byKey: \.self) == listed)

        let tuples = given.compactMap(ArchiveVisitDerivation.documentTuple(fromKey:))
        let stub = RecordDerivationStub(
            sources: tuples.map { lotRecord($0.volumeId, $0.documentId, lot: "60 D 1") },
            citations: Dictionary(uniqueKeysWithValues: given.map { ($0, [lotCitation(lot: "60 D 2", norm: "60D2")]) }))
        let derived = await derive(plan(documents: given.map { seed($0) }), indexed: ["v1", "v2", "v10"], stub: stub)
        #expect(derived.model.targets.first { $0.key == "lot|60D1" }?.drawnFrom.map(\.id) == listed, "the documents from a file")
        #expect(derived.model.targets.first { $0.key == "lot|60D2" }?.pointedAt.map { "\($0.volumeId)/\($0.documentId)" } == listed,
                "the documents whose footnotes cite one")
    }

    @Test("The overlay joins stored state, and a key nothing derives is an orphan, kept with its state")
    func overlayJoinsAndKeepsOrphans() async {
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        let derived = await derive(
            plan(tiers: [tier], documents: [seed("v1/d1", refs: false)],
                 targets: [stored("lot|60D1", tier: tier.id, note: "Ask first"),
                           stored("lot|60D1X", included: false),
                           stored("lot|99Z999", tier: tier.id, note: "Kept")]),
            stub: RecordDerivationStub(sources: [lotRecord("v1", "d1", lot: "60 D 1")]))
        #expect(derived.overlay.tiers == [tier])
        #expect(derived.overlay.tierAssignments["lot|60D1"] == tier.id)
        #expect(derived.overlay.notes["lot|60D1"] == "Ask first")
        #expect(derived.overlay.excludedKeys.contains("lot|60D1X"))
        #expect(derived.overlay.storedKeyCount == 3)
        #expect(derived.overlay.orphanKeys == ["lot|60D1X", "lot|99Z999"], "in key order, never deleted")
        #expect(derived.overlay.tierAssignments["lot|99Z999"] == tier.id && derived.overlay.notes["lot|99Z999"] == "Kept",
                "an orphan keeps its tier and note")
    }

    /// FRUS Explorer Light's import fixture stores a target under `decimal|737.00/1-161`, a key of none of the
    /// builder's four forms: it derives as an orphan, its exclusion kept, beside a lot that joins.
    @Test("An imported plan's key of no form the builder mints is an orphan, beside a stored lot that joins")
    func importedPlanDerivesAsItsExportSays() async {
        let first = ArchiveVisitTier(label: "First morning", order: 0)
        let imported = ArchiveVisitPlanExport(
            id: planId, name: "College Park", inquiryText: "The Zapata files", projectIds: [UUID()],
            tiers: [first, ArchiveVisitTier(order: 1)],
            deliverables: ArchiveVisitDeliverables(includeLinks: false, includeCitationCrib: true),
            documents: [ArchiveVisitDocumentExport(id: UUID(), documentKey: "frus1961-63v06/d3", includeSource: true,
                                                   includeExternalRefs: false),
                        ArchiveVisitDocumentExport(id: UUID(), documentKey: "frus1961-63v06/d4", includeSource: false,
                                                   includeExternalRefs: true)],
            targets: [ArchiveVisitTargetExport(id: UUID(), targetKey: "lot|61D21", tierId: first.id, included: true,
                                               userNote: "Box 4"),
                      ArchiveVisitTargetExport(id: UUID(), targetKey: "decimal|737.00/1-161", included: false)])
        let derived = await derive(imported, indexed: ["frus1961-63v06"], stub: RecordDerivationStub(
            sources: [lotRecord("frus1961-63v06", "d3", lot: "61 D 21")]))
        #expect(derived.model.targets.map(\.key) == ["lot|61D21"])
        #expect(derived.overlay.tierAssignments["lot|61D21"] == first.id)
        #expect(derived.overlay.notes["lot|61D21"] == "Box 4")
        #expect(derived.overlay.orphanKeys == ["decimal|737.00/1-161"])
        #expect(derived.overlay.excludedKeys == ["decimal|737.00/1-161"])
        #expect(derived.model.topicSentence.forExport == "The Zapata files")
        #expect(derived.seededDocumentCount == 2 && derived.indexedDocumentCount == 2)
    }

    @Test("A re-spelled key answers for its target under the target's key, and a write finds it there")
    func respelledKeyJoins() async {
        let note = "No. 1259.]"
        let derived = await derive(
            plan(documents: [seed("v1/d1", refs: false)],
                 targets: [stored("r|No . 1259.]", note: "Minted on v58")]),
            stub: RecordDerivationStub(sources: [rawRecord("v1", "d1", note: note)]))
        let key = try? #require(derived.model.targets.first?.key)
        #expect(key == "r|\(note)")
        #expect(derived.overlay.orphanKeys.isEmpty)
        #expect(derived.overlay.notes["r|\(note)"] == "Minted on v58")
        #expect(derived.overlay.storedKeys == ["r|\(note)": "r|No . 1259.]"])
        let row = ArchiveVisitPlanWrites.targetRow(forKey: "r|\(note)", resolvedBy: derived.overlay,
                                                   mintIfMissing: true,
                                                   among: [stored("r|No . 1259.]", note: "Minted on v58")],
                                                   planId: planId)
        #expect(row?.record.targetKey == "r|No . 1259.]", "the write lands on the row minted before the re-index")
    }

    // MARK: A file's mark (L171, the owner's answer 766)

    /// A visit of `notes`, each a volume, a document and its source note, with one row stored on `key`, given a tier and
    /// a note and left out. The notes are the corpus's own.
    private func visit(_ notes: [(volume: String, document: String, text: String)],
                       storing key: String) async -> (ArchiveVisitDerivation.Derived, ArchiveVisitTier) {
        let tier = ArchiveVisitTier(label: "Day one", order: 0)
        let derived = await derive(
            plan(tiers: [tier], documents: notes.map { seed("\($0.volume)/\($0.document)", refs: false) },
                 targets: [stored(key, tier: tier.id, included: false, note: "Ask first")]),
            indexed: Set(notes.map(\.volume)),
            stub: RecordDerivationStub(sources: notes.map { fileRecord($0.volume, $0.document, $0.text) }))
        return (derived, tier)
    }

    /// A row stored on the class 1.1 gave a file's notes answers for the file, however 1.1 had cut the mark: after its
    /// letter (and a plan older than index version 77 has a dash there), after two letters, whole, with the class's own
    /// letter, or with a name run into it.
    @Test("A row stored on a file's class without its mark follows the file's notes (L171)", arguments: [
        ("class|800.51W", "class|800.51W89", "frus1922v01", "d117", "800.51 W 89/—"),
        ("class|800.51-W", "class|800.51W89", "frus1922v01", "d117", "800.51 W 89/—"),
        ("class|824.6363-ST", "class|824.6363St2", "frus1937v05", "d293", "824.6363 ST 2/81"),
        ("class|352.1153", "class|352.1153St2", "frus1927v03", "d680", "352.1153 St 2/–: Telegram"),
        ("class|411.60", "class|411.60D", "frus1932v02", "d110", "411.60 d Finnish Vessels/103"),
        ("class|800.51W89France", "class|800.51W89", "frus1931v02", "d291", "800.51W89France/816"),
    ] as [(String, String, String, String, String)])
    func aRowFollowsItsNotesToTheirFile(stored: String, derived: String, volume: String, document: String,
                                        note: String) async {
        let (visit, tier) = await visit([(volume, document, note)], storing: stored)
        #expect(visit.model.targets.map(\.key) == [derived])
        #expect(visit.overlay.orphanKeys.isEmpty)
        #expect(visit.overlay.tierAssignments == [derived: tier.id])
        #expect(visit.overlay.notes == [derived: "Ask first"])
        #expect(visit.overlay.excludedKeys == [derived])
        #expect(visit.overlay.storedKeys[derived] == stored, "a write lands on the row the reader set")
    }

    /// `462.00R` held four files' notes, and `393.1163` those of several marks. A visit of two of them cannot say which
    /// file the row was set on, so it answers for neither, and is kept with its tier, note and exclusion.
    @Test("A row whose notes went to two files answers for neither, and is kept (L171)")
    func aRowWhoseNotesWentToTwoFilesAnswersForNeither() async {
        for key in ["class|462.00R", "class|462.00-R"] {
            let (visit, tier) = await visit([("frus1920v02", "d279", "462.00 R 294/39: Telegram"),
                                             ("frus1920v02", "d343", "462.00 R 29/254: Telegram")], storing: key)
            #expect(Set(visit.model.targets.map(\.key)) == ["class|462.00R29", "class|462.00R294"])
            #expect(visit.overlay.orphanKeys == [key])
            #expect(visit.overlay.tierAssignments == [key: tier.id])
            #expect(visit.overlay.notes == [key: "Ask first"])
            #expect(visit.overlay.excludedKeys == [key])
        }
        let (dropped, _) = await visit([("frus1940v04", "d947", "393.1163 Am 3/490: Telegram"),
                                        ("frus1940v04", "d1019", "393.1163 Am 33/309: Telegram")],
                                       storing: "class|393.1163")
        #expect(Set(dropped.model.targets.map(\.key)) == ["class|393.1163Am3", "class|393.1163Am33"])
        #expect(dropped.overlay.orphanKeys == ["class|393.1163"])
    }

    /// Where a note of the visit still gives the class the row is on, the row is that file's, and the files the other
    /// notes make start with no choice: `462.00R`, a file of 1945, beside the Reparation Commission's, and `841.857` beside
    /// two ships'.
    @Test("A row stays with its class while a note still gives it (L171)")
    func aRowStaysWithItsClassWhileANoteGivesIt() async {
        for key in ["class|462.00R", "class|462.00-R"] {
            let (visit, tier) = await visit([("frus1945v03", "d466", "462.00R/11–2945: Telegram"),
                                             ("frus1920v02", "d343", "462.00 R 29/254: Telegram")], storing: key)
            #expect(Set(visit.model.targets.map(\.key)) == ["class|462.00R", "class|462.00R29"])
            #expect(visit.overlay.orphanKeys.isEmpty)
            #expect(visit.overlay.tierAssignments == ["class|462.00R": tier.id])
            #expect(visit.overlay.excludedKeys == ["class|462.00R"])
        }
        let (ships, tier) = await visit([("frus1914-20v01", "d425", "841.857/32½"),
                                         ("frus1914-20v01", "d413", "841.857 Ar 1/89a"),
                                         ("frus1914-20v01", "d342", "841.857 L 97/87")], storing: "class|841.857")
        #expect(Set(ships.model.targets.map(\.key)) == ["class|841.857", "class|841.857Ar1", "class|841.857L97"])
        #expect(ships.overlay.tierAssignments == ["class|841.857": tier.id])
        #expect(ships.overlay.notes == ["class|841.857": "Ask first"])
        #expect(ships.overlay.orphanKeys.isEmpty)
    }

    /// The letters alone join nothing: a row on a real class whose documents have left the visit is no other file's, though
    /// the other's key begins with it. `frus1952-54v09p1` prints both `683.84A` and `683.84A322`, neither cut; and the
    /// file of the World War's debts with a country's initials was its own in 1.1.
    @Test("A row's letters alone make it no other file's (L171)", arguments: [
        ("class|683.84A", "class|683.84A322", "frus1952-54v09p1", "d661", "683.84A322/9–1053: Telegram"),
        ("class|800.51W", "class|800.51W89-USSR", "frus1933-39", "d100", "800.51W89 U.S.S.R./57: Telegram"),
    ] as [(String, String, String, String, String)])
    func aRowsLettersAloneMakeItNoOtherFiles(stored: String, derived: String, volume: String, document: String,
                                             note: String) async {
        let (visit, _) = await visit([(volume, document, note)], storing: stored)
        #expect(visit.model.targets.map(\.key) == [derived])
        #expect(visit.overlay.orphanKeys == [stored])
        #expect(visit.overlay.notes == [stored: "Ask first"])
    }

    // MARK: A file's initials (L171, the owner's answer 765)

    /// 1.1 kept `740.0011 EW39/31460½` under the class alone, with the war's other notes. The note is now of the European
    /// War's own file, a target beside the one the reader set the row on, and starts with no choice (the owner's answer 731).
    @Test("A note that gains its file's initials is a target of its own, and the row stays where it was set (L171)")
    func aNoteThatGainsItsInitialsLeavesTheRowWhereItWas() async {
        let (visit, tier) = await visit([("frus1943v03", "d354", "740.0011 Moscow/91: Telegram"),
                                         ("frus1943v03", "d351", "740.0011 EW39/31460½")], storing: "class|740.0011")
        #expect(Set(visit.model.targets.map(\.key)) == ["class|740.0011", "class|740.0011-EW"])
        #expect(visit.overlay.tierAssignments == ["class|740.0011": tier.id])
        #expect(visit.overlay.notes == ["class|740.0011": "Ask first"])
        #expect(visit.overlay.excludedKeys == ["class|740.0011"])
        #expect(visit.overlay.orphanKeys.isEmpty)
    }

    /// The dash that 1.1 left inside these initials, and the one that now stands before them, are not read: the row is the
    /// same file's under either key, with nothing stored again.
    @Test("A row on initials that 1.1 kept in two parts answers for the file (L171)")
    func aRowOnInitialsInTwoPartsAnswersForTheirFile() async {
        let (visit, tier) = await visit([("frus1940v05", "d327", "740.00111A.R.–N.C./5")],
                                        storing: "class|740.00111AR-NC")
        #expect(visit.model.targets.map(\.key) == ["class|740.00111-ARNC"])
        #expect(visit.overlay.tierAssignments == ["class|740.00111-ARNC": tier.id])
        #expect(visit.overlay.orphanKeys.isEmpty)
    }

    @Test("A target several rows answer for shows its own key's row, else the first created, and lists the rest")
    func severalRowsShowOne() async {
        let note = "No. 1259.]"
        let stub = RecordDerivationStub(sources: [rawRecord("v1", "d1", note: note)])
        let own = stored("r|\(note)", included: true, note: "Own", created: day.addingTimeInterval(60))
        let respelled = stored("r|No . 1259.]", included: false, note: "Older", created: day)
        let both = await derive(plan(documents: [seed("v1/d1", refs: false)], targets: [respelled, own]),
                                stub: stub)
        #expect(both.overlay.notes["r|\(note)"] == "Own", "the target's own key's row is shown")
        #expect(both.overlay.superseded["r|No . 1259.]"]
                == ArchiveVisitOverlay.Superseded(targetKey: "r|\(note)", excluded: true))
        #expect(both.overlay.notes["r|No . 1259.]"] == "Older", "a superseded row keeps its note under its own key")
        #expect(!both.overlay.excludedKeys.contains("r|\(note)"), "its exclusion is not applied to the target")

        let later = stored("r|No .1259.]", note: "Later", created: day.addingTimeInterval(120))
        let respelledOnly = await derive(plan(documents: [seed("v1/d1", refs: false)], targets: [later, respelled]),
                                         stub: stub)
        #expect(respelledOnly.overlay.storedKeys["r|\(note)"] == "r|No . 1259.]", "the first created is shown")
        #expect(respelledOnly.overlay.superseded.keys.sorted() == ["r|No .1259.]"])
    }

    @Test("The overlay alone, over a model already derived, is the derivation's")
    func overlayOverAModelIsTheDerivations() async {
        let current = plan(documents: [seed("v1/d1", refs: false)],
                           targets: [stored("lot|60D1", note: "Ask"), stored("lot|1Z1")])
        let derived = await derive(current, stub: RecordDerivationStub(sources: [lotRecord("v1", "d1", lot: "60 D 1")]))
        #expect(ArchiveVisitDerivation.overlay(for: current, over: derived.model) == derived.overlay)
    }

    @Test("The plan's inquiry text becomes the edited topic sentence, and a blank one leaves the placeholder")
    func inquiryTextBecomesTheTopic() async {
        let written = await derive(plan(inquiry: "The airlift's supply arithmetic.", documents: [seed("v1/d1")]),
                                   indexed: [], stub: RecordDerivationStub())
        #expect(written.model.topicSentence.forExport == "The airlift's supply arithmetic.")
        let blank = await derive(plan(inquiry: " \n ", documents: [seed("v1/d1")]), indexed: [],
                                 stub: RecordDerivationStub())
        #expect(blank.model.topicSentence.forExport == TripPacketTopicSentence.placeholder)
    }

    @Test("Seed coverage counts rows by indexed volume")
    func seedCoverageCountsByVolume() async {
        let derived = await derive(plan(documents: [seed("v1/d1"), seed("v2/d1"), seed("v2/d2")]), indexed: ["v2"],
                                   stub: RecordDerivationStub())
        #expect(derived.seededDocumentCount == 3)
        #expect(derived.indexedDocumentCount == 2, "coverage is by VOLUME membership — the WorkingCorpusResolver rule")
    }

    @Test("documentTuple parses composite keys and refuses malformed ones; a seed's volume is its key's first part")
    func keysParse() {
        let tuple = ArchiveVisitDerivation.documentTuple(fromKey: "frus1948v02/d3")
        #expect(tuple?.volumeId == "frus1948v02" && tuple?.documentId == "d3")
        #expect(ArchiveVisitDerivation.documentTuple(fromKey: "nokey") == nil)
        #expect(ArchiveVisitDerivation.documentTuple(fromKey: "/d3") == nil)
        #expect(ArchiveVisitDerivation.documentTuple(fromKey: "v1/") == nil)
        #expect(ArchiveVisitDerivation.volumeId(ofSeedKey: "frus1948v02/d3") == "frus1948v02")
    }

    @Test("The input signature counts the rows the derivation reads, and the seeds' indexed volumes alone")
    func inputSignatureOverRecords() {
        let tier = ArchiveVisitTier(label: "T", order: 0)
        let current = plan(inquiry: "Q", tiers: [tier], documents: [seed("v1/d1"), seed("v1/d1"), seed("v2/d1")],
                           targets: [stored("lot|1", tier: tier.id)])
        let signature = ArchiveVisitDerivation.inputSignature(plan: current, indexedVolumeIds: ["v1", "v9"])
        #expect(signature.seeds == [.init(documentKey: "v1/d1", includeSource: true, includeExternalRefs: true): 2,
                                    .init(documentKey: "v2/d1", includeSource: true, includeExternalRefs: true): 1],
                "two rows of one seed are counted, not merged")
        #expect(signature.indexedSeedVolumes == ["v1"], "an indexed volume no seed is in is not read")
        #expect(signature.inquiryText == "Q" && signature.tiers == [tier])
        #expect(signature.targets.count == 1)

        var renamed = current
        renamed.name = "Another name"
        #expect(ArchiveVisitDerivation.inputSignature(plan: renamed, indexedVolumeIds: ["v1"])
                == ArchiveVisitDerivation.inputSignature(plan: current, indexedVolumeIds: ["v1"]),
                "the derivation never reads the name")
        var flagged = current
        flagged.documents[2].includeExternalRefs = false
        #expect(ArchiveVisitDerivation.inputSignature(plan: flagged, indexedVolumeIds: ["v1"])
                != ArchiveVisitDerivation.inputSignature(plan: current, indexedVolumeIds: ["v1"]))
        var noted = current
        noted.targets[0].userNote = "N"
        #expect(ArchiveVisitDerivation.inputSignature(plan: noted, indexedVolumeIds: ["v1"])
                != ArchiveVisitDerivation.inputSignature(plan: current, indexedVolumeIds: ["v1"]))
    }
}
