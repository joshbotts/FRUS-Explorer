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
#if canImport(SourceNoteKit)
@testable import SourceNoteKit // for `SourceNoteParser.lotFileRecordGroup`, public since FRUS Explorer Light's S22c
#endif

// MARK: - SourceExplorerProvenanceTests

/// P-1's per-row provenance rules, and the twin coverage that keeps them mounted on both platforms.
///
/// PV-3 badged the Source Explorer sections that are uniformly one tier and left three alone
/// because their tier is decided per row. This suite pins the three rules and the eight mounts.
///
/// Version history:
///   1.0 — P-1: initial implementation
///   1.1 — 2026-09-13: the country-series section's pinned sources gain `.ohPeopleRegister`, mounted
///         only on a row the addressee rule promoted (owner decision D1)
@Suite("Source Explorer per-row provenance (P-1)")
struct SourceExplorerProvenanceTests {

    // MARK: Fixtures

    /// The shipped curated artifact, decoded the way `CuratedLotResolutionsTests` decodes it.
    private func loadCurated() throws -> CuratedLotResolutions {
        let url = try sourceExplorerShippedFile("curated-lot-resolutions")
        return try JSONDecoder().decode(CuratedLotResolutions.self, from: Data(contentsOf: url))
    }

    /// A citation carrying nothing but the anchor under test.
    private func citation(anchor: String) -> ExternalCitation {
        ExternalCitation(anchor: anchor, repository: nil, collection: nil, lotFile: nil,
                         lotFileNorm: nil, fileId: nil, inherited: false,
                         rawText: "raw", noteOrdinal: 1)
    }

