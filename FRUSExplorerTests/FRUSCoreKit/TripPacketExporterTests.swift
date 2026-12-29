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
import CoreGraphics
@testable import FRUSExplorer
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - TripPacketExporterTests

/// Pins the Archive Visit packet exporter — the narrowed (a)/(b)/(c) artifact of
/// Archive-Visit-Plan-Design §3.
///
/// The oracle fixture spans both channels and every rendering rule that has one: a decimal
/// CLASS target (30 documents), a resolved lot cited BOTH ways (drawn from 8 documents,
/// pointed at by 2 footnotes — one inherited), an unresolved drawn-from lot, an unresolved
/// pointed-at-only lot, a presidential-library collection, which heads its own chapter (#1459),
/// and a foreign-archive group no repository serves, which is what "Confirm before you travel"
/// is left for. The resolved lot is DIVIDED (two claimant series, one unmeasured), and one
/// seeded document carries a digitized substitute. **A packet claim with no source in the
/// design is a defect**, and most tests below walk one rule each.
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-2
///   1.1 — Archive Visits Phase 0: chapter 3's roster caps and the edited topic sentence
///   2.0 — Archive Visits Phase 1: rewritten for the narrowed artifact — the chapter tests
///          left with their chapters (ch1/ch3/ch7 dropped, ch4/ch5 folded); new coverage for
///          target minting, the §3d claims separation, per-seeding substitute markers, the
///          claimant-aware access line, the divided-lot inquiry question, repository scoping,
///          and the opt-in citation appendix with its fixed Example-8 gate
///   2.1 — 2026-09-25: #1459 — a presidential library heads its own chapter and gets an
///          inquiry draft that says what contact the app does not hold; the header counts every
///          included target; the confirm list and the coverage line honour the plan's
///          exclusions; Copy inquiry draft offers the libraries. The oracle gains a
///          foreign-archive group so the confirm list keeps a real member.
///   2.2 — 2026-09-25: #1407 — the citation crib reads an en-dash date-form file as NARA's
///          Example 5 with its filing band (`cribReadsTheDateFormInEitherSpelling`, and the
///          real-chain crib test); #1406 — the real chain's number-less document is a bracketed
///          `@n`, since `d41a` now cites its printed number
///   2.3 — 2026-09-26: #1407 review, round 1 — the crib prints no band for a year that misprints
///          its document's day (`cribBandChecksTheDocumentsDay`); fixture rows carry `documentDay`
///   2.4 — 2026-10-01: #1514's fold-ins — the crib's examples are chosen by tested form, and the
///          access block counts divided lots (`dividedPlan`); review round 1: beside a flagged
///          series too (`flaggedCountNamesTheDividedLots`)
///   2.5 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit's suites with the packet,
///          so the package runs it too, but for the two tests that read the app's PDF back;
///          the PDF's file name, the kit's rule now, is held apart
///   2.6 — 2026-12-09 (row Copy-5): the packet's text is rewritten to the voice guide (`.claude/rules/copy.md`),
///          and each pin of its language is brought to the new text (decision 9 of the plan of record: such a pin
///          says "this moved"). Each negative guard follows the new phrase, so none passes on text that is gone.
///   2.7 — 2026-12-23 (row L175, the owner's answers 816 to 818): the access block's series are the ones the source notes gave,
///          the central files are named in it, and what the Department of State still holds has a section; the packet with its
///          target list off; and a draft that is copied alone
@Suite("Trip packet exporter (Archive Visits Phase 1)")
struct TripPacketExporterTests {

    /// `n` seeding rows for a fixture target.
    ///
    /// The citations END IN A PERIOD, as every `CitationFormatter` output does. They did not
    /// until #1392, and that is why no test here saw the packet print "Document 41., footnote 3":
    /// a hand-written citation without the formatter's period hides any join made after it.
    static func refs(_ n: Int, volume: String = "frus1948v02",
                     designation: (Int) -> String? = { _ in nil },
                     note: String = "A source note.") -> [TripPacketModel.Group.DocumentRef] {
        (1...n).map { i in
            .init(volumeId: volume, documentId: "d\(i)",
                  citation: "FRUS 1948 II, Document \(i).",
                  fileDesignation: designation(i), documentDay: nil, sourceNote: note)
        }
    }

    /// The resolved lot's resolution — the fields the builder used to discard.
    static let lotResolution = ArchivalResolution(
        naId: "555", catalogURL: "https://catalog.archives.gov/id/555",
        title: "Records of the Policy Planning Staff, 1947-1953",
        recordGroup: "59", matchType: "lot",
        hmsMlrEntryNumbers: ["A1 558"], levelOfDescription: "series",
        seriesNaId: nil, seriesTitle: nil, seriesHmsMlrEntryNumbers: nil)

    /// The divided lot's two claimants: the resolved series (measured Restricted - Partly
    /// through `facts`) and a second series with no measured status.
    static func claimants(forRawLot lot: String) -> [LotClaimant]? {
        guard lot == "64 D 199" else { return nil }
        return [
            LotClaimant(naId: "555", title: "Records of the Policy Planning Staff, 1947-1953",
                        recordGroup: "59", hmsMlrEntryNumbers: ["A1 558"],
                        dateRange: "1947-1953", evidence: "controlNumber"),
            LotClaimant(naId: "777", title: "Policy Planning Council Subject Files",
                        recordGroup: "59", hmsMlrEntryNumbers: nil,
                        dateRange: nil, evidence: "consolidationNote"),
        ]
    }

    /// The substitutes fixture: one filmed roll claiming document d3, injected whole so the
    /// per-seeding marker is driven without index fixtures (`MandatorySubstitutesTests` pins
    /// the matching itself).
    static let substitutesFixture = MandatorySubstitutes(
        rows: [.init(naId: "888", title: "M1284 Roll 5", route: .digitizedRange,
                     objectCount: 1200, documentCount: 1, isSoleClaimant: true)],
        documentsTested: 30,
        documentsWithSubstitute: 1,
        partiallyDigitizedCount: 2,
        matchesByDocument: ["frus1948v02/d3": ["888"]])

    /// The plan #1458 and #1459 were found on, in the shape the Mac by-eye check of 2026-09-25
    /// recorded: six targets in three repositories — two College Park lots, two Eisenhower Library
    /// collections (one spelled "Dwight D. Eisenhower Library", which the corpus prints 35 times in
    /// 29 volumes against 3,620 "Eisenhower Library" — rare, but the fold must reach it) and two
    /// Kennedy Library collections, one of them cited only in a footnote, which the model types
    /// `.presidentialLibrary` whatever its repository. `withForeignArchive` adds a seventh target no
    /// repository serves. Built through `TripPacketModel.build` against the SHIPPING repository
    /// table, so the resolver decides where every target goes.
    static func libraryPlan(withForeignArchive: Bool = false) -> TripPacketModel {
        var groups: [(key: String, label: String, category: SourceProvenanceCategory?,
                      repository: String?, lotAsPrinted: String?,
                      resolution: ArchivalResolution?,
                      documents: [TripPacketModel.Group.DocumentRef])] = [
            (key: "lot|60D1", label: "Lot 60 D 1", category: .lotFile,
             repository: "Department of State", lotAsPrinted: "60 D 1", resolution: nil,
             documents: refs(2, volume: "frus1958-60v01")),
            (key: "lot|61D2", label: "Lot 61 D 2", category: .lotFile,
             repository: "Department of State", lotAsPrinted: "61 D 2", resolution: nil,
             documents: refs(1, volume: "frus1958-60v02")),
            (key: "coll|Eisenhower Library|Whitman File",
             label: "Eisenhower Library, Whitman File", category: .presidentialLibrary,
             repository: "Eisenhower Library", lotAsPrinted: nil, resolution: nil,
             documents: refs(3, volume: "frus1958-60v03")),
            (key: "coll|Dwight D. Eisenhower Library|Dulles Papers",
             label: "Dwight D. Eisenhower Library, Dulles Papers", category: .presidentialLibrary,
             repository: "Dwight D. Eisenhower Library", lotAsPrinted: nil, resolution: nil,
             documents: refs(1, volume: "frus1958-60v04")),
            (key: "coll|Kennedy Library|National Security Files",
             label: "Kennedy Library, National Security Files", category: .presidentialLibrary,
             repository: "Kennedy Library", lotAsPrinted: nil, resolution: nil,
             documents: refs(4, volume: "frus1961-63v05")),
        ]
        if withForeignArchive {
            groups.append((key: "r|Foreign Office records", label: "British Foreign Office records",
                           category: .foreignArchive, repository: nil, lotAsPrinted: nil,
                           resolution: nil, documents: refs(1, volume: "frus1958-60v07")))
        }
        return TripPacketModel.build(
            groups: groups,
            documentYears: [1959, 1962], unresolvedLotCount: 2, unresolvedDocumentCount: 0,
            researchQuestion: "Berlin contingency planning, 1958-1962",
            facts: { _ in nil },
            references: [
                (key: "coll|Kennedy Library|President's Office Files", form: .collection,
                 label: "Kennedy Library, President's Office Files",
                 repository: "Kennedy Library", lotAsPrinted: nil,
                 seedings: [
                    .init(volumeId: "frus1961-63v14", documentId: "d7", noteOrdinal: 2,
                          citation: "FRUS 1961-63 XIV, Document 7.", footnoteLabel: "2",
                          rawText: "Kennedy Library, President's Office Files, Berlin; not printed.",
                          inherited: false),
                 ]),
            ],
            referenceCoverage: .init(documentsWithReferences: 1, documentsScanned: 12),
            claimants: { _ in nil })
    }

    /// The design's oracle fixture — see the type comment. Internal and static, so the trip packet's proof builds
    /// its packet from it (`ExportProofTests.tripPacket`, row Copy-5).
    static func oracleModel(researchQuestion: String? = "US policy toward Berlin, 1948",
                            substitutes: MandatorySubstitutes = substitutesFixture) -> TripPacketModel {
        TripPacketModel.build(
            groups: [
                (key: "class|762.00", label: "Central Decimal File 762.00",
                 category: .centralDecimalFile, repository: nil, lotAsPrinted: nil,
                 resolution: nil,
                 documents: Self.refs(30, designation: { "762.00/2-\($0)48" },
                                      note: "Department of State, Central Files, 762.00")),
                // Each group seeds from its own volume: a document has ONE source note, so
                // reusing ids across groups would make the header's distinct-document count
                // dedupe documents that are supposed to be different.
                (key: "lot|64D199", label: "Lot 64 D 199", category: .lotFile,
                 repository: nil, lotAsPrinted: "64 D 199", resolution: Self.lotResolution,
                 documents: Self.refs(8, volume: "frus1948v03",
                                      designation: { _ in "Germany 1948" },
                                      note: "Department of State, Lot 64 D 199, Germany 1948")),
                (key: "lot|71D483", label: "Lot 71 D 483", category: .lotFile,
                 repository: nil, lotAsPrinted: "71 D 483", resolution: nil,
                 documents: Self.refs(3, volume: "frus1948v04",
                                      note: "Department of State, Lot 71 D 483, Box 2")),
                (key: "coll|Truman Library|President's Secretary's Files",
                 label: "Truman Library, President's Secretary's Files",
                 category: .presidentialLibrary, repository: "Truman Library",
                 lotAsPrinted: nil, resolution: nil,
                 documents: Self.refs(12, volume: "frus1948v05")),
                // #1459: the target no repository serves — a foreign government's archive —
                // which is what "Confirm before you travel" is left for once a library is placed.
                (key: "r|Quai d'Orsay, Europe 1944-1949",
                 label: "Archives of the French Ministry of Foreign Affairs",
                 category: .foreignArchive, repository: nil,
                 lotAsPrinted: nil, resolution: nil,
                 documents: Self.refs(2, volume: "frus1948v06")),
            ],
            documentYears: [1948, 1948, 1972],
            unresolvedLotCount: 1,
            unresolvedDocumentCount: 4,
            researchQuestion: researchQuestion,
            facts: { naId in
                naId == "555" ? SeriesFactsIndex.Facts(
                    accessStatus: "Restricted - Partly",
                    accessRestrictions: ["FOIA (b)(1) National Security"],
                    useStatus: nil, useRestrictions: [], extent: nil,
                    referenceUnit: "National Archives at College Park - Textual Reference",
                    findingAids: [], years: "1947-1953") : nil
            },
            substitutes: { _ in substitutes },
            references: [
                // The both-ways case: the resolved lot is also cited by two footnotes.
                (key: "lot|64D199", form: .lotFile, label: "Lot 64 D 199",
                 repository: "Department of State", lotAsPrinted: "64 D 199",
                 seedings: [
                    .init(volumeId: "frus1948v02", documentId: "d40", noteOrdinal: 3,
                          citation: "FRUS 1948 II, Document 40.", footnoteLabel: "3",
                          rawText: "Not printed. (Department of State, Lot 64 D 199, CF 1)",
                          inherited: false),
                    .init(volumeId: "frus1948v02", documentId: "d41", noteOrdinal: 2,
                          citation: "FRUS 1948 II, Document 41.", footnoteLabel: "2",
                          rawText: "Ibid., CF 2, not printed.",
                          inherited: true),
                 ]),
                // Pointed-at only, unresolved — the "beyond FRUS" case the channel exists for.
                (key: "lot|99Z999", form: .lotFile, label: "Lot 99 Z 999",
                 repository: "Department of State", lotAsPrinted: "99 Z 999",
                 seedings: [
                    .init(volumeId: "frus1948v02", documentId: "d42", noteOrdinal: 5,
                          citation: "FRUS 1948 II, Document 42.", footnoteLabel: "5",
                          rawText: "Memorandum of conversation, in Department of State, "
                              + "Lot 99 Z 999, Box 4; not printed.",
                          inherited: false),
                 ]),
            ],
            referenceCoverage: .init(documentsWithReferences: 2, documentsScanned: 53),
            claimants: Self.claimants(forRawLot:))
    }

    private func exporter(model: TripPacketModel? = nil) -> TripPacketExporter {
        TripPacketExporter(model: model ?? Self.oracleModel(), projectName: "Berlin 1948")
    }

    // MARK: - The prohibition

