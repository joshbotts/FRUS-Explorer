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

// MARK: - TripPacketTopicSentence

/// The inquiry's topic sentence — seeded from the project, edited by the researcher (#830 T-1, D8).
///
/// ## Why seeded-and-editable rather than quoted
/// A project's research question is exactly NARA's "succinct description of your research
/// interest", so it is the right default. But it is an **internal note written for the
/// researcher's own use**, and the draft is an email to NARA reference staff. So the packet
/// pre-fills and lets them edit — and **the exporter reads the edited value, never the stored one**.
/// A quoted string baked into the export would send NARA a private note.
public struct TripPacketTopicSentence: Equatable, Sendable {

    /// What the project holds, if anything.
    public let seed: String?
    /// What the researcher typed, if they have.
    public var edited: String?

    /// What an export prints: the edit if there is one, else the seed, else the placeholder.
    ///
    /// A project with no research question gets the placeholder rather than an empty paragraph —
    /// an inquiry with a blank topic is the one thing A3 says never to send ("never 'everything
    /// you have'").
    public var forExport: String {
        if let edited, !edited.trimmingCharacters(in: .whitespaces).isEmpty { return edited }
        if let seed, !seed.trimmingCharacters(in: .whitespaces).isEmpty { return seed }
        return Self.placeholder
    }

    /// Whether the researcher still needs to write this.
    public var needsAttention: Bool { forExport == Self.placeholder }

    /// Shown when neither a seed nor an edit exists — deliberately an instruction, not filler.
    public static let placeholder = String(
        localized: "packet.topic.placeholder",
        defaultValue: "[Describe your research topic in one or two sentences, as narrowly and specifically as you can. NARA asks for a succinct description, never “everything you have.”]")

    /// Seeds from a project's research question.
    public static func seeded(from researchQuestion: String?) -> TripPacketTopicSentence {
        TripPacketTopicSentence(seed: researchQuestion, edited: nil)
    }

    // MARK: - Comparing topic texts (#1366)

    /// `text` as written when it has any non-whitespace content, else `nil`.
    ///
    /// What an Archives Visit copies from a project's research question, at creation
    /// (`ArchiveVisitPlan.make`) and on Re-seed from Project: a blank question would export as the
    /// placeholder anyway, and storing it would make an empty field look like a written topic.
    public static func written(_ text: String?) -> String? {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return text
    }

    /// Whether two topic texts say the same thing — equal once surrounding whitespace is set
    /// aside, and both written (two blanks are not a match: neither says anything).
    ///
    /// The one comparison behind both halves of #1366's refresh rule: Re-seed from Project
    /// leaves a topic that already reads the question alone, and the packet sheet's seeded
    /// caption shows only while the field still reads it.
    public static func sameText(_ first: String?, _ second: String?) -> Bool {
        guard let first = written(first), let second = written(second) else { return false }
        return first.trimmingCharacters(in: .whitespacesAndNewlines)
            == second.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether the packet sheet's topic field may say it was "Seeded from your project’s
    /// research question": only while `draft` — the field as it stands — still reads the
    /// project's current `researchQuestion` (#1366).
    ///
    /// Before #1366 the caption branched on the question alone, which the one construction of the
    /// sheet passed as `nil`, so it could never appear; branching on the question alone would now
    /// be false the other way, captioning a topic the reader has rewritten as the project's.
    public static func showsSeededCaption(draft: String, researchQuestion: String?) -> Bool {
        sameText(draft, researchQuestion)
    }

    /// Opens a `.plan` packet's topic on a rebuild and returns what the sheet's topic field shows
    /// — the packet sheet's rule, kept here so a test can drive it (#1366 review, round 2).
    ///
    /// A live `draft` the reader has not yet committed wins: it becomes the ``edited`` sentence
    /// the drafts send, and the field keeps it. With no live draft the field mirrors the plan's
    /// `stored` topic, which `ArchiveVisitDerivation` has already made the edited sentence.
    ///
    /// The project's research question is deliberately **not** a parameter. A plan's topic is
    /// copied from it only when the plan is created and on Re-seed from Project, never at render
    /// time (#1366, §4 item 1). So an empty stored topic opens an empty field while the drafts
    /// print the placeholder, and the field and the export agree.
    public mutating func openPlanDraft(draft: String, stored: String?) -> String {
        if !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            edited = draft
            return draft
        }
        if draft.isEmpty, let stored, !stored.isEmpty { return stored }
        return draft
    }

    /// Whether the packet sheet's topic field holds an edit the model has not yet taken: the
    /// question the sheet's Done asks before it closes (#1377).
    ///
    /// The sheet commits the field half a second after typing stops, so a Done pressed sooner
    /// would close over an edit nothing has applied. On the Mac, Done is the sheet's default
    /// button, and Return in the topic field can reach it that fast.
    ///
    /// `edited` is what the sheet last committed. The sheet commits a blank field as `nil` and
    /// anything else exactly as typed, so a blank field against a `nil` edit is nothing to commit,
    /// and a field that differs from the edit only by a trailing space is still an edit: the
    /// drafts send the field as typed.
    public static func isUncommitted(draft: String, edited: String?) -> Bool {
        written(draft) != written(edited)
    }
}

// MARK: - TripPacketModel