    /// A source file, read from the repository root.
    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
        // Without this a truncated or empty read makes every negative assertion below pass.
        #expect(text.count > 5_000, "\(path) read back as \(text.count) characters — moved or truncated?")
        return text
    }

    /// `text` with comment bodies removed, so a comment can neither satisfy a positive assertion
    /// nor break a negative one.
    private static func code(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { line -> String in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                return trimmed.hasPrefix("//") ? "" : String(line)
            }
            .joined(separator: "\n")
    }

    /// Every member declaration that encloses an occurrence of `token`.
    ///
    /// Attributes each hit to the `var`/`func` it actually sits in, rather than slicing a window
    /// between markers — a window that overruns its declaration lets a chip mounted on a
    /// neighbouring section satisfy an assertion about this one.
    private static func enclosingMembers(of token: String, in text: String) -> [String] {
        var current = "<file scope>"
        var found: [String] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let range = trimmed.range(of: #"(?:var|func)\s+(\w+)"#, options: .regularExpression) {
                current = String(trimmed[range]).split(separator: " ").last.map(String.init) ?? current
            }
            if line.contains(token) { found.append(current) }
        }
        return found
    }

    private static let iOSTwin = "FRUSExplorer/SourceExplorer/SourceExplorerView.swift"
    private static let macTwin = "FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift"

    // MARK: The lot-file record group rule

    @Test("A curated record group is the catalogue's answer; an uncurated one is the volumes'")
    func lotRecordGroupSourceBranchesOnWhichLookupAnswered() {
        #expect(SourceExplorerProvenance.lotRecordGroupSource(curated: "RG-43") == .naraCatalog)
        #expect(SourceExplorerProvenance.lotRecordGroupSource(curated: "RG-59") == .naraCatalog)
        #expect(SourceExplorerProvenance.lotRecordGroupSource(curated: nil) == .frusText)
    }

    /// The rule cannot be written as a value comparison, and this is the row that proves it.
    ///
    /// `54D270` is curated, and curation's answer is `RG-59` — **exactly** what the parser's pure
    /// rule produces for a lot with no F-designator. An implementation that asked "does the curated
    /// value differ from the parsed one?" would call this row uncurated and badge it `.frusText`.
    @Test("54D270 is curated and its record group equals the parser's, so value comparison fails")
    func aValueComparisonWouldMisreadTheCuratedRow() throws {
        let curated = try loadCurated()
        let answer = try #require(curated.recordGroup(forRawLot: "54D270"),
                                  "54D270 is a curated lot in the shipped artifact")
        #expect(answer == "RG-59")
        #expect(SourceNoteParser.lotFileRecordGroup("54D270") == "RG-59")
        #expect(answer == SourceNoteParser.lotFileRecordGroup("54D270"),
                "the two producers agree here — which is why the branch may not compare them")
        #expect(SourceExplorerProvenance.lotRecordGroupSource(curated: answer) == .naraCatalog)
    }

    /// The single row where the value moves, kept beside the one above so both halves are pinned.
    @Test("M88 is the one curated lot whose record group differs from the parsed answer")
    func theOneRowWhereTheValueMoves() throws {
        let curated = try loadCurated()
        let answer = try #require(curated.recordGroup(forRawLot: "M88"))
        #expect(answer == "RG-43")
        #expect(SourceNoteParser.lotFileRecordGroup("M88") == "RG-59")
        #expect(SourceExplorerProvenance.lotRecordGroupSource(curated: answer) == .naraCatalog)
    }

    /// Measured, not asserted: how many curated rows a value comparison would misclassify.
    @Test("Every shipped curated lot answers, and all but one agree with the parser")
    func theWholeCuratedSetIsCatalogueSourced() throws {
        let curated = try loadCurated()
        var answered = 0
        var agreeWithParser = 0
        for lot in curated.lots {
            guard let rg = curated.recordGroup(forRawLot: lot.lotNumber) else { continue }
            answered += 1
            #expect(SourceExplorerProvenance.lotRecordGroupSource(curated: rg) == .naraCatalog)
            if rg == SourceNoteParser.lotFileRecordGroup(lot.lotNumber) { agreeWithParser += 1 }
        }
        #expect(answered == 20, "the shipped artifact answers for \(answered) lots")
        #expect(agreeWithParser == 19,
                "\(agreeWithParser) of \(answered) curated answers equal the parser's, so a value comparison would misclassify every one of them")
    }

    @Test("An uncurated lot falls back to the volumes' own rule")
    func anUncuratedLotIsFRUSText() throws {
        let curated = try loadCurated()
        #expect(curated.recordGroup(forRawLot: "58D5") == nil,
                "58D5 must stay uncurated for this test to mean anything")
        #expect(SourceExplorerProvenance.lotRecordGroupSource(
            curated: curated.recordGroup(forRawLot: "58D5")) == .frusText)
    }

    // MARK: The unprinted-pointer rule

    @Test("A central-file-class pointer is the schedule's; a lot or library pointer is FRUS's")
    func unprintedPointerBranchesOnTheAnchor() {
        #expect(SourceExplorerProvenance.unprintedPointerSource(
            for: citation(anchor: "centralFileClass")) == .stateDeptSchedule)
        #expect(SourceExplorerProvenance.unprintedPointerSource(
            for: citation(anchor: "lotFile")) == .frusText)
        #expect(SourceExplorerProvenance.unprintedPointerSource(
            for: citation(anchor: "presidentialLibrary")) == .frusText)
    }

    /// Decision 191 (index version 76): a subject-numeric class shares the class anchor and is the
    /// volumes', since no bundled schedule composed it, and the Central Foreign Policy File is named
    /// by the footnote as a lot is. The schedule's chip stays with the decimal classes.
    @Test("A subject-numeric class and the Central Foreign Policy File are FRUS's; a decimal class the schedule's")
    func postwarCentralFilesAreFRUSText() {
        func citation(anchor: String, decimalClass: String?) -> ExternalCitation {
            ExternalCitation(anchor: anchor, repository: "Department of State", collection: nil,
                             lotFile: nil, lotFileNorm: nil, fileId: nil, inherited: false,
                             rawText: "raw", noteOrdinal: 1, decimalClass: decimalClass)
        }
        #expect(SourceExplorerProvenance.unprintedPointerSource(
            for: citation(anchor: "centralFileClass", decimalClass: "POL 27 VIET S")) == .frusText)
        #expect(SourceExplorerProvenance.unprintedPointerSource(
            for: citation(anchor: "centralFileClass", decimalClass: "763.72")) == .stateDeptSchedule)
        #expect(SourceExplorerProvenance.unprintedPointerSource(
            for: citation(anchor: "centralForeignPolicyFile", decimalClass: nil)) == .frusText)
    }

    /// `anchor` is a `String`, so an unrecognised value is reachable in a way an enum would forbid.
    @Test("An unrecognised anchor falls to the volumes, not to the schedule")
    func anUnknownAnchorDefaultsToFRUSText() {
        #expect(SourceExplorerProvenance.unprintedPointerSource(
            for: citation(anchor: "somethingNobodyHasWrittenYet")) == .frusText)
    }

    // MARK: Reachability — neither branch is dead code

    /// Both anchor kinds occur in the shipped corpus artifact.
    ///
    /// **This proves the branch is reachable in principle, not that any given device has both.**
    /// The view reads the device's `external_citations` table, which holds only the volumes that
    /// reader downloaded; the artifact is corpus-wide evidence and its counts are not the table's.
    @Test("Both unprinted-pointer branches are reachable in the shipped corpus")
    func bothUnprintedBranchesAreReachable() throws {
        let url = try sourceExplorerShippedFile("external-citation-index")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let root = try #require(object as? [String: Any])
        let coverage = try #require(root["coverage"] as? [String: Any])
        let lot = (coverage["lotReferences"] as? Int) ?? 0
        let library = (coverage["libraryReferences"] as? Int) ?? 0
        let classes = (coverage["decimalReferences"] as? Int) ?? 0
        // Decision 191, since the artifact built for index version 76: `decimalReferences` counts
        // the subject-numeric classes with the decimal ones, and those and the Central Foreign
        // Policy File reach the volumes' arm.
        let subjectNumeric = (coverage["subjectNumericReferences"] as? Int) ?? 0
        #expect(lot + library > 0, "no lot or library references — the .frusText arm is unreachable")
        #expect(classes - subjectNumeric > 0, "no decimal references — the .stateDeptSchedule arm is unreachable")
        #expect(subjectNumeric > 0, "no subject-numeric references — a class row never reaches the .frusText arm")
        #expect((coverage["foreignPolicyFileReferences"] as? Int ?? 0) > 0,
                "no Central Foreign Policy File references — its anchor is unreachable")
    }

    #if !SWIFT_PACKAGE // every scan of the twins' source is the app's (its CLAUDE.md)
    // MARK: Twin coverage

    /// Every mount, in both twins, attributed to the member it actually sits in.
    ///
    /// Set equality rather than `contains`: a chip that drifts into a neighbouring section fails,
    /// and a missing chip fails. The Mac lot chip is attributed to `provenanceRow` because that
    /// twin routes its rows through the shared helper, where the iOS twin writes `LabeledContent`
    /// inline — so the two sets are not the same names, and pinning them separately is the point.
    @Test("Both twins mount exactly the P-1 chips, in exactly the expected members")
    func bothTwinsMountTheSameChips() throws {
        let expected: [String: Set<String>] = [
            Self.iOSTwin: ["archivalCollectionSection", "unprintedRow",
                           "countrySeriesSection", "lotFilePanel"],
            Self.macTwin: ["collectionBox", "unprintedBox",
                           "countrySeriesBox", "provenanceRow"],
        ]
        var swept = 0
        for (path, want) in expected {
            let text = Self.code(try Self.source(path))
            let got = Set(Self.enclosingMembers(of: "ProvenanceChip(source:", in: text))
            #expect(got == want, "\(path) mounts chips in \(got.sorted())")
            swept += 1
        }
        // Without this, deleting an entry from `expected` leaves the test green.
        #expect(swept == 2, "the twin sweep ran over \(swept) files")
    }

    /// The country-series section carries ALL THREE sources in BOTH twins.
    ///
    /// This is the assertion that fails in both directions: a twin that badges only the NARA half,
    /// and a twin that badges more than its sibling. Since the addressee rule (owner decision D1), a
    /// row it promoted to "Likely" also rests on the Office of the Historian's register — and that chip
    /// must be CONDITIONAL on the promotion, or every row would claim a register match it never had.
    @Test("Both twins badge the country-series section with FRUS, NARA and — on a promoted row — the register")
    func countrySeriesCarriesBothTiersInBothTwins() throws {
        let members = [Self.iOSTwin: "countrySeriesSection", Self.macTwin: "countrySeriesBox"]
        var swept = 0
        for (path, member) in members {
            let text = Self.code(try Self.source(path))
            var sources: Set<String> = []
            var current = "<file scope>"
            var previousCodeLine = ""
            for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if let r = trimmed.range(of: #"(?:var|func)\s+(\w+)"#, options: .regularExpression) {
                    current = String(trimmed[r]).split(separator: " ").last.map(String.init) ?? current
                }
                defer { if !trimmed.isEmpty { previousCodeLine = trimmed } }
                guard current == member, line.contains("ProvenanceChip(source:") else { continue }
                if line.contains(".frusText") { sources.insert("frusText") }
                if line.contains(".naraCatalog") { sources.insert("naraCatalog") }
                if line.contains(".ohPeopleRegister") {
                    sources.insert("ohPeopleRegister")
                    #expect(previousCodeLine == "if resolution.chiefOfMission != nil {",
                            "\(path) mounts the register chip without gating it on the promotion: \(previousCodeLine)")
                }
            }
            #expect(sources == ["frusText", "naraCatalog", "ohPeopleRegister"],
                    "\(path) \(member) badges \(sources.sorted())")
            swept += 1
        }
        #expect(swept == 2, "the country-series sweep ran over \(swept) files")
    }

    /// Both twins reach the shared rules rather than re-deciding locally.
    @Test("Both twins call the shared per-row rules")
    func bothTwinsCallTheSharedRules() throws {
        var swept = 0
        for path in [Self.iOSTwin, Self.macTwin] {
            let text = Self.code(try Self.source(path))
            #expect(text.contains("SourceExplorerProvenance.lotRecordGroupSource("),
                    "\(path) does not call lotRecordGroupSource")
            #expect(text.contains("SourceExplorerProvenance.unprintedPointerSource("),
                    "\(path) does not call unprintedPointerSource")
            swept += 1
        }
        #expect(swept == 2, "the shared-rule sweep ran over \(swept) files")
    }

    /// The strongest anti-drift assertion available: a twin cannot quietly re-implement the branch.
    ///
    /// The anchor string lives in `SourceExplorerProvenance` and nowhere else, so a future edit
    /// that inlines `citation.anchor == "centralFileClass"` into one twin is caught here rather
    /// than becoming a second copy that can disagree.
    @Test("Neither twin re-implements the anchor branch")
    func neitherTwinNamesTheAnchorLiteral() throws {
        var swept = 0
        for path in [Self.iOSTwin, Self.macTwin] {
            let text = Self.code(try Self.source(path))
            #expect(!text.contains("centralFileClass"),
                    "\(path) names the anchor literal — the branch belongs in SourceExplorerProvenance")
            swept += 1
        }
        #expect(swept == 2, "the anchor-literal sweep ran over \(swept) files")
    }

    /// The curated disclosure stays where PV-3 put it.
    ///
    /// `curatedLotSection` and `curatedLotBox` already carry a `ConfidenceChip` and say in prose
    /// that the match was made by collection name rather than a control number, and every one of
    /// the 20 curated lots renders that card. Repeating the sentence on the record-group chip would
    /// reinstate exactly the redundancy PV-3's Q-3 correction removed.
    @Test("Neither twin repeats the curated disclosure on the record-group row")
    func neitherTwinRepeatsTheCuratedDisclosure() throws {
        var swept = 0
        for path in [Self.iOSTwin, Self.macTwin] {
            let text = Self.code(try Self.source(path))
            #expect(!text.contains("curatedDisclosure"),
                    "\(path) repeats the curated disclosure — see PV-3's Q-3 correction")
            swept += 1
        }
        #expect(swept == 2, "the disclosure sweep ran over \(swept) files")
    }

    /// The call sites pass the CURATED answer, not the merged one.
    ///
    /// This is the mutation the rule tests cannot catch, because they exercise the function and not
    /// its argument. `effectiveRG` is non-nil wherever the row renders at all, so passing it makes
    /// every lot read `.naraCatalog` — the chip would be present, correctly typed, and always
    /// wrong. A source scan on the argument name is the only guard available.
    @Test("Both twins pass the curated answer to the rule, never the merged value")
    func bothTwinsPassTheUnmergedCuratedValue() throws {
        var swept = 0
        for path in [Self.iOSTwin, Self.macTwin] {
            let text = Self.code(try Self.source(path))
            #expect(text.contains("curated: curatedRG"),
                    "\(path) must pass the curated answer under its own name")
            #expect(!text.contains("curated: effectiveRG"),
                    "\(path) passes the merged value — every lot would read as the catalogue's")
            #expect(!text.contains("curated: r)") && !text.contains("curated: rg)"),
                    "\(path) passes the merged value under another name")
            swept += 1
        }
        #expect(swept == 2, "the argument sweep ran over \(swept) files")
    }

    /// The Mac helper must be an overload, not a defaulted parameter.
    ///
    /// A default would compile at all ~30 existing `provenanceRow` call sites and badge none of
    /// them, which is indistinguishable from success.
    @Test("The Mac provenance row is an explicit overload, not a defaulted parameter")
    func theMacRowHelperIsAnOverload() throws {
        let text = Self.code(try Self.source(Self.macTwin))
        #expect(text.contains("provenanceRow(label: String, value: String) -> some View"),
                "the two-argument form must survive for the rows that carry no chip")
        #expect(text.contains("provenance: ProvenanceSource) -> some View"),
                "the badged form must be a separate overload")
        #expect(!text.contains("provenance: ProvenanceSource = "),
                "a defaulted parameter would badge nothing at every existing call site")
    }
    #endif
}

