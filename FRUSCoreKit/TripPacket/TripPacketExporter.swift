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

// MARK: - The packet's English

/// How the packet writes a count and a date (row Copy-5): in United States English, whatever the reader's own language,
/// because the packet is English by design (see ``TripPacketExporter``'s "English, deliberately").
///
/// A count takes its commas ("1,204 documents"), as the voice guide's rule 19 asks of every count. A date is written
/// out, month first ("December 5, 2026"), as its rule 21 asks: a month's name reads the same on both sides of the
/// Atlantic, where `12/5/26` does not.
enum TripPacketEnglish {

    /// The locale the packet's numbers and dates are written in.
    static let locale = Locale(identifier: "en_US")

    /// A count, with its commas: "1,204".
    static func number(_ count: Int) -> String {
        count.formatted(.number.locale(locale))
    }

    /// A repository's name as a sentence reads it, with "the" before a name that doesn't open with it: "the Harry S.
    /// Truman Presidential Library" (the owner's ruling in row *1.1's copy pass*, answer 379).
    static func repository(_ name: String) -> String {
        name.hasPrefix("The ") || name.hasPrefix("the ") ? name : "the " + name
    }

    /// A count and the words that follow it, in the singular for one: "1 document", "1,204 documents".
    static func count(_ count: Int, _ one: String, _ many: String) -> String {
        number(count) + " " + (count == 1 ? one : many)
    }

    /// A part of a whole, as a sentence names it: "the one series this packet cites", "both series this packet
    /// cites", "all 3 series this packet cites", "2 of the 3 series this packet cites".
    static func share(_ part: Int, of whole: Int, _ one: String, plural: String? = nil,
                      capitalized: Bool = false) -> String {
        let many = plural ?? one
        let phrase: String
        if part == whole {
            phrase = whole == 1 ? "the one \(one)" : whole == 2 ? "both \(many)" : "all \(number(whole)) \(many)"
        } else {
            phrase = "\(number(part)) of the \(number(whole)) \(whole == 1 ? one : many)"
        }
        return capitalized ? phrase.prefix(1).uppercased() + phrase.dropFirst() : phrase
    }

    /// A day, written out month first: "December 5, 2026". A day stamped at midnight UTC, as a link's check is,
    /// is read in UTC; the day a packet was made is read in the reader's time zone.
    static func day(_ date: Date, in timeZone: TimeZone = TimeZone(secondsFromGMT: 0)!) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return date.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: locale, calendar: calendar,
                                               timeZone: timeZone))
    }
}

// MARK: - TripPacketExporter

/// Renders a ``TripPacketModel`` as the Archive Visit packet — the three core deliverables the
/// design narrowed the artifact to (Archive-Visit-Plan-Design §3), in repository-grouped order:
///
/// - **(a) Repository visit-planning links** — ``RepositoryFactTable``'s per-facility link pairs,
///   rendered once per repository. This, not prose, is how the app "points users toward
///   repository-specific guidance."
/// - **(b) The target list** — one row per research target under its repository, carrying the
///   consultation metadata (the A3 records line, the claimant-aware access line, NARA's no-box
///   rule on central-file targets) and **every seeding itemized by claim**: drawn-from seedings
///   quote the source note's file designation, pointed-at seedings quote the footnote citation
///   verbatim with its anchor and its `Ibid.` disclosure. Counts never sum across claims (§3d).
/// - **(c) The inquiry email, per repository** — chapter 2's machinery, now central: letterhead,
///   the editable topic sentence, the records of interest, A5's verbatim help-me-locate items for
///   both channels, and the divided-lot questions (§3a: a divided lot IS a question).
///
/// The plan-level **coverage report** (§3c) travels with every export regardless of scope — it is
/// the one honest home for the facts that no longer have a chapter: the substitute denominators
/// and the layered-digitization warning, the restriction claimants measured vs unmeasured, the
/// refs channel's reach, and the pre-1946 filing-practice explainer.
///
/// ## Plain text, deliberately
/// The inquiry draft is an **email a researcher sends to reference staff**, so it has to survive
/// being pasted into a mail client. The whole packet is therefore plain text rather than
/// attributed strings or HTML: one format, no lossy step between what is reviewed and what is
/// sent. (The PDF share renders THIS string paginated — same content, never a second composition.)
///
/// ## English, deliberately — the packet's language policy (#830)
/// Every string in this type is a raw literal, and that is a decision rather than a gap. The
/// packet is a document addressed to United States archives: the inquiry is an email to reference
/// staff, and the appendix quotes NARA's own English guidance verbatim (an attributed quotation
/// must not be translated). A localized packet would send NARA a letter in the researcher's UI
/// language — so the EXPORTED document stays English by design, like `HTMLCollectionExporter`'s
/// content, while everything the app itself shows around it is localized as usual. The one exception
/// is the sources block (`sourceLines`), which prints the shared `ProvenanceStatement` sentences.
///
/// ## Every section can be empty, and none of them lies about it
/// The packet is generated before a trip is booked, from a reading list that may cite records the
/// app cannot place. So each section has a defined behaviour when its input is missing, and none
/// of them is "omit silently": an unplaceable target is reported as needing confirmation, an
/// unconfirmed fact is left out with the surrounding sentence adjusted, and the coverage report
/// prints unconditionally.
///
/// ## Scoping (§3, export-scoping amendment)
/// `facilityScope` renders one repository's self-contained slice — its links, its targets, its
/// draft — as a render filter over the same sections, never a second pipeline. The coverage
/// report still describes the WHOLE plan, and says so, because the honesty block is not divisible.
///
/// ## What it refuses to print
/// Anything in ``RepositoryFactTable`` without a `verifiedDate`. The exporter reads `printable`
/// rather than `value`, so this is a property of the data path and not of the copy.
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-2, chapters 1-3, 5-7
///   1.1 — Session 2026-08-22: #830 T-3, chapter 4 (mandatory substitutes, A6)
///   1.2 — Session 2026-08-23: #830 — the data-starved chapters get their data
///   1.3 — Archive Visits Phase 0: chapter 3's roster joins the truncation grammar
///   2.0 — Archive Visits Phase 1: the seven-chapter packet inverts into the narrowed
///          (a)/(b)/(c) artifact (§3). Chapters 1, 3 and 7 dropped; chapter 4 folds to
///          per-seeding markers and chapter 5 to per-target access lines, their homeless
///          facts landing in the coverage report; chapter 6 becomes an opt-in appendix
///          (default off) with the Example-8 gate fixed to "any non-central-file target"
///   2.1 — Archive Visits Phase 3: renders a PLAN — `deliverables` gates the (a)/(b)/(c)
///          sections per §3b, and `overlay` joins the plan's stored state (tier grouping
///          within each repository, exclusions, notes, and the stored-rows coverage line)
///   2.2 — #1392: a line that continues a citation — the footnote line and the drawn-from
///          line that names a file — takes the citation's closing period off
///          (`CitationPunctuation`) and ends in its own, instead of printing "Document 41.,
///          footnote 3" and "Document 41. — file …"
///   2.3 — #1459: a presidential library with a curated row heads its own chapter and gets a
///          draft that states the app holds no confirmed contact for it; the whole-plan header
///          counts every included target; the confirm list and the coverage line honour the
///          plan's exclusions; a heading finds its row by exact name (`row(forHeading:)`), never
///          the fold; and Copy inquiry draft is `copiedInquiryDraft`, which reads the overlay.
///          Review, round 1: the sheet's Options offer `offeredRepositories` — the header's
///          repositories, the plan less its exclusions — so a repository whose every target is
///          excluded is neither offered for scoping nor for Copy
///   2.4 — #1407 review, round 1: the citation crib's decimal template prints a filing band only
///          from a year the file number carries and its document's own day does not contradict
///   2.5 — #1514's fold-ins: the crib's examples are chosen by a designation's tested form
///          (`isDecimalFileDesignation`, `isSubjectNumericDesignation`), never by its first
///          character; and the coverage report's access block counts divided lots — it prints when
///          a plan's only resolvable citations are divided lots, the all-clear sentence waits for
///          every claimant of every divided lot to be measured and unrestricted, and (review round
///          1) a plan whose resolved series are flagged also says how many divided lots that count
///          leaves out
///   2.6 — PV-1 (the 2026-09-28 audit): the coverage report ends on the sources block every other
///          export carries (`sourceLines`) — the one place the packet's English-literal policy gives way
///   2.7 — #1692: a collection target whose documents cite several lots prints each lot's records
///          line and access line (`lotLines(_:)`), names each in its records of interest, asks about
///          each divided one, and counts them in the coverage report
///   2.8 — decision 62 (A15): the coverage report's stored-rows line counts the rows that answer for
///          a target another stored row is shown on
///   2.9 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit, public, with its memberwise
///          initialiser spelt out so a host can make one; nothing it writes changes
///   2.10 — 2026-11-28 (L63, decision 235): the coverage report's footnote line counts a central-file class
///          reference, and the pre-1946 explainer says earlier footnotes seldom cite a file by its number
///   2.11 — 2026-11-29 (L72, the owner's answer "By class"): a target of the Paris Peace Conference's own file
///          names the microfilm that reproduces its series and the index that finds a number's file unit
///          (`ParisPeaceRecords.packetFindingAidsLine`)
///   2.12 — 2026-12-09 (row Copy-5): the packet's sentences, to the voice guide (`.claude/rules/copy.md`). FRUS
///          Explorer is named where "this app" stood, the doer is each sentence's subject, a sentence makes one claim,
///          and the dashes give way to sentences. Counts take their commas and dates are written out, month first, in
///          the packet's English (`TripPacketEnglish`); the day the packet was made is the reader's (`timeZone`). A
///          target's counts say which way a claim runs: "12 documents published from this file", where "drawn from 12
///          documents" read as though the file came from the documents. Each line on this device's index is one whole
///          sentence (`deviceCoverageLine`), and the access block says what a divided lot is before it counts one
///   2.13 — 2026-12-19 (#2197): ``place``, where the host's volumes are: on a server, as the web edition's are, the
///          coverage report's first line says what this server has indexed (`coverageLine(indexed:of:place:)`)
///   2.14 — 2026-12-23 (row L175, the owner's answers 816 to 818): the records the Department of State still holds have a
///          section of their own (`stillAtTheDepartmentOfState`) and stay out of the email; the access block names the central
///          files, which it said nothing of, and counts as unknown only the documents with no source note; a sentence that
///          points at the target list has a second form for when the list is off; and a draft that is copied alone no longer
///          says "listed above"
///   2.15 — 2026-12-23 (row L175, the owner's answer 819): footnotes are counted, not the citations in them; and the plan lists
///          every document, as the line under the first eight says, so the summary speaks of each listed document
///   2.16 — 2026-12-28 (row L182, the owner's answer 930, "By series"): a target of the National Archives' is a series, and its
///          boxes are printed under it, in the plan's words (`ArchiveVisitCopy.boxes(_:)`), in the email's list too, with each
///          document's own on its line; a central-file target some of whose notes print a box says so of the others; and the
///          stored targets whose documents are now in several are counted apart
///   2.17 — 2026-12-28 (row L182): a target that FRUS cites at the Washington National Records Center says so, in the plan's words
///          (`ArchiveVisitCopy.recordsCenter(_:)`), and the email asks where those records are now. The sentence for it stood under
///          "Confirm before you travel", and no target the app's index gives could reach it
///   2.18 — 2026-12-28 (row L182, the owner's answer 949): a library's collection has every line of its boxes, in the email's list
///          too, where the plan opens on the first six; and so do a lot cited through the Department of State and an agency's own files
///   2.19 — 2026-12-28 (row L182, the owner's answer 950): the Central Intelligence Agency's records have a group of their own after the
///          repositories, a target for each job number, with what to do said once; the email to the National Archives leaves them out
///   2.20 — 2026-12-28 (row L182, the owner's answer 966, "My tiers first"): an email names the reader's tiers first, and then the
///          files with the most documents, where it named twelve by the alphabet
public struct TripPacketExporter {