/// Everything the trip packet knows, assembled from data the app already holds (#830 T-1).
///
/// ## What this is, and what it refuses to be
/// A pure aggregation over the builder's form-aware target keys (`TripPacketBuilder.targetKey`)
/// and the pointed-at reference channel. It computes: where each target is served
/// (``ResearchFacilityResolver``), what is restricted (``RestrictionTriage`` at plan level,
/// ``TargetRestriction`` at target level), and which records must be read digitized or on film
/// (``MandatorySubstitutes``).
///
/// **It prints no institutional fact the owner has not confirmed.** Those live in
/// ``RepositoryFactTable``, which ships eleven rows: College Park (address and inquiry email
/// confirmed 2026-08-22) and the ten presidential libraries (their two links only) — and even
/// there, a field with no `verifiedDate` is unprintable, so the appointment policy is omitted
/// rather than printed undated. A chapter for a presidential library renders its heading, its
/// links, its targets and a draft that says the app holds no confirmed contact for it (#1459) —
/// never an address or email nobody confirmed. The packet builds, and the gap is visible rather
/// than filled with a guess.
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-1
///   1.1 — Session 2026-08-22: #830 T-3, the A6 substitutes aggregate
///   1.2 — Session 2026-08-23: #830 — the group carries what the builder was computing and
///          discarding (the full `ArchivalResolution`, the provenance category, the series
///          years, and the per-document rows), which is the prerequisite for chapter 5's
///          series names, chapter 6's worked examples, A3's four-field records line, A5's
///          verbatim unresolved notes, and chapter 3's per-document roster
///   2.0 — Archive Visits Phase 1: the RESEARCH TARGET becomes the working grain. A target is
///          one archival unit under a claim-free, form-aware key (§2b of the design: decimal
///          CLASS / normalized lot / repository|collection / raw note), holding its drawn-from
///          seedings (the documents published from it) and its pointed-at seedings (the
///          footnotes citing it unprinted, lot + library kinds only) — the two claims itemized
///          inside one row, their counts never summed (#783). Lot targets carry a claimant-aware
///          restriction line (123 divided lots ship; a single-NAID answer would print one
///          claimant's status as the lot's). The checklist and advance-notice flags leave the
///          model with their chapters (owner: ch1/ch7 dropped).
///   2.1 — #1366: `TripPacketTopicSentence` gains `written`, `sameText` and `showsSeededCaption`,
///          and (review round 2) `openPlanDraft`, the packet sheet's `.plan` topic rule, lifted
///          out of the view so the no-render-time-seed rule can fail on the sheet's path too
///   2.2 — #1377: `TripPacketTopicSentence` gains `isUncommitted(draft:edited:)`, the question the
///          packet sheet's Done asks before it closes over a topic the debounce has not yet taken
///   2.3 — #1458/#1459: the facility resolver reads `table` too, so a presidential library with a
///          curated row heads its own chapter; `repositoryNames(of:)` is the one rule every count
///          and menu names repositories by, over the plan's targets or the export's included ones
///   2.4 — #1407 review, round 1: `Group.DocumentRef` carries the document's own day, which the
///          citation crib checks a date-form file year against
///   2.5 — #1514, review round 1: a named-series group hands its series name to the facility
///          resolver, so a series the citation places with an agency is not placed at College Park
///   2.6 — #1692: a lot cited through the National Archives gets its claimant line, read under
///          the record group its notes name (`lotFact(heldUnder:answers:)`), and a collection
///          target whose documents cite several lots states each apart (`Target.lots`), counted
///          in the triage, instead of one lot's series for all of them
///   2.7 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit, public; `build`'s series facts,
///          substitutes and claimants have no defaults, which named the app's stores, and a pointed-at lot
///          resolves through `lotResolution`, where it called the app's overload over the stores: the
///          builder passes its ``TripPacketIndexes``' lookups
///   2.8 — 2026-11-24 (FRUS Explorer Light, S30b): `Group.DocumentRef`, `RefSeeding` and `CitedLots` with its
///          `Part` have their memberwise initialisers spelt out, public, for a host that builds a model's
///          parts of its own; unchanged
///   2.9 — 2026-11-28 (L63): the pointed-at channel takes a footnote's central-file class, so a class
///          only footnotes cite is a target of its own, with its filing system's category
///          (`Target.classCategory(_:)`) and the label a source note's class carries (`Target.classLabel(_:)`)
///   2.10 — 2026-11-29 (L72, the owner's answer "By class"): `Target.Form.parisPeaceConference`, a class of the
///          Paris Peace Conference's own file, Record Group 256, keyed `rg256|` and labelled
///          (`Target.parisPeaceConferenceLabel(_:)`) apart from the Department's classes; and
///          `Target.Form.numericalFileCase`, a case of the Numerical File, keyed `nf|`
///          (`Target.numericalFileCaseLabel(_:)`, the owner's answer "Take L72's picks", D)
///   2.11 — 2026-12-28 (row L182, the owner's answer 930, "By series"): a target of the National Archives' is a series, and lists
///          its boxes (``BoxLine``, `Target.boxes`, `Target.Lot.boxes`), each document its own (`Group.DocumentRef.box`), with
///          the keys its documents had while each box was a target (`Target.formerKeys`); and an access line says whether it
///          asks anything of the reader (`TargetRestriction.needsAsking`)
///   2.12 — 2026-12-28 (row L182): a target counts the documents that their notes put at the Washington National Records Center
///          (`Target.documentsAtRecordsCenter`), which is not where the app sends a reader for them
///   2.13 — 2026-12-28 (row L182, the owner's answer 949): a library's collection lists its boxes too; and so do a lot cited through the
///          Department of State and an agency's own files
///   2.14 — 2026-12-28 (row L182, the owner's answer 950): a job of the Central Intelligence Agency's is a target, and its targets are a
///          group of their own (`Target.isAtTheCIA`), listed after the Department of State's
public struct TripPacketModel: Equatable, Sendable {

    /// One archival group the reading list touches.
    public struct Group: Equatable, Sendable, Identifiable {

        /// One document in the group — the roster row chapter 3 prints and the verbatim
        /// note A5 quotes.
        ///
        /// Everything is MATERIALIZED at build (the citation is a formatted string, the
        /// note is the stored text), matching the model's whole design: the packet is a
        /// snapshot the exporter renders, never a set of lookups the exporter performs.
        public struct DocumentRef: Equatable, Sendable, Identifiable {
            /// The document's volume.
            public let volumeId: String
            /// The document's id within it.
            public let documentId: String
            /// The history.state.gov-style citation, formatted at build.
            public let citation: String
            /// The file or folder designation the source note cites (a decimal or
            /// subject-numeric file number, a lot's folder), when the parser found one.
            public let fileDesignation: String?
            /// The document's own day, as the index dates it — what the citation crib checks a
            /// date-form designation's year against (#1407 review); `nil` when the document is
            /// not dated to the day.
            public let documentDay: DecimalFileSegment.DocumentDay?
            /// The source note as printed in FRUS — what A5 quotes verbatim when the
            /// citation resolves to no NARA series.
            public let sourceNote: String
            /// The box a National Archives note puts the document in, as it prints it (row L182); `nil` where it prints none, and
            /// for every other note. A library's box, or a lot's, is its ``fileDesignation``: "Box 38".
            public let box: String?

            public var id: String { "\(volumeId)/\(documentId)" }

            /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
            public init(volumeId: String, documentId: String, citation: String, fileDesignation: String?,
                        documentDay: DecimalFileSegment.DocumentDay?, sourceNote: String, box: String? = nil) {
                self.volumeId = volumeId
                self.documentId = documentId
                self.citation = citation
                self.fileDesignation = fileDesignation
                self.documentDay = documentDay
                self.sourceNote = sourceNote
                self.box = box
            }
        }

