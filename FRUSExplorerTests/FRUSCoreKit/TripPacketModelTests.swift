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
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
import SwiftData
@testable import FRUSExplorer
#endif

// MARK: - RepositoryFactTableTests

/// Pins D7's per-fact verification and the empty-table-that-still-builds shape.
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-1
///   1.1 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit's suites with the packet,
///          so the package runs it too
@Suite("Repository fact table (#830 T-1)")
struct RepositoryFactTableTests {

    /// **The constraint the whole T-0 gate rests on**, now at its second state.
    ///
    /// At T-1 this asserted the table was EMPTY, and said: "if the owner has now confirmed some,
    /// this test changes deliberately, in the same commit." That happened on 2026-08-22 — the NACP
    /// address and inquiry email were confirmed — so this now pins exactly what is confirmed and
    /// exactly what is not, which is the stronger claim.
    @Test("Only owner-confirmed facts are printable, and the rest stay dark")
    func onlyConfirmedFactsArePrintable() throws {
        let row = try #require(
            RepositoryFactTable.current.row(for: ResearchFacilityResolver.collegePark))
        #expect(row.address.printable?.contains("8601 Adelphi Road") == true, """
            The NACP address is confirmed (2026-08-22) and must print — A2's one-address rule is \
            the inquiry mechanic and a generated draft needs a recipient.
            """)
        #expect(row.inquiryEmail.printable == "Archives2reference@nara.gov")
        #expect(row.appointmentPolicy.printable == nil, """
            The appointment policy printed. A1 distinguishes DC-area rooms from other facilities, \
            and which applies is per-row policy the owner has NOT confirmed — so the packet must \
            ask the researcher to check rather than assert.
            """)
    }

    /// A library row now exists — and carries **only** a link.
    ///
    /// This test used to assert the libraries were absent entirely, which was true while the table
    /// was empty and became false the moment the ten rows landed. The premise was never the point:
    /// D2/D11's actual guarantee is that no unconfirmed institutional fact prints, and that survives
    /// the rows arriving. So it now pins the guarantee rather than the emptiness — a row may hold a
    /// stamped URL, and its address, email and appointment policy must all stay dark.
    @Test("A library row carries a stamped link and no unconfirmed prose")
    func librariesCarryLinksOnly() {
        for library in ["Truman Library", "Kennedy Library", "Johnson Library"] {
            guard let row = RepositoryFactTable.current.row(for: library) else {
                Issue.record("\(library) is cited by the corpus but has no curated row")
                continue
            }
            #expect(row.address.printable == nil, """
                \(library) would print an address nobody confirmed. D11 reduced the library chapter \
                to a confirm-before-you-travel prompt precisely because the packet cannot name a \
                series or a NAID at collection grain — an address here would imply it could.
                """)
            #expect(row.inquiryEmail.printable == nil)
            #expect(row.appointmentPolicy.printable == nil)
            #expect(row.links.allSatisfy { $0.isPrintable }, "an unstamped link would not print")
            #expect(row.hasAnythingToPrint, "a row that renders nothing should not be in the table")
        }
    }

    /// An unverified fact is omitted, never printed undated.
    @Test("An unverified fact refuses to be printed")
    func unverifiedFactsAreOmitted() {
        let unverified = VerifiedFact.unverified("8601 Adelphi Road, College Park, MD")
        #expect(unverified.printable == nil, """
            An unverified address was printable. D7: omitted, never greyed or marked provisional — \
            a plausible-looking address with a caveat beside it is more dangerous than a gap, \
            because the caveat is the part people skim.
            """)
        let verified = VerifiedFact(value: "8601 Adelphi Road", verifiedDate: Date())
        #expect(verified.printable == "8601 Adelphi Road")
    }

    /// A row with nothing verified renders nothing — the normal state at T-1, not a bug.
    @Test("A row with no verified facts prints nothing")
    func fullyUnverifiedRowPrintsNothing() {
        let row = RepositoryFactRow(
            id: "truman library", displayName: "Truman Library",
            address: .unverified("x"), inquiryEmail: .unverified("y"),
            appointmentPolicy: .unverified("z"),
            links: [RepositoryLink(url: "https://example.org", label: "Finding aid", verifiedDate: nil)])
        #expect(!row.hasAnythingToPrint)
    }

    /// One confirmed fact lights up one line — D7's incrementality, which is what lets the gate
    /// proceed fact by fact instead of waiting on one sitting.
    @Test("Confirming one fact lights up that fact alone")
    func confirmationIsIncremental() {
        let row = RepositoryFactRow(
            id: "truman library", displayName: "Truman Library",
            address: VerifiedFact(value: "500 W US Hwy 24", verifiedDate: Date()),
            inquiryEmail: .unverified("truman.library@nara.gov"),
            appointmentPolicy: .unverified("required"),
            links: [])
        #expect(row.hasAnythingToPrint)
        #expect(row.address.printable != nil)
        #expect(row.inquiryEmail.printable == nil, "an unconfirmed sibling must stay dark")
        #expect(row.appointmentPolicy.printable == nil)
    }

    /// D12: a link with no stamp is an unverified fact like any other, and an old stamp hedges the
    /// sentence rather than withholding the link.
    @Test("Link staleness degrades the sentence, never the build")
    func linkStalenessDegrades() {
        let never = RepositoryLink(url: "https://a", label: "l", verifiedDate: nil)
        #expect(!never.isPrintable)
        #expect(never.isStale(), "a link never checked is stale by definition")

        let now = Date()
        let fresh = RepositoryLink(url: "https://b", label: "l", verifiedDate: now)
        #expect(fresh.isPrintable)
        #expect(!fresh.isStale(asOf: now))

        let old = RepositoryLink(url: "https://c", label: "l",
                                 verifiedDate: now.addingTimeInterval(-400 * 24 * 60 * 60))
        #expect(old.isPrintable, """
            A stale link stopped being printable. D12: staleness degrades the SENTENCE around a \
            link, never the build — withholding it would hide the one fact class a researcher can \
            check themselves.
            """)
        #expect(old.isStale(asOf: now))
    }
}

// MARK: - TripPacketModelTests

/// Pins the assembled packet (#830 T-1; targets since Archive Visits Phase 1).
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-1
///   2.0 — Archive Visits Phase 1: the checklist and advance-notice suites left with their
///          chapters; new coverage for target assembly (channel merge under one claim-free
///          key, form detection from the builder's key prefixes, the claimant-aware
///          restriction rule, and the pre-1946 flag)
///   2.1 — 2026-09-25: #1459 — a curated library heads its own chapter and sorts by its name;
///          review, round 1: `build` is driven with an injected table on both channels
///   2.2 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit's suites with the packet,
///          so the package runs it too but for the static seed rule's test over SwiftData entries,
///          and the rule over values has a test of its own
@Suite("Trip packet model (#830 T-1)")
struct TripPacketModelTests {

    private func group(_ key: String, category: SourceProvenanceCategory?, repository: String?,
                       naId: String? = nil, count: Int = 1, lotAsPrinted: String? = nil)
        -> (key: String, label: String, category: SourceProvenanceCategory?,
            repository: String?, lotAsPrinted: String?, resolution: ArchivalResolution?,
            documents: [TripPacketModel.Group.DocumentRef]) {
        (key: key, label: key, category: category, repository: repository,
         lotAsPrinted: lotAsPrinted,
         resolution: naId.map { naId in
             ArchivalResolution(naId: naId,
                                catalogURL: "https://catalog.archives.gov/id/\(naId)",
                                title: "Series \(naId)", recordGroup: "59", matchType: "lot",
                                hmsMlrEntryNumbers: nil, levelOfDescription: "series",
                                seriesNaId: nil, seriesTitle: nil,
                                seriesHmsMlrEntryNumbers: nil)
         },
         documents: TripPacketExporterTests.refs(count))
    }

    /// A library group heads its own chapter under its curated row's name (#1459, changed
    /// deliberately). This was "A library group builds, cannot head a chapter…": a library resolved
    /// to `unknown` and was reported as needing confirmation. The owner's decision of 2026-09-25 is
    /// that a presidential library is a repository, so the same group now heads a chapter — and a
    /// group with NO curated row is still reported, which the second half pins.
    @Test("A library group heads its own chapter; a group no repository serves is reported")
    func libraryGroupHeadsItsOwnChapter() throws {
        let model = TripPacketModel.build(
            groups: [group("truman", category: .presidentialLibrary, repository: "Truman Library"),
                     group("pro", category: .foreignArchive, repository: nil)],
            documentYears: [1948], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        let truman = try #require(model.groups.first { $0.id == "truman" })
        #expect(truman.facility == .curated(repository: "Harry S. Truman Presidential Library"))
        #expect(truman.canHeadChapter, """
            A library with a curated row could not head a chapter — the packet would call it \
            unplaceable while the editor files it under the library (#1459).
            """)
        // The group still reaches ITS row, and only its own. Since #1459 no surface prints from
        // `facts` — a chapter finds its links by its heading (`row(forHeading:)`) — but it is the
        // row the resolver folded the citation onto, so it must be the row the heading names.
        #expect(truman.facts?.id == "Truman Library")
        // D16's full pairing (D21 discharged): the visit-planning page AND the finding aids,
        // separately labelled — never merged into one "more information" link.
        #expect(truman.facts?.links.map(\.label) == ["Plan a research visit",
                                                    "Finding aids for the library's holdings"])
        #expect(model.needingConfirmation.map(\.id) == ["pro"], """
            A group no repository serves must be REPORTED — it is exactly what the reader has to \
            ring ahead about — and only that group: the library is placed.
            """)
    }

    /// `build` resolves BOTH channels' facilities through the table it is given, so a target's
    /// heading and its `facts` come from one row (#1459 review, round 1).
    ///
    /// Every other test builds against the shipping table, which is also the resolver's own
    /// default — so a `build` that stopped passing `table:` on to the resolver left them all
    /// green while the heading and the `facts` came from two tables. The row here is the shipping
    /// Truman row's spelling under a display name no shipping row carries, so only the injected
    /// table can produce it: a drawn-from group and a pointed-at reference each must.
    @Test("build resolves both channels through the injected table")
    func buildResolvesThroughTheInjectedTable() throws {
        let injected = RepositoryFactRow(
            id: "Truman Library", displayName: "Truman Library (injected)",
            address: .unverified(""), inquiryEmail: .unverified(""),
            appointmentPolicy: .unverified(""), links: [])
        let model = TripPacketModel.build(
            groups: [group("truman", category: .presidentialLibrary, repository: "Truman Library")],
            documentYears: [1948], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, table: RepositoryFactTable(rows: [injected]),
            facts: { _ in nil },
            references: [(key: "coll|Truman Library|PSF", form: .collection,
                          label: "Truman Library, PSF", repository: "Truman Library",
                          lotAsPrinted: nil,
                          seedings: [.init(volumeId: "frus1948v05", documentId: "d3", noteOrdinal: 1,
                                           citation: "FRUS 1948 V, Document 3.",
                                           footnoteLabel: "1",
                                           rawText: "Truman Library, PSF, Berlin.",
                                           inherited: false)])],
            claimants: { _ in nil })
        for (key, channel) in [("truman", "drawn-from group"),
                               ("coll|Truman Library|PSF", "pointed-at reference")] {
            let target = try #require(model.targets.first { $0.key == key }, "no \(channel)")
            #expect(target.facility == .curated(repository: "Truman Library (injected)"), """
                The \(channel) resolved to \(target.facility) — not through the injected table, \
                while its `facts` came from it.
                """)
            #expect(target.facts?.displayName == "Truman Library (injected)")
        }
    }

    /// Groups sort by how much of the reading they carry.
    @Test("Groups sort most-cited first")
    func groupsSortByReach() {
        let model = TripPacketModel.build(
            groups: [group("a", category: .centralDecimalFile, repository: nil, count: 3),
                     group("b", category: .centralDecimalFile, repository: nil, count: 40),
                     group("c", category: .centralDecimalFile, repository: nil, count: 12)],
            documentYears: [], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil })
        #expect(model.groups.map(\.id) == ["b", "c", "a"])
    }

    /// D8: the exporter reads the EDITED value, never the stored research question.
    @Test("The topic sentence prefers the edit, then the seed, then an instruction")
    func topicSentencePrefersTheEdit() {
        var sentence = TripPacketTopicSentence.seeded(from: "Why did Kennan write the Long Telegram?")
        #expect(sentence.forExport == "Why did Kennan write the Long Telegram?")
        #expect(!sentence.needsAttention)

        sentence.edited = "US policy toward the Soviet Union, 1946-1947"
        #expect(sentence.forExport == "US policy toward the Soviet Union, 1946-1947", """
            The export used the stored research question over the researcher's edit. The stored \
            value is an internal note; the export is an email to NARA staff.
            """)

        let empty = TripPacketTopicSentence.seeded(from: nil)
        #expect(empty.forExport == TripPacketTopicSentence.placeholder)
        #expect(empty.needsAttention, """
            A project with no research question must get the placeholder and be flagged — an \
            inquiry with a blank topic is the one thing A3 says never to send.
            """)
        #expect(TripPacketTopicSentence.seeded(from: "   ").forExport == TripPacketTopicSentence.placeholder,
                "whitespace is not a topic")
    }

    /// The triage reaches the assembled model, and a resolved series' facility is NARA's own.
    @Test("Triage assembles into the packet")
    func triageAssembles() {
        let model = TripPacketModel.build(
            groups: [group("s", category: .lotFile, repository: nil, naId: "123", count: 5)],
            documentYears: [1948, 1972], unresolvedLotCount: 4, unresolvedDocumentCount: 9,
            researchQuestion: nil,
            facts: { _ in SeriesFactsIndex.Facts(
                accessStatus: "Restricted - Fully", accessRestrictions: ["FOIA (b)(1) National Security"],
                useStatus: nil, useRestrictions: [], extent: nil,
                referenceUnit: "National Archives at College Park - Textual Reference",
                findingAids: [], years: nil) },
            claimants: { _ in nil })
        #expect(model.triage.rows.first?.severity == .fully)
        #expect(model.triage.unresolvedDocumentCount == 9)
        #expect(model.groups[0].facility == .derived(facility: "National Archives at College Park"))
    }

    // MARK: - Target assembly (Archive Visits Phase 1)

    /// Both channels land under one claim-free key: a unit drawn from AND pointed at becomes
    /// ONE target with the two claims itemized inside it, never merged into one count.
    @Test("A unit cited in both channels becomes one target with claims kept apart")
    func channelsMergeUnderOneKey() {
        let seeding = TripPacketModel.RefSeeding(
            volumeId: "v9", documentId: "d9", noteOrdinal: 2, citation: "FRUS 1950 I, Document 9",
            footnoteLabel: "2", rawText: "Not printed. (Lot 62 D 1, CF 1)", inherited: false)
        let model = TripPacketModel.build(
            groups: [group("lot|62D1", category: .lotFile, repository: nil, naId: "123",
                           count: 3, lotAsPrinted: "62 D 1")],
            documentYears: [1950], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil },
            references: [(key: "lot|62D1", form: .lotFile, label: "Lot 62 D 1",
                          repository: nil, lotAsPrinted: "62 D 1", seedings: [seeding])],
            claimants: { _ in nil })
        #expect(model.targets.count == 1, "the shared key must merge, not duplicate")
        let target = model.targets[0]
        #expect(target.drawnFrom.count == 3)
        #expect(target.pointedAt == [seeding])
        #expect(target.form == .lotFile)
    }

    /// A pointed-at-only unit mints its own target — the "beyond FRUS" case the channel
    /// exists for — with an empty drawn-from list, never a fabricated one.
    @Test("A pointed-at-only unit mints a target of its own")
    func pointedAtOnlyMintsTarget() {
        let seeding = TripPacketModel.RefSeeding(
            volumeId: "v9", documentId: "d9", noteOrdinal: 1, citation: "FRUS 1950 I, Document 9",
            footnoteLabel: "1", rawText: "Truman Library, PSF, not printed.", inherited: false)
        let model = TripPacketModel.build(
            groups: [], documentYears: [], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil },
            references: [(key: "coll|Truman Library|PSF", form: .collection,
                          label: "Truman Library, PSF", repository: "Truman Library",
                          lotAsPrinted: nil, seedings: [seeding])],
            claimants: { _ in nil })
        #expect(model.targets.count == 1)
        #expect(model.targets[0].drawnFrom.isEmpty)
        #expect(model.targets[0].pointedAt == [seeding])
        #expect(model.targets[0].form == .collection)
        #expect(model.targets[0].facts?.id == "Truman Library", """
            A pointed-at library target must reach its curated row the same way a drawn-from \
            group does — D11's ask needs the link beside it.
            """)
    }

    /// The claimant-aware restriction rule (§3a): worst COVERED status with its series named
    /// and the unmeasured counted; divided-with-nothing-measured is a line of its own; a lot
    /// with one claimant and no measurement gets silence, not a guess.
    @Test("The restriction line states the worst covered status at claimant grain")
    func restrictionRuleIsClaimantAware() {
        let claimants: [LotClaimant] = [
            LotClaimant(naId: "1", title: "Open Series", recordGroup: "59",
                        hmsMlrEntryNumbers: nil, dateRange: nil, evidence: "controlNumber"),
            LotClaimant(naId: "2", title: "Closed Series", recordGroup: "59",
                        hmsMlrEntryNumbers: nil, dateRange: nil, evidence: "controlNumber"),
            LotClaimant(naId: "3", title: "Unmeasured Series", recordGroup: "59",
                        hmsMlrEntryNumbers: nil, dateRange: nil, evidence: "controlNumber"),
        ]
        let facts: (String) -> SeriesFactsIndex.Facts? = { naId in
            let status = ["1": "Unrestricted", "2": "Restricted - Fully"][naId]
            return status.map { SeriesFactsIndex.Facts(
                accessStatus: $0, accessRestrictions: [], useStatus: nil, useRestrictions: [],
                extent: nil, referenceUnit: nil, findingAids: [], years: nil) }
        }
        let divided = TripPacketModel.restriction(
            resolution: nil, lotAsPrinted: "60 D 1",
            facts: facts, claimants: { _ in claimants })
        #expect(divided?.worstCoveredStatus == "Restricted - Fully",
                "the worst MEASURED status leads, whatever order the claimants arrive in")
        #expect(divided?.claimantSeriesTitle == "Closed Series",
                "the status must name the series it belongs to — it is not the lot's status")
        #expect(divided?.claimantCount == 3)
        #expect(divided?.unmeasuredClaimantCount == 1)
        #expect(divided?.isDivided == true)

        let nothingMeasured = TripPacketModel.restriction(
            resolution: nil, lotAsPrinted: "60 D 2",
            facts: { _ in nil }, claimants: { _ in Array(claimants.prefix(2)) })
        #expect(nothingMeasured?.worstCoveredStatus == "", """
            A divided lot with nothing measured is itself worth a line — "several series, \
            none measured" is the question the inquiry carries.
            """)
        #expect(nothingMeasured?.worstSeverity == .unknown)

        let single = TripPacketModel.restriction(
            resolution: nil, lotAsPrinted: "60 D 3",
            facts: { _ in nil }, claimants: { _ in [claimants[2]] })
        #expect(single == nil, "one claimant, nothing measured: silence beats a guess")
    }

    /// Targets sort facility-first, label-second — stable and deterministic, since Phase 1
    /// has no user tiers yet. Since #1459 a curated library is a facility like any other, so it
    /// sorts by its name ("Harry S. Truman…" before "National Archives…"), and only a target no
    /// repository serves sorts last.
    @Test("Targets sort by facility, then label")
    func targetsSortByFacilityThenLabel() {
        let model = TripPacketModel.build(
            groups: [
                group("pro", category: .foreignArchive, repository: nil),
                group("truman", category: .presidentialLibrary, repository: "Truman Library"),
                group("lot|b", category: .lotFile, repository: nil),
                group("lot|a", category: .lotFile, repository: nil),
            ],
            documentYears: [], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        #expect(model.targets.map(\.key) == ["truman", "lot|a", "lot|b", "pro"], """
            The library sorts under its own name, the lots by label under their shared facility, \
            and the target no repository serves last (no facility heading).
            """)
    }

    /// The pre-1946 flag: set only when every KNOWN year predates 1946 and at least one is
    /// known — the coverage report's licence for the filing-practice sentence.
    @Test("seededSpanPredates1946 requires known, uniformly pre-1946 years")
    func preWarFlagRules() {
        func build(_ years: [Int?]) -> Bool {
            TripPacketModel.build(
                groups: [], documentYears: years, unresolvedLotCount: 0,
                unresolvedDocumentCount: 0, researchQuestion: nil,
                facts: { _ in nil }, claimants: { _ in nil }).seededSpanPredates1946
        }
        #expect(build([1914, 1915, nil]))
        #expect(!build([1914, 1948]), "one post-war year defeats the claim")
        #expect(!build([nil, nil]), "no known year is no evidence of a pre-war span")
        #expect(!build([]))
    }

    // MARK: - The collection seed rule (Archive Visits Phase 0)

    #if !SWIFT_PACKAGE // the app's `CollectionEntry` is a SwiftData model; the rule over values is below
    /// `TripPacketSeed.staticSeedDocuments` is the one place the three collection surfaces
    /// derive a packet's reading list, so its rules are pinned here: excerpts count as the
    /// documents they quote, duplicates collapse first-occurrence-wins, order is `sortOrder`,
    /// and non-document kinds contribute nothing.
    @Test("The static seed takes documents and excerpts, deduplicated, in sort order")
    @MainActor
    func staticSeedRule() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Seed fixture")
        context.insert(collection)

        // Deliberately out of creation order so sortOrder is the only thing that can produce
        // the expected sequence.
        let excerpt = CollectionEntry(collectionId: collection.id, documentId: "d2",
                                      volumeId: "v1", sortOrder: 0)
        excerpt.entryKind = .excerpt
        let doc = CollectionEntry(collectionId: collection.id, documentId: "d1",
                                  volumeId: "v1", sortOrder: 1)
        let duplicate = CollectionEntry(collectionId: collection.id, documentId: "d2",
                                        volumeId: "v1", sortOrder: 2)
        let heading = CollectionEntry(collectionId: collection.id, documentId: "",
                                      volumeId: "", sortOrder: 3)
        heading.entryKind = .heading
        let emptyExcerpt = CollectionEntry(collectionId: collection.id, documentId: "",
                                           volumeId: "", sortOrder: 4)
        emptyExcerpt.entryKind = .excerpt
        for e in [doc, excerpt, duplicate, heading, emptyExcerpt] { context.insert(e) }
        try context.save()

        let seeded = TripPacketSeed.staticSeedDocuments(
            from: [doc, excerpt, duplicate, heading, emptyExcerpt])
        #expect(seeded.map(\.documentId) == ["d2", "d1"], """
            Expected the excerpt's document first (sortOrder 0), the document second, the \
            duplicate collapsed, and the heading and id-less excerpt contributing nothing — \
            got \(seeded).
            """)
        #expect(seeded.map(\.volumeId) == ["v1", "v1"])
    }
    #endif

    /// The same rule over a collection's entries as values, the form a host passes: the app's test above
    /// reaches it through the app's overload over `CollectionEntry`.
    @Test("The static seed over values takes documents and excerpts, deduplicated, in sort order")
    func staticSeedRuleOverValues() {
        let seeded = TripPacketSeed.staticSeedDocuments(from: [
            (kind: .document, volumeId: "v1", documentId: "d1", sortOrder: 1),
            (kind: .excerpt, volumeId: "v1", documentId: "d2", sortOrder: 0),
            (kind: .document, volumeId: "v1", documentId: "d2", sortOrder: 2),
            (kind: .heading, volumeId: "", documentId: "", sortOrder: 3),
            (kind: .excerpt, volumeId: "", documentId: "", sortOrder: 4),
            (kind: .prose, volumeId: "v2", documentId: "d9", sortOrder: 5),
            (kind: .document, volumeId: "v2", documentId: "", sortOrder: 6),
            (kind: .excerpt, volumeId: "", documentId: "d7", sortOrder: 7),
        ])
        #expect(seeded.map { "\($0.volumeId)/\($0.documentId)" } == ["v1/d2", "v1/d1"], """
            Expected the excerpt's document first (sortOrder 0), the document second, the duplicate \
            collapsed, and the heading, the id-less entries and the prose block contributing nothing — \
            got \(seeded).
            """)
    }
}

// MARK: - ArchiveVisitRepositoryCountTests

/// Pins #1458: the plan editor's summary, the Archives Visits list row, and the sections the
/// editor draws count repositories by ONE rule, and a presidential library is one of them.
///
/// The Mac by-eye check of 2026-09-25 found "6 targets across 1 repository." above three
/// repository sections — College Park, and the Eisenhower and Kennedy libraries — because the
/// summary counted `facility.chapterHeading`, which was nil for every library, while the sections
/// fell back to the library's curated name. The fixture is that plan's shape, driven through
/// `TripPacketModel.build` rather than a hand-made target list, so the resolver decides.
///
/// Version history:
///   1.0 — 2026-09-25: #1458
///   1.1 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit's suites with the packet,
///          so the package runs it too
///   1.2 — 2026-12-23 (row L175): the Department of State's group, and a plan with no target at a repository
@Suite("Archives Visit repository counts (#1458)")
struct ArchiveVisitRepositoryCountTests {

    /// The three repositories the fixture's targets resolve to, in the model's facility order.
    static let fixtureRepositories = [
        "Dwight D. Eisenhower Presidential Library",
        "John F. Kennedy Presidential Library",
        ResearchFacilityResolver.collegePark,
    ]

    /// The summary counts exactly the repository sections the Targets list draws.
    @Test("The editor's summary counts every repository section the list draws")
    func summaryCountsTheSectionsDrawn() {
        let model = TripPacketExporterTests.libraryPlan()
        let sections = ArchiveVisitCounts.sectionHeadings(of: model.targets)
        #expect(sections == Self.fixtureRepositories, "sections drawn: \(sections)")
        let repositorySections = sections.filter { $0 != ArchiveVisitCounts.unplacedSectionHeading }
        #expect(ArchiveVisitCounts.repositoryCount(of: model) == repositorySections.count, """
            The summary counts \(ArchiveVisitCounts.repositoryCount(of: model)) repositories \
            above \(repositorySections.count) repository sections: \(repositorySections).
            """)
        #expect(ArchiveVisitCounts.editorSummary(of: model) == "6 targets across 3 repositories.")
    }

    /// The list row reads the same count, through the same function.
    @Test("The Archives Visits list row counts the same repositories")
    func listRowMatchesTheEditor() {
        let model = TripPacketExporterTests.libraryPlan()
        #expect(ArchiveVisitCounts.listSummary(of: model) == "6 targets · 3 repositories")
    }

    /// A target no repository serves draws the "Confirm before you travel" section, last, and is
    /// not counted as a repository.
    @Test("The unplaced group is a section but never a repository")
    func unplacedGroupIsNotARepository() throws {
        let model = TripPacketExporterTests.libraryPlan(withForeignArchive: true)
        let sections = ArchiveVisitCounts.sectionHeadings(of: model.targets)
        #expect(sections == Self.fixtureRepositories + [ArchiveVisitCounts.unplacedSectionHeading],
                "sections drawn: \(sections)")
        #expect(model.repositoryNames == Self.fixtureRepositories, """
            The foreign-archive target contributed a repository: \(model.repositoryNames).
            """)
        #expect(ArchiveVisitCounts.editorSummary(of: model) == "7 targets across 3 repositories.")
        let foreign = try #require(model.targets.first { $0.category == .foreignArchive })
        #expect(ArchiveVisitCounts.sectionHeading(for: foreign)
                == ArchiveVisitCounts.unplacedSectionHeading)
    }

    /// What the Department of State still holds is a section of the plan too, between the repositories and what nothing places, in
    /// the order the model lists its targets, and never counted as a repository.
    @Test("The Department of State's group is a section but never a repository")
    func departmentGroupIsNotARepository() {
        let model = TripPacketExporterTests.departmentPlan(withForeignArchive: true)
        #expect(ArchiveVisitCounts.sectionHeadings(of: model.targets)
                == [ResearchFacilityResolver.collegePark, "Still at the Department of State", "Confirm before you travel"])
        #expect(model.targets.map(ArchiveVisitCounts.sectionHeading(for:))
                == [ResearchFacilityResolver.collegePark, "Still at the Department of State", "Still at the Department of State",
                    "Confirm before you travel"], "the targets' own order is the sections'")
        #expect(ArchiveVisitCounts.editorSummary(of: model) == "4 targets across 1 repository.")
        #expect(ArchiveVisitCounts.stateDepartmentSectionHeading == TripPacketExporter.stateDepartmentHeading)
        #expect(ArchiveVisitCounts.stateDepartmentSectionNote == TripPacketExporter.stateDepartmentNote,
                "the plan and its packet say one thing")
    }

    /// And so are the Central Intelligence Agency's records, after the Department's (row L182, the owner's answer 950).
    @Test("The Central Intelligence Agency's group is a section but never a repository")
    func intelligenceGroupIsNotARepository() {
        let model = TripPacketExporterTests.intelligencePlan()
        #expect(ArchiveVisitCounts.sectionHeadings(of: model.targets)
                == [ResearchFacilityResolver.collegePark, "Still at the Department of State", "At the Central Intelligence Agency", "Confirm before you travel"])
        #expect(model.targets.map(ArchiveVisitCounts.sectionHeading(for:))
                == [ResearchFacilityResolver.collegePark, "Still at the Department of State", "At the Central Intelligence Agency",
                    "At the Central Intelligence Agency", "Confirm before you travel"], "the targets' own order is the sections'")
        #expect(ArchiveVisitCounts.editorSummary(of: model) == "5 targets across 1 repository.")
        #expect(model.needingConfirmation.map(\.id) == ["r|Quai d'Orsay"], "\(model.needingConfirmation.map(\.id))")
        #expect(ArchiveVisitCounts.intelligenceSectionHeading == TripPacketExporter.intelligenceHeading)
        #expect(ArchiveVisitCounts.intelligenceSectionNote == TripPacketExporter.intelligenceNote, "the plan and its packet say one thing")
        #expect(ArchiveVisitCounts.sectionNote(under: ArchiveVisitCounts.intelligenceSectionHeading) == ArchiveVisitCounts.intelligenceSectionNote)
        #expect(ArchiveVisitCounts.sectionNote(under: ArchiveVisitCounts.stateDepartmentSectionHeading) == ArchiveVisitCounts.stateDepartmentSectionNote)
        #expect(ArchiveVisitCounts.sectionNote(under: ResearchFacilityResolver.collegePark) == nil && ArchiveVisitCounts.sectionNote(under: ArchiveVisitCounts.unplacedSectionHeading) == nil)
    }

    /// With no target at a repository, the summary said "3 targets across 0 repositories."
    @Test("A plan with no target at a repository says so", arguments: [
        (1, "The one target isn’t placed at a repository.", "1 target"),
        (2, "Neither of the 2 targets is placed at a repository.", "2 targets"),
        (3, "None of the 3 targets is placed at a repository.", "3 targets"),
        (1_204, "None of the 1,204 targets is placed at a repository.", "1,204 targets"),
    ])
    func noTargetAtARepository(_ count: Int, _ editor: String, _ list: String) {
        let model = TripPacketModel.build(
            groups: (0..<count).map {
                (key: "r|\($0)", label: "A foreign archive \($0)", category: .foreignArchive, repository: nil, lotAsPrinted: nil,
                 resolution: nil, documents: TripPacketExporterTests.refs(1, volume: "frus1958-60v0\($0)"))
            },
            documentYears: [1959], unresolvedLotCount: 0, unresolvedDocumentCount: 0, researchQuestion: nil, facts: { _ in nil },
            claimants: { _ in nil })
        #expect(ArchiveVisitCounts.editorSummary(of: model) == editor)
        #expect(ArchiveVisitCounts.listSummary(of: model) == list)
    }
}