    /// **The test that matters most.** The appointment policy is unconfirmed, so the packet must
    /// ask rather than assert — and must never print the unverified value.
    @Test("An unconfirmed fact never reaches the page")
    func unconfirmedFactsNeverPrint() {
        let text = exporter().export()
        // Read from the SHIPPING row rather than typed as a literal. A hardcoded string goes
        // vacuously green the moment the curated value is reworded — which is exactly what
        // happened when D15 rewrote this policy, and the old assertion would have kept passing
        // while proving nothing.
        let unverified = RepositoryFactTable.nacp.appointmentPolicy.value
        #expect(!unverified.isEmpty, "fixture drift: the row carries no unverified policy to hide")
        #expect(!text.contains(unverified), """
            The packet printed the unverified appointment policy. D7: an unverified fact is \
            omitted, never printed undated — the exporter must read `printable`, not `value`.
            """)
        #expect(text.contains("NARA's appointment policy changes from time to time"), """
            With the policy unconfirmed the packet must still tell the researcher to check. \
            Silence would read as "no appointment needed".
            """)
        // Every library row ships an empty, unverified address and email; none may reach the page.
        for row in RepositoryFactTable.presidentialLibraries {
            #expect(row.address.printable == nil)
            #expect(row.inquiryEmail.printable == nil)
        }
    }

    /// The two facts the owner confirmed on 2026-08-22 do print — A2's one-address rule is the
    /// inquiry mechanic and a draft needs a recipient.
    @Test("Confirmed facts do print, and reach the inquiry draft")
    func confirmedFactsPrint() {
        let text = exporter().export()
        #expect(text.contains("Archives2reference@nara.gov"))
        #expect(text.contains("8601 Adelphi Road"))
        #expect(text.contains("College Park, MD 20740"))
    }

    /// The lines under `heading` — up to the next heading of the same or a higher level — or `nil`
    /// when the text has no such heading line.
    static func section(of text: String, headed heading: String) -> String? {
        let lines = text.components(separatedBy: "\n")
        guard let start = lines.firstIndex(of: heading) else { return nil }
        let level = heading.prefix { $0 == "#" }.count
        var out: [String] = []
        for line in lines[(start + 1)...] {
            let hashes = line.prefix { $0 == "#" }.count
            if hashes > 0, hashes <= level, line.dropFirst(hashes).hasPrefix(" ") { break }
            out.append(line)
        }
        return out.joined(separator: "\n")
    }

    /// A presidential library heads its own chapter and gets its own inquiry draft, which says
    /// what contact the app does not hold rather than inventing one (#1459, changed deliberately).
    ///
    /// This was "A library gets A12's ask, not a drafted letter" (D11): a library could not be
    /// placed, so it sat under "Confirm before you travel" beside a sentence saying so — while the
    /// same packet printed the library's own links and the editor filed it under the library. The
    /// owner's decision of 2026-09-25 is that a library IS a repository: its chapter carries its
    /// (a) links and (b) targets, and its (c) draft names no recipient, because the table holds no
    /// confirmed address or email for any library, and points at the finding aids instead. The
    /// confirm list keeps A12's ask for the one target no repository serves.
    @Test("A library heads its own chapter and gets a draft that invents no contact")
    func libraryHeadsItsOwnChapterWithAnHonestDraft() throws {
        let text = exporter().export()
        let chapter = try #require(Self.section(of: text,
                                                headed: "## Harry S. Truman Presidential Library"),
                                   "no Truman Library chapter:\n\(text)")
        #expect(chapter.contains("Plan a research visit: "
                                 + "https://www.trumanlibrary.gov/library/researching-our-holdings"))
        #expect(chapter.contains("### Truman Library, President's Secretary's Files"))

        let inquiry = try #require(Self.section(of: text, headed: "## Advance inquiry"))
        let draft = try #require(Self.section(of: inquiry,
                                              headed: "### Harry S. Truman Presidential Library"),
                                 "no Truman Library draft:\n\(inquiry)")
        #expect(!draft.contains("To:"), "the table holds no confirmed library email:\n\(draft)")
        #expect(draft.contains("FRUS Explorer holds no confirmed postal address or reference email for "
                               + "the Harry S. Truman Presidential Library, so this draft has no "
                               + "recipient yet. Before you send it, find the current contact on the "
                               + "repository's own pages below."), "draft:\n\(draft)")
        #expect(draft.contains("Finding aids for the library's holdings: "
                               + "https://www.trumanlibrary.gov/library/truman-papers"))
        #expect(!draft.contains("appointment policy changes"), """
            D15's in-flux sentence is the owner's finding about College Park; it is not a claim \
            this app may make about a library.
            """)
        #expect(draft.contains("Topic: US policy toward Berlin, 1948"))
        #expect(draft.contains("  - Truman Library, President's Secretary's Files "
                               + "(12 documents published from this file)"))

        let collegePark = try #require(Self.section(of: inquiry,
                                                    headed: "### National Archives at College Park"))
        #expect(collegePark.contains("To: Archives2reference@nara.gov"))
        #expect(!collegePark.contains("FRUS Explorer holds no confirmed"),
                "College Park's address and email ARE confirmed")

        let confirm = try #require(Self.section(of: text, headed: "### Confirm before you travel"))
        #expect(!confirm.contains("Truman"), "a placed library is not unplaceable:\n\(confirm)")
        #expect(confirm.contains("Archives of the French Ministry of Foreign Affairs"))
        #expect(confirm.contains("confirm where the materials are before"), """
            The confirm-prompt must carry A12's actual ask for what no repository serves.
            """)
    }

    // MARK: - Target minting and the §3d claims separation

    /// The header's counts are claim-separated, never summed — 55 drawn documents and 3
    /// footnotes stay two numbers — and, since #1459, count every target the export includes,
    /// the library's chapter and the confirm list's foreign archive among them.
    @Test("The header counts drawn documents and footnotes separately")
    func headerCountsAreClaimSeparated() {
        let text = exporter().export()
        #expect(text.contains("\n6 research targets across 2 repositories · "
                              + "55 documents published from them · cited in 3 footnotes\n"), """
            The rendered header must carry both channels as separate counts — a single total \
            would erase the #783 separation at the first line a reader sees.
            """)
    }

    /// One lot is cited three times by two of document 40's footnotes, and one of the two cites a second lot as well. The packet said
    /// "cited in 6 footnotes" at its head and "Cited in 3 footnotes" under the first lot, because it counted citations. Two notes of
    /// a document can print one number, since numbering restarts inside an attachment, so document 41's two stay two.
    @Test("A footnote is counted once, however often it cites a file and however many files it cites")
    func footnotesAreCountedOnce() throws {
        func cited(_ document: String, _ ordinal: Int, _ words: String) -> TripPacketModel.RefSeeding {
            .init(volumeId: "frus1948v02", documentId: document, noteOrdinal: ordinal, citation: "FRUS 1948 II, Document \(document.dropFirst()).",
                  footnoteLabel: "2", rawText: words, inherited: false)
        }
        let model = TripPacketModel.build(
            groups: [], documentYears: [1948], unresolvedLotCount: 0, unresolvedDocumentCount: 0, researchQuestion: nil, facts: { _ in nil },
            references: [
                (key: "lot|99Z998", form: .lotFile, label: "Lot 99 Z 998", repository: "Department of State", lotAsPrinted: "99 Z 998",
                 seedings: [cited("d40", 1, "Lot 99 Z 998, Box 1"), cited("d40", 1, "Lot 99 Z 998, Box 2"), cited("d40", 4, "Lot 99 Z 998, Box 3")]),
                (key: "lot|99Z999", form: .lotFile, label: "Lot 99 Z 999", repository: "Department of State", lotAsPrinted: "99 Z 999",
                 seedings: [cited("d40", 1, "Lot 99 Z 999"), cited("d41", 1, "Lot 99 Z 999"), cited("d41", 7, "Lot 99 Z 999")]),
            ],
            referenceCoverage: .init(documentsWithReferences: 2, documentsScanned: 2), claimants: { _ in nil })
        #expect(model.targets.map(\.footnoteCount) == [2, 3])
        let text = exporter(model: model).export()
        #expect(text.contains("\n2 research targets across 1 repository · cited in 4 footnotes\n"), "\(text.prefix(300))")
        let first = try #require(Self.section(of: text, headed: "### Lot 99 Z 998"))
        #expect(first.hasPrefix("\nCited in 2 footnotes\n"), "\(first)")
        #expect(first.components(separatedBy: "Cited as:").count - 1 == 3, "each citation keeps a line of its own: \(first)")
        #expect(text.contains("  - Lot 99 Z 998 (cited in 2 footnotes)"), "the email's count: \(text)")
        #expect(text.contains("  - Lot 99 Z 999 (cited in 3 footnotes)"), "\(text)")
    }

    // MARK: - Presidential libraries are repositories (#1459)

    /// The packet's header counts what the plan editor counts, and never calls a library target
    /// unplaceable — the plan the Mac by-eye check of 2026-09-25 exported as "2 research targets
    /// across 1 repository", with four library targets "could not be placed at any repository".
    @Test("The packet's header counts what the editor counts")
    func headerAgreesWithTheEditor() {
        let model = Self.libraryPlan()
        let text = TripPacketExporter(model: model, projectName: "Berlin").export()
        #expect(text.contains("\n6 research targets across 3 repositories · 11 documents published from "
                              + "them · cited in 1 footnote\n"), "header:\n\(text.prefix(400))")
        #expect(ArchiveVisitCounts.editorSummary(of: model) == "6 targets across 3 repositories.")
        for repository in ArchiveVisitRepositoryCountTests.fixtureRepositories {
            #expect(text.contains("\n## \(repository)\n"), "no chapter for \(repository)")
        }
        #expect(!text.contains("could not place"), """
            The coverage report called a library target unplaceable. Every target in this plan is \
            at a repository.
            """)
        #expect(!text.contains("### Confirm before you travel"))
    }

    /// Options ▸ Repository and Options ▸ Copy inquiry draft both list
    /// `TripPacketModel.repositoryNames`; each library there has its own draft, naming only its
    /// own targets.
    @Test("Options ▸ Repository and Copy inquiry draft offer every library")
    func optionsOfferTheLibraries() {
        let model = Self.libraryPlan()
        #expect(model.repositoryNames == ArchiveVisitRepositoryCountTests.fixtureRepositories)
        for repository in model.repositoryNames {
            let draft = TripPacketExporter.copiedInquiryDraft(
                model: model, projectName: "Berlin", overlay: nil, repository: repository)
            #expect(draft.contains("\n### \(repository)\n"), "\(repository):\n\(draft)")
            #expect(!draft.contains("no inquiry to draft"), "\(repository):\n\(draft)")
        }
        let kennedy = TripPacketExporter.copiedInquiryDraft(
            model: model, projectName: "Berlin", overlay: nil,
            repository: "John F. Kennedy Presidential Library")
        #expect(kennedy.contains("  - Kennedy Library, National Security Files "
                                 + "(4 documents published from this file)"))
        #expect(kennedy.contains("  - Kennedy Library, President's Office Files "
                                 + "(cited in 1 footnote)"))
        #expect(!kennedy.contains("Lot 60 D 1"), "a library's draft names only its own targets")
        #expect(kennedy.contains("so this draft has no recipient yet"))
        #expect(kennedy.contains("Finding aids for the library's holdings: https://www.jfklibrary.org/"))
    }

    /// A library-scoped export is that library's self-contained slice.
    @Test("A library-scoped export renders the library's chapter and draft alone")
    func libraryScopedExport() throws {
        var scoped = TripPacketExporter(model: Self.libraryPlan(), projectName: "Berlin")
        scoped.facilityScope = "Dwight D. Eisenhower Presidential Library"
        let text = scoped.export()
        #expect(text.contains("This packet covers only the Dwight D. Eisenhower Presidential Library, one of the "
                              + "plan's repositories."))
        #expect(text.contains("\n2 research targets across 1 repository · 4 documents published from them\n"))
        let chapter = try #require(Self.section(
            of: text, headed: "## Dwight D. Eisenhower Presidential Library"))
        #expect(chapter.contains("### Dwight D. Eisenhower Library, Dulles Papers"))
        #expect(chapter.contains("### Eisenhower Library, Whitman File"))
        #expect(!text.contains("## National Archives at College Park"))
        #expect(text.contains("This export leaves out 4 targets at other repositories."))
    }

    /// A plan whose only targets sit at one library still exports a chapter and a draft — before
    /// #1459 it exported "0 research targets" and "no inquiry to draft".
    @Test("A library-only plan exports a library chapter and an inquiry draft")
    func libraryOnlyPlanExportsAChapterAndADraft() throws {
        let model = TripPacketModel.build(
            groups: [(key: "coll|Eisenhower Library|Whitman File",
                      label: "Eisenhower Library, Whitman File", category: .presidentialLibrary,
                      repository: "Eisenhower Library", lotAsPrinted: nil, resolution: nil,
                      documents: Self.refs(3, volume: "frus1958-60v03"))],
            documentYears: [1959], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: "Eisenhower and Berlin", facts: { _ in nil },
            claimants: { _ in nil })
        let text = exporter(model: model).export()
        #expect(text.contains("\n1 research target across 1 repository · 3 documents published from them\n"))
        let chapter = try #require(Self.section(
            of: text, headed: "## Dwight D. Eisenhower Presidential Library"))
        #expect(chapter.contains("Plan your visit:"))
        #expect(chapter.contains("### Eisenhower Library, Whitman File"))
        let inquiry = try #require(Self.section(of: text, headed: "## Advance inquiry"))
        #expect(!inquiry.contains("no inquiry to draft"))
        let draft = try #require(Self.section(
            of: inquiry, headed: "### Dwight D. Eisenhower Presidential Library"))
        #expect(draft.contains("so this draft has no recipient yet"))
        #expect(draft.contains("Finding aids for the library's holdings: "
                               + "https://www.eisenhowerlibrary.gov/research/finding-aids"))
        #expect(draft.contains("Topic: Eisenhower and Berlin"))
        #expect(!text.contains("Confirm before you travel"))
        #expect(!text.contains("could not place"))
    }

    /// A facility the table has no row for — here a NARA reference unit other than College Park —
    /// gets the same honesty, without the links a row would have given it.
    ///
    /// Both of the packet's heading lookups are pinned, because both went through the fold before
    /// #1459 and each prints College Park's facts for "National Archives at Kansas City" when it
    /// does: the chapter's "Plan your visit" block (`facilitySection`) and the draft's letterhead
    /// (`inquiryDrafts`). No shipped data reaches this case — `series-facts-index.json` carries three
    /// reference units, all College Park's — so only this fixture can.
    @Test("A facility with no curated row gets a draft that says it has no contact")
    func facilityWithoutARowSaysSo() throws {
        let resolution = ArchivalResolution(
            naId: "901", catalogURL: "https://catalog.archives.gov/id/901",
            title: "Records of a Regional Office", recordGroup: "84", matchType: "lot",
            hmsMlrEntryNumbers: nil, levelOfDescription: "series",
            seriesNaId: nil, seriesTitle: nil, seriesHmsMlrEntryNumbers: nil)
        let model = TripPacketModel.build(
            groups: [(key: "lot|70D1", label: "Lot 70 D 1", category: .lotFile, repository: nil,
                      lotAsPrinted: "70 D 1", resolution: resolution, documents: Self.refs(1))],
            documentYears: [1970], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil,
            facts: { naId in
                naId == "901" ? SeriesFactsIndex.Facts(
                    accessStatus: nil, accessRestrictions: [], useStatus: nil,
                    useRestrictions: [], extent: nil,
                    referenceUnit: "National Archives at Kansas City - Textual Reference",
                    findingAids: [], years: nil) : nil
            },
            claimants: { _ in nil })
        #expect(model.repositoryNames == ["National Archives at Kansas City"],
                "fixture premise: the reference unit is the heading")
        let text = exporter(model: model).export()
        let chapter = try #require(Self.section(of: text,
                                                headed: "## National Archives at Kansas City"))
        #expect(!chapter.contains("Plan your visit:") && !chapter.contains("www.archives.gov"), """
            The chapter printed College Park's pages for another facility — its heading was looked \
            up through the fold, which reads any "National Archives at …" as College Park:
            \(chapter)
            """)
        let inquiry = try #require(Self.section(of: text, headed: "## Advance inquiry"))
        let draft = try #require(Self.section(of: inquiry,
                                              headed: "### National Archives at Kansas City"))
        #expect(draft.contains("FRUS Explorer holds no confirmed postal address or reference email for "
                               + "the National Archives at Kansas City, so this draft has no recipient "
                               + "yet. Before you send it, find the current contact on the repository's "
                               + "own website."), "draft:\n\(draft)")
        #expect(!draft.contains("To:"))
        #expect(!draft.contains("Archives2reference@nara.gov") && !draft.contains("8601 Adelphi"), """
            The draft printed College Park's contact for another facility — the heading was \
            looked up through the fold, which reads any "National Archives at …" as College Park.
            """)
        #expect(!draft.contains("pages below"), "there are no pages below to point at")
    }

    /// The confirm list prints no repository's pages — a DEFENSIVE pin, and this fixture is not
    /// shipped data. The list used to print a target's `facts` links, which is how it printed each
    /// library's pages; since #1459 a curated library is placed, and on the shipped pipeline no
    /// unplaced target carries `facts` at all: `IndexingPipeline.baseDocumentSourceRow` stores a
    /// foreign archive with NO repository, a footnote reference is typed `.lotFile` or
    /// `.presidentialLibrary` only, and a repository with no row gives no row. This fixture hands
    /// a foreign archive a repository string, which only a future parser could do, because it is
    /// the one input whose `facts` is a false fold match — the fold reads "National Archives of
    /// Australia" as College Park — so it is the one that would print wrong pages if the links
    /// came back.
    @Test("The confirm list prints no repository's pages")
    func confirmListPrintsNoPages() throws {
        let model = TripPacketModel.build(
            groups: [(key: "r|NAA", label: "National Archives of Australia, A1838",
                      category: .foreignArchive, repository: "National Archives of Australia",
                      lotAsPrinted: nil, resolution: nil, documents: Self.refs(1))],
            documentYears: [1965], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        #expect(model.targets.first?.facts?.id == ResearchFacilityResolver.collegePark,
                "fixture premise: the fold gives the foreign archive College Park's row")
        let confirm = try #require(Self.section(of: exporter(model: model).export(),
                                                headed: "### Confirm before you travel"))
        #expect(confirm.contains("National Archives of Australia, A1838"))
        #expect(!confirm.contains("archives.gov"), """
            College Park's pages printed beside a foreign archive:\n\(confirm)
            """)
    }

    // MARK: - The plan's exclusions reach every list (#1459)

    /// A plan with one College Park lot and two targets no repository serves.
    private func twoUnplacedModel() -> TripPacketModel {
        TripPacketModel.build(
            groups: [
                (key: "lot|60D1", label: "Lot 60 D 1", category: .lotFile,
                 repository: "Department of State", lotAsPrinted: "60 D 1", resolution: nil,
                 documents: Self.refs(2, volume: "frus1958-60v01")),
                (key: "r|Quai d'Orsay", label: "Archives of the French Ministry of Foreign Affairs",
                 category: .foreignArchive, repository: nil, lotAsPrinted: nil, resolution: nil,
                 documents: Self.refs(1, volume: "frus1958-60v06")),
                (key: "r|An unparsed note", label: "An unparsed source note",
                 category: .unrecognized, repository: nil, lotAsPrinted: nil, resolution: nil,
                 documents: Self.refs(1, volume: "frus1958-60v08")),
            ],
            documentYears: [1959], unresolvedLotCount: 1, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
    }

    /// An excluded target is neither listed under "Confirm before you travel" nor counted in the
    /// header, and the coverage line says how many of the unplaced were excluded.
    @Test("An excluded unplaced target leaves the confirm list, and the report says so")
    func excludedUnplacedTargetLeavesTheConfirmList() throws {
        var exporter = exporter(model: twoUnplacedModel())
        exporter.overlay = ArchiveVisitOverlay(excludedKeys: ["r|An unparsed note"])
        let text = exporter.export()
        #expect(text.contains("\n2 research targets across 1 repository · 3 documents published from them\n"),
                "the header counts the plan's 3 targets less the 1 excluded")
        let confirm = try #require(Self.section(of: text, headed: "### Confirm before you travel"))
        #expect(confirm.contains("Archives of the French Ministry of Foreign Affairs"))
        #expect(!confirm.contains("An unparsed source note"), """
            An excluded target was listed under "Confirm before you travel":\n\(confirm)
            """)
        #expect(text.contains("This plan has 3 research targets. FRUS Explorer found no NARA series for "
                              + "these targets. It could not place 2 targets at any repository. 1 is "
                              + "listed under \"Confirm before you travel.\" You excluded the other one "
                              + "from this export."), "report:\n\(text)")
    }

    /// Every unplaced target excluded: no confirm list at all, and the report says why.
    @Test("With every unplaced target excluded there is no confirm list")
    func everyUnplacedTargetExcluded() {
        var exporter = exporter(model: twoUnplacedModel())
        exporter.overlay = ArchiveVisitOverlay(
            excludedKeys: ["r|An unparsed note", "r|Quai d'Orsay"])
        let text = exporter.export()
        #expect(!text.contains("### Confirm before you travel"))
        #expect(text.contains("This plan has 3 research targets. FRUS Explorer found no NARA series for "
                              + "these targets. It could not place 2 targets at any repository. You "
                              + "excluded those targets from this export."), "report:\n\(text)")
    }

    /// Copy inquiry draft reads the plan's exclusions, as the shared packet's own drafts do —
    /// it used to build its exporter with no overlay, so a target the reader excluded reached
    /// the one text meant to be pasted into an email.
    @Test("Copy inquiry draft leaves out the targets the plan excludes")
    func copiedDraftHonoursExclusions() {
        let draft = TripPacketExporter.copiedInquiryDraft(
            model: Self.libraryPlan(), projectName: "Berlin",
            overlay: ArchiveVisitOverlay(excludedKeys: ["lot|61D2"]),
            repository: ResearchFacilityResolver.collegePark)
        #expect(draft.contains("  - Lot 60 D 1"))
        #expect(!draft.contains("Lot 61 D 2"), "an excluded target reached the draft:\n\(draft)")
    }

    /// Options ▸ Repository and Copy inquiry draft offer the repositories the packet's header
    /// counts — those the export includes a target at — so a repository whose every target the
    /// reader excluded is offered by neither (#1459 review, round 1).
    ///
    /// The sheet read `TripPacketModel.repositoryNames` over EVERY target, so with both Kennedy
    /// targets excluded Options still listed the Kennedy Library, and its Copy put "No target in
    /// this packet resolved to a facility" on the pasteboard for a library whose targets had
    /// resolved — while the header counted 2 repositories beside a menu listing 3. The plan editor
    /// still counts it: the editor draws an excluded target too, so the reader can include it
    /// again, and that difference is the documented one (`TripPacketModel.repositoryNames(of:)`).
    @Test("Options offer only the repositories the export includes a target at")
    func optionsOfferOnlyIncludedRepositories() {
        let model = Self.libraryPlan()
        let overlay = ArchiveVisitOverlay(excludedKeys: [
            "coll|Kennedy Library|National Security Files",
            "coll|Kennedy Library|President's Office Files",
        ])
        let offered = TripPacketExporter.offeredRepositories(model: model, overlay: overlay)
        #expect(offered == ["Dwight D. Eisenhower Presidential Library",
                            ResearchFacilityResolver.collegePark], """
            Options offered \(offered) — a repository whose every target is excluded has nothing \
            to scope to and no draft to copy.
            """)
        var exporter = TripPacketExporter(model: model, projectName: "Berlin")
        exporter.overlay = overlay
        #expect(exporter.export().contains(
            "\n4 research targets across 2 repositories · 7 documents published from them\n"),
                "the header counts the repositories Options offers")
        for repository in offered {
            let draft = TripPacketExporter.copiedInquiryDraft(
                model: model, projectName: "Berlin", overlay: overlay, repository: repository)
            #expect(!draft.contains("no inquiry to draft"), "\(repository):\n\(draft)")
        }
        #expect(ArchiveVisitCounts.editorSummary(of: model) == "6 targets across 3 repositories.",
                "the editor counts every target, excluded ones included")
        #expect(TripPacketExporter.offeredRepositories(model: model, overlay: nil)
                == model.repositoryNames, "with nothing excluded the two lists are one")
    }

    /// The both-ways unit renders as ONE target row with both claims itemized inside it,
    /// its counts line reading "8 documents published from this file · cited in 2 footnotes" — never "10".
    @Test("A unit cited both ways is one target with claims itemized, never summed")
    func bothWaysTargetItemizesClaims() {
        let text = exporter().export()
        let sections = text.components(separatedBy: "### Lot 64 D 199")
        #expect(sections.count >= 2, "the merged target must render")
        let row = sections[1].components(separatedBy: "### ")[0]
        #expect(row.contains("8 documents published from this file · cited in 2 footnotes"))
        #expect(!row.contains("(10 "), "counts must never sum across claims (§3d)")
        #expect(row.contains("Published from this file:"))
        #expect(row.contains("Cited in footnotes, not printed"))
    }

    /// A pointed-at-only target exists even though FRUS printed nothing from it — with the
    /// claim stated on its counts line and no drawn-from list.
    @Test("A pointed-at-only unit becomes its own target")
    func pointedAtOnlyTargetRenders() {
        let text = exporter().export()
        let sections = text.components(separatedBy: "### Lot 99 Z 999")
        #expect(sections.count == 2, "the pointed-at-only lot must mint exactly one target")
        let row = sections[1].components(separatedBy: "### ")[0]
        #expect(row.contains("Cited in 1 footnote"))
        #expect(!row.contains("published from this file"), "nothing was published from this unit")
        #expect(!row.contains("Published from this file:"))
    }

    // MARK: - Seedings

    /// Every drawn-from seeding carries its FRUS link and its cited file designation — the
    /// old pull worksheet's one unique payload, moved to the row it belonged on.
    @Test("Drawn-from seedings carry the document link and the file designation")
    func drawnFromSeedingsCarryLinkAndDesignation() {
        let text = exporter().export()
        // The whole line, so the join is pinned too (#1392): the citation's own period comes
        // off before " — file", and the line ends in the packet's.
        #expect(text.contains("\n  - FRUS 1948 II, Document 3 — file 762.00/2-348.\n"))
        #expect(text.contains("https://history.state.gov/historicaldocuments/frus1948v02/d3"))
    }

    /// A pointed-at seeding quotes the footnote VERBATIM with its anchor, and an inherited
    /// row says so — an `Ibid.` is another citation's assertion, not this one's.
    @Test("Pointed-at seedings quote the footnote verbatim, and disclose inheritance")
    func pointedAtSeedingsQuoteVerbatim() {
        let text = exporter().export()
        #expect(text.contains("\n  - FRUS 1948 II, Document 40, footnote 3.\n"))
        #expect(text.contains(
            "Cited as: Not printed. (Department of State, Lot 64 D 199, CF 1)"))
        #expect(text.contains("Cited as: Ibid., CF 2, not printed."))
        #expect(text.contains("\n    (This footnote cites the file as \"Ibid.,\" which refers to the source cited before it.)\n"), """
            The inherited row must say the unit came from another citation — a reader \
            checking the printed page will not find these words in footnote 2. It doesn't say that the footnote \
            before gave it: fewer than half do (row L175).
            """)
    }

    /// A footnote the volume never numbered says so, and a symbol label survives verbatim.
    ///
    /// `footnoteLabel` is nil in two situations a reader cannot tell apart — the volume printed
    /// no `@n`, or the row was harvested before index v53 — so the line must be true of both and
    /// must not invent a digit (#1322). 11,125 notes corpus-wide print a symbol rather than a
    /// number, and the packet quotes what the page shows.
    @Test("A footnote with no printed number claims none, and a symbol prints as printed")
    func unnumberedAndSymbolFootnotes() {
        let unnumbered = TripPacketModel.RefSeeding(
            volumeId: "frus1948v02", documentId: "d43", noteOrdinal: 1,
            citation: "FRUS 1948 II, Document 43.", footnoteLabel: nil,
            rawText: "Lot 99 Z 999, Box 5; not printed.", inherited: false)
        let symbol = TripPacketModel.RefSeeding(
            volumeId: "frus1948v02", documentId: "d44", noteOrdinal: 1,
            citation: "FRUS 1948 II, Document 44.", footnoteLabel: "*",
            rawText: "Lot 99 Z 999, Box 6; not printed.", inherited: false)

        let unnumberedLine = TripPacketExporter.footnoteLine(for: unnumbered)
        #expect(unnumberedLine == "FRUS 1948 II, Document 43, footnote (no printed number recorded).",
                "got \(unnumberedLine)")
        #expect(!unnumberedLine.contains(where: \.isNumber) || unnumberedLine.contains("1948"), """
            A nil label must not become a digit: \(unnumberedLine)
            """)
        #expect(TripPacketExporter.footnoteLine(for: symbol)
                == "FRUS 1948 II, Document 44, footnote *.")
    }

    // MARK: - #1392: a citation continued, not doubled

    /// The drawn-from line's two shapes, one fixture each. Naming a file, the citation's period
    /// comes off before " — file" and the line ends in the packet's own; a designation that
    /// already ends in a period does not get a second. Naming none, the citation stands alone and
    /// keeps the formatter's period.
    ///
    /// The model is built by hand, so this pins `drawnFromLine(for:)` alone, over whatever
    /// designation reaches it. The one here is what `SourceNoteParser` returns for "Source:
    /// Department of State, Central Files, 611.93/12–854. Secret." — the builder now cuts that to
    /// "611.93/12–854" before the model sees it (`TripPacketBuilderTests`), but the exporter still
    /// owes one period to the kinds the builder passes through, and 843 library designations
    /// corpus-wide end in one ("files under 741.6111/10–1144."). (The third shape, a designation
    /// with no period, is the oracle's `762.00/2-348`, pinned as a whole line above.)
    @Test("A drawn-from line ends in exactly one period, with or without a file (#1392)")
    func drawnFromLineEndsInOnePeriod() {
        let model = TripPacketModel.build(
            groups: [(key: "class|611.93", label: "Central Decimal File 611.93",
                      category: .centralDecimalFile, repository: nil, lotAsPrinted: nil,
                      resolution: nil,
                      documents: [
                        .init(volumeId: "frus1952-54v01p1", documentId: "d5",
                              citation: "FRUS 1952–1954 I, Document 5.",
                              fileDesignation: "611.93/12–854. Secret.",
                              documentDay: nil,
                              sourceNote: "Source: Department of State, Central Files, "
                                + "611.93/12–854. Secret."),
                        .init(volumeId: "frus1952-54v01p1", documentId: "d6",
                              citation: "FRUS 1952–1954 I, Document 6.",
                              fileDesignation: nil,
                              documentDay: nil,
                              sourceNote: "Source: Department of State, Central Files."),
                      ])],
            documentYears: [1954], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        let lines = TripPacketExporter(model: model, projectName: "P").export()
            .components(separatedBy: "\n")

        #expect(lines.contains("  - FRUS 1952–1954 I, Document 5 — file 611.93/12–854. Secret."), """
            The file line must drop the citation's period before " — file" and end in ONE period \
            even though the designation brings its own. Seeding lines were: \
            \(lines.filter { $0.hasPrefix("  - ") })
            """)
        #expect(lines.contains("  - FRUS 1952–1954 I, Document 6."), """
            With no file to name, the citation stands alone and keeps its own period. Seeding \
            lines were: \(lines.filter { $0.hasPrefix("  - ") })
            """)
    }

    /// A packet built through the REAL chain — pipeline → `TripPacketDataSource` →
    /// `HistoryAtStateCitationFormatter` over the bundled manifest entry → builder — with the
    /// citations every line must continue, less their closing period.
    ///
    /// The fixture volume is `frus1952-54v01p1` so the formatter prints what a reader sees —
    /// "(Washington, D.C.: Government Printing Office, 1983)" — and so its editor list includes
    /// "William F. Sanford, Jr., and Ilana M. Stern". d41 carries a numbered footnote (3) and an
    /// unnumbered one; d41a-1 is a document the volume prints WITHOUT a number — its `@n` is the
    /// editors' bracketed description, the shape of `frus1945Berlinv02`'s 217 — so the formatter
    /// gets no number and ends on the publication parenthetical. (Until #1406 this fixture used
    /// `d41a` for that shape, because any id not `d` plus an integer lost its number; it now
    /// cites its printed `41a`, which `PrintedDocumentNumberExportTests` pins.) Both source notes
    /// cite a central file in the post-1945 narrative form, whose designation the parser returns
    /// with its marking attached ("611.93/12–854. Secret."), so both documents are drawn-from
    /// rows naming a file.
    ///
    /// d41's numbered footnote cites `Lot 99 D 999`, an invented lot that NONE of the bundled
    /// indexes answers (checked against `central-files-index.json` and `lot-claimants-index.json`,
    /// the volume-sources and collection-authority indexes), so it is the
    /// one unresolved pointed-at target and the inquiry's help-me-locate appendix prints its line.
    /// The other two footnotes cite `Lot 63 D 351`, which the bundle resolves — which is why,
    /// before this fixture changed, that appendix printed nothing and no test read it. If a
    /// future harvest ever resolves 99D999 the appendix goes quiet again, and the exact count
    /// in `realCitationJoinsCarryOnePeriod` fails rather than passing for the wrong reason.
    @MainActor
    private static func realChainPacket(
        in dir: URL
    ) async throws -> (model: TripPacketModel, numbered: String, unnumbered: String) {
        let volumeId = "frus1952-54v01p1"
        // The bundled manifest: `ManifestStore`'s in Xcode, the repository's `manifest.json` in the package.
        #if SWIFT_PACKAGE
        let bundled = try testManifestEntries()
        #else
        let bundled = ManifestStore().bundledEntries
        #endif
        let entry = try #require(
            bundled.first { $0.volumeId == volumeId },
            "the bundled manifest must carry \(volumeId)")
        let pipeline = try await Self.indexedPipeline("""
            <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
              <div type="document" xml:id="d41" n="41">
                <head>Memorandum<note n="1" type="source" xml:id="d41fn1">Source: Department of State, Central Files, 611.93/12–854. Secret.</note></head>
                <p>Body.<note n="3" xml:id="d41fn3">Not printed. (Department of State, Lot 99 D 999, CF 1)</note>\
            <note xml:id="d41fn4">Not printed. (Department of State, Lot 63 D 351, CF 2)</note></p>
              </div>
              <div type="document" xml:id="d41a-1" n="[Unnumbered document following Document 41 (#1)]">
                <head>Memorandum<note n="1" type="source" xml:id="d41afn1">Source: Department of State, Central Files, 611.93/12–954. Secret.</note></head>
                <p>Body.<note n="2" xml:id="d41afn2">Not printed. (Department of State, Lot 63 D 351, CF 3)</note></p>
              </div>
            </body></text></TEI>
            """, volumeId: volumeId, in: dir)

        let dataSource = TripPacketDataSource(pipeline: pipeline, manifestMap: [volumeId: entry])
        let model = await TripPacketBuilder.build(
            documents: [(volumeId, "d41"), (volumeId, "d41a-1")],
            researchQuestion: nil, dataSource: dataSource)

        // The teeth: the stored citations are the formatter's, period and all. Were they the
        // fallback there would be nothing to double, and every assertion on the lines would pass.
        let pointed = model.targets.flatMap(\.pointedAt)
        let drawn = model.targets.flatMap(\.drawnFrom)
        try #require(pointed.count == 3, "expected three footnote seedings, got \(pointed.count)")
        try #require(drawn.count == 2, "expected two drawn-from seedings, got \(drawn.count)")
        for citation in pointed.map(\.citation) + drawn.map(\.citation) {
            #expect(citation.hasPrefix("_Foreign Relations of the United States_, 1952–1954"),
                    "not the formatter's citation: \(citation)")
            #expect(citation.hasSuffix("."), "the formatter's citation lost its period: \(citation)")
        }
        // Each citation as the lines must continue it: the formatter's text, less its period.
        let numbered = String(try #require(drawn.first { $0.documentId == "d41" }).citation.dropLast())
        let unnumbered = String(try #require(drawn.first { $0.documentId == "d41a-1" }).citation.dropLast())
        #expect(numbered.hasSuffix(", Document 41"))
        #expect(unnumbered.hasSuffix("(Washington, D.C.: Government Printing Office, 1983)"))
        return (model, numbered, unnumbered)
    }

    /// **The test #1392 asked for: the four continued-citation lines, built through the REAL
    /// chain** (`realChainPacket`). Every other test here writes its citation by hand, and
    /// #1322's end-to-end test passes `manifestMap: [:]`, so its citation was the
    /// `volumeId/documentId` fallback with no period to double; that is how "Document 41.,
    /// footnote 3" shipped.
    ///
    /// Each shape is one exact line. The editor list is why the guard below names the three
    /// JOINS rather than refusing ".," anywhere: a bare `!contains("., ")` fails on real text.
    @MainActor
    @Test("Packet lines continue a real formatter citation with one period, never two (#1392)")
    func realCitationJoinsCarryOnePeriod() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("packet-1392-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let (model, numbered, unnumbered) = try await Self.realChainPacket(in: dir)
        let lines = TripPacketExporter(model: model, projectName: "Test").export()
            .components(separatedBy: "\n")

        // The house form, one expectation per shape.
        #expect(lines.contains("  - \(numbered), footnote 3."), "numbered footnote line")
        #expect(lines.contains("  - \(numbered), footnote (no printed number recorded)."),
                "unnumbered footnote line")
        #expect(lines.contains("  - \(unnumbered), footnote 2."), "no-plain-number footnote line")
        // The drawn-from line names the file number alone: the builder cuts the note's "Secret."
        // off the designation the parser returns, and the line ends in the packet's own period.
        #expect(lines.contains("  - \(numbered) — file 611.93/12–854."),
                "numbered drawn-from line: \(lines.filter { $0.contains(" — file ") })")
        #expect(lines.contains("  - \(unnumbered) — file 611.93/12–954."),
                "no-plain-number drawn-from line: \(lines.filter { $0.contains(" — file ") })")
        // The inquiry's help-me-locate appendix repeats the unresolved lot's footnote line.
        #expect(lines.contains("      \(numbered), footnote 3."), """
            The pointed-at help-me-locate appendix must print the unresolved lot's footnote line \
            in the house form. Appendix-indented lines were: \
            \(lines.filter { $0.hasPrefix("      ") })
            """)

        // The class guard, over EVERY line that carries a citation: three pointed-at seedings,
        // two drawn-from seedings, and the appendix's one. An exact count, because a guard over
        // "at least" these lines would pass with the appendix silent — as it was before.
        let citationLines = lines.filter { $0.contains("_Foreign Relations of the United States_") }
        #expect(citationLines.count == 6, "the guard read \(citationLines.count) lines")
        for line in citationLines {
            for join in ["., footnote", ". — file", ".; "] {
                #expect(!line.contains(join), "\"\(join)\" — a citation's period doubled: \(line)")
            }
        }
    }

    /// The citation appendix interpolates a designation into NARA's template, mid-sentence, so it
    /// must be the file number alone. Built through the real chain, where the parser returns
    /// "611.93/12–854. Secret." for the note's designation: the appendix used to print "file
    /// 611.93/12–854. Secret., Central Decimal File, RG 59 …" — the ".," join #1392 removes
    /// elsewhere, with a classification marking inside a citation.
    @MainActor
    @Test("The citation appendix's template carries the file number, not the note's marking")
    func citationCribCarriesTheFileNumberAlone() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("packet-crib-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let (model, _, _) = try await Self.realChainPacket(in: dir)
        var withCrib = TripPacketExporter(model: model, projectName: "Test")
        withCrib.deliverables.includeCitationCrib = true
        let text = withCrib.export()
        let crib = try #require(text.components(separatedBy: "## Citing what you find").last,
                                "the appendix is on, so its heading must print")
        let prefill = crib.components(separatedBy: "\n")
            .filter { $0.hasPrefix("  ⟨Sender⟩") && $0.contains("Central Decimal File") }
        try #require(prefill.count == 1, "one decimal template line, got \(prefill)")
        #expect(prefill[0].contains(", file 611.93/12–854, 1950–1954 Central Decimal File, "),
                "the template must name the file number alone, then its filing band (#1407): \(prefill[0])")
        #expect(crib.contains("Example 5, telegram with date numbering"),
                "an en-dash date-form file is NARA's date-numbering example (#1407)")
        #expect(!prefill[0].contains("Secret"),
                "a classification marking is not part of a citation: \(prefill[0])")
        #expect(!prefill[0].contains(".,"), "a designation continued with \".,\": \(prefill[0])")
    }

    /// Indexes one fixture volume into a fresh database and returns its pipeline — the
    /// `ExternalCitationTests` recipe, so the packet reads exactly what a real index stores.
    private static func indexedPipeline(_ xml: String, volumeId: String,
                                        in dir: URL) async throws -> IndexingPipeline {
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(volumeId).xml"))
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume(volumeId)
        return pipeline
    }

    /// A seeding list past 8 rows discloses its exact remainder — the packet's truncation
    /// grammar, applied at the seeding grain (the design's answer to the old roster caps).
    @Test("A seeding list past the cap discloses its exact remainder")
    func seedingListsCapWithDisclosedRemainder() {
        let text = exporter().export()
        #expect(text.contains("…and 22 more documents, which the plan in FRUS Explorer lists."),
                "the 30-document class target must print 8 seedings and the exact remainder")
        #expect(!text.contains("Document 9 — file"),
                "rows past the cap must not print")
    }

    /// The chapter-4 fold: a seeding whose citation landed in a digitized unit says so on
    /// its own line, at the document grain the match actually has.
    @Test("A digitized document's seeding line carries the substitute marker")
    func substituteMarkerRidesTheSeeding() {
        let text = exporter().export()
        #expect(text.contains("Digitized or filmed: use M1284 Roll 5 (NAID 888) "
                              + "instead of pulling the original."))
        // The marker is per-document: the un-matched neighbour rows must not carry it.
        let markers = text.components(separatedBy: "Digitized or filmed: use").count - 1
        #expect(markers == 1, "exactly one seeded document matched the fixture substitute")
    }

    // MARK: - The claimant-aware access line (§3a)

    /// A divided lot's line states the worst COVERED status, names its series, and counts
    /// the unmeasured — one line, never a badge, never one claimant's status as the lot's.
    @Test("A divided lot's access line is claimant-aware")
    func dividedLotAccessLineIsClaimantAware() {
        let text = exporter().export()
        #expect(text.contains("Access: Restricted - Partly. That is the status of Records of the "
                              + "Policy Planning Staff, 1947-1953, one of the 2 series that claim "
                              + "this lot. NARA records no access status for 1 of them."))
    }

    /// The divided lot routes into the inquiry AS A QUESTION — which is what it is.
    @Test("A divided lot becomes an inquiry question")
    func dividedLotBecomesInquiryQuestion() {
        let text = exporter().export()
        #expect(text.contains("Questions:"))
        #expect(text.contains("NARA's catalog lists 2 series that claim Lot 64 D 199, 1 with "
                              + "no recorded access status. Which series should I consult"))
    }

    /// §3a's one crib fold: the no-box rule prints on central-file targets only.
    @Test("The no-box line prints on the central-file target only")
    func noBoxLineOnCentralTargetsOnly() {
        let text = exporter().export()
        let occurrences = text.components(separatedBy: "gives no box numbers here").count - 1
        #expect(occurrences == 1, """
            The oracle holds one central-file target; the rule must print there and nowhere \
            else — on a lot target it would be false (lots pull by box).
            """)
        let classSection = text.components(separatedBy: "### Central Decimal File 762.00")[1]
            .components(separatedBy: "### ")[0]
        #expect(classSection.contains("gives no box numbers here"))
    }

    // MARK: - The inquiry (deliverable c)

    /// A3 / A2: one draft per facility, and the topic sentence carried.
    @Test("The inquiry carries the project's topic and one heading per facility")
    func inquiryIsPerFacilityAndCarriesTheTopic() {
        let text = exporter().export()
        #expect(text.contains("Topic: US policy toward Berlin, 1948"))
        let inquiry = text.components(separatedBy: "## Advance inquiry")[1]
            .components(separatedBy: "## What this packet covers")[0]
        #expect(inquiry.components(separatedBy: "### National Archives at College Park").count == 2, """
            Expected exactly one College Park heading in the inquiry chapter. A2 requires sending \
            to only ONE address, so a facility must not be drafted twice.
            """)
    }

    /// D8: a project with no research question gets the instruction, not an empty paragraph.
    @Test("A project with no research question gets the placeholder")
    func missingResearchQuestionGetsPlaceholder() {
        let text = exporter(model: Self.oracleModel(researchQuestion: nil)).export()
        #expect(text.contains("Describe your research topic"), """
            An inquiry with a blank topic is the one thing A3 says never to send.
            """)
    }

    /// A3: the inquiry identifies resolved records by NARA's own four fields, with the link.
    @Test("The inquiry's records of interest carry A3's four-field line")
    func inquiryCarriesRecordsLine() {
        let text = exporter().export()
        let inquiry = text.components(separatedBy: "## Advance inquiry")[1]
            .components(separatedBy: "## What this packet covers")[0]
        #expect(inquiry.contains("RG 59 · Entry A1 558 · Records of the Policy Planning Staff, "
                                 + "1947-1953 · NAID 555\n"), """
            The effective-inquiry spec asks records be identified by RG + entry + series \
            title, with NAID links — the fields the builder used to compute and discard.
            """)
        #expect(inquiry.contains("https://catalog.archives.gov/id/555"))
    }

    /// A5: an unresolved lot's source notes appear VERBATIM, each with its FRUS citation,
    /// inside the inquiry — the advance route for exactly the citations NARA's FAQ says
    /// cannot be resolved "while researchers wait in a research room".
    @Test("Unresolved drawn-from citations appear verbatim as help-me-locate items")
    func unresolvedNotesQuotedInInquiry() {
        let text = exporter().export()
        let inquiry = text.components(separatedBy: "## Advance inquiry")[1]
            .components(separatedBy: "## What this packet covers")[0]
        #expect(inquiry.contains("Please help me locate"))
        #expect(inquiry.contains("Lot 71 D 483"))
        #expect(inquiry.contains("Cited as: Department of State, Lot 71 D 483, Box 2"),
                "the note must be quoted verbatim — staff match on the printed designation")
        #expect(inquiry.contains("FRUS 1948 II, Document 1"), "each note carries its FRUS citation")
        // The owner's wording (row 1.1's copy pass, answer 381) of the FAQ's explanation, which frames the ask.
        #expect(inquiry.contains("The National Archives may file them under other designations:"),
                "the FAQ's own explanation frames the ask")
        // The RESOLVED lot is not a locate request — it resolved.
        let locate = inquiry.components(separatedBy: "Please help me locate")[1]
        #expect(!locate.contains("- Lot 64 D 199"))
    }

    /// The pointed-at channel's help-me-locate: the same A5 rule, with the claim stated —
    /// "the editors cite it" is a different warrant than "the document came from it".
    @Test("Unresolved pointed-at citations get their own help-me-locate list, claim stated")
    func unresolvedPointedAtQuotedInInquiry() {
        let text = exporter().export()
        let inquiry = text.components(separatedBy: "## Advance inquiry")[1]
            .components(separatedBy: "## What this packet covers")[0]
        #expect(inquiry.contains("cite the following files in footnotes without printing"))
        #expect(inquiry.contains("Lot 99 Z 999"))
        #expect(inquiry.contains("Cited as: Memorandum of conversation, in Department of "
                                 + "State, Lot 99 Z 999, Box 4; not printed."))
        // The citation line above it, whole: this list repeats the footnote line, and a join
        // made here instead of through `footnoteLine(for:)` printed "Document 42., footnote 5"
        // with every other assertion in this test still passing (#1392 review).
        #expect(inquiry.contains("\n      FRUS 1948 II, Document 42, footnote 5.\n"), """
            The help-me-locate list must quote the footnote in the house form. Its lines were: \
            \(inquiry.components(separatedBy: "\n").filter { $0.hasPrefix("      ") })
            """)
    }

    // MARK: - The coverage report (§3c)

    /// The report prints the refs channel's reach in true denominators, and keeps a thin
    /// channel reading as sparse data.
    @Test("The coverage report states the refs channel's reach")
    func coverageReportStatesRefsReach() {
        let text = exporter().export()
        #expect(text.contains("## What this packet covers"))
        #expect(text.contains("FRUS Explorer read the footnotes of 53 documents. Of those documents, 2 cite a lot "
                              + "file, a library collection, or a central-file class."))
        // The owner dropped the sentence after it (row 1.1's copy pass, answer 380).
        #expect(text.contains("so a short list is expected.\n"))
        #expect(!text.contains("failed to look"))
    }

    /// An empty refs channel over a pre-1946 reading list is the filing practice, not a gap
    /// — and the report says which.
    @Test("An empty refs channel on a pre-1946 list gets the filing-practice sentence")
    func preWarEmptyRefsGetFilingPracticeSentence() {
        let model = TripPacketModel.build(
            groups: [
                (key: "class|763.72", label: "Central Decimal File 763.72",
                 category: .centralDecimalFile, repository: nil, lotAsPrinted: nil,
                 resolution: nil,
                 documents: Self.refs(5, note: "File No. 763.72/1234")),
            ],
            documentYears: [1914, 1915, 1916],
            unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil },
            referenceCoverage: .init(documentsWithReferences: 0, documentsScanned: 5),
            claimants: { _ in nil })
        let text = exporter(model: model).export()
        #expect(text.contains("that reflects how the records were filed, not a gap in what FRUS Explorer read"),
                """
            #784 measured the pre-war decades at 0/0/2 references at the shipped scope: lot \
            files and libraries are post-war practice, and since L63 took in the class, 3,680 of the \
            182,497 documents dated before 1946 carry a reference the channel takes (2.0%). The report \
            owes that sentence wherever the emptiness would otherwise read as a failed scan.
            """)
        // The packet no longer says it covers a footnote's class through the documents' own notes:
        // since L63 it reads the footnote's class itself.
        #expect(text.contains("For documents from before 1946, FRUS’s footnotes seldom cite a lot file, a "
                              + "presidential library, or a central file by its number."))
        #expect(!text.contains("already covers through the documents' own source notes"))
    }

    /// The folded chapters' homeless facts all land in the report: the substitute
    /// denominators, the layered warning, the citation rule, the restriction aggregate, and
    /// the unresolved remainder.
    @Test("The coverage report carries every homeless fact")
    func coverageReportCarriesHomelessFacts() {
        let text = exporter().export()
        let report = text.components(separatedBy: "## What this packet covers")[1]
        #expect(report.contains("FRUS Explorer checked 30 documents that cite a file number. Of those "
                                + "documents, 1 cites a file in a digitized range or on a filmed roll."))
        #expect(report.contains("partly digitized, but not the parts they name"))
        #expect(report.contains("the microfilm publication number"))
        #expect(report.contains("The one series that FRUS Explorer matched to this plan's source notes is restricted or has no "
                                + "recorded access status."))
        #expect(report.contains("NARA's catalog records an access status for 1 of the 2 series that claim it."))
        #expect(report.contains("A series with no recorded access status is one that NARA has not ruled on, not "
                                + "one that is open."))
        #expect(report.contains("FRUS Explorer found no source note for 4 of this plan's documents, so their access is "
                                + "unknown."), """
            The 4 unresolved documents must be disclosed. A report silently covering part of \
            a reading list reads as a clean bill of health for the rest.
            """)
    }

    // MARK: - Scoping (the export-scoping amendment)

    /// A scoped export is that repository's self-contained slice — and the coverage report
    /// still describes the whole plan, because the honesty block is not divisible.
    @Test("A repository-scoped export filters sections but keeps the whole-plan report")
    func scopedExportKeepsWholePlanReport() {
        var scoped = exporter()
        scoped.facilityScope = "National Archives at College Park"
        let text = scoped.export()
        #expect(text.contains("This packet covers only the National Archives at College Park, one of the plan's "
                              + "repositories."))
        #expect(text.contains("## What this packet covers"))
        #expect(text.contains("found no source note for 4 of this plan's documents"), "the report stays plan-level")
        #expect(!text.contains("### Confirm before you travel"),
                "the unplaced set belongs to the full-plan export")
        #expect(text.contains("listed under \"Confirm before you travel\" in the export of the whole "
                              + "plan."),
                "the scoped report must still point at the unplaced targets")
    }

    // MARK: - The citation appendix (§3a: opt-in, default off)

    /// The appendix does not print unless asked for.
    @Test("The citation crib is absent by default")
    func cribAbsentByDefault() {
        let text = exporter().export()
        #expect(!text.contains("Citing what you find"))
        #expect(!text.contains("Your publisher decides the form of your citations"))
    }

    /// With the appendix on: attribution not prescription, the deposited examples selected
    /// by the packet's own designations, pre-filled from its own fields — and the fixed
    /// Example-8 gate (any non-central target, not just lots).
    @Test("The opt-in crib attributes, quotes the deposited examples, and pre-fills")
    func cribAttributesWhenEnabled() {
        var withCrib = exporter()
        withCrib.deliverables.includeCitationCrib = true
        let text = withCrib.export()
        #expect(text.contains("Your publisher decides the form of your citations"))
        #expect(text.contains("reports that guidance as NARA's rather than prescribing it"))
        // The oracle's decimal designations are date-form, so Example 5 is the match.
        #expect(text.contains("Example 5, telegram with date numbering"))
        #expect(text.contains("611.93/12-854"), "NARA's example quoted verbatim, not paraphrased")
        #expect(text.contains("file 762.00/2-148"), "the packet's own file number is substituted")
        #expect(text.contains("⟨Sender⟩"), "what is read off the document stays a placeholder")
        // The lot example, pre-filled from the resolved lot's own fields.
        #expect(text.contains("also serves as a model"))
        #expect(text.contains("Entry P-5"), "Example 8 quoted verbatim")
        #expect(text.contains("Records of the Policy Planning Staff, 1947-1953, Entry A1 558, RG 59"),
                "the resolved lot's series title, entry and RG pre-fill NARA's form")
        // No subject-numeric designation in the oracle, so Example 7 must NOT print — an
        // example for a series type the packet does not hold would be noise wearing help's
        // clothes.
        #expect(!text.contains("Subject-Numeric File"), "no SNF designations in this packet")
    }

    /// The crib's decimal example is chosen by the file's numbering (#1407). FRUS prints the date
    /// form with an en dash — 63,343 of the 63,998 date-form file numbers the index stores, 99.0% —
    /// and `suffixYear` read only a hyphen, so an en-dash file got NARA's CONSECUTIVE-numbering
    /// example and a template with no filing band. One fixture per spelling: both must print
    /// Example 5 and the band.
    @Test("An en-dash date-form file gets Example 5 and its filing band, as a hyphen one does",
          arguments: ["611.93/12\u{2013}854", "611.93/12-854"])
    func cribReadsTheDateFormInEitherSpelling(_ designation: String) throws {
        let model = TripPacketModel.build(
            groups: [(key: "class|611.93", label: "Central Decimal File 611.93",
                      category: .centralDecimalFile, repository: nil, lotAsPrinted: nil,
                      resolution: nil,
                      documents: [.init(volumeId: "frus1952-54v01p1", documentId: "d5",
                                        citation: "FRUS 1952–1954 I, Document 5.",
                                        fileDesignation: designation,
                                        documentDay: nil,
                                        sourceNote: "Department of State, Central Files, \(designation).")])],
            documentYears: [1954], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        var withCrib = TripPacketExporter(model: model, projectName: "P")
        withCrib.deliverables.includeCitationCrib = true
        let text = withCrib.export()
        #expect(text.contains("Example 5, telegram with date numbering"),
                "\(designation) is date numbering, not NARA's consecutive example")
        #expect(!text.contains("Example 2, telegram with consecutive numbering"))
        let prefill = text.components(separatedBy: "\n")
            .filter { $0.hasPrefix("  ⟨Sender⟩") && $0.contains("Central Decimal File") }
        try #require(prefill.count == 1, "one decimal template line, got \(prefill)")
        #expect(prefill[0].contains("file \(designation), 1950–1954 Central Decimal File, RG 59"),
                "the template must carry the file's filing band: \(prefill[0])")
    }

    /// The crib's band is printed only from a year the file number carries and its document's own
    /// day does not contradict (#1407 review). frus1943/d394, dated 20 August 1943, prints
    /// `740.0011 EW/8–2045` — its own day under 1945 — so the template must not name 1945–1949;
    /// it leaves the band for the reader, as it does for a consecutive number. The same number on
    /// a document of 1 May 1943 is a later filing and keeps its band. Both are still NARA's
    /// date-numbering example: a misprinted date is a date.
    @Test("A file year that misprints its document's day prints no band; a later filing keeps its band",
          arguments: [(DecimalFileSegment.DocumentDay(year: 1943, month: 8, day: 20), ""),
                      (DecimalFileSegment.DocumentDay(year: 1943, month: 5, day: 1), "1945–1949 ")])
    func cribBandChecksTheDocumentsDay(_ day: DecimalFileSegment.DocumentDay, band: String) throws {
        let designation = "740.0011 EW/8–2045"
        let model = TripPacketModel.build(
            groups: [(key: "class|740.0011 EW", label: "Central Decimal File 740.0011 EW",
                      category: .centralDecimalFile, repository: nil, lotAsPrinted: nil,
                      resolution: nil,
                      documents: [.init(volumeId: "frus1943", documentId: "d394",
                                        citation: "FRUS 1943, Document 394.",
                                        fileDesignation: designation,
                                        documentDay: day,
                                        sourceNote: designation)])],
            documentYears: [1943], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        var withCrib = TripPacketExporter(model: model, projectName: "P")
        withCrib.deliverables.includeCitationCrib = true
        let text = withCrib.export()
        #expect(text.contains("Example 5, telegram with date numbering"))
        let prefill = text.components(separatedBy: "\n")
            .filter { $0.hasPrefix("  ⟨Sender⟩") && $0.contains("Central Decimal File") }
        try #require(prefill.count == 1, "one decimal template line, got \(prefill)")
        #expect(prefill[0].contains("file \(designation), \(band)Central Decimal File, RG 59"),
                "a document of \(day) must print \"\(band)\" before the series: \(prefill[0])")
    }

    /// The Example-8 gate defect, fixed: a packet holding ONLY a library target still gets
    /// the example NARA's own note extends to "all other records entries".
    @Test("Example 8 prints for non-central targets that are not lots")
    func example8GateCoversCollections() {
        let model = TripPacketModel.build(
            groups: [
                (key: "coll|Truman Library|PSF", label: "Truman Library, PSF",
                 category: .presidentialLibrary, repository: "Truman Library",
                 lotAsPrinted: nil, resolution: nil, documents: Self.refs(2)),
            ],
            documentYears: [1950], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        var withCrib = exporter(model: model)
        withCrib.deliverables.includeCitationCrib = true
        let text = withCrib.export()
        #expect(text.contains("also serves as a model"), """
            The old gate was `category == .lotFile`, which skipped collections and raw \
            targets NARA's note plainly covers (§3a named this a live defect to fix).
            """)
    }

    // MARK: - Rendering hygiene

    #if !SWIFT_PACKAGE // the app's renderer draws the PDF with CoreText, and these read it back with CoreGraphics
    /// The PDF share renders the exporter's own string — a readable multi-page PDF, driven
    /// through the real renderer and read back through CGPDFDocument.
    @Test("The PDF renderer paginates the packet into a readable PDF")
    func pdfRendersAndReadsBack() throws {
        let text = exporter().export()
        let url = try #require(TripPacketPDFRenderer.render(packet: text, title: "Berlin/1948"))
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(!url.lastPathComponent.contains("/") || url.lastPathComponent.hasSuffix(".pdf"))
        let document = try #require(CGPDFDocument(url as CFURL),
                                    "the produced file must be a PDF CoreGraphics can open")
        #expect(document.numberOfPages >= 1)
    }

    /// A long project name made a file name the file system refuses, so `render` returned `nil` and the sheet's Share
    /// PDF control disappeared with no error (lane EXPORT review round 1, #1498's class). Each title is long enough that
    /// the uncut name fails the write: by bytes and units alike, and — `ǖ` — by decomposed units alone.
    @Test("A project name too long for a file name still renders a PDF, its name cut on a character")
    func overlongTitleStillRenders() throws {
        let text = exporter().export()
        for title in [String(repeating: "Berlin Airlift ", count: 20), String(repeating: "\u{01D6}", count: 120)] {
            let url = try #require(TripPacketPDFRenderer.render(packet: text, title: title),
                                   "no PDF for a \(title.count)-character title")
            defer { try? FileManager.default.removeItem(at: url) }
            let name = url.lastPathComponent
            #expect(ExportFileName.length(of: name) <= ExportFileName.maxLength, "a name of length \(name.count)")
            #expect(name.hasPrefix("Archives Visit — ") && name.hasSuffix(".pdf"), "\(name.prefix(30))…")
            let stem = String(name.dropFirst("Archives Visit — ".count).dropLast(".pdf".count))
            #expect(!stem.isEmpty && title.hasPrefix(stem), "the title's own opening was not kept: \(stem.prefix(30))")
            #expect(CGPDFDocument(url as CFURL) != nil, "the produced file is not a PDF")
        }
    }
    #endif

    /// The PDF's name is the kit's rule, which a host names its own PDF by: the prefix, the title with its
    /// path separators written as `-`, and `.pdf`, the title cut on a whole character so the name fits the
    /// file system, which the two read-backs above hold through the app's renderer.
    @Test("The PDF's file name is the title's, cut on a character to fit the file system")
    func pdfFileNameFitsTheFileSystem() {
        #expect(TripPacketPDFRenderer.fileName(title: "Berlin/1948: Airlift\\Talks")
                == "Archives Visit — Berlin-1948- Airlift-Talks.pdf")
        for title in [String(repeating: "Berlin Airlift ", count: 20), String(repeating: "\u{01D6}", count: 120)] {
            let name = TripPacketPDFRenderer.fileName(title: title)
            #expect(ExportFileName.length(of: name) <= ExportFileName.maxLength, "a name of length \(name.count)")
            #expect(name.hasPrefix("Archives Visit — ") && name.hasSuffix(".pdf"), "\(name.prefix(30))…")
            let stem = String(name.dropFirst("Archives Visit — ".count).dropLast(".pdf".count))
            #expect(!stem.isEmpty && title.hasPrefix(stem), "the title's own opening was not kept: \(stem.prefix(30))")
            // And cut no shorter than it must be: the title's next character, past the spaces the cut lets go,
            // would not fit.
            let rest = title.dropFirst(stem.count)
            let spaces = rest.prefix(while: \.isWhitespace)
            let longer = stem + spaces + rest.dropFirst(spaces.count).prefix(1)
            #expect(ExportFileName.length(of: "Archives Visit — " + longer + ".pdf") > ExportFileName.maxLength,
                    "the stem was cut shorter than it must be: \(stem.count) characters")
        }
    }

    /// A packet a researcher emails to archivists should not say "1 claimants". Found by
    /// reading the output.
    @Test("Counted sentences agree in number")
    func countedSentencesAgree() {
        let text = exporter().export()
        #expect(text.contains("NARA records no access status for 1 of them."))
        #expect(text.contains("cited in 1 footnote)"))
        for wrong in ["1 claimants", "1 footnotes)", " 1 documents", "document(s)"] {
            #expect(!text.contains(wrong), "the packet printed \"\(wrong)\"")
        }
    }

    /// Every section has a defined empty behaviour, and none of them is silence.
    @Test("An empty packet still says what it could not do")
    func emptyPacketStillSpeaks() {
        let empty = TripPacketModel.build(
            groups: [], documentYears: [], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        let text = exporter(model: empty).export()
        #expect(text.contains("0 research targets"))
        #expect(text.contains("no inquiry to draft"))
        #expect(text.contains("so it cannot say whether one exists"),
                "the substitutes coverage line prints unconditionally")
        #expect(!text.isEmpty)
    }

    // MARK: - The edited topic sentence (Phase 0 — the missing writer's route)

    /// The exporter reads the EDITED value, never the stored note — the rule
    /// `TripPacketTopicSentence`'s doc comment states.
    @Test("An edited topic sentence replaces the seeded research question in the drafts")
    func editedTopicOverridesSeed() {
        var model = Self.oracleModel(researchQuestion: "US policy toward Berlin, 1948")
        model.topicSentence.edited = "The airlift's supply arithmetic, June-December 1948."
        let text = exporter(model: model).export()
        #expect(text.contains("Topic: The airlift's supply arithmetic, June-December 1948."))
        #expect(!text.contains("Topic: US policy toward Berlin, 1948"),
                "the stored project note must never reach the draft once an edit exists")
    }

    // MARK: - The crib's examples are chosen by form (#1514's fold-in)

    /// A one-target central-file plan whose documents carry `designations`, in order.
    private static func centralPlan(_ designations: [String]) -> TripPacketModel {
        TripPacketModel.build(
            groups: [(key: "class|mixed", label: "Central Files", category: .centralDecimalFile,
                      repository: nil, lotAsPrinted: nil, resolution: nil,
                      documents: designations.enumerated().map { i, designation in
                          .init(volumeId: "frus1964-68v30", documentId: "d\(i + 1)",
                                citation: "FRUS 1964–1968 XXX, Document \(i + 1).",
                                fileDesignation: designation, documentDay: nil,
                                sourceNote: "Department of State, Central Files, \(designation).")
                      })],
            documentYears: [1966], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
    }

    /// The template lines of the crib's `heading` example.
    private static func cribPrefill(_ model: TripPacketModel, heading: String) -> [String] {
        var withCrib = TripPacketExporter(model: model, projectName: "P")
        withCrib.deliverables.includeCitationCrib = true
        return withCrib.export().components(separatedBy: "\n")
            .filter { $0.hasPrefix("  ⟨Sender⟩") && $0.contains(heading) }
    }

    /// A folder title that opens with a digit (`1966 FE Weekly Staff Meetings`, frus1964-68v30/d227's
    /// shape) is not a decimal file number; the example takes the first designation that is one.
    @Test("The Central Decimal File example is a decimal file number, not the first digit-led title")
    func cribDecimalExampleIsADecimalNumber() throws {
        let prefill = Self.cribPrefill(Self.centralPlan(["1966 FE Weekly Staff Meetings", "611.93/12–854"]),
                                       heading: "Central Decimal File")
        try #require(prefill.count == 1, "one decimal template line, got \(prefill)")
        #expect(prefill[0].contains("file 611.93/12–854,"), "the decimal example: \(prefill[0])")
    }

    /// A record number (`Document Number 89075018`, frus1989-92v31/d6's STARS citation) is not a
    /// Subject-Numeric designator; the example takes the first designation that is one.
    @Test("The Subject-Numeric example is a designator, not the first letter-led value")
    func cribSubjectNumericExampleIsADesignator() throws {
        let prefill = Self.cribPrefill(Self.centralPlan(["Document Number 89075018", "POL 17-3 JORDAN"]),
                                       heading: "Subject-Numeric File")
        try #require(prefill.count == 1, "one Subject-Numeric template line, got \(prefill)")
        #expect(prefill[0].contains("file POL 17-3 JORDAN,"), "the Subject-Numeric example: \(prefill[0])")
    }

    /// The example came from the plan's first target of its kind, whether or not the reader had excluded it, so a packet could show
    /// how to cite a record that it leaves out (row L175, the owner's answer 821).
    @Test("The citation examples come from the targets in the packet, not from those you excluded")
    func cribLeavesOutExcludedTargets() {
        // Two lots, 60 D 0 and 60 D 1, each with a series of its own, and a file of the central files.
        let model = Self.accessPlan(series: 2, restricted: 0)
        func crib(excluding keys: Set<String>) -> String {
            var exporter = TripPacketExporter(model: model, projectName: "P")
            exporter.overlay = ArchiveVisitOverlay(excludedKeys: keys)
            return exporter.citationCrib
        }
        let whole = crib(excluding: [])
        #expect(whole.contains("### Central Decimal File") && whole.contains("For Lot 60 D 0: "), "fixture guard: \(whole)")
        let withoutTheFile = crib(excluding: ["class|794.00"])
        #expect(!withoutTheFile.contains("### Central Decimal File"), "\(withoutTheFile)")
        #expect(withoutTheFile.contains("For Lot 60 D 0: "))
        let withoutTheFirstLot = crib(excluding: ["lot|60D0"])
        #expect(withoutTheFirstLot.contains("For Lot 60 D 1: ") && !withoutTheFirstLot.contains("Lot 60 D 0"), "\(withoutTheFirstLot)")
        #expect(crib(excluding: Set(model.targets.map(\.key))).contains("NARA's guidance gives no worked example for the kinds of series in "
                                                                       + "this packet."))
    }

    /// A one-target plan holding a Subject-Numeric block cited through the National Archives —
    /// the target #1543 keeps on its v2 key, `coll|National Archives|Central Files 1970–73`.
    private static func blockPlan(designation: String?,
                                  category: SourceProvenanceCategory = .subjectNumericFile) -> TripPacketModel {
        TripPacketModel.build(
            groups: [(key: "coll|National Archives|Central Files 1970–73",
                      label: "National Archives, Central Files 1970–73", category: category,
                      repository: "National Archives", lotAsPrinted: nil, resolution: nil,
                      documents: [.init(volumeId: "frus1969-76ve07", documentId: "d110",
                                        citation: "FRUS 1969–1976 E–7, Document 110.",
                                        fileDesignation: designation, documentDay: nil,
                                        sourceNote: "Source: National Archives, RG 59, Central Files 1970–73, AID (US) INDIA. Secret.")])],
            documentYears: [1971], unresolvedLotCount: 0, unresolvedDocumentCount: 0,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
    }

    /// #1543: a Subject-Numeric target is a central-file target whichever key it sits on. NARA
    /// asks that a central-file citation carry no box number and gives Example 7 for the
    /// Subject-Numeric File; Example 8 is for records "other than those of the Department of State
    /// central files". Before #1543 this target was a NARA collection: no no-box line, Example 8.
    /// `AID (US) INDIA` is an organization-file designation the crib's own form test refuses, so
    /// the example is reached by the target's category.
    @Test("A National-Archives-led Subject-Numeric target gets the no-box line and Example 7, not Example 8")
    func subjectNumericBlockTargetIsACentralFileTarget() throws {
        let model = Self.blockPlan(designation: "AID (US) INDIA")
        #expect(model.targets.first?.form == .collection)
        #expect(!TripPacketExporter.isSubjectNumericDesignation("AID (US) INDIA"))
        var withCrib = TripPacketExporter(model: model, projectName: "P")
        withCrib.deliverables.includeCitationCrib = true
        let text = withCrib.export()
        #expect(text.components(separatedBy: "gives no box numbers here").count - 1 == 1)
        let prefill = Self.cribPrefill(model, heading: "Subject-Numeric File")
        try #require(prefill.count == 1, "one Subject-Numeric template line, got \(prefill)")
        #expect(prefill[0].contains("file AID (US) INDIA,"), "the Subject-Numeric example: \(prefill[0])")
        #expect(text.contains("Example 7, airgram"))
        #expect(!text.contains("also serves as a model"), "Example 8 is for non-central records")
        #expect(Self.cribPrefill(model, heading: "Central Decimal File").isEmpty)
    }

    /// The other side of each conjunct. A Subject-Numeric target whose row gives only its block
    /// has no designation to put in the template, so the crib prints no Example 7 — and still no
    /// Example 8, because the target is a central file. The same key under a NARA-collection
    /// category is not a central-file target: Example 8, no no-box line.
    @Test("Example 7 needs a designation, and a central-file target never gets Example 8")
    func subjectNumericExampleNeedsADesignation() {
        let blockOnly = Self.blockPlan(designation: nil)
        var withCrib = TripPacketExporter(model: blockOnly, projectName: "P")
        withCrib.deliverables.includeCitationCrib = true
        let text = withCrib.export()
        #expect(text.contains("gives no box numbers here"))
        #expect(Self.cribPrefill(blockOnly, heading: "Subject-Numeric File").isEmpty)
        #expect(!text.contains("also serves as a model"))

        let collection = Self.blockPlan(designation: "AID (US) INDIA", category: .naraCollection)
        var collectionCrib = TripPacketExporter(model: collection, projectName: "P")
        collectionCrib.deliverables.includeCitationCrib = true
        let collectionText = collectionCrib.export()
        #expect(!collectionText.contains("gives no box numbers here"))
        #expect(collectionText.contains("also serves as a model"))
        #expect(Self.cribPrefill(collection, heading: "Subject-Numeric File").isEmpty)
    }

    /// With neither shape present the crib prints neither example (one fixture per predicate).
    @Test("A plan holding only titles and record numbers gets neither central example")
    func cribPrintsNoExampleForTitlesAlone() {
        let model = Self.centralPlan(["1966 FE Weekly Staff Meetings", "Document Number 89075018"])
        #expect(Self.cribPrefill(model, heading: "Central Decimal File").isEmpty)
        #expect(Self.cribPrefill(model, heading: "Subject-Numeric File").isEmpty)
    }

    /// The two predicates over the shapes the corpus stores, each branch with a fixture: a personnel
    /// file and a dotless number are decimal file numbers; a four-digit folder year and a Numerical
    /// File number printed with a dash are not. An organization file and a number-less designator are
    /// Subject-Numeric; a record number after a capitalised word (STARS) and a Paris Peace Conference
    /// number are not.
    @Test("The crib's form tests", arguments: [
        ("123 Stuart, J. Leighton", true, false), ("320/9–760", true, false), ("611.93/12–854", true, false),
        ("1966 FE Weekly Staff Meetings", false, false), ("7490/–1", false, false),
        ("UN 6 CHICOM", false, true), ("POL IRAN-U.S.", false, true), ("POL 17-3 JORDAN", false, true),
        ("STARS 199120884–0", false, false), ("Paris Peace Conf. 840.48/1", false, false),
    ])
    func cribFormTests(_ designation: String, _ decimal: Bool, _ subjectNumeric: Bool) {
        #expect(TripPacketExporter.isDecimalFileDesignation(designation) == decimal)
        #expect(TripPacketExporter.isSubjectNumericDesignation(designation) == subjectNumeric)
    }

    // MARK: - Divided lots in the access block (#1514's fold-in, #1205's residue)

    /// A plan whose lot NARA divides across two series: the lot resolves to no single series since
    /// #1205, so it adds no row to the triage. `extra` adds a resolved lot whose series' access
    /// status is `extraStatus`; `statuses` gives each claimant's measured access status, `nil` for
    /// none; `unresolved` documents cite nothing the app resolved.
    private static func dividedPlan(statuses: [String?], extra: Bool = false,
                                    extraStatus: String = "Unrestricted",
                                    unresolved: Int = 0) -> TripPacketModel {
        let claimantIds = statuses.indices.map { "c\($0)" }
        var groups: [(key: String, label: String, category: SourceProvenanceCategory?,
                      repository: String?, lotAsPrinted: String?,
                      resolution: ArchivalResolution?,
                      documents: [TripPacketModel.Group.DocumentRef])] = [
            (key: "lot|57D284", label: "Lot 57 D 284", category: .lotFile,
             repository: "Department of State", lotAsPrinted: "57 D 284", resolution: nil,
             documents: refs(2, volume: "frus1955-57v10")),
        ]
        if extra {
            groups.append((key: "lot|64D199", label: "Lot 64 D 199", category: .lotFile,
                           repository: "Department of State", lotAsPrinted: "64 D 199",
                           resolution: lotResolution, documents: refs(1, volume: "frus1948v03")))
        }
        return TripPacketModel.build(
            groups: groups,
            documentYears: [1956], unresolvedLotCount: 0, unresolvedDocumentCount: unresolved,
            researchQuestion: nil,
            facts: { naId in
                if naId == "555" { return SeriesFactsIndex.Facts(accessStatus: extraStatus, accessRestrictions: [],
                                                useStatus: nil, useRestrictions: [], extent: nil,
                                                referenceUnit: nil, findingAids: [], years: nil) }
                guard let index = claimantIds.firstIndex(of: naId), let status = statuses[index]
                else { return nil }
                return SeriesFactsIndex.Facts(accessStatus: status, accessRestrictions: [], useStatus: nil,
                             useRestrictions: [], extent: nil, referenceUnit: nil,
                             findingAids: [], years: nil)
            },
            claimants: { lot in
                guard lot == "57 D 284" else { return nil }
                return claimantIds.map {
                    LotClaimant(naId: $0, title: "Series \($0)", recordGroup: "59",
                                hmsMlrEntryNumbers: nil, dateRange: nil, evidence: "controlNumber")
                }
            })
    }

    /// The coverage report, where the access block prints.
    private static func coverage(_ model: TripPacketModel) -> String {
        TripPacketExporter(model: model, projectName: "P").export()
            .components(separatedBy: "## What this packet covers").last ?? ""
    }

    /// A plan whose only resolvable citation is a divided lot used to print nothing about access:
    /// the block was gated on the triage, which a divided lot never reaches.
    @Test("A plan whose only resolvable lot is divided still gets the access lines")
    func dividedLotAloneOpensTheAccessBlock() {
        let text = Self.coverage(Self.dividedPlan(statuses: ["Restricted - Fully", "Unrestricted"]))
        #expect(text.contains("This plan cites 1 lot file that NARA divides across several series."),
                "the divided lot's opening: \(text)")
        #expect(text.contains("NARA's catalog records an access status for both series that claim it."),
                "the claimant line: \(text)")
        #expect(text.contains("In that lot, at least one series that claims it is restricted or has no recorded "
                              + "access status."))
        #expect(!text.contains("as unrestricted"), "an all-clear printed beside a closed claimant: \(text)")
    }

    /// The all-clear sentence printed beside a closed claimant, because only the resolved lot was
    /// counted. One fixture per conjunct of an unclear divided lot: a restricted claimant, and an
    /// unmeasured one.
    @Test("The all-clear waits for every divided lot's claimants", arguments: [
        ["Restricted - Fully", "Unrestricted"],
        ["Unrestricted", nil],
    ] as [[String?]])
    func allClearWaitsForDividedLots(_ statuses: [String?]) {
        let text = Self.coverage(Self.dividedPlan(statuses: statuses, extra: true))
        #expect(!text.contains("NARA's catalog records as unrestricted every series"),
                "the all-clear printed beside an unclear divided lot: \(text)")
        #expect(text.contains("For every source note that FRUS Explorer matched to a single NARA series, NARA's catalog "
                              + "records that series as unrestricted."), "\(text)")
        #expect(text.contains("In that lot, at least one series that claims it is restricted or has no recorded "
                              + "access status."), "\(text)")
    }

    /// A flagged resolved series used to silence the divided lots: the plan-level count is over the
    /// resolved series, which a divided lot is not one of, so a closed claimant went unmentioned
    /// beside it (#1514, review round 1). One fixture per conjunct of an unclear divided lot, as
    /// above.
    @Test("A flagged count says how many unclear divided lots it leaves out", arguments: [
        ["Restricted - Fully", "Unrestricted"],
        ["Unrestricted", nil],
    ] as [[String?]])
    func flaggedCountNamesTheDividedLots(_ statuses: [String?]) {
        let text = Self.coverage(Self.dividedPlan(statuses: statuses, extra: true,
                                                  extraStatus: "Restricted - Fully"))
        #expect(text.contains("The one series that FRUS Explorer matched to this plan's source notes is restricted or has "
                              + "no recorded access status."), "the flagged count: \(text)")
        #expect(text.contains("That count leaves out 1 lot file that NARA divides across several series."),
                "the divided lot beside a flagged series: \(text)")
        #expect(text.contains("In that lot, at least one series that claims it is restricted or has no recorded "
                              + "access status."), "\(text)")
    }

    /// Its control: with every claimant measured and unrestricted, the divided lot is stated clear, and no sentence
    /// warns of it. Since row Copy-5 the block says what a divided lot is wherever it counts one, so the lot is named
    /// here too.
    @Test("A flagged count with clear divided lots warns of no divided lot")
    func flaggedCountWithClearDividedLots() {
        let text = Self.coverage(Self.dividedPlan(statuses: ["Unrestricted", "Unrestricted"], extra: true,
                                                  extraStatus: "Restricted - Fully"))
        #expect(text.contains("The one series that FRUS Explorer matched to this plan's source notes is restricted or has "
                              + "no recorded access status."))
        #expect(text.contains("The catalog records each of those series as unrestricted."), "\(text)")
        #expect(!text.contains("at least one series that claims it is restricted"), "\(text)")
    }

    /// The control: every claimant measured and unrestricted, so the all-clear is true.
    @Test("The all-clear prints when every divided lot's claimants are measured and unrestricted")
    func allClearPrintsWhenDividedLotsAreClear() {
        let text = Self.coverage(Self.dividedPlan(statuses: ["Unrestricted", "Unrestricted"], extra: true))
        #expect(text.contains("The catalog records each of those series as unrestricted."), "\(text)")
        #expect(text.contains("Unrestricted access does not mean that every record is available"), "\(text)")
    }

    /// With nothing resolved at all, there is no series for the all-clear to speak for. The documents are ones with no source
    /// note, which is all the count holds: it said that they "cite no series that FRUS Explorer could match" (row L175).
    @Test("A plan with only unresolved documents makes no all-clear claim")
    func unresolvedOnlyMakesNoAllClear() {
        let model = TripPacketModel.build(
            groups: [], documentYears: [1956], unresolvedLotCount: 0, unresolvedDocumentCount: 3,
            researchQuestion: nil, facts: { _ in nil }, claimants: { _ in nil })
        let text = Self.coverage(model)
        #expect(text.contains("FRUS Explorer found no source note for 3 of this plan's documents, so their access is unknown."))
        #expect(!text.contains("cite no series"))
        #expect(!text.contains("as unrestricted"))
    }

    // MARK: - The central files in the access block (row L175, the owner's answer 816)

    /// `count` series under lots of their own, `restricted` of them partly restricted and the rest open, with the central
    /// file, divided lots and noteless documents a plan of one volume has beside them.
    private static func accessPlan(series count: Int, restricted: Int, centralFile: Bool = true, dividedLots: [[String]] = [],
                                   withoutNote: Int = 0) -> TripPacketModel {
        var groups: [(key: String, label: String, category: SourceProvenanceCategory?, repository: String?, lotAsPrinted: String?,
                      resolution: ArchivalResolution?, documents: [TripPacketModel.Group.DocumentRef])] = []
        for i in 0..<count {
            groups.append((key: "lot|60D\(i)", label: "Lot 60 D \(i)", category: .lotFile, repository: "Department of State",
                           lotAsPrinted: "60 D \(i)",
                           resolution: ArchivalResolution(naId: "s\(i)", catalogURL: "https://catalog.archives.gov/id/\(i)",
                                                          title: "Series \(i)", recordGroup: "59", matchType: "lot",
                                                          hmsMlrEntryNumbers: nil, levelOfDescription: "series", seriesNaId: nil,
                                                          seriesTitle: nil, seriesHmsMlrEntryNumbers: nil),
                           documents: refs(1, volume: "frus1958-60v01p\(i)")))
        }
        for i in dividedLots.indices {
            groups.append((key: "lot|70D\(i)", label: "Lot 70 D \(i)", category: .lotFile, repository: "Department of State",
                           lotAsPrinted: "70 D \(i)", resolution: nil, documents: refs(1, volume: "frus1958-60v02p\(i)")))
        }
        if centralFile {
            groups.append((key: "class|794.00", label: "Central Decimal File 794.00", category: .centralDecimalFile, repository: nil,
                           lotAsPrinted: nil, resolution: nil,
                           documents: refs(2, volume: "frus1958-60v16", designation: { "794.00/\($0)–158" })))
        }
        func status(_ value: String) -> SeriesFactsIndex.Facts {
            .init(accessStatus: value, accessRestrictions: [], useStatus: nil, useRestrictions: [], extent: nil,
                  referenceUnit: nil, findingAids: [], years: nil)
        }
        return TripPacketModel.build(
            groups: groups, documentYears: [1959], unresolvedLotCount: 0, unresolvedDocumentCount: withoutNote, researchQuestion: nil,
            facts: { naId in
                if naId.hasPrefix("s"), let i = Int(naId.dropFirst()) { return status(i < restricted ? "Restricted - Partly" : "Unrestricted") }
                let parts = naId.dropFirst().split(separator: "-").compactMap { Int($0) }
                guard naId.hasPrefix("d"), parts.count == 2 else { return nil }
                return status(dividedLots[parts[0]][parts[1]])
            },
            claimants: { lot in
                guard lot.hasPrefix("70 D "), let i = Int(lot.dropFirst(5)) else { return nil }
                return dividedLots[i].indices.map {
                    LotClaimant(naId: "d\(i)-\($0)", title: "Claimant \($0)", recordGroup: "59", hmsMlrEntryNumbers: nil,
                                dateRange: nil, evidence: "controlNumber")
                }
            })
    }

    /// A plan of central files alone said nothing about access, in the 35 volumes whose every source note cites them.
    @Test("A plan of central files alone says that NARA lists them as partly restricted")
    func centralFilesAloneOpenTheAccessBlock() {
        let text = Self.coverage(Self.accessPlan(series: 0, restricted: 0))
        #expect(text.components(separatedBy: "\n").contains(
            "This plan cites the Department of State's central files, which NARA's catalog lists as partly restricted."), "\(text)")
        #expect(!text.contains("unrestricted"), "nothing here is known to be open: \(text)")
    }

    /// *FRUS*, 1948, Volume VIII, as its packet printed it: 865 of its 894 documents are in the central files, and the packet
    /// said that every series it cites is open.
    @Test("Beside open series, the central files are named, and the noteless documents are counted as that")
    func openSeriesBesideTheCentralFiles() throws {
        let text = Self.coverage(Self.accessPlan(series: 4, restricted: 0, withoutNote: 3))
        #expect(text.contains("""
            NARA's catalog records as unrestricted every series that FRUS Explorer matched to this plan's source notes.
            Unrestricted access does not mean that every record is available, so confirm with staff.
            This plan also cites the Department of State's central files, which NARA's catalog lists as partly restricted.
            FRUS Explorer found no source note for 3 of this plan's documents, so their access is unknown.
            """), "\(text)")
        #expect(!text.contains("every series this packet cites"))
    }

    /// *FRUS*, 1958–1960, Volume XVI over its source notes: nine series, five of them restricted, and three divided lots, whose
    /// 18 series all have a status, eleven of them one lot's and all open.
    @Test("Beside restricted series and divided lots, the block reads as the owner approved it")
    func restrictedSeriesDividedLotsAndTheCentralFiles() {
        let open = Array(repeating: "Unrestricted", count: 11)
        let text = Self.coverage(Self.accessPlan(
            series: 9, restricted: 5,
            dividedLots: [open, ["Restricted - Partly", "Unrestricted", "Unrestricted", "Unrestricted"],
                          ["Unrestricted", "Restricted - Partly", "Unrestricted"]], withoutNote: 69))
        #expect(text.contains("""
            Of the 9 series that FRUS Explorer matched to this plan's source notes, 5 are restricted or have no recorded access status.
            That count leaves out 3 lot files that NARA divides across several series.
            NARA's catalog records an access status for all 18 series that claim them.
            In 2 of those 3 lots, at least one series that claims it is restricted or has no recorded access status.
            The row of each affected target gives its access status. Staff cannot pull records from a closed series, so ask about these series in your inquiry, before you arrive.
            This plan also cites the Department of State's central files, which NARA's catalog lists as partly restricted.
            FRUS Explorer found no source note for 69 of this plan's documents, so their access is unknown.
            """), "\(text)")
    }

    /// The coverage report of `model` with `keys` excluded, for one repository where `facility` names one.
    private static func coverage(_ model: TripPacketModel, excluding keys: Set<String>, facility: String? = nil) -> String {
        var exporter = TripPacketExporter(model: model, projectName: "P")
        exporter.overlay = ArchiveVisitOverlay(excludedKeys: keys)
        exporter.facilityScope = facility
        return exporter.coverageReport
    }

    /// The counts took in every target of the plan, so a packet told its reader to ask about series they had excluded (row L175, the
    /// owner's answers 821 and 853).
    @Test("The access counts leave out what you excluded, and say so first")
    func accessCountsLeaveOutExcludedTargets() throws {
        // Lots 60 D 0 to 60 D 4, the first three restricted; two divided lots, 70 D 0 with a restricted claimant; the central files.
        let model = Self.accessPlan(series: 5, restricted: 3,
                                    dividedLots: [["Restricted - Partly", "Unrestricted"], ["Unrestricted", "Unrestricted"]], withoutNote: 2)
        let whole = "Of the 5 series that FRUS Explorer matched to this plan's source notes, 3 are restricted or have no recorded access status."
        // None excluded: the block opens on its counts, as before.
        #expect(Self.coverage(model, excluding: []) == TripPacketExporter(model: model, projectName: "P").coverageReport)
        #expect(Self.coverage(model).contains(whole) && !Self.coverage(model).contains("leaves out the"))

        let one = Self.coverage(model, excluding: ["lot|60D0"])
        #expect(one.contains("""
            What follows about access leaves out the target you excluded.
            Of the 4 series that FRUS Explorer matched to this plan's source notes, 2 are restricted or have no recorded access status.
            That count leaves out 2 lot files that NARA divides across several series.
            """), "\(one)")

        let two = Self.coverage(model, excluding: ["lot|60D0", "lot|70D0"])
        #expect(two.contains("""
            What follows about access leaves out the 2 targets you excluded.
            Of the 4 series that FRUS Explorer matched to this plan's source notes, 2 are restricted or have no recorded access status.
            That count leaves out 1 lot file that NARA divides across several series.
            """), "\(two)")

        // The central files, and what a repository's packet says of the whole plan.
        let central = Self.coverage(model, excluding: ["class|794.00"])
        #expect(!central.contains("central files"), "\(central)")
        let place = try #require(model.repositoryNames.first)
        let scoped = Self.coverage(model, excluding: ["lot|60D0", "lot|70D0"], facility: place)
        #expect(scoped.contains("What follows about access leaves out the 2 targets you excluded.\nOf the 4 series"), "\(scoped)")
    }

    /// With every target excluded, only the documents with no source note are left to speak of; and where the block has nothing to
    /// say, neither has its first line.
    @Test("With every target excluded, the access block has only the documents with no source note")
    func accessBlockWithEveryTargetExcluded() {
        let plan = Self.accessPlan(series: 2, restricted: 1, withoutNote: 3)
        let keys = Set(plan.targets.map(\.key))
        #expect(keys.count == 3)
        #expect(Self.coverage(plan, excluding: keys).contains("""
            What follows about access leaves out the 3 targets you excluded.
            FRUS Explorer found no source note for 3 of this plan's documents, so their access is unknown.
            """))
        let noted = Self.accessPlan(series: 2, restricted: 1)
        #expect(!Self.coverage(noted, excluding: Set(noted.targets.map(\.key))).contains("What follows about access"))
    }

    /// One document, and all of two series: the forms the counts above don't reach.
    @Test("The access block's forms for one document and for two series")
    func accessBlockAtOneAndTwo() {
        let text = Self.coverage(Self.accessPlan(series: 2, restricted: 2, centralFile: false, withoutNote: 1))
        #expect(text.contains("Both series that FRUS Explorer matched to this plan's source notes are restricted or have no recorded "
                              + "access status."), "\(text)")
        #expect(text.contains("FRUS Explorer found no source note for 1 of this plan's documents, so its access is unknown."))
        #expect(!text.contains("central files"), "this plan cites none: \(text)")
    }

    /// Which central-file targets NARA lists as partly restricted. The Numerical File and the Paris Peace Conference's records
    /// are open, and 24 notes of theirs name no case or class, so that their targets are keyed on the note's own words, as a
    /// withheld document's is.
    @Test("The Numerical File and the Paris Peace Conference's records are not called partly restricted", arguments: [
        ("class|794.00", "frus1958-60v16", "Source: Department of State, Central Files, 794.00/1–158.", SourceProvenanceCategory.centralDecimalFile, true),
        ("r|Source: Department of State, Central Files. 3 pages not declassified.", "frus1958-60v05mSupp",
         "Source: Department of State, Central Files. 3 pages not declassified.", .centralDecimalFile, true),
        ("r|Source: Department of State, Central Files, INCO Poultry EEC. Limited Official Use.", "frus1961-63v13",
         "Source: Department of State, Central Files, INCO Poultry EEC. Limited Official Use.", .subjectNumericFile, true),
        ("nf|4478", "frus1907p1", "File No. 4478/1.", .centralDecimalFile, false),
        ("r|File No. 6663–1.", "frus1907p2", "File No. 6663–1.", .centralDecimalFile, false),
        ("rg256|184.01102", "frus1919Parisv11", "Paris Peace Conf. 184.01102/146", .centralDecimalFile, false),
        ("r|Paris Peace Conf. 8611.0146/1", "frus1919Parisv02", "Paris Peace Conf. 8611.0146/1", .centralDecimalFile, false),
        ("lot|60D1", "frus1958-60v01", "Source: Department of State, Lot 60 D 1.", .lotFile, false),
    ])
    func partlyRestrictedCentralFiles(_ key: String, _ volume: String, _ note: String, _ category: SourceProvenanceCategory,
                                      _ expected: Bool) throws {
        let model = TripPacketModel.build(
            groups: [(key: key, label: "A file", category: category, repository: nil, lotAsPrinted: nil, resolution: nil,
                      documents: Self.refs(1, volume: volume, note: note))],
            documentYears: [1950], unresolvedLotCount: 0, unresolvedDocumentCount: 0, researchQuestion: nil,
            facts: { _ in nil }, claimants: { _ in nil })
        let target = try #require(model.targets.first)
        #expect(TripPacketExporter.isPartlyRestrictedCentralFile(target) == expected, "\(key)")
        #expect(Self.coverage(model).contains("the Department of State's central files") == expected, "\(key)")
    }

    // MARK: - At the Central Intelligence Agency (row L182, the owner's answer 950)

    /// A lot at College Park, a job of the Central Intelligence Agency's and its records with no job number, one document the Department of
    /// State still holds, and a target nothing places. The counts' suite reads it too.
    static func intelligencePlan(lot: Bool = true) -> TripPacketModel {
        var groups: [(key: String, label: String, category: SourceProvenanceCategory?, repository: String?, lotAsPrinted: String?,
                      resolution: ArchivalResolution?, documents: [TripPacketModel.Group.DocumentRef])] = [
            (key: "coll|Central Intelligence Agency|Job 79–01228A", label: "DDO Files, Job 79–01228A, Central Intelligence Agency", category: .intelligence,
             repository: "Central Intelligence Agency", lotAsPrinted: nil, resolution: nil, documents: refs(2, volume: "frus1951-54Iran")),
            (key: "coll|Central Intelligence Agency|No job number", label: "No job number, Central Intelligence Agency", category: .intelligence,
             repository: "Central Intelligence Agency", lotAsPrinted: nil, resolution: nil, documents: refs(1, volume: "frus1964-68v23")),
        ]
        if lot {
            groups += [
                (key: "r|1982", label: "Central Foreign Policy File, RG 59, Department of State", category: .centralForeignPolicyFile,
                 repository: "Department of State", lotAsPrinted: nil, resolution: nil, documents: refs(1, volume: "frus1981-88v13")),
                (key: "lot|60D1", label: "Lot 60 D 1", category: .lotFile, repository: "Department of State",
                 lotAsPrinted: "60 D 1", resolution: nil, documents: refs(2, volume: "frus1958-60v01")),
                (key: "r|Quai d'Orsay", label: "Archives of the French Ministry of Foreign Affairs", category: .foreignArchive,
                 repository: nil, lotAsPrinted: nil, resolution: nil, documents: refs(1, volume: "frus1981-88v05")),
            ]
        }
        return TripPacketModel.build(
            groups: groups, documentYears: [1951, 1965], unresolvedLotCount: 0, unresolvedDocumentCount: 0, researchQuestion: nil,
            table: .current, facts: { _ in nil }, substitutes: { _ in .init(rows: [], documentsTested: 0, documentsWithSubstitute: 0,
                                                                           partiallyDigitizedCount: 0, matchesByDocument: [:]) },
            references: [], referenceCoverage: .init(documentsWithReferences: 0, documentsScanned: 0), claimants: { _ in nil },
            lotResolution: { _ in nil }, stillAtState: ["r|1982"],
            boxes: ["coll|Central Intelligence Agency|Job 79–01228A": .init(lines: [.init(words: "", boxes: ["11", "29"])])])
    }

    /// The Agency's records were listed at College Park, and the email asked for them there.
    @Test("The CIA's records have a section of their own, a job with its boxes, and stay out of the email")
    func intelligenceTargetsHaveASectionOfTheirOwn() throws {
        let text = TripPacketExporter(model: Self.intelligencePlan(), projectName: "P").export()
        #expect(text.contains("\n5 research targets across 1 repository · 7 documents published from them\n"), "\(text.prefix(300))")
        let section = try #require(Self.section(of: text, headed: "## At the Central Intelligence Agency"), "\(text)")
        #expect(section.hasPrefix("\nThe editors of FRUS found these records at the CIA, not at the National Archives. Look first in its CREST database, at "
                                  + "cia.gov/readingroom, which holds declassified CIA documents. For a record that is not there, ask the CIA to review it for "
                                  + "release, under the Freedom of Information Act or by mandatory declassification review, and give its job number, box, and "
                                  + "folder.\n\n### DDO Files, Job 79–01228A, Central Intelligence Agency\n\n2 documents published from this file\nBoxes 11 and 29\n"),
                "\(section)")
        #expect(section.contains("\n### No job number, Central Intelligence Agency\n\n1 document published from this file\n"))
        // After the repositories and the Department of State's group, before the email and what nothing places.
        let order = ["## National Archives at College Park", "## Still at the Department of State", "## At the Central Intelligence Agency",
                     "## Advance inquiry", "### Confirm before you travel"].compactMap { text.range(of: "\n\($0)\n")?.lowerBound }
        #expect(order.count == 5 && order == order.sorted(), "\(text)")
        for heading in ["## National Archives at College Park", "## Advance inquiry", "### Confirm before you travel"] {
            let other = try #require(Self.section(of: text, headed: heading), "\(heading)")
            #expect(!other.contains("Central Intelligence Agency"), "\(heading) lists the Agency's:\n\(other)")
        }
        #expect(text.contains(" The editors of FRUS found the records of 2 targets at the CIA. Those targets are listed under \"At the Central Intelligence Agency.\""), "\(text)")
        #expect(text.contains("It could not place 1 target at any repository."), "the Agency's are not among them")
    }

    @Test("With every target at the CIA, the packet says that there is no email to draft")
    func intelligenceTargetsAloneDraftNoEmail() throws {
        let text = TripPacketExporter(model: Self.intelligencePlan(lot: false), projectName: "P").export()
        #expect(text.contains("No target in this packet is at a repository, so FRUS Explorer has no inquiry to draft."), "\(text)")
        #expect(!text.contains("could not place"))
    }

    // MARK: - Still at the Department of State (row L175, the owner's answer 816)

    /// A lot at College Park, two documents of the Central Foreign Policy File that the Department still holds, and, with
    /// `withForeignArchive`, a target nothing places. The counts' suite reads it too.
    static func departmentPlan(lot: Bool = true, withForeignArchive: Bool = false) -> TripPacketModel {
        var groups: [(key: String, label: String, category: SourceProvenanceCategory?, repository: String?, lotAsPrinted: String?,
                      resolution: ArchivalResolution?, documents: [TripPacketModel.Group.DocumentRef])] = [
            (key: "r|1982", label: "Central Foreign Policy File, RG 59, Department of State", category: .centralForeignPolicyFile,
             repository: "Department of State", lotAsPrinted: nil, resolution: nil, documents: refs(1, volume: "frus1981-88v13")),
            (key: "r|P800005", label: "Central Foreign Policy File, film P800005–0443, RG 59, Department of State",
             category: .centralForeignPolicyFile, repository: "Department of State", lotAsPrinted: nil, resolution: nil,
             documents: refs(1, volume: "frus1977-80v19")),
        ]
        if lot {
            groups.append((key: "lot|60D1", label: "Lot 60 D 1", category: .lotFile, repository: "Department of State",
                           lotAsPrinted: "60 D 1", resolution: nil, documents: refs(2, volume: "frus1958-60v01")))
        }
        if withForeignArchive {
            groups.append((key: "r|Quai d'Orsay", label: "Archives of the French Ministry of Foreign Affairs", category: .foreignArchive,
                           repository: nil, lotAsPrinted: nil, resolution: nil, documents: refs(1, volume: "frus1981-88v05")))
        }
        return TripPacketModel.build(
            groups: groups, documentYears: [1982, 1979, 1959], unresolvedLotCount: 0, unresolvedDocumentCount: 0, researchQuestion: nil,
            table: .current, facts: { _ in nil }, substitutes: { _ in .init(rows: [], documentsTested: 0, documentsWithSubstitute: 0,
                                                                           partiallyDigitizedCount: 0, matchesByDocument: [:]) },
            references: [], referenceCoverage: .init(documentsWithReferences: 0, documentsScanned: 0), claimants: { _ in nil },
            lotResolution: { _ in nil }, stillAtState: ["r|1982", "r|P800005"])
    }

    /// The Department's targets were listed at College Park, and the email asked for them there. They have a section after the
    /// repositories, which says once why and what to do, and lists each with its documents; the email leaves them out, and no line
    /// says that boxes are looked up at the National Archives.
    @Test("Records the Department of State still holds have a section of their own, and stay out of the email")
    func departmentTargetsHaveASectionOfTheirOwn() throws {
        let model = Self.departmentPlan(withForeignArchive: true)
        let text = TripPacketExporter(model: model, projectName: "P").export()
        #expect(text.contains("\n4 research targets across 1 repository · 5 documents published from them\n"), "\(text.prefix(300))")
        let section = try #require(Self.section(of: text, headed: "## Still at the Department of State"), "\(text)")
        #expect(section.hasPrefix("\nNARA says that the Department of State still holds its central files from 1980 on, and NARA sends "
                                  + "requests for film numbers from P80 on there too. To see these records, send the Department a "
                                  + "request under the Freedom of Information Act.\n\n### Central Foreign Policy File, RG 59, "
                                  + "Department of State\n"), "\(section)")
        #expect(section.contains("\n### Central Foreign Policy File, film P800005–0443, RG 59, Department of State\n"))
        #expect(section.components(separatedBy: "https://history.state.gov/historicaldocuments/").count - 1 == 2,
                "each lists its document: \(section)")
        #expect(!section.contains("gives no box numbers here"))
        // After the repositories, before the email and what nothing places.
        let order = ["## National Archives at College Park", "## Still at the Department of State", "## Advance inquiry",
                     "### Confirm before you travel"].compactMap { text.range(of: "\n\($0)\n")?.lowerBound }
        #expect(order.count == 4 && order == order.sorted(), "\(text)")
        for heading in ["## National Archives at College Park", "## Advance inquiry", "### Confirm before you travel"] {
            let other = try #require(Self.section(of: text, headed: heading), "\(heading)")
            #expect(!other.contains("Central Foreign Policy File"), "\(heading) lists what the Department holds:\n\(other)")
        }
        #expect(text.contains("It could not place 1 target at any repository. That target is listed under \"Confirm before you "
                              + "travel.\" NARA says that the Department of State still holds the records of 2 targets. Those targets "
                              + "are listed under \"Still at the Department of State.\""), "\(text)")
        #expect(!text.contains("central files, which NARA's catalog lists"), "the catalog lists none that the Department holds")
    }

    /// The sentence that counts them, in the export of one repository, with one excluded, with both, and with one alone.
    @Test("The summary says where the Department's targets are listed, and which the reader excluded")
    func departmentTargetsInTheSummary() {
        func report(_ change: (inout TripPacketExporter) -> Void) -> String {
            var exporter = TripPacketExporter(model: Self.departmentPlan(), projectName: "P")
            change(&exporter)
            return exporter.export()
        }
        let holds = "NARA says that the Department of State still holds the records of 2 targets."
        let scoped = report { $0.facilityScope = "National Archives at College Park" }
        #expect(scoped.contains(holds + " Those targets are listed under \"Still at the Department of State\" in the export of the "
                                + "whole plan."), "\(scoped)")
        #expect(!scoped.contains("## Still at the Department of State"))
        let one = report { $0.overlay = ArchiveVisitOverlay(excludedKeys: ["r|1982"]) }
        #expect(one.contains(holds + " 1 is listed under \"Still at the Department of State.\" You excluded the other one from this "
                             + "export."), "\(one)")
        #expect(!one.contains("### Central Foreign Policy File, RG 59, Department of State"))
        let both = report { $0.overlay = ArchiveVisitOverlay(excludedKeys: ["r|1982", "r|P800005"]) }
        #expect(both.contains(holds + " You excluded those targets from this export."), "\(both)")
        #expect(!both.contains("## Still at the Department of State"))
    }

    /// A plan whose every target is the Department's: it has no one to write to, and nothing left to place.
    @Test("With no target at a repository, the packet says that there is no email to draft")
    func departmentTargetsAloneDraftNoEmail() throws {
        let text = TripPacketExporter(model: Self.departmentPlan(lot: false), projectName: "P").export()
        let inquiry = try #require(Self.section(of: text, headed: "## Advance inquiry"), "\(text)")
        #expect(inquiry.contains("No target in this packet is at a repository, so FRUS Explorer has no inquiry to draft."), "\(inquiry)")
        #expect(!text.contains("could not place"), "\(text)")
    }

    // MARK: - A list that isn't there (row L175, the owner's answer 816)

    /// A draft that is copied by itself has nothing above it, and the packet's own list stops at the same eight documents. This one
    /// has 16 targets, the first a lot no series answers, cited by 100 documents and in 11 footnotes.
    @Test("What an email leaves out is not said to be listed above")
    func emailPointsAtNoList() {
        let seedings = (1...11).map {
            TripPacketModel.RefSeeding(volumeId: "frus1958-60v08", documentId: "d\($0)", noteOrdinal: 1,
                                       citation: "FRUS 1958–60 VIII, Document \($0).",
                                       footnoteLabel: "2", rawText: "Department of State, Lot 99 Z 999; not printed.", inherited: false)
        }
        let model = TripPacketModel.build(
            groups: (0..<15).map { i in
                (key: "lot|64D\(560 + i)", label: "Lot 64 D \(560 + i)", category: .lotFile, repository: "Department of State",
                 lotAsPrinted: "64 D \(560 + i)", resolution: nil, documents: Self.refs(i == 0 ? 100 : 1, volume: "frus1958-60v0\(i % 9)"))
            },
            documentYears: [1959], unresolvedLotCount: 15, unresolvedDocumentCount: 0, researchQuestion: nil, facts: { _ in nil },
            references: [(key: "lot|99Z999", form: .lotFile, label: "Lot 99 Z 999", repository: "Department of State",
                          lotAsPrinted: "99 Z 999", seedings: seedings)],
            referenceCoverage: .init(documentsWithReferences: 11, documentsScanned: 115), claimants: { _ in nil })
        let draft = TripPacketExporter.copiedInquiryDraft(model: model, projectName: "Berlin", overlay: nil,
                                                          repository: ResearchFacilityResolver.collegePark)
        for line in ["  - …and 4 more targets, not listed here.", "      …and 92 more citations from the same file, not listed here.",
                     "      …and 3 more citations of the same file, not listed here."] {
            #expect(draft.components(separatedBy: "\n").contains(line), "«\(line)»:\n\(draft)")
        }
        #expect(!draft.contains("above."), "\(draft)")
    }

    /// An email names twelve files at most, and took them by the alphabet (row L182, the owner's answer 966).
    @Test("Of two files with as many documents, an email names the one that more footnotes cite first, and files that footnotes alone cite last")
    func emailOrdersEqualFilesByFootnotes() {
        func cited(_ lot: String, _ footnotes: Int) -> (key: String, form: TripPacketModel.Target.Form, label: String, repository: String?,
                                                        lotAsPrinted: String?, seedings: [TripPacketModel.RefSeeding]) {
            (key: "lot|64D\(lot)", form: .lotFile, label: "Lot 64 D \(lot)", repository: "Department of State", lotAsPrinted: "64 D \(lot)",
             seedings: (1...footnotes).map {
                .init(volumeId: "frus1958-60v08", documentId: "d\($0)", noteOrdinal: 1, citation: "FRUS 1958–60 VIII, Document \($0).",
                      footnoteLabel: "2", rawText: "Department of State, Lot 64 D \(lot); not printed.", inherited: false)
            })
        }
        let model = TripPacketModel.build(
            groups: [("561", 1), ("562", 1), ("563", 1), ("564", 2)].map { lot, documents in
                (key: "lot|64D\(lot)", label: "Lot 64 D \(lot)", category: .lotFile, repository: "Department of State",
                 lotAsPrinted: "64 D \(lot)", resolution: nil, documents: Self.refs(documents, volume: "frus1958-60v0\(lot.suffix(1))"))
            },
            documentYears: [1959], unresolvedLotCount: 4, unresolvedDocumentCount: 0, researchQuestion: nil, facts: { _ in nil },
            references: [cited("560", 9), cited("562", 2), cited("563", 5)], claimants: { _ in nil })
        let named = Self.recordsOfInterest(in: TripPacketExporter(model: model, projectName: "Berlin").inquiryDrafts)
        #expect(named.map { String($0.prefix(12)) } == ["Lot 64 D 564", "Lot 64 D 563", "Lot 64 D 562", "Lot 64 D 561", "Lot 64 D 560"], "\(named)")
    }

    /// The files a draft names under "Records of interest:", each with its counts, and the line for those it leaves out.
    static func recordsOfInterest(in draft: String) -> [String] {
        (draft.components(separatedBy: "Records of interest:\n").dropFirst().first?.components(separatedBy: "\n\n").first ?? "")
            .components(separatedBy: "\n").filter { $0.hasPrefix("  - ") }.map { String($0.dropFirst(4)) }
    }

    /// With **Target list** off, a sentence that points at the list says where in the plan to look, and one that needs the list
    /// says less.
    @Test("With the target list off, no sentence points at it", arguments: [true, false])
    func targetListOff(_ listed: Bool) throws {
        // More than one digitized unit claims a document.
        let row = Self.substitutesFixture.rows[0]
        let shared = MandatorySubstitutes(
            rows: [.init(naId: row.naId, title: row.title, route: row.route, objectCount: row.objectCount,
                         documentCount: row.documentCount, isSoleClaimant: false)],
            documentsTested: 30, documentsWithSubstitute: 1, partiallyDigitizedCount: 2, matchesByDocument: ["frus1948v02/d3": ["888"]])
        let model = Self.oracleModel(substitutes: shared)
        let unplaced = model.targets.filter { !$0.canHeadChapter }.count
        try #require(unplaced == 1, "premise: one target is placed nowhere")
        var exporter = exporter(model: model)
        exporter.deliverables.includeTargets = listed
        let text = exporter.export()
        let pairs = [
            ("That target is listed under \"Confirm before you travel.\"", "That target is in the plan, under \"Confirm before you travel.\""),
            ("FRUS Explorer marks each listed document this applies to, under its target above.",
             "In the plan, a ⇄ marks each target this applies to."),
            ("\nThe row of each affected target gives its access status. Staff cannot",
             "\nIn the plan, the row of each affected target gives its access status. Staff cannot"),
            ("More than one digitized unit claims some of these documents, because NARA digitizes its records in layers. Check that "
                + "the unit named on a document's line covers it.",
             "More than one digitized unit claims some of this plan's documents, because NARA digitizes its records in layers."),
        ]
        for (on, off) in pairs {
            #expect(text.contains(on) == listed, "«\(on)» with the list \(listed ? "on" : "off"):\n\(text)")
            #expect(text.contains(off) == !listed, "«\(off)» with the list \(listed ? "on" : "off"):\n\(text)")
        }
    }

    /// The email's own line about what is left to confirm, where nothing is at a repository.
    @Test("An export with nothing to write to says where its unplaced targets are", arguments: [true, false])
    func unplacedTargetsWithNoEmail(_ listed: Bool) {
        let model = TripPacketModel.build(
            groups: [(key: "r|Quai d'Orsay", label: "Archives of the French Ministry of Foreign Affairs", category: .foreignArchive,
                      repository: nil, lotAsPrinted: nil, resolution: nil, documents: Self.refs(1, volume: "frus1958-60v06"))],
            documentYears: [1959], unresolvedLotCount: 0, unresolvedDocumentCount: 0, researchQuestion: nil, facts: { _ in nil },
            claimants: { _ in nil })
        var exporter = exporter(model: model)
        exporter.deliverables.includeTargets = listed
        let text = exporter.export()
        #expect(text.contains("so it has no inquiry to draft. " + (listed ? "The collections below still need confirming before you travel."
                                                                  : "The plan lists the collections to confirm before you travel.")),
                "\(text)")
        #expect(text.contains("### Confirm before you travel") == listed)
    }

    /// The line under a central-file target: the boxes are the reader's to look up.
    @Test("The no-box line tells the reader where to look the boxes up")
    func noBoxLineSaysWhereToLook() {
        #expect(exporter().export().contains(
            "\nFRUS Explorer gives no box numbers here, because NARA's citation guidance asks that central-file citations carry none. "
                + "You will need them to request records. Look them up in NARA's finding aids in the research room, where staff can help.\n"))
    }
}

// MARK: - The sources block (PV-1)

extension TripPacketExporterTests {

    /// The packet was the one archival export wave PV never reached: its own snapshot caveat names NARA's catalog,
    /// but it carried no "Where this came from" block (the 2026-09-28 audit). Its targets are read from the volumes'
    /// source notes and footnotes by the parser, and every one is looked up in the app's snapshot of NARA's catalog —
    /// so the block names both, with the parse's residual, as a collection's archival-sources block does. It sits in
    /// the coverage report, which prints with every export, scoped or not.
    @Test("The packet's coverage report states where the packet came from (PV-1)")
    func packetStatesItsSources() {
        let block = ProvenanceStatement.block(for: [.frusText, .naraCatalog], restsOnSourceNoteParse: true)
        #expect(block.count == 4, "the heading, two sources and the residual: \(block)")
        for packet in [exporter(), TripPacketExporter(model: Self.libraryPlan(), projectName: "Libraries")] {
            let report = packet.coverageReport
            for line in block {
                #expect(report.contains(line), "the coverage report omits: \(line)")
            }
            #expect(packet.export().contains(block[1]), "the exported packet omits the sources block")
        }
    }
}