        /// The grouping key from `archivalSourceRows`.
        public let id: String
        /// What to call it.
        public let label: String
        /// Where it is served — or an honest refusal.
        public let facility: ResearchFacility
        /// How many of the reader's documents cite it.
        public let documentCount: Int
        /// The curated row for the cited repository, when one exists (the library groups since
        /// the table gained its library rows; `nil` for every row at T-1).
        ///
        /// **No surface prints from it since #1459**: a chapter, a draft and an editor section
        /// header find their links by their HEADING (`RepositoryFactTable.row(forHeading:)`). It
        /// is kept as the fold's own answer for the cited spelling — what tests and diagnostics
        /// read to check that the resolver and the heading name the same row — and must not be
        /// mistaken for the source of a chapter's links.
        public let facts: RepositoryFactRow?
        /// The parser's provenance category — what kind of filing system the citation names.
        public let category: SourceProvenanceCategory?
        /// The FULL archival resolution, when the citation reached one — title, catalog
        /// URL, HMS/MLR entry numbers, series title. Previously reduced to its `naId` at
        /// this exact seam, which left chapter 5 printing bare NAIDs and A3's four-field
        /// line with nothing to print.
        public let resolution: ArchivalResolution?
        /// NARA's inclusive years for the resolved series, when the facts index has them.
        public let seriesYears: String?
        /// The group's documents, in reading-list order.
        public let documents: [DocumentRef]

        /// Whether this group can head a packet chapter (D3).
        public var canHeadChapter: Bool { facility.chapterHeading != nil }

        /// A3's four-field records line — RG · entry · series title · NAID — or `nil`
        /// when the citation resolved to no series. ``TripPacketModel/recordsLine(resolution:seriesYears:)``
        /// composes it, so no two surfaces can format the same fields differently.
        public var recordsLine: String? {
            TripPacketModel.recordsLine(resolution: resolution, seriesYears: seriesYears)
        }
    }

    /// One footnote citation of an archival unit FRUS did not print — a POINTED-AT seeding.
    ///
    /// The claim lives here, on the seeding, never on the target's key: "the document's
    /// footnotes cite this, unprinted" is a different assertion from "the document was
    /// published from this file", and the two are itemized under separate headings inside
    /// one target row (§3d — the evidence-grain form of the #783 separation).
    public struct RefSeeding: Equatable, Sendable {
        /// The citing document's volume.
        public let volumeId: String
        /// The citing document's id.
        public let documentId: String
        /// Where the footnote stands among its document's notes, as the index stores it (`ExternalCitation.noteOrdinal`): what tells
        /// two footnotes apart, which ``footnoteLabel`` can't.
        public let noteOrdinal: Int
        /// The history.state.gov-style citation, formatted at build.
        public let citation: String
        /// The label the VOLUME printed for the footnote carrying the reference, or `nil` when
        /// it printed none (#1322).
        ///
        /// This used to be `noteOrdinal + 1`, a synthesised number that matched the printed one in
        /// about a fifth of notes: the stored ordinal is a reading position among the notes the
        /// harvest keeps, and it skips the document's own source note, so in a post-1945 document
        /// the packet was reliably one low. A pull slip that names the wrong footnote sends a
        /// reader to the wrong page, so the label is now stored beside the ordinal at harvest and
        /// never derived. It is NOT unique within a document — numbering restarts inside
        /// attachments — so it says what the page prints, never which note.
        public let footnoteLabel: String?
        /// The footnote citation as printed — quoted verbatim, the packet's discipline.
        public let rawText: String
        /// Whether an `Ibid.` supplied the unit — disclosed on the rendered line, because an
        /// inherited citation is the previous footnote's assertion, not this one's.
        public let inherited: Bool

        /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
        public init(volumeId: String, documentId: String, noteOrdinal: Int, citation: String, footnoteLabel: String?,
                    rawText: String, inherited: Bool) {
            self.volumeId = volumeId
            self.documentId = documentId
            self.noteOrdinal = noteOrdinal
            self.citation = citation
            self.footnoteLabel = footnoteLabel
            self.rawText = rawText
            self.inherited = inherited
        }

        /// The footnote this citation is in, for counting footnotes: one can cite a file twice, or two files (row L175).
        public var footnote: String { "\(volumeId)/\(documentId)#\(noteOrdinal)" }
    }

    /// A lot target's access status, stated at the grain the data supports (§3a).
    ///
    /// NARA divides a lot across several series as readily as it consolidates (123 divided
    /// lots ship, one claimed by 13 series), and the series carry DIFFERENT access statuses —
    /// so this is one line stating the worst COVERED status, the series it belongs to, and how
    /// many claimants are unmeasured. Never a badge: a badge invents certainty.
    public struct TargetRestriction: Equatable, Sendable {
        /// NARA's own words for the most severe measured status ("Restricted - Partly").
        public let worstCoveredStatus: String
        /// Its severity, for ordering.
        public let worstSeverity: RestrictionSeverity
        /// The claimant series that status belongs to.
        public let claimantSeriesTitle: String?
        /// How many series claim this lot in NARA's catalog (1 = undivided).
        public let claimantCount: Int
        /// Claimants with no measured access status — absence of a ruling, not openness.
        public let unmeasuredClaimantCount: Int
        /// Whether NARA divides this lot across several series — routed into the inquiry
        /// draft as a question when true, because a divided lot IS a question.
        public var isDivided: Bool { claimantCount > 1 }
        /// Whether the line asks something of the reader: a series is restricted, or NARA records no status for one of them, so
        /// staff have to be asked. The packet's access block counts a divided lot as unclear by it, and the plan colors a line as
        /// a warning by it (row L182, issue 2389), so an unrestricted series is not drawn as one.
        public var needsAsking: Bool { worstSeverity.warrantsAdvanceContact || unmeasuredClaimantCount > 0 }
    }

    /// Boxes that are numbered together, and what their notes print before the number (row L182, the owner's answer 930): what
    /// a researcher writes on a request.
    ///
    /// A number names one box only within the series, the lot or the shipment it was given in. *Tehran Embassy Files* has two
    /// boxes 10, of 1950–1952 and of 1953–1955. So a target's boxes stand on one line only where their notes print one lot
    /// number, one entry number of the National Archives' finding aids, or the same words, and an accession's on one line
    /// always. The words are the notes' own, and nothing is guessed: "Box 14" under other words is another line, whatever box
    /// 14 it is. A library's boxes have the words alone (the owner's answer 949), so its collection can have many lines: the
    /// Johnson Library's *National Security File* has 54 in a visit of one volume, *Arms Control and Disarmament*
    /// (`frus1964-68v11`). A lot's and an agency's files' have the words alone too, and most print none: "Boxes 3, 9, and 10".
    public struct BoxLine: Equatable, Sendable {
        /// What the notes print between the target's name and the box: "1950–1952, classified general records". Where they
        /// don't agree, what more than half of them open with. Empty where they print nothing.
        public let words: String
        /// The boxes, as printed, in the order of their numbers. A span is one: `570–573`.
        public let boxes: [String]

        /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
        public init(words: String, boxes: [String]) {
            self.words = words
            self.boxes = boxes
        }
    }