// MARK: - SourceExplorerLotCardsTests (#1589)

/// Which keyless lot cards a source note shows (`SourceExplorerProvenance.lotCards`), for both
/// Source Explorer twins (#1589).
///
/// The notes are the corpus's own, read by the shipped parser, and the three indexes are the
/// bundled ones, so a fixture here is a document a reader can open.
///
/// Version history:
///   1.0 — Session 2026-10-09: #1589
@Suite("Source Explorer lot cards (#1589)")
struct SourceExplorerLotCardsTests {

    /// The cards for `note`, read by the shipped parser against the bundled indexes.
    private func cards(_ note: String) throws -> SourceExplorerProvenance.LotCards? {
        try cards(for: SourceNoteParser().parse(note), note: note)
    }

    private func cards(for parsed: ParsedSourceNote, note: String = "") throws -> SourceExplorerProvenance.LotCards? {
        // Bound to non-optional names first: handed straight to an optional parameter, `#require`
        // unwraps nothing and a missing index would read as "no card".
        let claimants: LotClaimantsIndex = try #require(LotClaimantsIndexStore.shared,
                                                        "lot-claimants-index.json must decode")
        let centralFiles: CentralFilesIndex = try #require(CentralFilesIndexStore.shared,
                                                           "central-files-index.json must decode")
        let curated: CuratedLotResolutions = try #require(CuratedLotResolutionsStore.shared,
                                                          "curated-lot-resolutions.json must decode")
        return SourceExplorerProvenance.lotCards(for: parsed, note: note, claimants: claimants,
                                                 centralFiles: centralFiles, curated: curated,
                                                 seriesFacts: SeriesFactsIndexStore.shared)
    }

    /// The series titles of a divided lot's card.
    private func dividedTitles(_ cards: SourceExplorerProvenance.LotCards?) -> [String]? {
        guard case .divided(.candidates(let series, _, _, _))? = cards?.bundled else { return nil }
        return series.map(\.title)
    }

    // frus1969-76v41 d34, the issue's example.
    private static let nssmNote = "Source: National Archives, RG 59, Executive Secretariat, Files on Select "
        + "National Security Study Memorandums, 1969–70, Lot 80D212, NSSM 91. Confidential."
    // frus1917-72PubDipv06 d29.
    private static let culturalAffairsNote = "Source: National Archives, RG 59, Bureau of Educational and "
        + "Cultural Affairs, Office of the Assistant Secretary, Subject Files, 1961–1962: Lot 63D135, "
        + "Entry A1–5072, Box 5, White House—1961. No classification marking."
    // frus1977-80v26 d451: a lot under RG 383, which the bundle has in RG 59 (*Gerard C. Smith Subject Files*). Until index
    // version 81 the example was frus1945-50Intel d269, whose lot stands in a remark: a note is read by its opening now (the
    // owner's answer 796), and gives no lot.
    private static let armsControlNote = "Source: National Archives, RG 383, Records of the Arms Control and Disarmament Agency, "
        + "Office of the Director, Lot 81D155, Box 9, Treaty of Tlateloloco—1979–1980. Secret. 5 pages not declassified."

    @Test("A lot cited through the National Archives is parsed as a collection that carries the lot")
    func theNotesParseAsTheIssueSays() {
        // The case the cards were never drawn for. If the parser comes to read these as lot
        // files, the tests below pass without reaching the new arm.
        for (note, recordGroup, lot) in [(Self.nssmNote, "59", "80D212"),
                                         (Self.culturalAffairsNote, "59", "63D135"),
                                         (Self.armsControlNote, "383", "81D155")] {
            guard case .naraCollection(let parsedGroup, _, let parsedLot?, _) = SourceNoteParser().parse(note) else {
                Issue.record("not a National Archives collection with a lot: \(note.prefix(60))")
                continue
            }
            #expect(parsedGroup == recordGroup && parsedLot == lot, "got RG \(parsedGroup), lot \(parsedLot)")
        }
    }

    @Test("A divided lot cited through the National Archives shows every series that claims it")
    func aDividedLotShowsItsSeries() throws {
        let titles = try #require(dividedTitles(try cards(Self.nssmNote)))
        #expect(titles.count == 4, "got \(titles)")
        // The series the citation itself names is one of the four.
        #expect(titles.contains("Files on Select National Security Study Memorandums"))
    }

    @Test("A lot the bundle resolves to one series, cited through the National Archives, shows that series")
    func aSingleSeriesLotShowsItsCard() throws {
        let found = try #require(try cards(Self.culturalAffairsNote))
        guard case .single(let entry)? = found.bundled else {
            Issue.record("expected the one-series card, got \(String(describing: found.bundled))")
            return
        }
        #expect(entry.naId == "2569429" && entry.recordGroup == "59")
        #expect(found.rawLot == "63D135")
        #expect(found.curated == nil)
    }

    @Test("A note led by another record group shows no State Department lot card, though the bundle holds the lot")
    func anotherRecordGroupShowsNoCard() throws {
        #expect(try cards(Self.armsControlNote) == nil)
        // The bundle does hold that lot: worded as a lot file, or through RG 59, the same lot is answered. So the refusal
        // above is the record group's.
        for parsed in [ParsedSourceNote.lotFile(recordGroup: "RG-59", lotNumber: "81D155", fileIdentifier: nil),
                       .naraCollection(recordGroup: "59", series: nil, lotFile: "81D155", box: nil)] {
            guard case .single(let entry)? = try cards(for: parsed)?.bundled else {
                Issue.record("81D155 is a one-series RG 59 lot in the bundle")
                continue
            }
            #expect(entry.naId == "26309194")
        }
        // A divided lot is refused the same way, and answered the same way: 64 D 563 is in twelve series.
        #expect(try cards(for: .naraCollection(recordGroup: "273", series: nil, lotFile: "64 D 563", box: nil)) == nil)
        let asLotFile = try cards(for: .lotFile(recordGroup: "RG-59", lotNumber: "64 D 563", fileIdentifier: nil))
        #expect(dividedTitles(asLotFile)?.count == 12)
        let throughRG59 = try cards(for: .naraCollection(recordGroup: "59", series: nil, lotFile: "64 D 563", box: nil))
        #expect(dividedTitles(throughRG59)?.count == 12)
        // And a one-series lot is refused the same way (frus1958-60v11 d39's, under RG 218).
        #expect(try cards(for: .naraCollection(recordGroup: "218", series: "JCS Files", lotFile: "61 D 417", box: nil)) == nil)
        guard case .single? = try cards(for: .naraCollection(recordGroup: "59", series: nil,
                                                             lotFile: "61 D 417", box: nil))?.bundled else {
            Issue.record("61 D 417 is a one-series RG 59 lot in the bundle")
            return
        }
    }

    @Test("A lot-file citation is answered as it always was, whatever record group its note gives")
    func aLotFileCitationIsUnchanged() throws {
        // The parser gives every lot that is not an F lot `RG-59`; the card never depended on it.
        for recordGroup in ["RG-59", "RG-84", nil] {
            let found = try cards(for: .lotFile(recordGroup: recordGroup, lotNumber: "63D135", fileIdentifier: nil))
            guard case .single(let entry)? = found?.bundled else {
                Issue.record("no one-series card under \(recordGroup ?? "no record group")")
                continue
            }
            #expect(entry.naId == "2569429")
        }
    }

    @Test("A curated lot cited through the National Archives is answered under its own record group only")
    func aCuratedLotFollowsItsRecordGroup() throws {
        // M-88, the Council of Foreign Ministers files: curated, in RG 43, and in neither bundled index.
        let curated = try #require(CuratedLotResolutionsStore.shared)
        #expect(curated.recordGroup(forRawLot: "M-88") == "RG-43")
        let asLotFile = try #require(try cards(for: .lotFile(recordGroup: "RG-59", lotNumber: "M-88", fileIdentifier: nil)))
        #expect(asLotFile.bundled == nil && asLotFile.curated != nil)
        let throughRG43 = try cards(for: .naraCollection(recordGroup: "43", series: nil, lotFile: "M-88", box: nil))
        #expect(throughRG43?.curated == asLotFile.curated)
        #expect(try cards(for: .naraCollection(recordGroup: "59", series: nil, lotFile: "M-88", box: nil)) == nil)
    }

    @Test("A note with no lot, a lot the bundle does not hold, and every other kind of note show no card")
    func otherNotesShowNoCard() throws {
        #expect(try cards(for: .naraCollection(recordGroup: "59", series: "Central Files", lotFile: nil, box: nil)) == nil)
        #expect(try cards(for: .naraCollection(recordGroup: "59", series: nil, lotFile: "99 Z 999", box: nil)) == nil)
        #expect(try cards(for: .lotFile(recordGroup: "RG-59", lotNumber: "99 Z 999", fileIdentifier: nil)) == nil)
        #expect(try cards(for: .centralFiles(recordGroup: "59", fileIdentifier: "611.00/1-150")) == nil)
        #expect(try cards(for: .namedFileSeries(seriesName: "CFM Files", fileIdentifier: nil)) == nil)
    }

    @Test("A record group is compared by its number, in each of the three forms it is written in")
    func recordGroupsAreComparedByNumber() {
        for form in ["59", "RG-59", "RG 59", "059"] {
            #expect(SourceExplorerProvenance.recordGroupNumber(form) == "59", "\(form)")
        }
        #expect(SourceExplorerProvenance.recordGroupNumber("RG-84") == "84")
    }

    #if !SWIFT_PACKAGE // every scan of the twins' source is the app's (its CLAUDE.md)
    @Test("Both twins draw the lot cards through the shared rule, and neither reads the lot indexes itself")
    func bothTwinsUseTheSharedRule() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for path in ["FRUSExplorer/SourceExplorer/SourceExplorerView.swift",
                     "FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift"] {
            let source = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            #expect(source.count > 5_000, "\(path) read back as \(source.count) characters")
            #expect(source.components(separatedBy: "SourceExplorerProvenance.lotCards(").count == 2,
                    "\(path) reads the rule in one place")
            // A call, not a mention: the receiver's `.` or `?.` and the opening parenthesis.
            for lookup in ["LotClaimantsIndex.candidatesOutcome(", ".lotFile(forRawLot:", ".outcome(forRawLot:"] {
                #expect(!source.contains(lookup), "\(path) still calls \(lookup)")
            }
        }
    }
    #endif
}