    /// The packet to render.
    public let model: TripPacketModel
    /// The plan's name, for the header.
    public let projectName: String
    /// When non-nil, render only this facility's slice — the export-scoping amendment.
    /// The value is a `ResearchFacility.chapterHeading`.
    public var facilityScope: String? = nil
    /// The per-plan deliverable toggles (§3b) — (a)/(b)/(c) on by default, the citation
    /// appendix off. A caller that sets none renders with the defaults; a plan's stored toggles
    /// travel with it, so the same plan renders the same artifact on every device.
    public var deliverables: ArchiveVisitDeliverables = ArchiveVisitDeliverables()
    /// A plan's stored per-target state, joined at render time (Archive Visits Phase 3):
    /// exclusions filter the rendered targets, tier assignments group and order them within
    /// each repository (Unprioritized last), notes ride the rows, and the stored-row
    /// accounting feeds the coverage report. `nil` excludes nothing and adds no tier or note.
    public var overlay: ArchiveVisitOverlay? = nil
    /// When the export was generated, for the header's snapshot caveat. Optional so tests
    /// stay deterministic without injecting a calendar.
    public var generatedOn: Date? = nil
    /// How many documents seeded the plan, and how many this device could read — the seed
    /// half of the coverage report, in the resolver's both-numbers grammar. `nil` when the
    /// caller has no seed accounting (the model cannot know it: an unreadable document
    /// never reached the builder).
    public var seededDocumentCount: Int? = nil
    public var resolvedDocumentCount: Int? = nil
    /// The curated repository facts, injected so tests drive the real table rather than a mirror.
    ///
    /// Every section here is headed by a resolved place — College Park, or a presidential
    /// library's curated display name (#1459) — and finds its row by that exact name
    /// (`RepositoryFactTable.row(forHeading:)`). The corpus's own repository spellings are folded
    /// once, upstream, by `ResearchFacilityResolver`; the exporter never folds a heading, because
    /// the fold would answer "National Archives at Kansas City" with College Park's row.
    public var factTable: RepositoryFactTable = .current
    /// The reader's time zone, which names the day the packet was made (row Copy-5). A link's day is the day it was
    /// checked, stamped at midnight UTC, and is read in UTC whatever this is.
    public var timeZone: TimeZone = .current
    /// Where the host's volumes are (#2197), which the coverage report's first line names: the reader's device, as the
    /// app's are, or a server, as the web edition's are, whose line says what this server has indexed.
    public var place: LibraryPlace = .device

    /// The memberwise initialiser, spelt out because a synthesized one is never `public`; its labels, their
    /// order and their defaults are the stored properties', but for ``place``, which it leaves at the device's.
    public init(model: TripPacketModel, projectName: String, facilityScope: String? = nil,
                deliverables: ArchiveVisitDeliverables = ArchiveVisitDeliverables(),
                overlay: ArchiveVisitOverlay? = nil, generatedOn: Date? = nil,
                seededDocumentCount: Int? = nil, resolvedDocumentCount: Int? = nil,
                factTable: RepositoryFactTable = .current, timeZone: TimeZone = .current) {
        self.model = model
        self.projectName = projectName
        self.facilityScope = facilityScope
        self.deliverables = deliverables
        self.overlay = overlay
        self.generatedOn = generatedOn
        self.seededDocumentCount = seededDocumentCount
        self.resolvedDocumentCount = resolvedDocumentCount
        self.factTable = factTable
        self.timeZone = timeZone
    }

    /// The memberwise initialiser above, with where the host's volumes are (#2197).
    public init(model: TripPacketModel, projectName: String, facilityScope: String? = nil,
                deliverables: ArchiveVisitDeliverables = ArchiveVisitDeliverables(),
                overlay: ArchiveVisitOverlay? = nil, generatedOn: Date? = nil,
                seededDocumentCount: Int? = nil, resolvedDocumentCount: Int? = nil,
                factTable: RepositoryFactTable = .current, timeZone: TimeZone = .current, place: LibraryPlace) {
        self.init(model: model, projectName: projectName, facilityScope: facilityScope, deliverables: deliverables,
                  overlay: overlay, generatedOn: generatedOn, seededDocumentCount: seededDocumentCount,
                  resolvedDocumentCount: resolvedDocumentCount, factTable: factTable, timeZone: timeZone)
        self.place = place
    }

    /// The whole packet, gated by the plan's deliverable toggles (§3b). The header and the
    /// coverage report are not deliverables and always render — the honesty block is not
    /// optional (§3c).
    public func export() -> String {
        var sections = [header]
        if deliverables.includeLinks || deliverables.includeTargets {
            for facility in orderedFacilities(in: scopedTargets) {
                sections.append(facilitySection(facility))
            }
        }
        if deliverables.includeTargets, facilityScope == nil, !stateDepartmentTargets.isEmpty {
            sections.append(stillAtTheDepartmentOfState)
        }
        if deliverables.includeTargets, facilityScope == nil, !intelligenceTargets.isEmpty {
            sections.append(atTheCentralIntelligenceAgency)
        }
        if deliverables.includeInquiry { sections.append(inquiryDrafts) }
        if deliverables.includeTargets, facilityScope == nil, !unplacedTargets.isEmpty {
            sections.append(confirmBeforeYouTravel)
        }
        sections.append(coverageReport)
        if deliverables.includeCitationCrib { sections.append(citationCrib) }
        return sections.joined(separator: "\n\n")
    }

    // MARK: - The targets in scope

    /// Every target this export includes — the plan's targets minus whatever its stored state
    /// excludes. The whole-plan header counts these (#1459): the targets under a repository AND
    /// the ones listed under "Confirm before you travel", which the header used to leave out.
    public var includedTargets: [TripPacketModel.Target] {
        model.targets.filter { overlay?.excludedKeys.contains($0.key) != true }
    }

    /// The repositories this export includes a target at, in section order — the list the
    /// whole-plan header counts and draws a chapter for (`TripPacketModel.repositoryNames(of:)`
    /// over ``includedTargets``).
    public var includedRepositories: [String] {
        TripPacketModel.repositoryNames(of: includedTargets)
    }

    /// The targets this export renders under a repository heading — every included target that
    /// has one, or one repository's slice.
    public var scopedTargets: [TripPacketModel.Target] {
        guard let facilityScope else { return includedTargets.filter(\.canHeadChapter) }
        return includedTargets.filter { $0.facility.chapterHeading == facilityScope }
    }

    /// Included targets no repository can serve — the confirm-prompt set (D11), reported rather
    /// than dropped: a collection the packet cannot place is exactly what the reader must ring
    /// ahead about. A target the reader excluded is not listed (#1459); the coverage report
    /// counts it as excluded instead. What the Department of State still holds, or the Central Intelligence Agency has, is no such
    /// target: where it is, is known.
    public var unplacedTargets: [TripPacketModel.Target] {
        includedTargets.filter(\.isUnplaced)
    }

    /// Included targets whose records the Department of State still holds (row L175).
    public var stateDepartmentTargets: [TripPacketModel.Target] {
        includedTargets.filter(\.isStillAtState)
    }

    /// Included targets whose records are at the Central Intelligence Agency (row L182, the owner's answer 950).
    public var intelligenceTargets: [TripPacketModel.Target] {
        includedTargets.filter(\.isAtTheCIA)
    }

    // MARK: - Header

    /// Title, the claim-separated counts, and the snapshot caveat.
    public var header: String {
        var out = ["# Archives Visit packet: \(projectName)", ""]
        if let facilityScope {
            out.append("This packet covers only \(TripPacketEnglish.repository(facilityScope)), one of the plan's "
                       + "repositories. The section "
                       + "\"What this packet covers\" still describes the whole plan.")
            out.append("")
        }
        // The whole-plan header counts every included target, the plan editor's count less the
        // plan's exclusions — never only the ones under a repository heading, which read "2
        // research targets" for a 6-target plan whose libraries could not head a chapter (#1459).
        let targets = facilityScope == nil ? includedTargets : scopedTargets
        let facilities = orderedFacilities(in: targets)
        let drawnDocuments = Set(targets.flatMap { $0.drawnFrom.map(\.id) }).count
        let footnotes = TripPacketModel.footnoteCount(of: targets.flatMap(\.pointedAt))
        // Two counts, never summed: a document published FROM a file and a footnote that
        // CITES one are different assertions (§3d), and a single total would erase that.
        var counts = TripPacketEnglish.count(targets.count, "research target", "research targets")
        if !facilities.isEmpty {
            counts += " across " + TripPacketEnglish.count(facilities.count, "repository", "repositories")
        }
        if drawnDocuments > 0 {
            counts += " · " + TripPacketEnglish.count(drawnDocuments, "document", "documents") + " published from them"
        }
        if footnotes > 0 {
            counts += " · cited in " + TripPacketEnglish.count(footnotes, "footnote", "footnotes")
        }
        out.append(counts)
        out.append("")
        var caveat = ""
        if let generatedOn {
            caveat += "FRUS Explorer made this packet on \(TripPacketEnglish.day(generatedOn, in: timeZone)). "
        }
        caveat += "The NARA series and access statuses below come from FRUS Explorer's built-in copy of NARA's "
            + "catalog. Confirm them in the live catalog and with reference staff before you travel."
        out.append(caveat)
        return out.joined(separator: "\n")
    }

    // MARK: - Deliverables (a) + (b): one section per repository

    /// A facility's visit-planning links and its target rows.
    public func facilitySection(_ facility: String) -> String {
        var out = ["## \(facility)", ""]
        // Deliverable (a): the curated link pairs, worst-freshness rule applied per link
        // (D12). Only ever `printable` — an unverified link is omitted, never printed
        // undated (D7). A facility without a curated row simply has no links block.
        if deliverables.includeLinks, let row = factTable.row(forHeading: facility) {
            // Judged on the packet's own day (row Copy-5): the app stamps it now, and a proof's day stays put.
            let links = Self.linkLines(row.links, asOf: generatedOn ?? Date())
            if !links.isEmpty {
                out.append("Plan your visit:")
                for line in links { out.append("- \(line)") }
                out.append("")
            }
        }
        // Deliverable (b): the target rows — within a repository, grouped by the plan's
        // priority tiers in tier order, Unprioritized last (§5: repository → priority),
        // label-sorted within a tier so the order is deterministic.
        if deliverables.includeTargets {
            for target in inTierOrder(scopedTargets.filter { $0.facility.chapterHeading == facility }) {
                out.append(contentsOf: targetRows(target))
            }
        }
        while out.last == "" { out.removeLast() }
        return out.joined(separator: "\n")
    }

    /// `targets` in the plan's tier order, Unprioritized last, and by label within a tier.
    private func inTierOrder(_ targets: [TripPacketModel.Target]) -> [TripPacketModel.Target] {
        targets.sorted {
            let l = overlay?.tierOrderIndex(for: $0.key) ?? Int.max
            let r = overlay?.tierOrderIndex(for: $1.key) ?? Int.max
            if l != r { return l < r }
            return $0.label < $1.label
        }
    }