    /// What the builder read of the boxes of one group's documents, those of a lot stated apart left to ``CitedLots/Part``.
    public struct GroupBoxes: Equatable, Sendable {
        /// The boxes, a line for those numbered together.
        public var lines: [BoxLine]
        /// How many of the group's documents have a note that prints no box.
        public var documentsWithout: Int

        /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
        public init(lines: [BoxLine] = [], documentsWithout: Int = 0) {
            self.lines = lines
            self.documentsWithout = documentsWithout
        }
    }

    /// What the builder read of the lots a collection target's documents cite through the National
    /// Archives (#1692): the record groups behind the target's own lot, or each lot apart.
    ///
    /// A note worded `National Archives, RG 59, Executive Secretariat, …, Lot 80D212` is keyed on
    /// its series (`coll|National Archives|Executive Secretariat`), so one target can hold
    /// documents citing several lots, or a lot beside documents citing none: 21 of the series keys
    /// the index stores carry more than one lot (323 documents, measured 2026-10-20 over a full v69
    /// index). The target's own label, records line and access line can speak for a lot only when
    /// every one of its documents cites it; otherwise each lot is stated apart, in ``Target/lots``.
    public struct CitedLots: Equatable, Sendable {

        /// One lot as the target's documents cite it.
        public struct Part: Equatable, Sendable {
            /// The lot as the first document citing it prints it.
            public let lotAsPrinted: String
            /// How many of the target's documents cite it.
            public let documentCount: Int
            /// The record groups those documents' notes name, as numbers (`59`); empty when none
            /// names one.
            public let recordGroups: Set<String>
            /// The lot's one NARA series, when the bundle holds one under those record groups.
            public let resolution: ArchivalResolution?
            /// The boxes of the documents that cite it (row L182).
            public var boxes: [BoxLine]

            /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
            public init(lotAsPrinted: String, documentCount: Int, recordGroups: Set<String>,
                        resolution: ArchivalResolution?, boxes: [BoxLine] = []) {
                self.lotAsPrinted = lotAsPrinted
                self.documentCount = documentCount
                self.recordGroups = recordGroups
                self.resolution = resolution
                self.boxes = boxes
            }
        }

        /// The record groups the notes citing the target's own lot name — what the claimant line
        /// is read under. Empty when the target has no lot of its own or no note names one.
        public var recordGroups: Set<String> = []
        /// Each lot, in the order its first document was placed, when the target's documents do not
        /// all cite one; empty otherwise.
        public var parts: [Part] = []

        /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
        public init(recordGroups: Set<String> = [], parts: [Part] = []) {
            self.recordGroups = recordGroups
            self.parts = parts
        }
    }

    /// One research target: an archival unit under a claim-free, form-aware key.
    public struct Target: Equatable, Sendable, Identifiable {

        /// One lot a collection target's documents cite, stated apart because they do not all cite
        /// it (#1692): its own records line and access line, which the target's cannot carry.
        public struct Lot: Equatable, Sendable {
            /// The lot as the first document citing it prints it.
            public let lotAsPrinted: String
            /// How many of the target's documents cite it.
            public let documentCount: Int
            /// The lot's one NARA series, when the bundle holds one.
            public let resolution: ArchivalResolution?
            /// NARA's inclusive years for that series.
            public let seriesYears: String?
            /// The lot's claimant-aware access line, when anything is measured or divided.
            public let restriction: TargetRestriction?
            /// The boxes of the documents that cite it, where their notes print them.
            public let boxes: [BoxLine]

            /// A3's four-field records line — shared composition with ``Group/recordsLine``.
            public var recordsLine: String? {
                TripPacketModel.recordsLine(resolution: resolution, seriesYears: seriesYears)
            }
        }

        /// Which citation form keyed this target (§2b's table).
        public enum Form: String, Equatable, Sendable {
            /// A central-file class (`611.51`) — the unit a researcher consults, NOT the
            /// per-document file number (which is the seeding's detail). Keying on the file
            /// number was measured to mint one target per document for the corpus's
            /// commonest citation form.
            case decimalClass
            /// A lot file, keyed on `SourceNoteParser.lotFileNorm` — the same normalizer
            /// `external_citations.lot_file_norm` stores, so the two claims merge exactly.
            case lotFile
            /// A repository|collection pair (libraries, named collections).
            case collection
            /// An unrecognized citation, keyed on its raw text so distinct notes never merge.
            case raw
            /// A class of the decimal file the American Commission to Negotiate Peace kept, Record Group 256
            /// (`rg256|184.01102`; L72, the owner's answer of 2026-11-29, "By class"). Keyed with its record group,
            /// since 46 of the Commission's classes are the Department's numbers too.
            case parisPeaceConference
            /// A case of the Numerical File, 1906–1910 (`nf|4478`; L72, the owner's answer of 2026-11-29, "Take L72's
            /// picks", D): the unit the Department filed a document in then, where a case number is no class.
            case numericalFileCase
        }

        /// The claim-free key (`form|identity`).
        public let key: String
        public let form: Form
        /// What to call it.
        public let label: String
        /// Where it is served — or an honest refusal.
        public let facility: ResearchFacility
        public let category: SourceProvenanceCategory?
        /// The curated repository row, when the cited repository has one — looked up in the same
        /// table, by the same fold, as the ``facility`` resolver used, so a library target's row
        /// is the one its chapter heading names (#1459).
        ///
        /// Read by no surface since #1459 (the editor's section fallback and the confirm list's
        /// links were its two readers, and both are gone): a chapter finds its links by its heading,
        /// `RepositoryFactTable.row(forHeading:)`. Kept as a test and diagnostic surface — see
        /// ``Group/facts``.
        public let facts: RepositoryFactRow?
        /// The full resolution, when the citation reached one.
        public let resolution: ArchivalResolution?
        /// NARA's inclusive years for the resolved series.
        public let seriesYears: String?
        /// Documents published FROM this unit (their source notes name it).
        public let drawnFrom: [Group.DocumentRef]
        /// The citations of this unit in footnotes, unprinted. A footnote that cites it twice has two.
        public let pointedAt: [RefSeeding]
        /// The claimant-aware access line, when anything is measured or divided.
        public let restriction: TargetRestriction?
        /// Each lot the target's documents cite, when they do not all cite one (#1692); empty for
        /// every other target. The target's own ``resolution`` and ``restriction`` are `nil` then:
        /// they would speak for one lot over documents that cite another.
        public let lots: [Lot]
        /// The boxes its documents are in, where their source notes print them (row L182): a National Archives series', a library's
        /// collection's, a lot's or an agency's own files'. A lot stated apart in ``lots`` has its own. The boxes that footnotes cite
        /// stand with their citations, in ``pointedAt``.
        public let boxes: [BoxLine]
        /// How many of the documents published from it have a note that prints no box. Read beside ``listsBoxes``: where no
        /// note prints one, nothing is said of boxes.
        public let documentsWithoutBox: Int
        /// The keys its documents' targets had while each box of a series was a target of its own, and notes that name no series
        /// shared one (before row L182): its own among them where a document had it, as one from boxes 1 to 9 did. A tier, a note
        /// or an exclusion stored on one of them answers for this target (`ArchiveVisitTargetKeys.textKeys(of:)`). None for a
        /// target that goes by nothing of the kind: a library's, a lot's, or an agency's files by name.
        public let formerKeys: Set<String>
        /// How many of the documents published from it have a note that puts them at the Washington National Records Center, in
        /// Suitland, Maryland (`SourceNoteParser.isAtRecordsCenter(_:)`). The index gives most such notes the National Archives as
        /// their repository, and the target stands under College Park whichever it gives, unless nothing in the note was read. So it
        /// says this of itself (`ArchiveVisitCopy.recordsCenter(_:)`).
        public let documentsAtRecordsCenter: Int