    /// `targets` in the order an email names them, since it names ``recordsOfInterestLimit`` at most: the plan's tiers in their order,
    /// and then the files with the most documents, of two with as many the one that more footnotes cite, and by label after that (row
    /// L182, the owner's answer 966).
    ///
    /// They stood by label alone. Over a visit of each whole volume, the twelve held 16% of the documents wherever the email left files
    /// out, and hold 68% in this order.
    private func inOrderOfInterest(_ targets: [TripPacketModel.Target]) -> [TripPacketModel.Target] {
        targets.map { target in
            (target: target, rank: (overlay?.tierOrderIndex(for: target.key) ?? Int.max, -target.drawnFrom.count, -target.footnoteCount,
                                    target.label, target.key))
        }.sorted { $0.rank < $1.rank }.map(\.target)
    }

    /// Deliverable (b): one target's row — metadata, then its seedings itemized by claim.
    /// A plan's tier rides the heading as a bracket prefix ("[Day one] Lot 67 D 54" — the 1g
    /// grammar), and its note rides the row.
    public func targetRows(_ target: TripPacketModel.Target) -> [String] {
        let tierPrefix = overlay.flatMap { overlay in
            overlay.tier(for: target.key).map { "[\(overlay.displayName(for: $0))] " }
        } ?? ""
        var out = ["### \(tierPrefix)\(target.label)", ""]
        // Standing alone under its heading, the counts line opens with a capital ("Cited in 1 footnote").
        let counts = Self.claimCounts(target)
        out.append(counts.prefix(1).uppercased() + counts.dropFirst())
        if let note = overlay?.notes[target.key] {
            out.append("Note: \(note)")
        }
        if let line = target.recordsLine {
            out.append(line)
            if let url = target.resolution?.catalogURL { out.append(url) }
        }
        if target.form == .parisPeaceConference { out.append(ParisPeaceRecords.packetFindingAidsLine) }
        out.append(contentsOf: Self.restrictionLines(target.restriction))
        out.append(contentsOf: target.boxes.map { ArchiveVisitCopy.boxes($0, locale: TripPacketEnglish.locale) })
        out.append(contentsOf: Self.lotLines(target))
        let isCentralFile = Self.isCentralFileTarget(target) && !target.isStillAtState
        if !isCentralFile, let line = ArchiveVisitCopy.withoutBox(target, locale: TripPacketEnglish.locale) { out.append(line) }
        if let line = ArchiveVisitCopy.recordsCenter(target, locale: TripPacketEnglish.locale) { out.append(line) }
        // Not for what the Department of State still holds, which no pull slip asks for, nor where every note prints a box.
        if isCentralFile, !target.listsBoxes || target.documentsWithoutBox > 0 {
            // §3a's one crib fold: NARA's guidance asks that central-file citations carry
            // no box number, so the row says so once rather than leaving a blank column
            // to be misread as missing data. The reader looks the boxes up: NARA's "Getting Started" sheet says that
            // a pull slip needs one, and that the research room's finding aids or the catalog have it (row L175).
            let others = target.documentsWithoutBox, one = target.listsBoxes && others == 1
            let given = !target.listsBoxes ? "no box numbers here"
                : one ? "no box number for the other document"
                : "no box number for the other \(TripPacketEnglish.count(others, "document", "documents"))"
            let them = one ? "it" : "them"
            out.append("FRUS Explorer gives \(given), because NARA's citation guidance asks that "
                       + "central-file citations carry none. You will need \(them) to request records. Look \(them) up in "
                       + "NARA's finding aids in the research room, where staff can help.")
        }

        // The drawn-from claim: documents PUBLISHED from this unit, each with its FRUS
        // link and the file designation its source note cites — chapter 3's one unique
        // payload, moved to the seeding row it always belonged on (§3a).
        if !target.drawnFrom.isEmpty {
            out.append("")
            out.append("Published from this file:")
            let shown = target.drawnFrom.prefix(Self.seedingRowLimit)
            for document in shown {
                out.append("  - " + Self.drawnFromLine(for: document))
                out.append("    " + FRUSCanonicalURL.string(volumeId: document.volumeId,
                                                            documentId: document.documentId))
                // Chapter 4's fold: the substitute marker at the grain the match actually
                // has — this document's citation landed in a digitized range or filmed
                // roll, so it is read that way rather than pulled (A6 is an obligation).
                if let naIds = model.substitutes.matchesByDocument[document.id],
                   let first = naIds.first {
                    let title = substituteTitlesByNaId[first] ?? "NAID \(first)"
                    var marker = "    Digitized or filmed: use \(title) (NAID \(first)) instead of pulling "
                        + "the original."
                    if naIds.count > 1 {
                        marker += " " + TripPacketEnglish.count(naIds.count - 1, "more unit claims",
                                                                "more units claim")
                            + " this document. NARA digitizes its records in layers, so check which unit covers it."
                    }
                    out.append(marker)
                }
            }
            if target.drawnFrom.count > shown.count {
                let n = target.drawnFrom.count - shown.count
                out.append("  …and " + TripPacketEnglish.count(n, "more document", "more documents")
                           + ", which the plan in FRUS Explorer lists.")
            }
        }

        // The pointed-at claim: footnotes citing this unit, unprinted — quoted verbatim,
        // the packet's discipline (A5; #784's safety verdict rests on reading the words).
        if !target.pointedAt.isEmpty {
            out.append("")
            out.append("Cited in footnotes, not printed. These footnotes cite documents in this file that "
                       + "FRUS's editors did not print:")
            let shown = target.pointedAt.prefix(Self.seedingRowLimit)
            for seeding in shown {
                out.append("  - " + Self.footnoteLine(for: seeding))
                out.append("    Cited as: \(seeding.rawText)")
                if seeding.inherited {
                    // An inherited citation is another citation's assertion of the
                    // unit; hiding that would put words in this footnote's mouth. Whose, the sentence doesn't say: of the
                    // 5,281 such citations, fewer than half take the footnote before, more than a third a source cited
                    // earlier in the same footnote, and nearly a fifth the document's own source note (row L175).
                    out.append("    (This footnote cites the file as \"Ibid.,\" which refers to the source cited before it.)")
                }
                out.append("    " + FRUSCanonicalURL.string(volumeId: seeding.volumeId,
                                                            documentId: seeding.documentId))
            }
            if target.pointedAt.count > shown.count {
                let n = target.pointedAt.count - shown.count
                out.append("  …and " + TripPacketEnglish.count(n, "more citation", "more citations")
                           + ", which the plan in FRUS Explorer lists.")
            }
        }
        out.append("")
        return out
    }

    // MARK: - Deliverable (c): inquiry drafts