        /// Whether any of its documents' boxes are listed.
        public var listsBoxes: Bool { !boxes.isEmpty || lots.contains { !$0.boxes.isEmpty } }

        public var id: String { key }
        public var canHeadChapter: Bool { facility.chapterHeading != nil }
        /// How many footnotes cite the unit, each once however often it cites it (row L175). ``pointedAt`` was counted as footnotes
        /// until then: at index version 81, 67,632 citations are in 59,515 footnotes.
        public var footnoteCount: Int { TripPacketModel.footnoteCount(of: pointedAt) }
        /// Whether the Department of State still holds the target's records (``ResearchFacility/stateDepartment``), which puts
        /// it in a group of its own, neither at a repository nor unplaced.
        public var isStillAtState: Bool { facility == .stateDepartment }
        /// Whether the target's records are at the Central Intelligence Agency (``ResearchFacility/centralIntelligenceAgency``), which puts
        /// it in the group of its own that the plan and the packet have for them.
        public var isAtTheCIA: Bool { facility == .centralIntelligenceAgency }
        /// Whether the app can't say where the target's records are: no repository serves them, and neither the Department of State
        /// nor the Central Intelligence Agency is known to have them.
        public var isUnplaced: Bool { !canHeadChapter && !isStillAtState && !isAtTheCIA }

        /// A3's four-field records line — shared composition with ``Group/recordsLine``.
        public var recordsLine: String? {
            TripPacketModel.recordsLine(resolution: resolution, seriesYears: seriesYears)
        }

        /// What a central-file class target is called, in either channel (`TripPacketBuilder`'s
        /// `targetKey(for:category:parsed:)` and `referenceKey(for:)`), so a class a source note names
        /// and one a footnote cites read alike: `Subject-Numeric File POL 27 VIET S`, `Central Decimal
        /// File 611.51`. By the FORM of the designator, never the document's year: a letter-led
        /// designator is subject-numeric whatever year its document carries.
        ///
        /// - Parameter decimalClass: The class, as the target's key holds it after `class|`.
        /// - Returns: The label.
        public static func classLabel(_ decimalClass: String) -> String {
            isSubjectNumeric(decimalClass)
                ? "Subject-Numeric File \(decimalClass)"
                : "Central Decimal File \(decimalClass)"
        }

        /// What a class of the Paris Peace Conference's own file is called (L72): "Paris Peace Conference Records,
        /// 184.01102 (RG 256)", as Sources & Archives names its group.
        ///
        /// - Parameter commissionClass: The class, as the target's key holds it after `rg256|`.
        /// - Returns: The label.
        public static func parisPeaceConferenceLabel(_ commissionClass: String) -> String {
            "Paris Peace Conference Records, \(commissionClass) (RG 256)"
        }

        /// What a case of the Numerical File is called (L72): "Numerical File, case 4478", as Sources & Archives names
        /// its group.
        ///
        /// - Parameter numericalCase: The case, as the target's key holds it after `nf|`.
        /// - Returns: The label.
        public static func numericalFileCaseLabel(_ numericalCase: String) -> String {
            "Numerical File, case \(numericalCase)"
        }

        /// The filing system a class names, by the same test as ``classLabel(_:)``: the category of a
        /// class target that only footnotes cite (L63), which no source note gives one. A class a source
        /// note names takes the note's.
        ///
        /// - Parameter decimalClass: The class, as the target's key holds it after `class|`.
        /// - Returns: The Subject-Numeric File's category, or the Central Decimal File's.
        public static func classCategory(_ decimalClass: String) -> SourceProvenanceCategory {
            isSubjectNumeric(decimalClass) ? .subjectNumericFile : .centralDecimalFile
        }

        /// Whether a class is a subject-numeric designator: it opens with a letter.
        private static func isSubjectNumeric(_ decimalClass: String) -> Bool {
            decimalClass.first?.isLetter == true
        }
    }

    /// How many footnotes `citations` are in. Over several targets, a footnote that cites two of them is one.
    public static func footnoteCount(of citations: [RefSeeding]) -> Int { Set(citations.map(\.footnote)).count }

    /// The groups, most-cited first — the DRAWN-FROM channel as built, kept for the
    /// substitute/coverage denominators and the unresolved accounting. The artifact renders
    /// from ``targets``.
    public let groups: [Group]
    /// The research targets, assembled from both channels (§2), in facility-then-label order.
    public let targets: [Target]
    /// Access triage across the whole reading list — the plan-level line and the inquiry's
    /// questions; per-target status lives on ``Target/restriction``.
    public let triage: RestrictionTriage
    /// Records that must be read online or on film instead of pulled (A6) — the coverage
    /// report's denominators; per-seeding markers come from ``MandatorySubstitutes/matchesByDocument``.
    public let substitutes: MandatorySubstitutes
    /// The coverage report's refs line: how many seeded documents the pointed-at channel found
    /// references on, over how many it scanned (references exist on ~13% of documents —
    /// measured 2026-12-22 over a full index at version 81, 41,603 of 321,749, where they were
    /// on 35,749 at version 76 — and
    /// a thin channel must read as sparse data, not as a failed scan).
    public struct ReferenceCoverage: Equatable, Sendable {
        public let documentsWithReferences: Int
        public let documentsScanned: Int

        /// The memberwise initialiser, spelt out because a synthesized one is never `public`.
        public init(documentsWithReferences: Int, documentsScanned: Int) {
            self.documentsWithReferences = documentsWithReferences
            self.documentsScanned = documentsScanned
        }
    }
    public let referenceCoverage: ReferenceCoverage
    /// Whether every seeded document with a known year predates 1946 — the coverage report's
    /// empty-refs explainer. Lot files and presidential libraries are a post-war filing
    /// practice (measured for #784: the pre-war decades yield 0/0/2 references at the shipped
    /// scope), and footnotes before 1946 seldom cite a central-file class (L63, over a full
    /// index at version 76: 3,680 of the 182,497 documents dated before 1946 carry a lot,
    /// library or class reference, and 69 a lot or library one), so an empty pointed-at
    /// channel on a pre-1946 reading list is the filing practice, not a failed scan — and only
    /// this flag lets the report say which.
    public let seededSpanPredates1946: Bool
    /// The inquiry's topic sentence.
    public var topicSentence: TripPacketTopicSentence