    /// The advance-inquiry draft, one per facility.
    ///
    /// One draft per facility, because A3 asks for one agency or a group of closely related
    /// agencies per inquiry and A2 requires sending to **only one address**. A packet that
    /// produced a single letter naming three repositories would violate both.
    public var inquiryDrafts: String {
        var out = ["## Advance inquiry", ""]

        let placeable = scopedTargets
        if placeable.isEmpty {
            // A target the Department of State still holds, or the Central Intelligence Agency has, is placed, and at no repository.
            out.append((stateDepartmentTargets.isEmpty && intelligenceTargets.isEmpty
                        ? "FRUS Explorer could not place any target in this packet at a repository, so it has "
                          + "no inquiry to draft."
                        : "No target in this packet is at a repository, so FRUS Explorer has no inquiry to draft.")
                       + (facilityScope == nil && !unplacedTargets.isEmpty
                          ? (deliverables.includeTargets
                             ? " The collections below still need confirming before you travel."
                             : " The plan lists the collections to confirm before you travel.")
                          : ""))
        }
        for facility in orderedFacilities(in: placeable) {
            let targets = inOrderOfInterest(placeable.filter { $0.facility.chapterHeading == facility })
            out.append("### \(facility)")
            // The row for this HEADING, matched exactly — never folded (see `factTable`).
            let row = factTable.row(forHeading: facility)
            // Only ever `printable` — an unverified fact is omitted, never printed undated (D7).
            let email = row?.inquiryEmail.printable
            let address = row?.address.printable
            if let email { out.append("To: \(email)") }
            if let address { out.append(address) }
            // Everything from here to "Topic:" is the DRAFT'S letterhead — a researcher pastes
            // from "Topic:" down into an email. Notes addressed to the researcher rather than
            // to NARA therefore go under an explicit label, or a link meant for the sender
            // reads as something they were supposed to send.
            var notes: [String] = []
            if email == nil, address == nil {
                // #1459: every library's draft (the table confirms no library's address or email)
                // and any heading with no row at all. The owner's rule is to say so rather than
                // print a contact nobody confirmed — then point at the repository's own pages,
                // which ARE confirmed where a row carries them, for the current one.
                let hasLinks = row?.links.contains(where: \.isPrintable) == true
                notes.append("FRUS Explorer holds no confirmed postal address or reference email for "
                             + "\(TripPacketEnglish.repository(facility)), so this draft has no recipient yet. "
                             + "Before you send it, find the "
                             + "current contact on the repository's own " + (hasLinks ? "pages below." : "website."))
            }
            if let row {
                if let policy = row.appointmentPolicy.printable {
                    notes.append("Appointments: \(policy)")
                } else if email != nil || address != nil, !row.links.isEmpty {
                    // D15: the policy is IN FLUX, so it was negated into a link rather than left
                    // pending. A sentence that rots between the packet being printed and the trip
                    // being taken is worse than a pointer to the page that always says the truth.
                    // It is the owner's finding about College Park, the one repository whose
                    // contact is confirmed, so a library's draft does not repeat it.
                    notes.append("NARA's appointment policy changes from time to time, so check its current "
                                 + "guidance.")
                }
                notes.append(contentsOf: Self.linkLines(row.links))
            }
            if !notes.isEmpty {
                out.append("")
                out.append("Before you write:")
                for note in notes { out.append("  \(note)") }
            }
            out.append("")
            out.append("Topic: \(model.topicSentence.forExport)")
            out.append("")
            out.append("Records of interest:")
            for target in targets.prefix(Self.recordsOfInterestLimit) {
                out.append("  - \(target.label) (\(Self.claimCounts(target)))")
                // A3's four fields — RG · entry · series title · NAID — in NARA's own
                // format, with the catalog link, whenever the citation resolved. This is
                // what the effective-inquiry spec asks the records be identified by.
                if let line = target.recordsLine {
                    out.append("    \(line)")
                    if let url = target.resolution?.catalogURL { out.append("    \(url)") }
                }
                if target.form == .parisPeaceConference {
                    out.append("    \(ParisPeaceRecords.packetFindingAidsLine)")
                }
                for line in target.boxes { out.append("    " + ArchiveVisitCopy.boxes(line, locale: TripPacketEnglish.locale)) }
                // A collection whose documents cite several lots names each, with its series
                // where one resolved (#1692): reference staff pull by lot, not by the series name
                // the notes share.
                for lot in target.lots {
                    out.append("    Lot \(lot.lotAsPrinted)" + (lot.recordsLine.map { ": \($0)" } ?? ""))
                    if let url = lot.resolution?.catalogURL { out.append("    \(url)") }
                    for line in lot.boxes { out.append("      " + ArchiveVisitCopy.boxes(line, locale: TripPacketEnglish.locale)) }
                }
                if target.documentsAtRecordsCenter > 0 { out.append("    Cited at the \(Self.recordsCenterName)") }
            }
            if targets.count > Self.recordsOfInterestLimit {
                let n = targets.count - Self.recordsOfInterestLimit
                out.append("  - …and " + TripPacketEnglish.count(n, "more target", "more targets")
                           + ", not listed here.")
            }
            // A5: every source note whose citation reached no NARA series appears VERBATIM,
            // with its FRUS citation, as a help-me-locate item — because NARA's own FAQ
            // says resolving poorly-described records "cannot be done effectively on an ad
            // hoc basis while researchers wait in a research room", and the lot numbers
            // FRUS prints "do not always carry over into use by the National Archives"
            // (both quoted from the deposited research-visit FAQ), which the letter says in the
            // owner's words. The consultation desk is the day-of fallback; this is the advance route.
            let unresolvedDrawn = targets.filter {
                $0.form == .lotFile && $0.resolution == nil && !$0.drawnFrom.isEmpty
            }
            if !unresolvedDrawn.isEmpty {
                out.append("")
                // The owner's wording (row 1.1's copy pass, answer 381), for "may not have carried over into use
                // by the National Archives".
                out.append("Please help me locate the following files, which FRUS cites as printed below. The "
                           + "National Archives may file them under other designations:")
                for target in unresolvedDrawn {
                    out.append("  - \(target.label) (\(Self.claimCounts(target)))")
                    for document in target.drawnFrom.prefix(Self.unresolvedNoteLimit) {
                        out.append("      \(document.citation)")
                        out.append("      Cited as: \(document.sourceNote)")
                    }
                    // Disclose a truncation rather than trailing off — the reader is
                    // pasting this into an email and must know the list is partial.
                    if target.drawnFrom.count > Self.unresolvedNoteLimit {
                        let n = target.drawnFrom.count - Self.unresolvedNoteLimit
                        out.append("      …and " + TripPacketEnglish.count(n, "more citation", "more citations")
                                   + " from the same file, not listed here.")
                    }
                }
            }
            // The pointed-at channel's help-me-locate: files FRUS's editors cite in
            // footnotes without printing from them, unresolved against the catalog. The
            // same A5 rule, applied to the other claim — with the claim stated, because
            // "the editors cite it" is a different warrant than "the document came from it".
            let unresolvedPointed = targets.filter {
                $0.form == .lotFile && $0.resolution == nil
                    && $0.drawnFrom.isEmpty && !$0.pointedAt.isEmpty
            }
            if !unresolvedPointed.isEmpty {
                out.append("")
                out.append("FRUS's editors also cite the following files in footnotes without printing "
                           + "documents from them. The citations are quoted as printed. The National Archives may "
                           + "file these under other designations too:")
                for target in unresolvedPointed {
                    out.append("  - \(target.label) (\(Self.claimCounts(target)))")
                    for seeding in target.pointedAt.prefix(Self.unresolvedNoteLimit) {
                        out.append("      " + Self.footnoteLine(for: seeding))
                        out.append("      Cited as: \(seeding.rawText)")
                    }
                    if target.pointedAt.count > Self.unresolvedNoteLimit {
                        let n = target.pointedAt.count - Self.unresolvedNoteLimit
                        out.append("      …and " + TripPacketEnglish.count(n, "more citation", "more citations")
                                   + " of the same file, not listed here.")
                    }
                }
            }
            // §3a: a divided lot routes into the inquiry AS A QUESTION, because that is what
            // it is — NARA's catalog holds several correct answers, and only an archivist
            // can say which series serves this reader's records.
            // A lot stated apart inside a collection target is asked about by its own number,
            // with the target's label to place it (#1692).
            let divided = targets.flatMap { target -> [(claimed: String,
                                                        restriction: TripPacketModel.TargetRestriction)] in
                var asked: [(claimed: String, restriction: TripPacketModel.TargetRestriction)] = []
                if let restriction = target.restriction, restriction.isDivided {
                    asked.append((target.label, restriction))
                }
                for lot in target.lots {
                    if let restriction = lot.restriction, restriction.isDivided {
                        asked.append(("Lot \(lot.lotAsPrinted) (\(target.label))", restriction))
                    }
                }
                return asked
            }
            // Where a records center's boxes are now is staff's to say, so it is asked once, of the files listed above (row L182).
            let listed = targets.prefix(Self.recordsOfInterestLimit), atCenter = listed.filter { $0.documentsAtRecordsCenter > 0 }
            if !divided.isEmpty || !atCenter.isEmpty {
                out.append("")
                out.append("Questions:")
                if !atCenter.isEmpty {
                    out.append("  - FRUS cites " + (atCenter.count == listed.count ? "" : "some of ")
                               + "the records above at the \(Self.recordsCenterName). Where are they now?")
                }
                for (claimed, restriction) in divided {
                    var question = "  - NARA's catalog lists "
                        + TripPacketEnglish.number(restriction.claimantCount) + " series that claim \(claimed)"
                    if restriction.unmeasuredClaimantCount > 0 {
                        question += ", " + TripPacketEnglish.number(restriction.unmeasuredClaimantCount)
                            + " with no recorded access status"
                    }
                    question += ". Which series should I consult for the records above, and is it open?"
                    out.append(question)
                }
            }
            out.append("")
        }
        while out.last == "" { out.removeLast() }
        return out.joined(separator: "\n")
    }

    /// The Washington National Records Center's name, as the email gives it to the National Archives' staff.
    static let recordsCenterName = "Washington National Records Center"

    // MARK: - Still at the Department of State

    /// The heading of the group for records the Department of State still holds, in the packet and in the plan
    /// (`ArchiveVisitCounts.stateDepartmentSectionHeading`).
    static let stateDepartmentHeading = "Still at the Department of State"

    /// Why, and what to do, said once for the group: in the packet, and under the plan's section
    /// (`ArchiveVisitCounts.stateDepartmentSectionNote`).
    static let stateDepartmentNote = "NARA says that the Department of State still holds its central files from 1980 on, and "
        + "NARA sends requests for film numbers from P80 on there too. To see these records, send the Department a request "
        + "under the Freedom of Information Act."

    /// The targets whose records the Department of State still holds (row L175, the owner's answer 816): why, and what to do,
    /// said once, then each target with its documents, as under a repository.
    public var stillAtTheDepartmentOfState: String {
        var out = ["## " + Self.stateDepartmentHeading, "", Self.stateDepartmentNote, ""]
        for target in inTierOrder(stateDepartmentTargets) { out.append(contentsOf: targetRows(target)) }
        while out.last == "" { out.removeLast() }
        return out.joined(separator: "\n")
    }

    // MARK: - At the Central Intelligence Agency

    /// The heading of the group for the Central Intelligence Agency's records, in the packet and in the plan
    /// (`ArchiveVisitCounts.intelligenceSectionHeading`).
    static let intelligenceHeading = "At the Central Intelligence Agency"

    /// Where they are, and what to do, said once for the group: in the packet, and under the plan's section
    /// (`ArchiveVisitCounts.intelligenceSectionNote`). It says where FRUS's editors found them, which stays true if any have passed to the
    /// National Archives since. Two ways to ask are named, since the law lets the Agency leave its operational files out of a search
    /// under the Freedom of Information Act (50 U.S.C. § 3141), and FRUS cites some of those.
    static let intelligenceNote = "The editors of FRUS found these records at the CIA, not at the National Archives. Look first in its CREST "
        + "database, at cia.gov/readingroom, which holds declassified CIA documents. For a record that is not there, ask the CIA to review "
        + "it for release, under the Freedom of Information Act or by mandatory declassification review, and give its job number, box, "
        + "and folder."

    /// The targets whose records are at the Central Intelligence Agency (row L182, the owner's answer 950): where they are, and what
    /// to do, said once, then each job with its boxes and its documents, as under a repository.
    public var atTheCentralIntelligenceAgency: String {
        var out = ["## " + Self.intelligenceHeading, "", Self.intelligenceNote, ""]
        for target in inTierOrder(intelligenceTargets) { out.append(contentsOf: targetRows(target)) }
        while out.last == "" { out.removeLast() }
        return out.joined(separator: "\n")
    }

    // MARK: - Confirm before you travel

    /// D11: what no repository can serve gets A12's actual ask, not a drafted letter — a records
    /// centre whose holdings may have moved, a foreign archive, a citation the app could not read,
    /// or a repository the owner has curated no row for. The last is the largest: a manuscript
    /// repository's citation is typed `.presidentialLibrary` whatever it names, so the Library of
    /// Congress (1,026 documents in the July export's
    /// `Planning/source-explorer-export/library-collections-ranked.tsv`), the National Defense
    /// University (232), the Center of Military History (69), the Naval Historical Center (51),
    /// the Hoover Institution and the university libraries all land here.
    ///
    /// A presidential library with a curated row is no longer here: since #1459 it heads its own
    /// chapter with its links and its draft. So this list prints no links: what remains has no row
    /// of its own, and on the shipped pipeline carries no `facts` at all. The one `facts` such a
    /// target could carry is a false fold match — a foreign "National Archives of …" read as
    /// College Park — which only a parser that stored a foreign archive's name could produce
    /// (`IndexingPipeline.baseDocumentSourceRow` stores none), and College Park's pages must not
    /// print beside it if one ever does.
    public var confirmBeforeYouTravel: String {
        var out = ["### Confirm before you travel"]
        out.append("FRUS Explorer could not place these collections at a repository from the data it holds. "
                   + "NARA advises you to write, phone, or email ahead and confirm where the materials are before "
                   + "you travel.")
        out.append("")
        for target in unplacedTargets {
            out.append("  - \(target.label) (\(Self.claimCounts(target)))")
            if case .confirmBeforeTravelling(let named) = target.facility {
                out.append("    Cited as \(named). Records centers transfer their holdings, so "
                           + "ask staff where these records are now.")
            }
        }
        return out.joined(separator: "\n")
    }

    /// Where the coverage report's reader finds a group of targets it has just counted: under its heading, in this packet,
    /// in the whole plan's where this one covers one repository, and in the plan where the packet's target list is off; and how
    /// many of them the reader excluded, which are under no heading (#1459).
    ///
    /// - Parameters:
    ///   - listed: How many the export includes.
    ///   - all: How many the plan has.
    ///   - heading: The group's heading.
    private func whereListed(_ listed: Int, of all: Int, under heading: String) -> String {
        // A quotation that ends its sentence takes the period inside it.
        let place = !deliverables.includeTargets ? "in the plan, under \"\(heading).\""
            : facilityScope == nil ? "listed under \"\(heading).\""
            : "listed under \"\(heading)\" in the export of the whole plan."
        if listed == all {
            return (all == 1 ? " That target is " : " Those targets are ") + place
        }
        if listed > 0 {
            return " " + TripPacketEnglish.number(listed) + (listed == 1 ? " is " : " are ") + place
                + " You excluded the other " + (all - listed == 1 ? "one" : TripPacketEnglish.number(all - listed))
                + " from this export."
        }
        return all == 1 ? " You excluded that target from this export." : " You excluded those targets from this export."
    }

    // MARK: - The coverage report (§3c)

    /// The plan-level honesty block — one home for every fact whose chapter folded, stated in
    /// true denominators. **Prints unconditionally and travels with every export**, scoped or
    /// not: an empty channel with no caveat would read as a clearance, which is the exact
    /// error the folded chapters existed to prevent.
    public var coverageReport: String {
        var out = ["## What this packet covers", ""]

        // The seeds: how many of them this device, or the server (#2197), has indexed (`coverageLine`).
        if let seeded = seededDocumentCount, let resolved = resolvedDocumentCount {
            out.append(Self.coverageLine(indexed: resolved, of: seeded, place: place))
        }

        // The plan's stored state, when there is one (1h): how many stored rows still derive,
        // and what the researcher excluded — both disclosed, never silently applied.
        if let overlay, overlay.storedKeyCount > 0 {
            let stored = overlay.storedKeyCount
            // One whose documents are now in several targets still comes from the plan's documents (row L182), and is said below.
            let orphans = overlay.orphanKeys.count - overlay.divided.count
            var line = "This plan keeps your tiers, notes, and exclusions for "
                + TripPacketEnglish.count(stored, "target", "targets") + "."
            if orphans == 0 {
                line += stored == 1
                    ? " That target still comes from the documents the plan is built from."
                    : stored == 2 ? " Both still come from the documents the plan is built from."
                    : " All \(TripPacketEnglish.number(stored)) still come from the documents the plan is built from."
            } else {
                // "None of the plan's indexed documents", and not "no longer": a volume this device hasn't indexed may
                // still lead to the target (row L175).
                line += stored == 1
                    ? " That target comes from none of the plan's indexed documents. "
                    : orphans == stored ? " None of these targets comes from the plan's indexed documents. "
                    : " Of these targets, " + TripPacketEnglish.count(orphans, "comes", "come")
                        + " from none of the plan's indexed documents. "
                line += "FRUS Explorer keeps "
                    + (orphans == 1 ? "it, labeled, and never deletes it." : "them, labeled, and never deletes them.")
            }
            // A row answering for a target another stored row is shown on derives, and is kept
            // and labeled beside the orphans (decision 62).
            if !overlay.superseded.isEmpty {
                let n = overlay.superseded.count
                line += " " + TripPacketEnglish.count(n, "of these targets is now part of another target",
                                                      "of these targets are now part of other targets")
                    + (n == 1 ? ", which shows its own tier and note." : ", which show their own tiers and notes.")
                    + " FRUS Explorer keeps "
                    + (n == 1 ? "it, labeled, and never deletes it." : "them, labeled, and never deletes them.")
            }
            if !overlay.divided.isEmpty {
                let n = overlay.divided.count
                line += " The documents behind \(TripPacketEnglish.number(n)) of these targets are now in several targets. "
                    + "FRUS Explorer cannot tell which of them you meant, so none shows "
                    + (n == 1 ? "its tier or note." : "their tiers or notes.") + " It keeps "
                    + (n == 1 ? "that one, labeled, and never deletes it." : "those, labeled, and never deletes them.")
            }
            out.append(line)
        }
        if let overlay, !overlay.excludedKeys.isEmpty {
            let n = overlay.excludedKeys.count
            out.append("You excluded " + TripPacketEnglish.count(n, "target", "targets") + " from this export.")
        }

        // The targets, split honestly: resolved / cited-but-unresolved / unplaceable. Every
        // unplaceable target in the plan is counted; the ones the reader excluded are not listed
        // under "Confirm before you travel", so the line says which is which (#1459).
        let all = model.targets
        // A collection whose documents cite several lots resolves through them (#1692).
        let resolved = all.filter {
            $0.resolution != nil || $0.lots.contains { $0.resolution != nil }
        }.count
        let unplaced = all.filter(\.isUnplaced).count
        let atState = all.filter(\.isStillAtState).count, atTheCIA = all.filter(\.isAtTheCIA).count
        var targetsLine = "This plan has " + TripPacketEnglish.count(all.count, "research target", "research targets")
            + "." + (resolved == 0
                     ? " FRUS Explorer found no NARA series for these targets."
                     : " FRUS Explorer found a NARA series for \(TripPacketEnglish.number(resolved)) of these targets.")
        if unplaced > 0 {
            targetsLine += " It could not place " + TripPacketEnglish.count(unplaced, "target", "targets")
                + " at any repository." + whereListed(unplacedTargets.count, of: unplaced, under: "Confirm before you travel")
        }
        if atState > 0 {
            targetsLine += " NARA says that the Department of State still holds the records of "
                + TripPacketEnglish.count(atState, "target", "targets") + "."
                + whereListed(stateDepartmentTargets.count, of: atState, under: Self.stateDepartmentHeading)
        }
        if atTheCIA > 0 {
            targetsLine += " The editors of FRUS found the records of " + TripPacketEnglish.count(atTheCIA, "target", "targets") + " at the CIA."
                + whereListed(intelligenceTargets.count, of: atTheCIA, under: Self.intelligenceHeading)
        }
        out.append(targetsLine)
        if let facilityScope {
            let excluded = all.filter {
                $0.canHeadChapter && $0.facility.chapterHeading != facilityScope
            }.count
            if excluded > 0 {
                out.append("This export leaves out " + TripPacketEnglish.count(excluded, "target", "targets")
                           + " at other repositories.")
            }
        }
        out.append("")

        // The pointed-at channel's reach. References of this kind sit on a small minority
        // of documents corpus-wide, so a thin list must read as sparse data, never as a
        // failed scan — and on a pre-1946 reading list the emptiness is the filing practice.
        let refs = model.referenceCoverage
        if refs.documentsScanned > 0 {
            let citing = refs.documentsWithReferences
            out.append("FRUS Explorer read the footnotes of "
                       + TripPacketEnglish.count(refs.documentsScanned, "document", "documents") + ". "
                       + (citing == 0
                          ? "None of those documents cites"
                          // Not on the count's digits (rule 19, row *1.1's copy pass*, answer 400).
                          : "Of those documents, " + TripPacketEnglish.number(citing) + " "
                            + (citing == 1 ? "cites" : "cite"))
                       + " a lot file, a library collection, or a central-file class.")
            if citing == 0, model.seededSpanPredates1946 {
                // The owner's wording (row 1.1's copy pass, answer 443): what the footnotes seldom cite, where
                // it said that lot files and presidential libraries date from after World War II.
                out.append("For records before 1946, that reflects how the records were filed, not a gap in what "
                           + "FRUS Explorer read. For documents from before 1946, FRUS’s footnotes seldom cite a lot "
                           + "file, a presidential library, or a central file by its number.")
            } else {
                // The owner dropped a second sentence, that a short list "does not mean that FRUS Explorer failed
                // to look" (row 1.1's copy pass, answer 380): the sentence before says what it read.
                out.append("Only a small minority of FRUS documents cite these kinds of records, so a short list "
                           + "is expected.")
            }
            out.append("")
        }

        // Chapter 4's homeless facts (§3a): the obligation quote, the denominators, the
        // partial-digitization count, the layered-digitization warning, and the closing
        // citation rule. The rule is quoted and attributed, not paraphrased — it is an
        // obligation the reading room enforces, so a pull slip written against a filmed
        // record is a slip that gets declined.
        if !model.substitutes.rows.isEmpty {
            out.append("NARA's research-visit guidance requires you to use a digitized or filmed copy where one "
                       + "exists: \"Researchers must use microfilm and online resources when those options are "
                       + "available.\" "
                       + (deliverables.includeTargets
                          ? "FRUS Explorer marks each listed document this applies to, under its target above."
                          : "In the plan, a ⇄ marks each target this applies to."))
        }
        out.append(model.substitutes.coverageNote)
        if model.substitutes.rows.contains(where: { !$0.isSoleClaimant }) {
            out.append(deliverables.includeTargets
                       ? "More than one digitized unit claims some of these documents, because NARA digitizes its "
                         + "records in layers. Check that the unit named on a document's line covers it."
                       : "More than one digitized unit claims some of this plan's documents, because NARA digitizes "
                         + "its records in layers.")
        }
        if !model.substitutes.rows.isEmpty {
            // From NARA's "Citing Foreign Affairs Records": the substitute changes the
            // citation, and a reader who only records the URL cannot reconstruct the
            // reference.
            out.append("When you cite a digitized or filmed record, NARA's guidance asks for the microfilm "
                       + "publication number. For a record you read online, it asks for a full citation, not "
                       + "just the URL.")
        }
        out.append("")

        // Chapter 5's plan-level line, and the claimant grain the per-target lines rest on.
        //
        // A DIVIDED lot reaches the triage through neither door (#1205, found by the 2026-09-28
        // audit): its documents are placed, so they are not counted unresolved, and it resolves
        // to no single series, so it adds no row. Gated on the triage alone, a plan whose only
        // resolvable citations were divided lots printed nothing about access, and "Every series
        // this packet cites is recorded as unrestricted" printed beside a closed claimant. So the
        // block opens on either, the all-clear sentence waits for the divided lots too, and a
        // count of flagged series says how many divided lots it leaves out.
        //
        // The Department of State's central files are a third way in (row L175, the owner's answer 816): FRUS Explorer matches
        // them to no series, and NARA's catalog lists them as partly restricted, so a plan of central files alone said
        // nothing about access, and one beside an open series was told that every series it cites is open.
        //
        // A target the reader excluded is out of all three, and the block says so first (row L175, the owner's answers 821 and
        // 853). It counted the whole plan, so it sent a reader to ask about series they had taken out, whose rows the packet
        // doesn't have.
        let excludedCount = overlay?.excludedKeys.count ?? 0
        let triage = excludedCount > 0 ? model.triage.limited(to: includedSeries) : model.triage
        // A lot stated apart inside a collection target is a divided lot of this plan too (#1692).
        let divided = includedTargets
            .flatMap { [$0.restriction] + $0.lots.map(\.restriction) }
            .compactMap { $0 }
            .filter(\.isDivided)
        let citesCentralFiles = includedTargets.contains(where: Self.isPartlyRestrictedCentralFile)
        if !triage.isEmpty || !divided.isEmpty || citesCentralFiles {
            if excludedCount > 0 {
                out.append("What follows about access leaves out the "
                           + (excludedCount == 1 ? "target" : TripPacketEnglish.count(excludedCount, "target", "targets"))
                           + " you excluded.")
            }
            let flagged = triage.needingAdvanceContact
            // A divided lot is clear only when every claimant is measured and unrestricted.
            let dividedUnclear = divided.filter(\.needsAsking)
            // The series a target resolves to by itself (the triage's rows).
            if !flagged.isEmpty {
                let whole = triage.rows.count
                let part = flagged.count
                // A part opens on its whole, not on its count's digits (rule 19, row *1.1's copy pass*, answer 400):
                // "Of the 5 series …, 2 are …". The whole keeps "All 5", "Both" or "The one". The series are the ones the
                // source notes gave: one that only a footnote cites is in no row of the triage.
                let matched = "series that FRUS Explorer matched to this plan's source notes"
                out.append((part == whole
                            ? TripPacketEnglish.share(part, of: whole, matched, capitalized: true)
                            : "Of the \(TripPacketEnglish.number(whole)) \(matched), " + TripPacketEnglish.number(part))
                           + (part == 1 ? " is restricted or has" : " are restricted or have")
                           + " no recorded access status.")
            } else if !triage.rows.isEmpty {
                // Beside a divided lot, "every series" would take in the lot's own series, one of
                // which may be closed (#1514's all-clear), so the sentence names the series a note matched alone.
                out.append(divided.isEmpty
                           ? "NARA's catalog records as unrestricted every series that FRUS Explorer matched to this "
                             + "plan's source notes."
                           : "For every source note that FRUS Explorer matched to a single NARA series, NARA's catalog "
                             + "records that series as unrestricted.")
            }
            // A divided lot resolves to no single series (#1514, review round 1), so the count above leaves it out,
            // and the block says what one is before it counts its claimants.
            let unmeasured = divided.reduce(0) { $0 + $1.unmeasuredClaimantCount }
            if !divided.isEmpty {
                let opening: String
                if !flagged.isEmpty {
                    opening = "That count leaves out "
                } else if !triage.rows.isEmpty {
                    opening = "This plan also cites "
                } else {
                    opening = "This plan cites "
                }
                out.append(opening + TripPacketEnglish.count(divided.count, "lot file", "lot files")
                           + " that NARA divides across several series.")
                let them = divided.count == 1 ? "it" : "them"
                let total = divided.reduce(0) { $0 + $1.claimantCount }
                let measured = total - unmeasured
                if measured == 0 {
                    out.append("NARA's catalog records no access status for any of the "
                               + "\(TripPacketEnglish.number(total)) series that claim \(them).")
                } else {
                    out.append("NARA's catalog records an access status for "
                               + TripPacketEnglish.share(measured, of: total, "series that claim \(them)") + ".")
                }
                if dividedUnclear.isEmpty {
                    out.append("The catalog records each of those series as unrestricted.")
                } else {
                    let unclear = dividedUnclear.count
                    let lots = TripPacketEnglish.number(divided.count)
                    let which = divided.count == 1 ? "In that lot"
                        : unclear == divided.count ? "In each of those \(lots) lots"
                        : "In \(TripPacketEnglish.number(unclear)) of those \(lots) lots"
                    out.append(which + ", at least one series that claims it is restricted or has no recorded access "
                               + "status.")
                }
            }
            if flagged.isEmpty && dividedUnclear.isEmpty {
                if !triage.rows.isEmpty || !divided.isEmpty {
                    out.append("Unrestricted access does not mean that every record is available, so confirm with "
                               + "staff.")
                }
            } else {
                out.append((deliverables.includeTargets ? "The row of each affected target gives its access status."
                            : "In the plan, the row of each affected target gives its access status.")
                           + " Staff cannot pull records "
                           + "from a closed series, so ask about these series in your inquiry, before you arrive.")
            }
            if unmeasured > 0 {
                out.append("A series with no recorded access status is one that NARA has not ruled on, not one "
                           + "that is open.")
            }
            if citesCentralFiles {
                out.append((triage.rows.isEmpty && divided.isEmpty ? "This plan cites" : "This plan also cites")
                           + " the Department of State's central files, which NARA's catalog lists as partly restricted.")
            }
            // Editorial notes, for the most part, which print no source note at all: the sentence said that they "cite no series
            // that FRUS Explorer could match".
            if triage.unresolvedDocumentCount > 0 {
                let n = triage.unresolvedDocumentCount
                out.append("FRUS Explorer found no source note for \(TripPacketEnglish.number(n)) of this plan's "
                           + "documents, so " + (n == 1 ? "its" : "their") + " access is unknown.")
            }
        }
        while out.last == "" { out.removeLast() }

        // PV-1: the sources block every other export carries (the 2026-09-28 audit). Here, because the coverage
        // report prints with every export, scoped or not.
        out.append("")
        let sources = Self.sourceLines
        if let heading = sources.first {
            out.append("### " + heading)
            out.append(contentsOf: sources.dropFirst())
        }
        return out.joined(separator: "\n")
    }