    /// Groups that cannot head a chapter, and therefore need the confirm-prompt treatment (D11).
    ///
    /// Reported rather than dropped: a collection the packet cannot place is exactly what the
    /// reader must ring ahead about, and silently omitting it would leave part of their reading
    /// unplanned. A presidential library with a curated row is not among them since #1459.
    public var needingConfirmation: [Group] {
        groups.filter { !$0.canHeadChapter && $0.facility != .stateDepartment && $0.facility != .centralIntelligenceAgency }
    }

    /// Assembles the packet.
    ///
    /// - Parameters:
    ///   - groups: `(key, label, category, repository, lotAsPrinted, resolution, documents)`
    ///     per archival group — the resolution whole, never pre-reduced to its NAID, the
    ///     count DERIVED from the documents so the roster and the headline cannot disagree
    ///     (v1.2), and the lot AS PRINTED riding along because the claimants lookup folds
    ///     the raw citation itself and the display label is not that (2.0).
    ///   - documentYears: each document's year where known, for the A4 date test.
    ///   - citedFiles: each document's cited file number and year, for the A6 substitute lookup.
    ///     One entry per document, carrying `nil` where the note named no file — passing the nils
    ///     is what keeps the chapter's denominator honest. The year is load-bearing rather than
    ///     incidental: it is what separates a 1906–1910 case number from a dotless decimal class.
    ///   - unresolvedLotCount: lot citations that reached no series.
    ///   - unresolvedDocumentCount: documents whose citation reached no series at all.
    ///   - researchQuestion: the project's, for D8's seed.
    ///   - table: the curated repository facts — eleven rows ship (College Park and the ten
    ///     presidential libraries), and that is the default. It is handed to the facility resolver
    ///     on BOTH channels as well as read for each target's `facts`, so a target's heading and
    ///     its `facts` come from one row.
    ///   - facts: the series-facts lookup; injected so tests drive the real rules.
    ///   - substitutes: the A6 lookup over `citedFiles`.
    ///   - claimants: the divided-lot lookup, given a lot as printed.
    ///   - lotResolution: a pointed-at lot's resolution, given the lot as printed: the route the
    ///     builder resolves the drawn-from channel's lots by (`ArchivalResolver.documentResolution`).
    ///   - citedLots: per group key, what the builder read of the lots a collection target's
    ///     documents cite through the National Archives (#1692) — the record groups behind its
    ///     own lot, or each lot apart. A key absent here has neither.
    ///   - stillAtState: the keys of the groups whose every document the Department of State still holds
    ///     (`ForeignPolicyFileCustody`), which the builder reads from the notes and the documents' dates.
    ///   - boxes: per group key, the boxes the builder read of its documents' notes (row L182), those of a lot stated apart
    ///     being the part's in `citedLots`.
    ///   - formerKeys: per group key, the keys its documents' targets had (``Target/formerKeys``).
    ///   - atRecordsCenter: per group key, how many of its documents their notes put at the Washington National Records Center.
    public static func build(
        groups: [(key: String, label: String, category: SourceProvenanceCategory?,
                  repository: String?, lotAsPrinted: String?,
                  resolution: ArchivalResolution?,
                  documents: [Group.DocumentRef])],
        documentYears: [Int?],
        citedFiles: [MandatorySubstitutes.CitedFile] = [],
        unresolvedLotCount: Int,
        unresolvedDocumentCount: Int,
        researchQuestion: String?,
        table: RepositoryFactTable = .current,
        facts: (String) -> SeriesFactsIndex.Facts?,
        substitutes: ([MandatorySubstitutes.CitedFile]) -> MandatorySubstitutes,
        references: [(key: String, form: Target.Form, label: String,
                      repository: String?, lotAsPrinted: String?,
                      seedings: [RefSeeding])] = [],
        referenceCoverage: ReferenceCoverage = .init(documentsWithReferences: 0,
                                                     documentsScanned: 0),
        claimants: (String) -> [LotClaimant]?,
        lotResolution: (String) -> ArchivalResolution?,
        citedLots: [String: CitedLots] = [:],
        stillAtState: Set<String> = [],
        boxes: [String: GroupBoxes] = [:],
        formerKeys: [String: Set<String>] = [:],
        atRecordsCenter: [String: Int] = [:]
    ) -> TripPacketModel {
        let built = groups.map { group in
            Group(id: group.key,
                  label: group.label,
                  // A named series' label IS its stored series name (`CollectionGeneratedBlocks`
                  // labels a record with no lot, record group or repository by its series alone),
                  // which is where the citation names the agency holding it (#1514, review round 1).
                  facility: stillAtState.contains(group.key) ? .stateDepartment : ResearchFacilityResolver.facility(
                      naId: group.resolution?.naId, category: group.category,
                      repository: group.repository,
                      seriesName: group.category == .namedFileSeries ? group.label : nil,
                      facts: facts, table: table),
                  documentCount: group.documents.count,
                  facts: group.repository.flatMap { table.row(for: $0) },
                  category: group.category,
                  resolution: group.resolution,
                  seriesYears: group.resolution.flatMap { facts($0.naId)?.years },
                  documents: group.documents)
        }
        .sorted { $0.documentCount != $1.documentCount
            ? $0.documentCount > $1.documentCount : $0.id < $1.id }

        // The triage keys on NAIDs; the display names ride beside them so the plan-level
        // line can say which series is closed rather than pointing at a number (v1.2).
        var countsByNaId: [String: Int] = [:]
        var titlesByNaId: [String: String] = [:]
        for group in groups {
            // A target's own series, or each lot's where its documents cite several (#1692).
            let resolved = group.resolution.map { [($0, group.documents.count)] }
                ?? (citedLots[group.key]?.parts ?? []).compactMap { part in
                    part.resolution.map { ($0, part.documentCount) }
                }
            for (resolution, count) in resolved {
                countsByNaId[resolution.naId, default: 0] += count
                titlesByNaId[resolution.naId] = resolution.displaySeriesTitle ?? resolution.title
            }
        }

        // ── Target assembly (2.0). Both channels land under the same claim-free keys: a
        // drawn-from group whose builder key matches a reference group's key becomes ONE
        // target with both claims itemized inside it — never a summed count.
        //
        // The claimants lookup needs the lot AS PRINTED (the claimants index folds it
        // itself), which the display label is not — so it rides the tuple, keyed back here.
        let lotAsPrintedByKey = Dictionary(
            groups.map { ($0.key, $0.lotAsPrinted) },
            uniquingKeysWith: { first, _ in first })
        var targets: [Target] = []
        var targetIndexByKey: [String: Int] = [:]
        for group in built {
            let form: Target.Form
            switch group.category {
            // The three central categories key three ways (`TripPacketBuilder.targetKey`): on the
            // class, on the series for a row worded through the National Archives (#1543), and on
            // the raw note when there is neither.
            case .centralDecimalFile, .subjectNumericFile, .centralForeignPolicyFile:
                if group.id.hasPrefix("class|") {
                    form = .decimalClass
                } else if group.id.hasPrefix("rg256|") {
                    form = .parisPeaceConference
                } else if group.id.hasPrefix("nf|") {
                    form = .numericalFileCase
                } else if group.id.hasPrefix("coll|") {
                    form = .collection
                } else {
                    form = .raw
                }
            case .lotFile: form = .lotFile
            case .unrecognized, nil: form = group.id.hasPrefix("r|") ? .raw : .collection
            default: form = .collection
            }
            let cited = citedLots[group.id] ?? CitedLots()
            targetIndexByKey[group.id] = targets.count
            targets.append(Target(
                key: group.id, form: form, label: group.label,
                facility: group.facility, category: group.category,
                facts: group.facts,
                resolution: group.resolution, seriesYears: group.seriesYears,
                drawnFrom: group.documents, pointedAt: [],
                restriction: Self.restriction(
                    resolution: group.resolution,
                    lotAsPrinted: lotAsPrintedByKey[group.id] ?? nil,
                    citedRecordGroups: cited.recordGroups,
                    facts: facts, claimants: claimants),
                lots: cited.parts.map { part in
                    Target.Lot(
                        lotAsPrinted: part.lotAsPrinted, documentCount: part.documentCount,
                        resolution: part.resolution,
                        seriesYears: part.resolution.flatMap { facts($0.naId)?.years },
                        restriction: Self.restriction(
                            resolution: part.resolution, lotAsPrinted: part.lotAsPrinted,
                            citedRecordGroups: part.recordGroups,
                            facts: facts, claimants: claimants),
                        boxes: part.boxes)
                },
                boxes: boxes[group.id]?.lines ?? [],
                documentsWithoutBox: boxes[group.id]?.documentsWithout ?? 0,
                formerKeys: formerKeys[group.id] ?? [],
                documentsAtRecordsCenter: atRecordsCenter[group.id] ?? 0))
        }
        for reference in references {
            if let index = targetIndexByKey[reference.key] {
                let existing = targets[index]
                targets[index] = Target(
                    key: existing.key, form: existing.form, label: existing.label,
                    facility: existing.facility, category: existing.category,
                    facts: existing.facts,
                    resolution: existing.resolution, seriesYears: existing.seriesYears,
                    drawnFrom: existing.drawnFrom,
                    pointedAt: reference.seedings,
                    restriction: existing.restriction,
                    lots: existing.lots,
                    boxes: existing.boxes,
                    documentsWithoutBox: existing.documentsWithoutBox,
                    formerKeys: existing.formerKeys,
                    documentsAtRecordsCenter: existing.documentsAtRecordsCenter)
                continue
            }
            // A pointed-at-only target: FRUS cites it and never printed from it — the
            // "beyond FRUS" case the channel exists for. Lots resolve through the same
            // offline route the drawn-from channel uses. A class takes its filing system's
            // category (L63), so it is served, cited and told apart as a central file is; a
            // library or a collection is filed as a library, as before.
            let resolution = reference.form == .lotFile
                ? reference.lotAsPrinted.flatMap { lotResolution($0) }
                : nil
            let category: SourceProvenanceCategory? = switch reference.form {
            case .lotFile: .lotFile
            case .decimalClass: Target.classCategory(String(reference.key.dropFirst("class|".count)))
            default: .presidentialLibrary
            }
            targetIndexByKey[reference.key] = targets.count
            targets.append(Target(
                key: reference.key, form: reference.form, label: reference.label,
                facility: ResearchFacilityResolver.facility(
                    naId: resolution?.naId, category: category,
                    repository: reference.repository, facts: facts, table: table),
                category: category,
                facts: reference.repository.flatMap { table.row(for: $0) },
                resolution: resolution,
                seriesYears: resolution.flatMap { facts($0.naId)?.years },
                drawnFrom: [],
                pointedAt: reference.seedings,
                restriction: Self.restriction(
                    resolution: resolution,
                    lotAsPrinted: reference.form == .lotFile ? reference.lotAsPrinted : nil,
                    facts: facts, claimants: claimants),
                lots: [], boxes: [], documentsWithoutBox: 0, formerKeys: [], documentsAtRecordsCenter: 0))
        }
        // Facility order first (the artifact groups by repository), label second — stable
        // and deterministic. The user's priority tiers are a render-time overlay applied by
        // `ArchiveVisitOverlay.tierOrderIndex` (TripPacketExporter, ArchiveVisitEditorView),
        // never by this derivation, so they do not belong in this sort.
        // The repositories first, then what the Department of State still holds, then the Central Intelligence Agency's, then what
        // nothing places: the order the packet's groups and the editor's sections are drawn in.
        func place(_ target: Target) -> String {
            target.facility.chapterHeading ?? (target.isStillAtState ? "\u{FFFD}" : target.isAtTheCIA ? "\u{FFFE}" : "\u{FFFF}")
        }
        targets.sort {
            let left = place($0)
            let right = place($1)
            if left != right { return left < right }
            return $0.label < $1.label
        }

        _ = unresolvedLotCount

        // ch1's A4 date test left with its chapter (owner: dropped); the years' surviving job
        // is the coverage report's empty-refs explainer.
        let knownYears = documentYears.compactMap(\.self)
        let predates1946 = !knownYears.isEmpty && knownYears.allSatisfy { $0 < 1946 }

        return TripPacketModel(
            groups: built,
            targets: targets,
            triage: .build(documentCountsByNaId: countsByNaId,
                           seriesTitles: titlesByNaId,
                           unresolvedDocumentCount: unresolvedDocumentCount, facts: facts),
            substitutes: substitutes(citedFiles),
            referenceCoverage: referenceCoverage,
            seededSpanPredates1946: predates1946,
            topicSentence: .seeded(from: researchQuestion))
    }