    /// The series that the included targets' source notes reach: a target's own, or each lot's where its documents cite several, as
    /// the model counts them for its triage. A target that only footnotes name reaches none here.
    private var includedSeries: Set<String> {
        Set(includedTargets.filter { !$0.drawnFrom.isEmpty }.flatMap { target in
            target.resolution.map { [$0.naId] } ?? target.lots.compactMap { $0.resolution?.naId }
        })
    }

    /// What the packet was drawn from (PV-1), its heading first: the standardized sentences every export carries.
    ///
    /// The same for every packet, and that is a fact about the packet rather than a shortcut. Its targets are read
    /// from the volumes' source notes and footnotes by the app's parser — so the parse's residual is stated, as a
    /// collection's archival-sources block states it (`CollectionColophon.sourceLines`) — and every target is looked up
    /// in the app's snapshot of NARA's catalog, found or not, which the header's own caveat already says. Curated
    /// resolutions are not claimed: a target resolves through `ArchivalResolver.documentResolution`, whose two
    /// artifacts hold no curated row (`CuratedLotResolutionsTests`), as a collection's colophon argues.
    ///
    /// **The one exception to the packet's English-literal policy** (see the type doc): these sentences are the
    /// localized `ProvenanceStatement` ones, so the packet says exactly what every other export says. The app ships no
    /// localization, so they read as written; a localized build would have to choose between the two rules here.
    public static var sourceLines: [String] {
        ProvenanceStatement.block(for: [.frusText, .naraCatalog], restsOnSourceNoteParse: true)
    }

    // MARK: - Truncation grammar

    /// How many seedings a target's per-claim list prints before its remainder line.
    /// Matches the packet's 12/8/20 grammar — the 8 tier, like the verbatim-notes cap.
    public static let seedingRowLimit = 8
    /// How many targets the inquiry's records-of-interest list names before deferring.
    public static let recordsOfInterestLimit = 12
    /// How many verbatim unresolved citations print per target in the inquiry's
    /// help-me-locate lists before they defer to the target list.
    public static let unresolvedNoteLimit = 8

    // MARK: - Appendix: citation crib (opt-in, §3a)

    /// NARA's citation guidance, **attributed and not ratified** (D13).
    ///
    /// Citation form is governed by the publisher, and publishers disagree. So the packet reports a
    /// recommendation as NARA's own rather than prescribing one — which is already this app's
    /// posture elsewhere, where `CitationStyle` ships three styles and marks one "Recommended".
    ///
    /// ## The worked examples are TRANSCRIPTIONS, and that is the verification story
    /// Every quoted form below is transcribed from NARA Research Services' *Citing Foreign
    /// Affairs Records* (September 2023), deposited at
    /// `Planning/reference/nara-citing-foreign-affairs-records-2023-09.md` (D17 — the
    /// governing guidance for these records; GIL 17 is optional background). Checking this
    /// chapter is a transcription check against that file, never a judgement call — which is
    /// exactly the tier T-0 §3.5 moved it into. A packet series type with no transcribed
    /// example gets the pointer to the guidance, not a paraphrase.
    ///
    /// The pre-fill under each quotation substitutes only what the packet KNOWS (the file
    /// number, the series title, the entry, the record group); everything read off the
    /// physical document — correspondents, type, date — stays as a marked placeholder.
    public var citationCrib: String {
        var out = [
            "## Citing what you find",
            "",
"Your publisher decides the form of your citations, which differs from one publisher to the next. "
                + "NARA publishes its own guidance in \"Citing Foreign Affairs Records\" (Research Services, "
                + "September 2023) and in General Information Leaflet 17. This packet reports that guidance as "
                + "NARA's rather than prescribing it.",
        ]
        let examples = cribExamples
        if examples.isEmpty {
            out.append("")
            out.append("NARA's guidance gives no worked example for the kinds of series in this packet. "
                       + "Consult the guidance itself for your records.")
        }
        for example in examples {
            out.append("")
            out.append("### \(example.heading)")
            out.append("")
            out.append("NARA's \"Citing Foreign Affairs Records\" gives this form"
                       + (example.naraContext.isEmpty ? ":" : " (\(example.naraContext)):"))
            out.append("")
            for line in example.quotedForm { out.append("> \(line)") }
            if !example.prefill.isEmpty {
                out.append("")
                out.append("For this packet's own documents, fill in each ⟨…⟩ from the document in "
                           + "front of you:")
                for line in example.prefill { out.append("  \(line)") }
            }
        }
        out.append("")
        out.append("NARA's guidance also asks that a first citation carry the full series title "
                   + "and record group, that central-file citations carry no box number, and that "
                   + "citations to online records \"include the elements noted above, not just "
                   + "the URL.\"")
        return out.joined(separator: "\n")
    }

    /// One worked example the crib prints.
    public struct CribExample {
        /// The section heading naming the series type.
        public let heading: String
        /// Which of NARA's examples this is, for the attribution sentence.
        public let naraContext: String
        /// NARA's long and short forms, transcribed VERBATIM from the deposited guidance.
        public let quotedForm: [String]
        /// The template instantiated with the packet's own fields, placeholders for the rest.
        public let prefill: [String]
    }