    /// The repositories `targets` are filed under: each distinct chapter heading once, in the
    /// order the targets carry them (#1458, #1459).
    ///
    /// The one RULE for naming "repositories" in the app, read over two populations that differ
    /// on purpose. The plan editor's sections and summary and the Archives Visits list row
    /// (through ``ArchiveVisitCounts``) read it over EVERY target of the plan, because the editor
    /// draws an excluded target too, struck through, so the reader can include it again. The
    /// packet — its header and chapters (``TripPacketExporter``) — and the packet sheet's
    /// Options ▸ Repository and Copy inquiry draft (`TripPacketExporter.offeredRepositories`)
    /// read it over the targets the export INCLUDES, the plan less its exclusions. So the editor
    /// and the packet name the same places except when every target at a repository is
    /// excluded: the editor still counts that repository, and the packet and its Options do not
    /// (#1459 review, round 1). A target with no heading — the "Confirm before you travel" group —
    /// is not a repository and adds nothing.
    public static func repositoryNames(of targets: [Target]) -> [String] {
        var seen = Set<String>()
        return targets.compactMap(\.facility.chapterHeading)
            .filter { seen.insert($0).inserted }
    }

    /// This plan's repositories — ``repositoryNames(of:)`` over every target.
    public var repositoryNames: [String] { Self.repositoryNames(of: targets) }

    /// A3's four-field records line, shared by ``Group`` and ``Target`` so no surface can
    /// compose the same fields differently.
    ///
    /// It closes with the series' years, but not where the title already does: the Numerical File's is
    /// `Numerical File, 1906–1910`, and its line would give the years twice since the facts have them (index version 81,
    /// row L175). The title keeps them, since they'd be lost wherever a host has no facts for the series.
    public static func recordsLine(resolution: ArchivalResolution?, seriesYears: String?) -> String? {
        guard let resolution else { return nil }
        var parts: [String] = []
        if let rg = resolution.recordGroup { parts.append("RG \(rg)") }
        let entries = resolution.seriesHmsMlrEntryNumbers ?? resolution.hmsMlrEntryNumbers
        if let entries, !entries.isEmpty {
            parts.append("Entry \(entries.joined(separator: ", "))")
        }
        let title = resolution.displaySeriesTitle ?? resolution.title
        parts.append(title)
        parts.append("NAID \(resolution.seriesNaId ?? resolution.naId)")
        if let seriesYears, !title.hasSuffix(" " + seriesYears) { parts.append(seriesYears) }
        return parts.joined(separator: " · ")
    }

    /// The claimant-aware restriction line for a lot (§3a), or the resolved series' own status
    /// for anything else that resolved.
    ///
    /// A lot is any target, or lot of a target (#1692), that carries the lot as printed: a lot
    /// file's, and since #1692 a collection target's whose documents cite the lot through the
    /// National Archives. Until then the line was read for a lot file's target alone, so a divided
    /// lot cited `National Archives, RG 59, …, Lot 80D212` printed neither it nor an access line:
    /// 99 documents in 19 volumes cite 17 divided lots that way (#1589's measurement).
    ///
    /// Rejected renderings, recorded so they stay rejected: *most-severe-across-claimants
    /// presented as the lot's status* invents certainty; *unanimity-or-silence* goes quiet on
    /// most divided lots; *single-pick* (the pre-Phase-1 behavior) printed one claimant's
    /// status as if it were the lot's. This states the worst COVERED status, names its
    /// series, and counts the unmeasured.
    ///
    /// - Parameters:
    ///   - citedRecordGroups: the record groups the notes citing the lot name, as numbers. A lot
    ///     cited through the National Archives is answered only under the record group its notes
    ///     name (``lotFact(heldUnder:answers:)``), so its claimants are read only when one of them
    ///     is held there; empty, as for a lot file's notes, which name none, reads them whatever
    ///     their record group.
    public static func restriction(
        resolution: ArchivalResolution?,
        lotAsPrinted: String?,
        citedRecordGroups: Set<String> = [],
        facts: (String) -> SeriesFactsIndex.Facts?,
        claimants: (String) -> [LotClaimant]?
    ) -> TargetRestriction? {
        if let lotAsPrinted,
           let all = claimants(lotAsPrinted), !all.isEmpty,
           all.contains(where: { lotFact(heldUnder: $0.recordGroup, answers: citedRecordGroups) }) {
            var measured: [(title: String, status: String, severity: RestrictionSeverity)] = []
            var unmeasured = 0
            for claimant in all {
                if let status = facts(claimant.naId)?.accessStatus, !status.isEmpty {
                    measured.append((claimant.title, status,
                                     RestrictionSeverity.from(accessStatus: status)))
                } else {
                    unmeasured += 1
                }
            }
            guard let worst = measured.min(by: { $0.severity < $1.severity }) else {
                // Nothing measured at all: only worth a line when the lot is divided,
                // because "several series, none measured" is itself the question.
                return all.count > 1
                    ? TargetRestriction(worstCoveredStatus: "",
                                        worstSeverity: .unknown,
                                        claimantSeriesTitle: nil,
                                        claimantCount: all.count,
                                        unmeasuredClaimantCount: unmeasured)
                    : nil
            }
            return TargetRestriction(worstCoveredStatus: worst.status,
                                     worstSeverity: worst.severity,
                                     claimantSeriesTitle: worst.title,
                                     claimantCount: all.count,
                                     unmeasuredClaimantCount: unmeasured)
        }
        // Non-lot (or claimant-less): the resolved series' own status, when measured.
        guard let resolution,
              let status = facts(resolution.seriesNaId ?? resolution.naId)?.accessStatus,
              !status.isEmpty else { return nil }
        return TargetRestriction(worstCoveredStatus: status,
                                 worstSeverity: RestrictionSeverity.from(accessStatus: status),
                                 claimantSeriesTitle: nil,
                                 claimantCount: 1,
                                 unmeasuredClaimantCount: 0)
    }

    /// Whether a bundled fact about a lot — a claimant series, or the lot's one series — held
    /// under `recordGroup` may answer for notes that cite the lot under the record groups `cited`
    /// (#1692): Source Explorer's rule for a lot cited through the National Archives (#1589,
    /// `SourceExplorerProvenance.lotCards`), so the packet and the sheet answer a note alike.
    ///
    /// Some such notes are led by another record group (RG 218, 273, 306, 330, 383, 84) whose State
    /// Department lot is named in a later remark or as another copy, and a State lot's series
    /// would be wrong there: of the 807 notes a full v69 index stores as a National Archives
    /// collection carrying a lot, 9 resolve to a series of another record group and 1 to a divided
    /// lot none of whose claimants is held under the group it names. `cited` empty — a lot file's
    /// notes, which name no record group — answers whatever the fact's; two record groups are
    /// never both answered, since one series cannot be held under both.
    public static func lotFact(heldUnder recordGroup: String?, answers cited: Set<String>) -> Bool {
        guard !cited.isEmpty else { return true }
        guard let recordGroup else { return false }
        return cited == [SourceExplorerProvenance.recordGroupNumber(recordGroup)]
    }
}