    /// The examples matching this packet's series types, decimal first.
    ///
    /// Selection is by the FORM of the packet's own file designations, not by era fields:
    /// a dotted number (`611.93/12-854`) is a Central Decimal File citation and a
    /// letter-led designator (`POL 17-3 JORDAN`) is a Subject-Numeric one, whatever year
    /// the document carries — the same by-the-number rule the catalog client documents.
    ///
    /// The form is TESTED, not read off the first character (#1514's fold-in): the parser stores
    /// folder titles as central-file designations too (`1966 FE Weekly Staff Meetings`, and until
    /// index version 81 `Document Number 89075018`), and the first digit or letter put them in NARA's
    /// template as a decimal or Subject-Numeric file. See ``isDecimalFileDesignation(_:)`` and
    /// ``isSubjectNumericDesignation(_:)``.
    public var cribExamples: [CribExample] {
        var out: [CribExample] = []
        // Every target in the export, not just the placeable ones: a target the packet cannot
        // place still yields records the researcher will cite. One that the reader excluded
        // yields none, and it could be the only example (row L175, the owner's answer 821). A
        // facility scope narrows the list, like every other section.
        let targets = facilityScope == nil
            ? includedTargets
            : includedTargets.filter { $0.facility.chapterHeading == facilityScope }
        let centralTargets = targets.filter(Self.isCentralFileTarget)
        // Interpolated mid-sentence below, so each must be the file number alone: the builder
        // cuts the note's following sentences off (`TripPacketBuilder.centralFileDesignation`),
        // which is what keeps "Secret." out of NARA's template.
        let drawnFrom = centralTargets.flatMap(\.drawnFrom)
        let designations = drawnFrom.compactMap(\.fileDesignation)

        // Decimal: date-form suffixes (`/12-854`) get NARA's Example 5; consecutive
        // numbering gets Example 2. One example, chosen by what the packet actually holds.
        if let row = drawnFrom.first(where: {
               $0.fileDesignation.map(Self.isDecimalFileDesignation) == true }),
           let decimal = row.fileDesignation {
            let dateForm = DecimalFileSegment.suffixYear(from: decimal) != nil
            // The band is printed only from a year the number carries and its document's own day
            // does not contradict (#1407 review): `740.0011 EW/8–2045` on minutes of 20 August 1943
            // misprints its year, so the template leaves the band for the reader to fill, as it
            // does for a consecutive number, rather than print "1945–1949".
            let band = DecimalFileSegment.segment(for: decimal, fallbackYear: nil,
                                                  documentDay: row.documentDay)
                .map { "\($0) " } ?? ""
            out.append(CribExample(
                heading: "Central Decimal File",
                naraContext: dateForm
                    ? "Example 5, telegram with date numbering"
                    : "Example 2, telegram with consecutive numbering",
                quotedForm: dateForm ? Self.naraExample5 : Self.naraExample2,
                prefill: [
                    "⟨Sender⟩ to ⟨recipient⟩, ⟨Type and number⟩, ⟨date⟩, file \(decimal), "
                        + "\(band)Central Decimal File, RG 59: General Records of the "
                        + "Department of State, U.S. National Archives.",
                ]))
        }

        // By the target's category or by the designation's form (#1543). The category reaches
        // what the form test refuses: an organization or agency file with no number
        // (`AID (US) INDIA`), a country not in capitals (`POL Kuwait`). The form reaches a
        // designator filed under a decimal-category target.
        let subjectNumericByCategory = centralTargets
            .filter { $0.category == .subjectNumericFile }
            .flatMap(\.drawnFrom).compactMap(\.fileDesignation).first
        if let subjectNumeric = subjectNumericByCategory
            ?? designations.first(where: Self.isSubjectNumericDesignation) {
            out.append(CribExample(
                heading: "Subject-Numeric File",
                naraContext: "Example 7, airgram",
                quotedForm: Self.naraExample7,
                prefill: [
                    "⟨Sender⟩ to ⟨recipient⟩, ⟨Type and number⟩, ⟨date⟩, file \(subjectNumeric), "
                        + "⟨years⟩ Subject-Numeric File, RG 59: General Records of the "
                        + "Department of State, U.S. National Archives.",
                ]))
        }

        // Every non-central target: NARA's own note says Example 8 "also serves as a model
        // that can be followed for all other records entries other than those of the
        // Department of State central files" — so the gate is "not a central-file target",
        // not "a lot file" (§3a fixed the live defect: the old gate skipped collections and
        // raw targets NARA's note plainly covers). Pre-filled from the first RESOLVED
        // non-central target — series title, entry, record group — when the packet has one.
        let nonCentral = targets.filter { !Self.isCentralFileTarget($0) }
        if !nonCentral.isEmpty {
            var prefill = ["⟨Sender⟩ to ⟨recipient⟩, ⟨Type⟩, ⟨date⟩, file ⟨folder title⟩, "
                           + "⟨series title⟩, Entry ⟨entry number⟩, RG ⟨record group⟩: "
                           + "⟨record group title⟩, U.S. National Archives."]
            // A target's own series, or the first resolved lot of a collection whose documents
            // cite several (#1692).
            let firstResolved = nonCentral.lazy.compactMap { target
                -> (label: String, resolution: ArchivalResolution)? in
                if let resolution = target.resolution { return (target.label, resolution) }
                return target.lots.lazy.compactMap { lot in
                    lot.resolution.map { ("Lot \(lot.lotAsPrinted) (\(target.label))", $0) }
                }.first
            }.first
            if let resolved = firstResolved {
                let resolution = resolved.resolution
                let entries = resolution.seriesHmsMlrEntryNumbers ?? resolution.hmsMlrEntryNumbers
                prefill.append("For \(resolved.label): "
                    + "⟨Sender⟩ to ⟨recipient⟩, ⟨Type⟩, ⟨date⟩, file ⟨folder title⟩, "
                    + (resolution.displaySeriesTitle ?? resolution.title)
                    + (entries?.first.map { ", Entry \($0)" } ?? "")
                    + (resolution.recordGroup.map { ", RG \($0)" } ?? "")
                    + ", U.S. National Archives.")
            }
            out.append(CribExample(
                heading: "Lot files and other records entries",
                naraContext: "Example 8, which NARA notes \"also serves as a model that can be "
                    + "followed for all other records entries other than those of the Department "
                    + "of State central files\"",
                quotedForm: Self.naraExample8,
                prefill: prefill))
        }
        return out
    }

    // MARK: NARA's transcribed forms (verify against
    // Planning/reference/nara-citing-foreign-affairs-records-2023-09.md — a transcription
    // check, per T-0 §3.5; these strings must match the deposit character for character).

    public static let naraExample2 = [
        "(long) U.S. Embassy Germany to Department of State, Telegram 507, June 17, 1939, file "
            + "840.48 REFUGEES/1677, 1930-39 Central Decimal File, RG 59: General Records of the "
            + "Department of State, U.S. National Archives. Available on National Archives "
            + "Microfilm Publication M1284.",
        "(short) Germany to State, Telegram 507, June 17, 1939, 840.48 REFUGEES/1677, 1930-39 "
            + "CDF, RG 59, USNA. M1284.",
    ]

    public static let naraExample5 = [
        "(long) U.S. Embassy Great Britain to Department of State, Telegram 2684, December 8, "
            + "1954, file 611.93/12-854, 1950-54 Central Decimal File, RG 59: General Records of "
            + "the Department of State, U.S. National Archives.",
        "(short) Great Britain to State, Telegram 2684, December 8, 1954, 611.93/12-854, 1950-54 "
            + "CDF, RG 59, USNA.",
    ]

    public static let naraExample7 = [
        "(long) U.S. Embassy Jordan to Department of State, Airgram A-477, April 19, 1965, file "
            + "POL 17-3 JORDAN, 1964-66 Subject-Numeric File, RG 59: General Records of the "
            + "Department of State, U.S. National Archives.",
        "(short) Jordan to State, Airgram A-477, April 19, 1965, POL 17-3 JORDAN, 1964-66 SNF, "
            + "RG 59, USNA.",
    ]

    public static let naraExample8 = [
        "(long) CU/AP (Rodis) to CU (McLaughlin), Memorandum, November 5, 1965, file Sports "
            + "General, Interagency Youth Committee General Records, Entry P-5, RG 353: Records "
            + "of Inter- and Intra-department Committee, U.S. National Archives.",
        "(short) CU/AP to CU, November 5, 1965, Sports General, IAYC General Records, Entry P-5, "
            + "RG 353, USNA.",
    ]

    // MARK: - Shared renderers

    /// One line of a target's footnotes: the citation, then the footnote the volume PRINTED (#1322).
    ///
    /// Two branches, because `footnoteLabel` is nil in two different situations that a reader
    /// cannot tell apart and the packet must not pretend to: the volume printed no number for
    /// that note, or the row was harvested before index v53 and has not been re-parsed. The
    /// wording is therefore true of both, and claims no number rather than inventing one — a pull
    /// slip naming the wrong footnote sends the reader to the wrong page.
    ///
    /// The line CONTINUES the citation, so the citation's closing period comes off and the line
    /// ends in its own (#1392): "…, Document 41, footnote 3.", where the formatter's standalone
    /// form printed "…, Document 41., footnote 3". The plan editor's rows read this
    /// same function.
    public static func footnoteLine(for seeding: TripPacketModel.RefSeeding) -> String {
        let citation = CitationPunctuation.withoutTerminalPeriod(seeding.citation)
        guard let label = seeding.footnoteLabel else {
            return String(format: String(
                localized: "archiveVisit.seeding.footnote.unrecorded %@",
                defaultValue: "%@, footnote (no printed number recorded)."), citation)
        }
        return String(format: String(
            localized: "archiveVisit.seeding.footnote.printed %@ %@",
            defaultValue: "%@, footnote %@."), citation, label)
    }

    /// One "Published from this file" line: the citation and, when the source note names one,
    /// the file the document was drawn from, and its box.
    ///
    /// The box follows the citation, or the file: "…, Document 151 — Box 10.", "…, Document 206 — file POL 13–10 Arab, Box 2045."
    /// (row L182). A library's designation, or a lot's, is most often a box already, and says so without "file".
    ///
    /// Naming a file, the line continues the citation, so the citation's closing period comes off
    /// before " — file" and the line ends in the packet's own (#1392); the designation's comes off
    /// too, because a designation can arrive with the note's own stop attached. The builder cuts a
    /// central-file one back to its file number (`TripPacketBuilder.centralFileDesignation(_:)`);
    /// the other kinds arrive as parsed, less a phrase like "Files of Harry McPherson" (`folderDesignation(_:)`), and 70
    /// library designations corpus-wide end in a period ("files under 741.6111/10–1144."). Naming
    /// none, the citation stands alone and keeps the formatter's period.
    public static func drawnFromLine(for document: TripPacketModel.Group.DocumentRef) -> String {
        let file = document.fileDesignation.map { CitationPunctuation.withoutTerminalPeriod($0) }
        let isBox = file?.range(of: #"^Box(?:es)?\s"#, options: [.regularExpression, .caseInsensitive]) != nil
        let place = [file.map { isBox ? $0 : "file " + $0 }, isBox ? nil : document.box.map { "Box " + $0 }].compactMap { $0 }
        guard !place.isEmpty else { return document.citation }
        return CitationPunctuation.withoutTerminalPeriod(document.citation) + " — " + place.joined(separator: ", ") + "."
    }

    /// The claim-separated counts line — "3 documents published from this file · cited in 2 footnotes",
    /// NEVER "5" (§3d: counts do not sum across claims, because a document published from a
    /// file and a footnote citing one are different assertions). Since row Copy-5 it says which way the
    /// drawn-from claim runs: "drawn from 3 documents" read as though the file came from the documents.
    public static func claimCounts(_ target: TripPacketModel.Target) -> String {
        var parts: [String] = []
        if !target.drawnFrom.isEmpty {
            parts.append(TripPacketEnglish.count(target.drawnFrom.count, "document", "documents")
                         + " published from this file")
        }
        if !target.pointedAt.isEmpty {
            parts.append("cited in " + TripPacketEnglish.count(target.footnoteCount, "footnote", "footnotes"))
        }
        return parts.joined(separator: " · ")
    }

    /// How many of the documents the plan is built from this device has indexed, as the coverage report's first line,
    /// and, when some are not, that their targets may be missing (row Copy-5).
    ///
    /// Each case is one whole sentence, or two, and never a fragment joined to another, so a host that reads another
    /// index can write its own line beside this one. Both numbers stay when they are equal, because "51 of 51" told
    /// the reader the check ran on every document (1h); "All 51 documents …" tells them so in words. A part opens on
    /// the whole, "Of the 57 documents this plan is built from, 55 are indexed on this device.", not on its count's
    /// digits (rule 19, row *1.1's copy pass*, answer 400).
    public static func deviceCoverageLine(indexed: Int, of seeded: Int) -> String {
        let number = TripPacketEnglish.number
        if seeded == 0 {
            return "This plan is not built from any documents yet."
        }
        if indexed >= seeded {
            return seeded == 1
                ? "The one document this plan is built from is indexed on this device."
                : "All \(number(seeded)) documents this plan is built from are indexed on this device."
        }
        if indexed == 0 {
            return seeded == 1
                ? "The one document this plan is built from is not indexed on this device, so its targets may be "
                  + "missing."
                : "None of the \(number(seeded)) documents this plan is built from are indexed on this device, so "
                  + "their targets may be missing."
        }
        let missing = seeded - indexed
        return "Of the \(number(seeded)) documents this plan is built from, \(number(indexed)) "
            + (indexed == 1 ? "is" : "are") + " indexed on this device. "
            + (missing == 1
               ? "Targets from the other document may be missing."
               : "Targets from the other \(number(missing)) may be missing.")
    }

    /// ``deviceCoverageLine(indexed:of:)`` where the host's volumes are (#2197): on a server, as the web edition's are,
    /// each case says what is indexed on this server, where the device's says this device. A plan built from no
    /// documents names neither, and is the device's line.
    ///
    /// - Parameters:
    ///   - indexed: How many of the documents the plan is built from are indexed where `place` says.
    ///   - seeded: How many documents the plan is built from.
    ///   - place: Where the host's volumes are. `.device` gives ``deviceCoverageLine(indexed:of:)``.
    /// - Returns: The line.
    public static func coverageLine(indexed: Int, of seeded: Int, place: LibraryPlace) -> String {
        guard place == .server, seeded > 0 else { return deviceCoverageLine(indexed: indexed, of: seeded) }
        let number = TripPacketEnglish.number
        if indexed >= seeded {
            return seeded == 1
                ? "The one document this plan is built from is indexed on this server."
                : "All \(number(seeded)) documents this plan is built from are indexed on this server."
        }
        if indexed == 0 {
            return seeded == 1
                ? "The one document this plan is built from is not indexed on this server, so its targets may be "
                  + "missing."
                : "None of the \(number(seeded)) documents this plan is built from are indexed on this server, so "
                  + "their targets may be missing."
        }
        let missing = seeded - indexed
        return "Of the \(number(seeded)) documents this plan is built from, \(number(indexed)) "
            + (indexed == 1 ? "is" : "are") + " indexed on this server. "
            + (missing == 1
               ? "Targets from the other document may be missing."
               : "Targets from the other \(number(missing)) may be missing.")
    }

    /// The lots a collection target's documents cite, each with its own records line, catalog
    /// link, access line and boxes (row L182), when they do not all cite one (#1692); nothing for any other target.
    ///
    /// A lot's lines are indented under its number, so "this lot" in its access line is the lot
    /// above it. The editor's row states the same lines under a localized header.
    public static func lotLines(_ target: TripPacketModel.Target) -> [String] {
        target.lots.flatMap { lot -> [String] in
            let n = lot.documentCount
            var lines = ["Lot \(lot.lotAsPrinted) — " + TripPacketEnglish.count(n, "document", "documents")]
            if let line = lot.recordsLine {
                lines.append("  " + line)
                if let url = lot.resolution?.catalogURL { lines.append("  " + url) }
            }
            lines.append(contentsOf: restrictionLines(lot.restriction).map { "  " + $0 })
            lines.append(contentsOf: lot.boxes.map { "  " + ArchiveVisitCopy.boxes($0, locale: TripPacketEnglish.locale) })
            return lines
        }
    }

    /// The claimant-aware access line (§3a) — one line, never a badge.
    public static func restrictionLines(_ restriction: TripPacketModel.TargetRestriction?) -> [String] {
        guard let restriction else { return [] }
        let claimants = TripPacketEnglish.number(restriction.claimantCount)
        if restriction.worstCoveredStatus.isEmpty {
            // Divided, nothing measured: "several series, none measured" is itself the
            // question, and the inquiry carries it.
            return ["Access: NARA divides this lot across \(claimants) series and records no access status for "
                    + "any of them. Ask reference staff which series holds these records, and whether it is open."]
        }
        if restriction.claimantCount > 1 {
            var line = "Access: \(restriction.worstCoveredStatus). That is "
            if let series = restriction.claimantSeriesTitle {
                line += "the status of \(series), one of the \(claimants) series that claim this lot."
            } else {
                line += "the most restrictive status among the \(claimants) series that claim this lot."
            }
            if restriction.unmeasuredClaimantCount > 0 {
                line += " NARA records no access status for "
                    + TripPacketEnglish.number(restriction.unmeasuredClaimantCount) + " of them."
            }
            return [line]
        }
        return ["Access: \(restriction.worstCoveredStatus)."]
    }

    /// Whether a central-file designation is a decimal file number the crib's Central Decimal File
    /// example can carry: one opening with a three-digit class (`611.93/12–854`, `751G.5 MSP
    /// /2–1455`, the personnel file `123 Stuart, J. Leighton`), or a dotless number with its item
    /// (`320/9–760`). A folder title opening with another number (`1966 FE Weekly Staff Meetings`,
    /// `40 Committee Meetings`) is neither.
    ///
    /// Measured over the 264,552 document source notes of the 553 manifest volumes on #1514's
    /// parser: of 188,777 central-file identifiers opening with a digit, the test refuses 50, every
    /// one a Numerical File number printed with a dash after its slash (`7490/–1`) or an OCR-damaged
    /// class (`85a.00`, `36J.117271`) — none a decimal file number the example could carry. The
    /// folder titles the first-character gate let through are Department series since #1514 and no
    /// longer reach a central-file target; the test stays as the example's own guarantee.
    public static func isDecimalFileDesignation(_ designation: String) -> Bool {
        ParsedSourceNote.dotlessFileLocation(of: designation) != nil
            || designation.range(of: #"^\d{3}(?!\d)"#, options: .regularExpression) != nil
    }

    /// Whether a central-file designation is a Subject-Numeric designator the crib's Subject-Numeric
    /// example can carry: the neighbour route's lead (`ParsedSourceNote.subjectNumericFileLocation`
    /// — `POL 17-3 JORDAN`, `POL IRAN-U.S.`, an organization file such as `UN 6 CHICOM`) with no
    /// number of four or more digits after it, which is a record number, not a designator
    /// (`STARS 199120884–0`, frus1989-92v31/d247).
    ///
    /// Measured as above: of 5,222 letter-led identifiers, the test refuses 1,558, among them every
    /// `Paris Peace Conf.` decimal number (RG 256, which the first-character gate took for a
    /// Subject-Numeric file) and the STARS record numbers; it admits 3,664 — 3,516 opening with a
    /// handbook category, 138 organization files (`NATO`, `UN`, `AID`, `EEC`, `SEATO`, `OECD`,
    /// `CENTO`) and 10 slips (an OCR `PSL 2`, a decimal number printed after `CF`).
    public static func isSubjectNumericDesignation(_ designation: String) -> Bool {
        ParsedSourceNote.subjectNumericFileLocation(of: designation) != nil
            && designation.range(of: #"^\D*\d{4,}"#, options: .regularExpression) == nil
    }

    /// Whether a target is a central-file target — the no-box rule's gate, and the crib's. The
    /// three central filing systems, by the target's category and not its key: a Subject-Numeric
    /// block cited through the National Archives sits on a `coll|` key and is one (#1543).
    public static func isCentralFileTarget(_ target: TripPacketModel.Target) -> Bool {
        target.category == .centralDecimalFile || target.category == .subjectNumericFile
            || target.category == .centralForeignPolicyFile
    }

    /// Whether a target's records are in the central files that NARA's catalog lists as partly restricted: the Central
    /// Decimal File, the Subject-Numeric File, and the Central Foreign Policy File through 1979 (series 302021, 580618 and
    /// 654098). The Numerical File and the Paris Peace Conference's records are unrestricted, and the National Archives'
    /// catalog says nothing of what the Department still holds.
    static func isPartlyRestrictedCentralFile(_ target: TripPacketModel.Target) -> Bool {
        guard isCentralFileTarget(target), !target.isStillAtState else { return false }
        switch target.form {
        case .numericalFileCase, .parisPeaceConference: return false
        case .raw: return !target.drawnFrom.contains(where: citesUnrestrictedFile)
        default: return true
        }
    }

    /// Whether a note the app reads no class or case in, so that its target is keyed on its text, is of one of the two
    /// unrestricted files all the same. At index version 81 there are 24: 15 of the Paris Peace Conference's, whose number names
    /// no class, and 9 of the Numerical File's, whose case is misprinted or runs on with a dash.
    private static func citesUnrestrictedFile(_ document: TripPacketModel.Group.DocumentRef) -> Bool {
        if let year = SourceNoteParser.volumeYear(ofVolumeId: document.volumeId), year < 1911 { return true }
        guard case .centralFiles(let recordGroup, _) = SourceNoteParser().parse(document.sourceNote) else { return false }
        return ParisPeaceRecords.applies(recordGroup: recordGroup)
    }

    /// Substitute-unit titles by NAID, for the per-seeding markers.
    private var substituteTitlesByNaId: [String: String] {
        Dictionary(uniqueKeysWithValues: model.substitutes.rows.map { ($0.naId, $0.title) })
    }

    // MARK: - Links

    /// Renders a row's links, worst-freshness rule applied per link (D12).
    ///
    /// ## Three rules, and each is the difference between a useful line and a misleading one
    /// 1. **An unstamped link does not print.** `isPrintable` is the gate, exactly as `printable`
    ///    gates a prose fact — a URL is an institutional claim like any other, and one nobody has
    ///    checked is the claim most likely to be wrong.
    /// 2. **A stale stamp degrades the sentence, never the row.** Past the freshness window the
    ///    line appends when it was last checked and says to confirm. Withholding the link would
    ///    leave the reader with nothing where they previously had something slightly old, and
    ///    failing the build would punish a release for NARA's site staying still.
    /// 3. **The date is written out, month first, in the packet's English** ("August 22, 2026"; until
    ///    row Copy-5, ISO). This line is pasted into an email to reference staff and read months
    ///    later; `8/22/26` is ambiguous across the Atlantic, and a month's name is not.
    public static func linkLines(_ links: [RepositoryLink], asOf now: Date = Date()) -> [String] {
        links.filter(\.isPrintable).map { link in
            var line = "\(link.label): \(link.url)"
            if link.isStale(asOf: now), let checked = link.verifiedDate {
                // In parentheses, so that no punctuation of the packet's touches the address.
                line += " (last checked \(TripPacketEnglish.day(checked)); confirm the current guidance)"
            }
            return line
        }
    }

    /// Facilities in the order their targets appear, de-duplicated — the model sorts targets
    /// facility-first, so the packet's section order is alphabetical by facility. The one rule
    /// every repository count reads, `TripPacketModel.repositoryNames(of:)` (#1459).
    private func orderedFacilities(in targets: [TripPacketModel.Target]) -> [String] {
        TripPacketModel.repositoryNames(of: targets)
    }

    // MARK: - The packet sheet's Options

    /// What the packet sheet's Options ▸ Repository and Options ▸ Copy inquiry draft offer: the
    /// repositories an export of `model` under `overlay` includes a target at —
    /// ``includedRepositories``, the list the whole-plan header counts (#1459 review, round 1).
    ///
    /// Read over every target, as it was, a repository whose every target the reader excluded
    /// was still offered: scoping to it rendered a chapter-less slice, and its Copy put "No
    /// target in this packet resolved to a facility" on the pasteboard for targets that had
    /// resolved. The plan editor still counts such a repository, because the editor draws
    /// excluded targets too — see `TripPacketModel.repositoryNames(of:)`.
    ///
    /// - Parameters:
    ///   - model: The built packet.
    ///   - overlay: The plan's stored state; `nil` excludes nothing.
    /// - Returns: The repository headings, in section order.
    public static func offeredRepositories(model: TripPacketModel,
                                           overlay: ArchiveVisitOverlay?) -> [String] {
        var exporter = TripPacketExporter(model: model, projectName: "")
        exporter.overlay = overlay
        return exporter.includedRepositories
    }

    /// What the packet sheet's Options ▸ Copy inquiry draft puts on the pasteboard for one
    /// repository: that repository's draft alone, with the plan's exclusions applied.
    ///
    /// The sheet offers one Copy per entry of ``offeredRepositories(model:overlay:)`` — every
    /// presidential library among them since #1459. It used to build this exporter with no
    /// overlay, so a target the reader had excluded was left out of the shared packet's draft and
    /// put back into the one text meant to be pasted into an email.
    ///
    /// - Parameters:
    ///   - model: The built packet.
    ///   - projectName: The plan's name.
    ///   - overlay: The plan's stored state; `nil` excludes nothing.
    ///   - repository: The repository heading whose draft to copy.
    /// - Returns: The draft text.
    public static func copiedInquiryDraft(model: TripPacketModel, projectName: String,
                                          overlay: ArchiveVisitOverlay?, repository: String) -> String {
        var exporter = TripPacketExporter(model: model, projectName: projectName)
        exporter.facilityScope = repository
        exporter.overlay = overlay
        return exporter.inquiryDrafts
    }
}
