// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CentralFilesConfidence

/// How confident the classifier is that a document belongs to a given series.
public enum CentralFilesConfidence: Sendable, CaseIterable {
    /// The dateline unambiguously identifies the series (e.g. a U.S. legation abroad), or — for a
    /// Department letter — the addressee rule matched the header's addressee to the one U.S. chief of
    /// mission the register places at that post on that date (1.4).
    case high
    /// The dateline narrows to a small set but cannot disambiguate (Dept. of State
    /// outbound is either an Instruction or a Note to a foreign mission).
    case medium

    public var label: String {
        switch self {
        case .high:   return String(localized: "centralFiles.confidence.high", defaultValue: "Likely")
        case .medium: return String(localized: "centralFiles.confidence.medium", defaultValue: "Possible")
        }
    }
}

// MARK: - CentralFilesDocumentPart

/// Which part of a printed FRUS document an archival home belongs to (B-5, Finding 4).
///
/// **A printed document and its enclosures do not share an archival home.** The June 2026 pre-1910
/// research traced one FRUS text to two places: the enclosure is filmed in its own originating
/// series, while the covering despatch or instruction is filmed in another, where the enclosure is
/// only referenced. A reader given one roll for the whole page is being told something false about
/// half of it.
///
/// The classifier itself is unchanged and still answers about one dateline at a time; this names
/// *whose* dateline was asked about, so a surface can say which roll holds which text.
///
/// Version history:
///   1.0 — B-5 (W-8 residue), Finding 4: initial implementation
public enum CentralFilesDocumentPart: Sendable, Equatable, Hashable {

    /// The printed document itself — the despatch, instruction or note.
    case document

    /// An enclosure printed beneath it, with the TEI's own label when it carries one.
    case enclosure(label: String?)

    /// A stable key, so a resolution's identity survives two parts resolving to one series.
    ///
    /// Without it a document and its enclosure that both classify to, say, Consular Despatches
    /// collide in a `ForEach` keyed on the category alone — the shape the surfaces used before
    /// this existed, where SwiftUI would have shown one row and silently dropped the other.
    public var key: String {
        switch self {
        case .document: return "document"
        case .enclosure(let label): return "enclosure:\(label ?? "")"
        }
    }

    /// What the row is called on screen.
    public var displayName: String {
        switch self {
        case .document:
            return String(localized: "centralFiles.part.document", defaultValue: "This document")
        case .enclosure(let label):
            guard let label, !label.isEmpty else {
                return String(localized: "centralFiles.part.enclosure",
                              defaultValue: "Enclosure")
            }
            return String(format: String(localized: "centralFiles.part.enclosure.numbered %@",
                                         defaultValue: "Enclosure %@"), label)
        }
    }

    /// Whether this part is an enclosure.
    public var isEnclosure: Bool {
        if case .enclosure = self { return true }
        return false
    }

    /// The sentence a surface prints once when a document's enclosures have homes of their own.
    ///
    /// Said once for the section rather than per row: it is a fact about how the record was
    /// filed, not about any single roll, and repeating it per enclosure would train the reader
    /// to skip it — the argument `QueryMethodAppendix.caveats` already makes about its own.
    public static var enclosureNote: String {
        String(localized: "centralFiles.part.enclosureNote.v2",
               defaultValue: "An enclosure was often filmed in its own series rather than with the document that enclosed it. Each row below says which text its rolls hold; check both.")
    }
}

// MARK: - CentralFilesEnclosureHomes

/// One enclosure's archival home: which part it is, what it classified to, and its rolls (B-5).
struct CentralFilesEnclosureHome: Sendable, Equatable {
    /// Which enclosure of the printed page this is.
    let part: CentralFilesDocumentPart
    /// The series it placed in.
    let classification: CentralFilesClassification
    /// The day its own dateline prints, or `nil` where it prints no full date (row L187).
    let dateISO: String?
}

extension CentralFilesClassifier {

    /// The archival homes of a document's enclosures, from their own openers (B-5, Finding 4).
    ///
    /// **Extracted from the two Source Explorer views rather than written into each.** They are
    /// hand-maintained twins, and the first attempt at this feature drifted between them inside a
    /// single commit; the rule that decides what an enclosure resolves to is the part that must
    /// not. It is also the part worth testing, and a private method inside a SwiftUI view is not
    /// reachable from a test — which is how a mutation that removed the narrowing survived a
    /// sweep that killed everything else.
    ///
    /// **`chapterCountry` is deliberately `nil`.** An enclosure prints no chapter of its own, so
    /// borrowing the parent's would let the 74.8% of dateline-bearing enclosures whose dateline
    /// names only a city resolve through the `.medium` "datelined abroad" fallback to the PARENT's
    /// country, and then be labelled "Enclosure" — a parent-derived guess wearing an enclosure's
    /// name, which is the conflation this feature exists to end. Passing `nil` makes the
    /// classifier refuse them: the geo-keyed branches guard on a non-empty `geoKeys` and the
    /// fallback returns an empty one the caller's roll lookup skips. What survives is the
    /// self-placing form — a dateline naming its own institution, or a chronological run matched
    /// by date — measured at 5,876 of 23,296 dateline-bearing enclosures.
    ///
    /// - Parameter openers: the enclosure openers, in printed order.
    /// - Returns: one home per enclosure that places, de-duplicated on part and series — two
    ///   enclosures of one document routinely share a series, and the reader needs the row once.
    static func enclosureHomes(
        openers: [IndexingPipeline.EnclosureOpener]
    ) -> [CentralFilesEnclosureHome] {
        var homes: [CentralFilesEnclosureHome] = []
        var seen = Set<String>()
        for opener in openers {
            let part = CentralFilesDocumentPart.enclosure(label: opener.label)
            for classification in classify(header: opener.header,
                                           dateline: opener.dateline,
                                           chapterCountry: nil) {
                let key = "\(part.key)|\(classification.category.rawValue)"
                guard seen.insert(key).inserted else { continue }
                homes.append(CentralFilesEnclosureHome(part: part, classification: classification,
                                                       dateISO: datelineDateISO(from: opener.dateline)))
            }
        }
        return homes
    }
}

// MARK: - CentralFilesClassification

/// A candidate series + country for a pre-1906 document, derived from its dateline,
/// heading, and FRUS chapter. The Source Explorer turns each into roll links.
public struct CentralFilesClassification: Sendable, Equatable {
    public let category: CentralFilesSeriesCategory
    public let geoKeys: [String]
    public let confidence: CentralFilesConfidence
    /// One-line explanation of the cue used, for display.
    public let rationale: String

    public static func == (l: CentralFilesClassification, r: CentralFilesClassification) -> Bool {
        l.category == r.category && l.geoKeys == r.geoKeys && l.rationale == r.rationale
    }
}

// MARK: - CentralFilesClassifier

/// Classifies a pre-1906 FRUS document into the country-arranged Central Files series it
/// was filed in, using the cues that the reference-data trace (Finding 5) showed are
/// reliable: the **dateline** (originating office) decides the series; the **FRUS chapter**
/// gives the country. Pre-1906 documents carry no source note, so this is the only path.
///
/// The Instruction vs. Note-to distinction cannot be read from a Washington dateline alone (both are
/// Department of State outbound; the difference is whether the addressee is a U.S. minister abroad
/// or a foreign minister in Washington). `classify` returns both, at `medium` confidence. The HEADER
/// names the addressee in all but 55 of 9,851 such documents, and `documentHomes` settles the pair
/// after the roll lookup through `applyAddresseeRule`: when the register places exactly one U.S.
/// chief of mission of that name at the chapter's post on the dateline's date, the Instructions home
/// becomes `high` and the Notes-to home is dropped. `classify` itself is unchanged by that rule.
///
/// Version history:
///   1.0 — Session 2026-06-15: Phase 2
///   1.2 — W-8 remainder: the domestic and special-agent cues — another executive
///         department's dateline is a letter RECEIVED; Department outbound addressed to a
///         cabinet office is a Domestic Letter; a "special agent/commissioner/mission"
///         phrase routes to the Special Agents series by direction.
///   1.1 — W-8: the three chronological-run consular-tail series. A foreign consulate in
///         the U.S. now classifies as a Note FROM a foreign consul (it used to fall into
///         the U.S.-consulate branch and dead-end on a U.S. city no despatch post serves);
///         Department outbound whose HEADER names a consul adds the Consular
///         Instructions / Notes-to-Foreign-Consuls pair — the same shape of honest
///         ambiguity as the existing Instructions / Notes-to pair, and resolved by date
///         alone (the three tail series carry no geography).
///   1.3 — 2026-09-13: a chapter of correspondence with a FOREIGN legation in Washington
///         (`British legation.`, `Correspondence with the legation of Mexico at Washington.`) now
///         reads as that country, so it is also read for what it says about direction. The
///         Department's letter there is a note TO the legation, never an instruction; a letter from
///         Washington is a note FROM it; and nothing else in the chapter falls back to a U.S.
///         mission's despatch, because the chapter names the legation's country, not a mission's.
///         Measured before the change: the documents in these chapters are Lord Lyons's notes and
///         the Department's replies, and a title-only fix would have offered every reply as an
///         instruction to Great Britain. A letter the Secretary of State signs is the Department's
///         whatever its dateline says. Measured, 15 of these chapters' letters had read as notes FROM
///         the legation: 6 under a bare `Washington` or the Secretary's own address, and 9 under a
///         damaged or variant Department dateline (`Dapartment of State`, `State Department`). A
///         letter from the President is refused, being neither note.
///   1.4 — 2026-09-13: the addressee rule (`applyAddresseeRule`, `ChiefsOfMissionRoster`,
///         `addressee(inHeader:)`). A Department letter whose header names the one U.S. chief of
///         mission the Office of the Historian's register places at the chapter's post on the
///         dateline's date is an instruction: its Instructions home becomes "Likely" and the Notes-to
///         home is dropped, but a document's only reel is never removed. Also the evaluation both
///         Source Explorer views now share (`gate`, `documentHomes`, `enclosureRolls`, `evaluate`), its
///         outcome states, the direction-aware serial label, and `documentYear(fromDateline:)`.
///   1.5 — 2026-10-01 (the 2026-09-28 audit, folded into #1514): the Department cue is the U.S.
///         Department's own (`isUSDepartmentDateline`) — not the Confederate department at Richmond,
///         nor a foreign ministry styled a department of state or datelined at its own capital, and
///         `State Department` and the volumes' misprints (`Dapartment`, `Deparment`, `Stats`, …) read
///         too; and a letter the sitting Secretary of State signs is the Department's from wherever
///         he wrote it (`sittingSecretarySender`, his bare surname, never an initialled namesake),
///         where the despatch fallback read Seward at Auburn and Blaine at Bar Harbor as despatches
///         from abroad.
///   1.6 — 2026-11-10 (FRUS Explorer Light, S22b): moved into FRUSCoreKit, public, with the types beside
///         it. `evaluate` takes the roster from its host, an autoclosure read after both gates, where it
///         read `ChiefsOfMissionRoster.bundled`, which is the app's (`POCOMIndexStore.swift`), and the
///         parsed documents through `DocumentASTSource`, which the app's `DocumentASTCache` answers;
///         `SourceExplorerResolution.resolved` calls it for both Source Explorer views and for a host.
///   1.7 — 2026-11-26 (#1975, plan of record row L31): one dateline rule. `datelineDateISO(from:)` reads a
///         day-first date as the sent date, ends the year before an ASCII letter (no Zulu time is a
///         year), takes the editors' bracketed year and holds the year to 1600–2029 (the owner's
///         choices of the range and the letter); `documentYear(fromDateline:)` is the one copy the app's
///         three call
///   1.8 — 2026-11-26 (#1976, plan of record row L31): the gate takes a hydrated year of 1906 or later, which
///         may now be the index's date, as not applicable before it asks for a dateline; `documentHomes`
///         looks a document's rolls up by its `CountrySeriesRollDates`, the index's days where the dateline
///         prints no date (the owner's choice, 2026-11-26), and `rolls(for:index:span:)` matches a span
///   1.9 — 2026-12-17 (#2255, plan of record row L138): the addressee rule reads a dateline that misprints
///         its year at the Office of the Historian's date, as the roll lookup has since L105
///         (`ChiefsOfMissionRoster.letterDayISO(dateline:rollDates:)`): `frus1867p1` d36 and `frus1881` d458
///         are their ministers' instructions, where the printed years left them between instruction and note
///   1.10 — 2026-12-17 (plan of record row L138, the owner's answer 656): in `documentHomes`, a title's guess
///         that a letter datelined abroad is a U.S. despatch gives way where a foreign legation's chapter lies
///         below it, as the legation chapter rule (1.3) meant and both manuals say: the walk from the root had
///         let it answer for 294 documents in 21 volumes' legation chapters, and #2258's index for three more
///   1.11 — 2026-12-21 (#2316, plan of record row L163; the owner's answers 735, on how far it reaches, and 736, on
///         its three sentences): the dateline decides whose letter it is (`CentralFilesDateline.swift`). Where it
///         names a mission, `documentHomes` reads only the titles that name one of the mission's countries, and then
///         those countries. A U.S. mission's name is read in 62 more forms, and four countries' legations whose names
///         hold ours aren't ours. The guess that a letter is a despatch needs a dateline that names a place abroad; a
///         letter to the Secretary in a foreign legation's chapter may be the legation's from anywhere in the United
///         States; and the register of chiefs of mission names the minister who wrote one
///         (`ChiefsOfMissionRoster.author(header:dateline:geoKeys:rollDates:)`)
///   1.12 — 2026-12-23 (row L175, the owner's answer 821): the gate reads the day in 1906, whose documents to August 14 were
///         filed by country as the earlier ones were (`isFiledByCountry(year:lastDay:hasSourceNote:)`)
///   1.13 — 2026-12-28 (#2358, row L187): a chapter on a Central American state looks up Central America's rolls after its own, and
///         a letter of a state's has only its own mission's (`centralAmericanRolls(_:ofStates:index:)`); a letter that names no legation is a
///         foreign envoy's note where its header or the volumes' other notes say who wrote it (`homeByEnvoy`);
///         `datelineDateISO(from:)` reads a date that prints a comma after its month; and an enclosure's rolls are those of the day
///         its own dateline prints (`enclosureRolls(openers:index:)`)
///   1.14 — 2026-12-31 (row L214): a letter from the Department in a foreign legation's chapter is a note, as L138 made one from
///         abroad, where the country's own chapter had offered it as an instruction too; and one is placed by whom it went to, our own
///         minister or a foreign envoy, where its header says so (`homesByAddressee`). Twelve rolls of our despatches from Central
///         America that the Catalog gives no title have their days, and are their mission's (`centralAmericanRolls(_:ofStates:index:)`)
enum CentralFilesClassifier {

    /// Returns candidate classifications, best-first, or `[]` when no cue applies (e.g. a
    /// document with no resolvable country and no consular cue).
    ///
    /// `mission` is the one the dateline names, which `documentHomes` reads once for all of a document's titles
    /// (#2316). An enclosure is read by its dateline's words alone, so `enclosureHomes` passes none.
    static func classify(header: String, dateline: String, chapterCountry: String?,
                         mission: DatelineMission? = nil) -> [CentralFilesClassification] {
        let dl = dateline.lowercased()
        let headerL = header.lowercased()
        let isForeignLegations = mission?.isUS == false

        // A special agent's correspondence (W-8 remainder) — the most specific cue, checked
        // first: a document naming a special agent/commissioner/mission is filed in the
        // Special Agents series, not the diplomatic or consular ones its dateline would
        // otherwise suggest. Direction decides the series: Department outbound is an
        // instruction TO the agent; anything else is the agent's despatch home. The agent is ours:
        // `Legation of Colombia on Special Mission, Washington` is General Reyes's (frus1903/d319).
        if !isForeignLegations, ["special agent", "special commissioner", "special mission"]
            .contains(where: { headerL.contains($0) || dl.contains($0) }) {
            if isUSDepartmentDateline(dl) || sittingSecretarySender(inHeader: headerL, dateline: dateline) {
                return [CentralFilesClassification(
                    category: .specialAgentsInstructions, geoKeys: [], confidence: .medium,
                    rationale: String(localized: "centralFiles.rationale.specialAgentInstruction",
                                      defaultValue: "From the Department of State to a special agent: an instruction, in the Special Missions volumes. The app chose the roll by the document’s date."))]
            }
            return [CentralFilesClassification(
                category: .specialAgentsDespatches, geoKeys: [], confidence: .medium,
                rationale: String(localized: "centralFiles.rationale.specialAgentDespatch",
                                  defaultValue: "From a special agent to the Department of State: a despatch, filed with the agent’s mission in Despatches from Special Agents. The app chose the roll by the document’s date."))]
        }

        // Another executive department or the President's office writing to State (W-8
        // remainder): filed in Letters Received (the "Miscellaneous Letters"). The dateline
        // is the SENDER's office, so direction is not in doubt.
        if containsAny(dl, ["war department", "navy department", "treasury department",
                            "post office department", "department of justice",
                            "department of the interior", "department of agriculture",
                            "department of commerce", "executive mansion", "white house"]) {
            return [CentralFilesClassification(
                category: .lettersReceived, geoKeys: [], confidence: .high,
                rationale: String(localized: "centralFiles.rationale.letterReceived",
                                  defaultValue: "The dateline names another executive department, so this is a letter to the Department of State. Letters Received is filed by date, and the app chose the roll by the document’s date."))]
        }

        // A FOREIGN consulate in the United States → a note from a foreign consul to the
        // Department (W-8). Checked before the U.S.-consulate branch: these datelines also
        // contain "consulate", and the old path extracted their U.S. city as a "post" no
        // despatch series serves — a dead-end candidate.
        if isForeignConsulateDateline(dl) {
            return [CentralFilesClassification(
                category: .notesFromForeignConsuls, geoKeys: [], confidence: .high,
                rationale: String(localized: "centralFiles.rationale.noteFromConsul",
                                  defaultValue: "The dateline names a foreign consulate in the United States, so this is a note from its consul to the Department of State. That series is filed by date, and the app chose the roll by the document’s date."))]
        }

        // Consular despatch (Phase 3) — its geography is the post CITY taken from the
        // dateline ("Consulate-General…, Havana") rather than the FRUS chapter country.
        // No city → can't resolve.
        if dl.contains("consulate") || dl.contains("consular") {
            guard let city = consularPostKey(fromDateline: dateline) else { return [] }
            return [CentralFilesClassification(
                category: .consularDespatches, geoKeys: [city], confidence: .high,
                rationale: String(localized: "centralFiles.rationale.consular",
                                  defaultValue: "The dateline names a U.S. consulate abroad, so this is a consular despatch to the Department of State."))]
        }

        // Diplomatic series — geography is the FRUS chapter country. Where the dateline names a mission, a title gives its own
        // countries alone, since Central America's rolls are looked up after the mission's own (`DatelineMission.titles(in:)`).
        // A title that put them first would send Nicaragua's note of 1862 and Costa Rica's of 1896 to the shared roll, past
        // the roll of each one's own legation (frus1862/d717, frus1896/d74).
        let geoKeys = chapterCountry.map { mission == nil ? Self.geoKeys(ofChapter: $0) : GeoKeyNormalizer.keys(from: $0) } ?? []
        // A chapter of correspondence WITH a foreign legation in Washington (1.3). Its country is
        // the legation's, so every branch below that would place a document with a U.S. mission
        // abroad refuses instead.
        let legationChapter = chapterCountry.map {
            GeoKeyNormalizer.foreignLegationName(inChapterTitle: $0) != nil
        } ?? false
        // In those chapters the header's sender also settles direction (1.3): a letter the Secretary of
        // State signs is the Department's, whatever its dateline says — a bare "Washington", Blaine's
        // "17 Madison Place", an OCR-damaged "Dapartment of State". Scoped to foreign-legation chapters,
        // because elsewhere the same surnames sign despatches home: Foster from Mexico, Adee from
        // Madrid, Root from Santiago.
        //
        // The dateline cue is the U.S. Department's own (`isUSDepartmentDateline`): not the
        // Confederate department at Richmond, nor a foreign ministry styled "Department of State"
        // (1.5). And everywhere, a letter the SITTING Secretary of State signs is the Department's,
        // from wherever he wrote — Seward at Auburn, Blaine at Bar Harbor, Olney at Falmouth — which
        // the despatch fallback below read as a despatch from abroad (`sittingSecretarySender`).
        let departmentOutbound = isFromTheDepartment(header: headerL, dateline: dateline, inLegationChapter: legationChapter)

        // A U.S. diplomatic mission abroad → a despatch home.
        if isUSMissionDateline(dl) {
            guard !geoKeys.isEmpty, !legationChapter else { return [] }
            return [CentralFilesClassification(
                category: .despatches, geoKeys: geoKeys, confidence: .high,
                rationale: String(localized: "centralFiles.rationale.despatch",
                                  defaultValue: "The dateline names a U.S. mission abroad, so this is a despatch to the Department of State."))]
        }

        // Department of State outbound → an instruction or a note to a foreign mission —
        // and, when the HEADER names a consul, the consular twin of that same ambiguity
        // (W-8): to the U.S. consul abroad it is a Consular Instruction; to the foreign
        // consul in the U.S. it is a note. Both consular series are chronological runs, so
        // their candidates carry no geography and resolve by date.
        if departmentOutbound {
            // An office's report to the Secretary has the Department's dateline and is no note of his: the examiner of claims' of
            // 1867 (frus1867p1/d203), and a general's that a scan dates so (frus1865p3/d605).
            if legationChapter, secretaryOfStateAddressee(inHeader: headerL), !secretaryOfStateSender(inHeader: headerL) { return [] }
            var candidates: [CentralFilesClassification] = []
            if !geoKeys.isEmpty, legationChapter {
                // The chapter settles what the dateline cannot: the addressee is the legation.
                candidates.append(CentralFilesClassification(
                    category: .notesTo, geoKeys: geoKeys, confidence: .medium,
                    rationale: String(localized: "centralFiles.rationale.legationNoteTo",
                                      defaultValue: "From the Department of State, in FRUS’s correspondence with the foreign legation in Washington: a note to the legation.")))
            } else if !geoKeys.isEmpty {
                candidates.append(CentralFilesClassification(
                    category: .instructions, geoKeys: geoKeys, confidence: .medium,
                    rationale: String(localized: "centralFiles.rationale.instruction",
                                      defaultValue: "From the Department of State. If it went to the U.S. minister abroad, it’s an instruction.")))
                candidates.append(CentralFilesClassification(
                    category: .notesTo, geoKeys: geoKeys, confidence: .medium,
                    rationale: String(localized: "centralFiles.rationale.noteTo",
                                      defaultValue: "From the Department of State. If it went to the foreign minister in Washington, it’s a note to the legation.")))
            }
            if headerL.contains("consul") {
                candidates.append(CentralFilesClassification(
                    category: .consularInstructions, geoKeys: [], confidence: .medium,
                    rationale: String(localized: "centralFiles.rationale.consularInstruction",
                                      defaultValue: "From the Department of State to a consul. If that’s a U.S. consul abroad, it’s a consular instruction. The app chose the roll by the document’s date.")))
                candidates.append(CentralFilesClassification(
                    category: .notesToForeignConsuls, geoKeys: [], confidence: .medium,
                    rationale: String(localized: "centralFiles.rationale.noteToConsul",
                                      defaultValue: "From the Department of State to a consul. If that’s a foreign consul in the United States, it’s a note to the consul. The app chose the roll by the document’s date.")))
            }
            // Department outbound ADDRESSED to a domestic cabinet office (W-8 remainder):
            // a Domestic Letter. The office must sit AFTER the header's " to " — the same
            // phrase BEFORE it is the sender, which is the Letters Received direction and
            // carries its own dateline cue above.
            if domesticAddressee(inHeader: headerL) {
                candidates.append(domesticLetter)
            }
            return candidates
        }

        guard !geoKeys.isEmpty else { return [] }

        // A foreign legation/embassy in Washington → a note from a foreign mission.
        if dl.contains("washington"), containsAny(dl, ["legation", "embassy"]) {
            return [CentralFilesClassification(
                category: .notesFrom, geoKeys: geoKeys, confidence: .high,
                rationale: String(localized: "centralFiles.rationale.noteFrom",
                                  defaultValue: "The dateline names a foreign legation in Washington, so this is a note from that mission."))]
        }

        // The same from elsewhere: New York, its summer address, a hotel (#2316). In its own chapter, a paper whose
        // header names no addressee is left to the next rule: a memorandum (frus1894app1/d737), or one the legation
        // passed on (frus1865p2/d289).
        if isForeignLegations, !legationChapter || addressee(inHeader: header) != nil {
            return [CentralFilesClassification(
                category: .notesFrom, geoKeys: geoKeys, confidence: .high,
                // The owner chose this sentence (answer 736).
                rationale: String(localized: "centralFiles.rationale.noteFromNamedLegation",
                                  defaultValue: "The dateline names a foreign legation or embassy, so this is a note from that mission."))]
        }

        // In a foreign-legation chapter (1.3), any other letter from Washington or from a legation
        // is a note FROM it — most of Lord Lyons's notes are datelined "Washington, <date>" and
        // nothing more — and so is its envoy's to the Secretary while he was away (#2316). Anything
        // else refuses: the despatch fallback below would name a U.S. mission in the legation's
        // country, which the chapter does not say.
        if legationChapter {
            // A letter from the President to a sovereign passes through the legation but is neither
            // note; it is filed with the ceremonial letters, which the index does not carry.
            guard !presidentialSender(inHeader: headerL),
                  dl.contains("washington") || containsAny(dl, ["legation", "embassy"])
                    || isEnvoyAwayFromWashington(header: header, dateline: dateline) else { return [] }
            return [CentralFilesClassification(
                category: .notesFrom, geoKeys: geoKeys, confidence: .medium,
                rationale: String(localized: "centralFiles.rationale.legationNoteFrom",
                                  defaultValue: "FRUS prints this in its correspondence with the foreign legation in Washington, and the Department of State didn’t write it, so it’s a note from the legation."))]
        }

        // Fallback: datelined abroad. The dateline frequently gives only the city (e.g. "Paris,
        // December 11, 1863.") without spelling out "Legation of the United States". In these
        // country-arranged volumes such documents are overwhelmingly despatches from the U.S. mission
        // (or enclosures filmed with them), so resolve to the country's despatch series. A dateline
        // that names no place, or one in the United States, isn't abroad (#2316).
        if place(inDateline: dateline, header: header) == .abroad {
            // One minister served two or three of the Central American states, so there the town says whose rolls they are: Mr. Merry's
            // from San Salvador, in the chapter on Guatemala and Honduras (frus1906p1/d676), are Nicaragua's, Costa Rica's and
            // El Salvador's. Minister Thompson's from Mexico (frus1906p1/d680) is on none of theirs.
            let keys = geoKeys.contains("central america") ? centralAmericanKeys(inDateline: dateline) ?? geoKeys : geoKeys
            guard !keys.isEmpty else { return [] }
            return [CentralFilesClassification(
                category: .despatches, geoKeys: keys, confidence: .medium,
                rationale: String(localized: "centralFiles.rationale.despatchAbroad",
                                  defaultValue: "The dateline is abroad, so this is likely a despatch from the U.S. mission, or an enclosure filed with one."))]
        }

        return []
    }

    /// Extracts the consular post city key from a dateline, normalized to match the index.
    ///
    /// Handles `Consulate[-General][, of the United States], {City}, {date}` (city is the
    /// comma-segment that isn't the consulate phrase / "United States" / "American") and the
    /// `Consulate … at {City}` form. Returns `nil` when no city can be isolated.
    static func consularPostKey(fromDateline dateline: String) -> String? {
        // Drop the trailing date so its month/place tokens don't masquerade as the city.
        let preDate: String
        if let r = dateline.range(of: #"[A-Za-z]+\.?\s+\d{1,2}\s*,?\s*\d{4}"#, options: .regularExpression) {
            preDate = String(dateline[..<r.lowerBound])
        } else {
            preDate = dateline
        }
        let segments = preDate.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        // 1. A standalone city segment (not the office phrase).
        for seg in segments {
            let low = seg.lowercased()
            if low.contains("consul") || low.contains("united states") || low.contains("american")
                || low.contains("legation") || low.contains("embassy") { continue }
            let key = GeoKeyNormalizer.canonicalize(seg)
            if !key.isEmpty { return key }
        }
        // 2. The "Consulate … at {City}" form.
        for seg in segments where seg.lowercased().contains("consul") {
            if let r = seg.range(of: #"\bat\s+"#, options: [.regularExpression, .caseInsensitive]) {
                let key = GeoKeyNormalizer.canonicalize(String(seg[r.upperBound...]))
                if !key.isEmpty { return key }
            }
        }
        return nil
    }

    /// Whether a lowercased dateline names a FOREIGN consulate in the United States (W-8).
    ///
    /// Two conservative cues, both measured against real dateline forms:
    /// - `consulate[-general] of {X}` where `{X}` is not the United States
    ///   ("Consulate-General of Spain, New York").
    /// - `{demonym} consulate` where the demonym is not American/U.S.
    ///   ("Spanish Consulate-General, Washington").
    /// A bare "Consulate-General, Havana" carries neither cue and stays on the
    /// U.S.-consulate-abroad path — exactly the pre-W-8 behavior.
    static func isForeignConsulateDateline(_ dl: String) -> Bool {
        guard dl.contains("consul") else { return false }
        // Any U.S. marker anywhere in the dateline means a U.S. consulate abroad — checked
        // FIRST, so no per-cue word list has to enumerate the ways "United States" tokenizes
        // ("United States Consulate" would otherwise read demonym "states").
        if dl.contains("united states") || dl.contains("american")
            || dl.contains("u.s.") || dl.contains("u. s.") {
            return false
        }
        // "Consulate[-General] of {X}" — with U.S. markers excluded above, any named X is
        // a foreign state ("Consulate-General of Spain, New York").
        if dl.range(of: #"consulate(?:[- ]general)?\s+of\s+\w"#,
                    options: .regularExpression) != nil {
            return true
        }
        // "{Demonym} Consulate" — a word directly before "consulate" that is not an
        // article ("Spanish Consulate-General, Washington"). A bare "Consulate-General,
        // Havana" has no preceding word and stays on the U.S.-consulate path.
        if let r = dl.range(of: #"(\w+)\s+consulate"#, options: .regularExpression) {
            let demonym = String(dl[r]).components(separatedBy: " ").first ?? ""
            return demonym != "the"
        }
        return false
    }

    /// Whether a lowercased header addresses a DOMESTIC cabinet office (W-8 remainder) —
    /// the office phrase must appear AFTER the header's " to " (the addressee half);
    /// before it, the office is the sender, which is the Letters Received direction.
    static func domesticAddressee(inHeader headerL: String) -> Bool {
        guard let toRange = headerL.range(of: " to ") else { return false }
        let addressee = String(headerL[toRange.upperBound...])
        return containsAny(addressee, ["secretary of war", "secretary of the navy",
                                       "secretary of the treasury",
                                       "secretary of the interior",
                                       "secretary of agriculture", "secretary of commerce",
                                       "attorney general", "attorney-general",
                                       "postmaster general", "postmaster-general"])
    }

    /// Whether a lower-cased header's SENDER — the part before ` to ` — is the Secretary of State, by
    /// office or by the surname of a Secretary or acting Secretary of 1861–1905 (1.3). Read only in a
    /// foreign-legation chapter: elsewhere the same surnames sign despatches home (`Mr. Foster to
    /// Mr. Fish`, from Mexico). `Secretary of State for …` is a foreign minister's style and is refused.
    static func secretaryOfStateSender(inHeader headerL: String) -> Bool {
        guard let toRange = headerL.range(of: " to ") else { return false }
        return headerL[..<toRange.lowerBound].range(of: #"\b(?:"# + secretaryOfStatePattern + #")\b"#,
                                                    options: .regularExpression) != nil
    }

    /// Whether a letter is the Department's: its dateline is the Department's own, or the Secretary of State signs it (1.3, 1.5).
    ///
    /// - Parameters:
    ///   - headerL: The letter's header, lower-cased.
    ///   - dateline: Its dateline.
    ///   - inLegationChapter: Whether it's printed in a foreign legation's chapter, where any Secretary's surname is his.
    static func isFromTheDepartment(header headerL: String, dateline: String, inLegationChapter: Bool) -> Bool {
        isUSDepartmentDateline(dateline.lowercased()) || (inLegationChapter && secretaryOfStateSender(inHeader: headerL))
            || sittingSecretarySender(inHeader: headerL, dateline: dateline)
    }

    /// Whether a lower-cased header's ADDRESSEE — the part after ` to ` — is the Secretary of State, named as
    /// ``secretaryOfStateSender(inHeader:)`` reads him, or his Department (#2316): a letter to it, and so a despatch or
    /// a note, rather than one that a despatch enclosed.
    static func secretaryOfStateAddressee(inHeader headerL: String) -> Bool {
        guard let toRange = headerL.range(of: " to ") else { return false }
        return headerL[toRange.upperBound...].range(
            of: #"\b(?:department of state|"# + secretaryOfStatePattern + #")\b"#, options: .regularExpression) != nil
    }

    /// The Secretary of State as a lower-cased header names him: the office, or the surname of a Secretary or
    /// acting Secretary of 1861–1905 after `Mr.`, which frus1867p2 prints `Mr,` in five headers.
    private static let secretaryOfStatePattern =
        #"secretary of state(?! for)|mr[.,]? (?:[a-z]\. ?)*(?:seward|fish|evarts|blaine|frelinghuysen|bayard|foster|gresham|olney|sherman|day|hay|root|hunter|adee|wharton|uhl)"#

    /// Whether a lower-cased dateline is the U.S. Department of State's own (1.5, the 2026-09-28
    /// audit, folded into #1514).
    ///
    /// The cue was `contains("department of state")`, wrong both ways. Measured over the first
    /// `<dateline>` of the 46,710 document divisions in the 81 manifest volumes whose span opens
    /// before 1906 — a regex census of the TEI the classifier reads, not of its output, joining a
    /// dateline's pieces as the index stores it (`PrintedText`). A few of those documents are dated
    /// 1906 or later, outside the classifier's year gate; they are counted where they fall, and the
    /// gate is named where it matters.
    /// - **41 name a department of state that is not the U.S. one**, and the cue read each as the
    ///   Department's outbound letter: the Confederate department at Richmond (12,
    ///   `isConfederateDateline`); a foreign ministry styled `Department of State for Foreign
    ///   Affairs` or `… and (of) Foreign Relations` (21, read by the style alone: Paraguay's at Luque
    ///   and Asunción 11, Portugal's with no place 7, Mexico's at the City of Mexico 2, Haiti's at Port
    ///   au Prince 1); and a foreign department datelined at its own capital with no style (8, read by
    ///   the place, `foreignDepartmentPlaces`: Spain's, at the Palace or its `Bureau of Political
    ///   Affairs, Madrid`, 7, and Liberia's at Monrovia). A foreign ministry's letter now takes the
    ///   despatch fallback, as an enclosure filed with the U.S. mission's despatch, which is what the
    ///   fallback says it is; a Confederate letter takes none.
    /// - **3 print a foreign capital after the Department and are U.S. letters.** Two are
    ///   Frelinghuysen's instructions to the minister in Mexico, `Department of State, Mexico`
    ///   (frus1884/d254, d262), so `mexico` is no foreign department's place and they read as the
    ///   Department's; the third is the minister's despatch from Peking, `Department of State, Peking,
    ///   … (Received December 5.)` (Denby to Bayard, frus1885/d119), which `peking` sends to the
    ///   despatch fallback — the right series, though not because a foreign department wrote it.
    /// - **37 are the U.S. Department's, spelt otherwise** (33 inside the year gate). The cue read
    ///   five: `State Department` (frus1866p1/d66, frus1886/d244, frus1894app1/d638) and `Dapartment
    ///   of State` (frus1885/d310, frus1905/d321). `usDepartmentNamePattern` reads the rest, misprints
    ///   of four kinds: `of` misread (`Department op State` ×7, `oe` ×2, `or`, `in`), letters dropped
    ///   (`Deparment` ×3, `Depatment`, `Sate`, `Stat Washington`), letters added or misread
    ///   (`Department of Stats` ×4, `Departmeint`, `Departmrnt`, `Departmentl`, `Departmment`,
    ///   `Departmemt`, `Stpte`), and stray punctuation (`Department.of`, `Department, of` ×2, `of.
    ///   State`, `of’State`). A sitting Secretary signed 23 of the 28 inside the gate, and
    ///   `sittingSecretarySender` read those; the legation-chapter sender rule reads one more, Adee
    ///   to Sir Julian Pauncefote in the British-embassy chapter (frus1893/d338). No rule read the
    ///   other four, all U.S. letters, which the spelling alone now decides: Hunter to Biddle
    ///   (frus1872p1/d411), Adee to Pauncefote among the Samoan papers (frus1894app1/d591), Hill to
    ///   Beaupré (frus1902/d267) and the Secretary to the German chargé (frus1905/d687). Of the five
    ///   the old cue read, only `Dapartment` at frus1905/d321 was decided by its spelling alone in its
    ///   own chapter; the sender rules read the other four.
    static func isUSDepartmentDateline(_ dl: String) -> Bool {
        guard dl.range(of: usDepartmentNamePattern, options: .regularExpression) != nil
        else { return false }
        if isConfederateDateline(dl) { return false }
        if dl.range(of: #"department of states?\s*,?\s*(?:for|and)\s+(?:of\s+)?foreign"#,
                    options: .regularExpression) != nil { return false }
        return !containsAny(dl, foreignDepartmentPlaces)
    }

    /// The Department's name as the pre-1906 datelines print it, misprints included (see
    /// `isUSDepartmentDateline`): a word opening `dep` or `dap` with an `m` in its next six letters,
    /// then `of` or a misreading of it between up to three spaces or stops, then `stat` (which opens
    /// `State`, `Stats` and `Stat Washington`), `Sate` or `Stpte` — or `State Department`. Measured
    /// over the census, it reads no dateline that is not a department of state.
    private static let usDepartmentNamePattern =
        #"\bd[ae]p[a-z]{0,4}m[a-z]{0,4}[\s.,’']{1,3}(?:o[a-z]|in)[\s.,’']{1,3}s(?:tat|ate\b|tpte\b)|\bstate department\b"#

    /// Where a foreign department of state with no `… Foreign Affairs/Relations` style datelines its
    /// letters, as the census in `isUSDepartmentDateline` found them: Spain's Palace and its bureau
    /// at Madrid, Liberia's Monrovia — and Peking, where the one such dateline is the U.S.
    /// minister's despatch, which the despatch fallback places. Paraguay's, Mexico's and Haiti's
    /// ministries print the style, which reads them wherever they wrote.
    private static let foreignDepartmentPlaces = ["palace", "madrid", "peking", "monrovia"]

    /// Whether a lower-cased dateline is the Confederate States' department of state at Richmond
    /// (frus1863p1/d35–d46, frus1872p2v2/d20) — not the Department's, and not a letter from abroad.
    static func isConfederateDateline(_ dl: String) -> Bool {
        dl.contains("richmond") || dl.contains("confederate states")
    }

    /// The Secretaries of State of 1860–1909 and their tenures, from the Office of the Historian's
    /// list of principal officers — the dates a header's surname is checked against.
    private static let secretaryTenures: [(surname: String, from: String, through: String)] = [
        ("black", "1860-12-17", "1861-03-05"),
        ("seward", "1861-03-05", "1869-03-04"),
        ("washburne", "1869-03-05", "1869-03-16"),
        ("fish", "1869-03-17", "1877-03-12"),
        ("evarts", "1877-03-12", "1881-03-07"),
        ("blaine", "1881-03-07", "1881-12-19"),
        ("frelinghuysen", "1881-12-19", "1885-03-06"),
        ("bayard", "1885-03-07", "1889-03-06"),
        ("blaine", "1889-03-07", "1892-06-04"),
        ("foster", "1892-06-29", "1893-02-23"),
        ("gresham", "1893-03-07", "1895-05-28"),
        ("olney", "1895-06-10", "1897-03-05"),
        ("sherman", "1897-03-06", "1898-04-27"),
        ("day", "1898-04-28", "1898-09-16"),
        ("hay", "1898-09-30", "1905-07-01"),
        ("root", "1905-07-19", "1909-01-27"),
    ]

    /// Whether a lower-cased header's SENDER is the Secretary of State SITTING on the dateline's date
    /// (1.5) — so his letter is the Department's from wherever he wrote it: `Mr. Seward to Sir F.
    /// Bruce, Auburn, July 27, 1867` (frus1867p1/d214), `Mr. Blaine to Mr. Edwardes, Bar Harbor`
    /// (frus1890/d256), `Mr. Olney to Mr. Dupuy de Lôme, Falmouth` (frus1895p2/d381), `Mr. Bayard to
    /// Señor Flores, Wilmington, Del.` (frus1886/d139). The despatch fallback read each as a letter
    /// from the U.S. mission abroad.
    ///
    /// The date is what makes this safe outside a legation chapter, where `secretaryOfStateSender`
    /// alone is not: the same surnames sign despatches home when they are NOT Secretary — Bayard and
    /// Hay as ambassadors in London (frus1894app1, frus1897/d290), George F. Seward from Hong Kong
    /// (frus1876/d33), Foster from Mexico in the 1870s. A dateline with no date decides nothing.
    ///
    /// And the sender is the bare surname after `Mr.`: initials name someone else. In the census
    /// `isUSDepartmentDateline` describes, 109 headers carry initials before a Secretary's surname
    /// inside his term, and none is his — 105 are Frederick W. Seward's, the Assistant Secretary,
    /// whose datelines name the Department anyway, and 4 are George F. Seward's, the consul general
    /// at Shanghai, writing in his uncle's term (frus1866p1/d376, frus1867p1/d395–d397).
    static func sittingSecretarySender(inHeader headerL: String, dateline: String) -> Bool {
        guard let toRange = headerL.range(of: " to "),
              let dateISO = datelineDateISO(from: dateline) else { return false }
        let sender = String(headerL[..<toRange.lowerBound])
        return secretaryTenures.contains { tenure in
            dateISO >= tenure.from && dateISO <= tenure.through
                && sender.range(of: #"\bmr\.? "# + tenure.surname + #"\b"#,
                                options: .regularExpression) != nil
        }
    }

    /// Whether a lower-cased header's SENDER is the President (`The President to King Humbert .`,
    /// `No. 495. The President of the United States to the President of Mexico .`) (1.3).
    static func presidentialSender(inHeader headerL: String) -> Bool {
        guard let toRange = headerL.range(of: " to ") else { return false }
        return headerL[..<toRange.lowerBound].range(
            of: #"^\s*(?:no\. ?\d+\. )?the president\b"#, options: .regularExpression) != nil
    }

    private static func containsAny(_ haystack: String, _ needles: [String]) -> Bool {
        needles.contains { haystack.contains($0) }
    }

    // MARK: - Dateline date

    /// `Month D, YYYY`: a month's name, the day, and a year that no ASCII letter follows.
    private static let monthDayYear = try? NSRegularExpression(
        pattern: #"([A-Za-z]+)\.?\s+(\d{1,2})\s*,?\s*(\d{4})(?![A-Za-z])"#)

    /// `D Month YYYY`, the day-first form (`15 December, 1918`, `27 December 1946`). The day follows no
    /// digit, so a serial's last two digits are never read as one.
    private static let dayMonthYear = try? NSRegularExpression(
        pattern: #"(?<!\d)(\d{1,2})\s+([A-Za-z]+)\.?\s*,?\s*(\d{4})(?![A-Za-z])"#)

    /// `Month, D, YYYY`, with a comma where the month's full stop would be (`February, 23, 1864`), read only where neither form above
    /// is found (row L187).
    private static let monthCommaDayYear = try? NSRegularExpression(
        pattern: #"([A-Za-z]+),\s+(\d{1,2})\s*,?\s*(\d{4})(?![A-Za-z])"#)

    /// The editors' correction printed straight after the year: the whole year (`1940 [1941]`, `1944[1945]`), or its last figure
    /// alone (`1861 [2.]`, `1895 [6]`, row L187).
    private static let bracketedYear = try? NSRegularExpression(pattern: #"\s*\[(?:(\d{4})|(\d)\.?)\]"#)

    /// The years a dateline's date may name: FRUS prints colonial charters from 1628 and nothing later
    /// than the loose scan reads, so a misprint (`April 5, 1291`, `January 28, 7928`) names none.
    static let datelineYears = 1600...2029

    /// Parses the document date from a dateline (`…, February 3, 1900.`) to ISO: the sent date, which
    /// is the first date the dateline prints, month first or day first. A `[Received …]` clause after it
    /// is passed over, and so is a time group printed where the year should be (`October 22, 1515Z.`).
    ///
    /// Four rules, each measured over the 301,070 datelines the index stores for the 553 catalogue
    /// volumes (#1975):
    /// - **The year ends before an ASCII letter.** Three datelines print a Zulu time with no year, and
    ///   read 1515, 1412 and 1725. A word boundary would also refuse `November 30, 18811.` (a digit
    ///   glued to the year) and `September 4, 1963è8 p.m.` (a garbled dash), which read right.
    /// - **A day-first date is a date.** The month-first pattern alone passed over `Paris, 15 December,
    ///   1918.` and took the received date after it, `January 7, 1919`; 4,058 datelines gain their day
    ///   (2 of them before 1906) and 3 change year.
    /// - **The editors' bracketed year is the year**, in 32 datelines: `January 11, 1940 [1941]` is 1941.
    ///   In 21 the TEI's own date agrees with the editors; in 11 it follows the original's slip. Three more print the last
    ///   figure alone (row L187): Lyons's note on Prince Albert's death, `January 4, 1861 [2.]` (frus1862/d198), and two of
    ///   Bayard's despatches of January 1896 (frus1895p1/d544, d545), whose rolls were those of the year before.
    /// - **The year is within ``datelineYears``**, so the three misprints name no date.
    ///
    /// Of each form, the first match is read, and only when its word is a month, as the month-first
    /// pattern always was; of the two, the earlier is the sent date. Where neither is there, a date with a comma after its month is
    /// (`Sept, 12, 1874`, row L187): 96 of the 301,070 datelines gain their day, 94 of them the day the Office gives the document,
    /// and none loses or changes one.
    static func datelineDateISO(from dateline: String) -> String? {
        let ns = dateline as NSString
        let whole = NSRange(location: 0, length: ns.length)
        var date: (start: Int, end: Int, year: Int, month: Int, day: Int)?
        if let m = monthDayYear?.firstMatch(in: dateline, range: whole),
           let month = HistoricalMonth.number(ns.substring(with: m.range(at: 1))),
           let day = Int(ns.substring(with: m.range(at: 2))),
           let year = Int(ns.substring(with: m.range(at: 3))) {
            date = (m.range.location, NSMaxRange(m.range), year, month, day)
        }
        if let m = dayMonthYear?.firstMatch(in: dateline, range: whole), m.range.location < (date?.start ?? .max),
           let month = HistoricalMonth.number(ns.substring(with: m.range(at: 2))),
           let day = Int(ns.substring(with: m.range(at: 1))),
           let year = Int(ns.substring(with: m.range(at: 3))) {
            date = (m.range.location, NSMaxRange(m.range), year, month, day)
        }
        if date == nil, let m = monthCommaDayYear?.firstMatch(in: dateline, range: whole),
           let month = HistoricalMonth.number(ns.substring(with: m.range(at: 1))),
           let day = Int(ns.substring(with: m.range(at: 2))),
           let year = Int(ns.substring(with: m.range(at: 3))) {
            date = (m.range.location, NSMaxRange(m.range), year, month, day)
        }
        guard var sent = date else { return nil }
        if let b = bracketedYear?.firstMatch(in: dateline, options: .anchored,
                                             range: NSRange(location: sent.end, length: ns.length - sent.end)) {
            let year = b.range(at: 1)
            let editors = year.location != NSNotFound ? Int(ns.substring(with: year))
                : Int(ns.substring(with: b.range(at: 2))).map { sent.year / 10 * 10 + $0 }
            if let editors, datelineYears.contains(editors) { sent.year = editors }
        }
        guard datelineYears.contains(sent.year) else { return nil }
        return String(format: "%04d-%02d-%02d", sent.year, sent.month, min(max(sent.day, 1), 31))
    }

    // MARK: - Section path

    /// The chain of section titles from the volume root down to the section that
    /// **directly** contains `documentId` — e.g. `["Correspondence.", "Great Britain.",
    /// "Correspondence respecting the capture of the Saxon…"]`.
    ///
    /// Pre-1906 "Papers Relating to Foreign Affairs" volumes nest the country (e.g.
    /// "Great Britain.") as a chapter with subject subchapters beneath it — and the
    /// documents live in those subchapters — so the country is rarely the top-level
    /// section. Callers try each title in the returned chain to find the one that resolves
    /// to a country series, rather than assuming a single "chapter country".
    ///
    /// Returns `[]` when the document isn't found in the structure.
    static func documentSectionPath(in structure: VolumeStructure, documentId: String) -> [String] {
        func search(_ sections: [VolumeSection], _ ancestors: [String]) -> [String]? {
            for section in sections {
                let chain = ancestors + [section.title]
                if section.documentIds.contains(documentId) { return chain }
                if let hit = search(section.subsections, chain) { return hit }
            }
            return nil
        }
        return search(structure.sections, []) ?? []
    }
}

// MARK: - Document year

extension CentralFilesClassifier {

    /// The year of a dateline: the strict parse (`datelineDateISO(from:)`) first, then a loose
    /// 18xx–2029 scan.
    ///
    /// The one rule Source Explorer reads a document's year by (#1975): `DocumentView.extractYear(from:)`
    /// and `MacDocumentView.extractYear(from:)` forward to it, the Research rail calls it, and
    /// `SourceExplorerDocumentContext.hydrate` reads it, where each kept a copy of its own and the
    /// rail's read the loose scan alone. It lives here rather than on a view because a SwiftUI view's
    /// static is main-actor isolated, while `evaluate`, which reads it, is not. The strict parse wins so
    /// a stray 4-digit token (a telegram number) cannot hijack the year; the loose scan catches
    /// bare-year datelines.
    static func documentYear(fromDateline dateline: String?) -> Int? {
        guard let dl = dateline else { return nil }
        if let iso = datelineDateISO(from: dl), let year = Int(iso.prefix(4)) {
            return year
        }
        let pattern = #"\b(1[89][0-9]{2}|20[0-2][0-9])\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: dl, range: NSRange(dl.startIndex..., in: dl)),
              let range = Range(match.range(at: 1), in: dl)
        else { return nil }
        return Int(dl[range])
    }
}

// MARK: - CentralFilesAddressee (1.4)

/// Who a Department letter's printed header says it went to, as the addressee rule reads it.
///
/// **The style is not a nationality.** `Mr.` is how FRUS styles the U.S. minister and, just as often,
/// a foreign minister in Washington (`Mr. Romero`, Mexico's, heads 137 documents). The grammar only
/// sorts headers into the ones a register match may decide and the ones it may not; the decision is
/// `ChiefsOfMissionRoster.decide`'s, and a foreign title refuses outright.
struct CentralFilesAddressee: Sendable, Equatable {

    /// How the addressee is styled.
    enum Style: Sendable, Equatable {
        /// A style the Department uses for its own officers (`Mr.`, `General`, `Minister`).
        case usStyle
        /// A foreign title (`Lord`, `Baron`, `Señor`, `M.`), or a `Bey`/`Pasha`/`Effendi`/`Khan` name.
        case foreign
        /// No honorific at all (`Mavroyeni Bey` aside, a bare name).
        case none
        /// A description rather than a name (`the Japanese Minister`). `foreignEnvoy` is `true` when it
        /// names a foreign minister, legation or government, and never for a United States or
        /// American one (`the United States ambassadors at London`).
        case descriptive(foreignEnvoy: Bool)
        /// More than one addressee (`Messrs. …`, `Mr. A and Mr. B`).
        case multiple
    }

    /// How the addressee is styled.
    let style: Style
    /// The addressee's name, folded to lower-case letters, with initials and `Jr.`/`Sr.` removed
    /// (`Mr. De Long` → `["de", "long"]`). Empty for a descriptive or multiple addressee.
    let names: [String]
    /// Whether the SENDER — the part before " to " — carries a foreign title (`Señor Benitez`).
    /// `M.` is excepted, being the scans' OCR of `Mr.` (`M. Seward`).
    let senderIsForeign: Bool
}

extension CentralFilesClassifier {

    /// Honorifics the Department uses for its own officers. Measured over the two-reel set; the
    /// undotted forms are how OCR and FRUS's own typesetting print them.
    static let usStyleHonorifics: Set<String> = [
        "mr", "mr.", "mrs", "mrs.", "hon", "hon.", "honorable", "general", "gen", "gen.",
        "colonel", "col", "col.", "judge", "governor", "ex-governor", "dr", "dr.", "doctor",
        "admiral", "commodore", "captain", "capt", "capt.", "major", "lieutenant", "lieut",
        "lieut.", "commander", "professor", "senator", "minister", "ambassador", "chargé", "charge",
    ]

    /// Foreign titles. A missing entry turns straight into a false "Likely", so each is tested.
    static let foreignHonorifics: Set<String> = [
        "sir", "lord", "lady", "baron", "baroness", "count", "count.", "countess", "viscount", "vicomte",
        "marquis", "marquis.", "marquess", "duke", "prince", "princess", "chevalier", "señor", "senor",
        "señores", "senhor", "señhor", "signor", "signore", "señora", "m.", "mm.", "mons.", "monsieur",
        "herr", "don", "dom", "doña", "cardinal", "jonkheer", "ritter", "comte", "monseigneur",
        "excellency", "his",
    ]

    /// Name suffixes that mark a foreign envoy wherever they appear (`Mavroyeni Bey`, `Tevfik Pasha`).
    static let foreignNameSuffixes: Set<String> = ["bey", "pasha", "effendi", "khan"]

    /// OCR forms of `Mr.` measured in the two-reel set (`Mr` 9, `Air.` 1). The third, `Mr,` (1), never
    /// reaches this table: the addressee is cut at its first comma, so `addressee(inHeader:)` reads a
    /// leading `Mr, ` as `Mr. ` before it cuts.
    static let ocrMisterForms: Set<String> = ["air.", "mr"]

    /// Reads the addressee (and whether the sender is foreign) from a document header, or `nil` when
    /// the header names no addressee (no ` to `: `[Untitled]`, memoranda, circulars).
    ///
    /// The grammar, in order: strip a leading `No. N.` serial; split at the first ` to `; read a leading
    /// OCR `Mr,` as `Mr.`, because the next step would cut at its comma; cut the addressee at `;`, `(`,
    /// `,`, ` through ` or ` [` (`Mr. Seward to Mr. Adams; (same to Mr. Dayton …)` is Adams); `and`, `&`
    /// or a leading `Messrs.` is several people; an OCR `Air.`/`Mr` is `Mr.`; a `the …` addressee is a
    /// description; then the honorific tables. Names are folded and
    /// lose their initials and `Jr.`.
    static func addressee(inHeader header: String) -> CentralFilesAddressee? {
        guard case (let sender, var addressee)? = parties(inHeader: header) else { return nil }
        if let ocr = addressee.range(of: #"^Mr,\s+"#, options: .regularExpression) {
            addressee.replaceSubrange(ocr, with: "Mr. ")
        }
        if let cut = addressee.range(of: #"\s*[;(,]|\s+through\s+|\s+\["#, options: .regularExpression) {
            addressee = String(addressee[..<cut.lowerBound])
        }
        addressee = addressee.trimmingCharacters(in: CharacterSet(charactersIn: " .:"))
        let senderIsForeign = sender.split(separator: " ").first
            .map { isForeignHonorific(String($0), exceptingOCRMister: true) } ?? false

        var tokens = addressee.split(separator: " ").map(String.init)
        guard let first = tokens.first else {
            return CentralFilesAddressee(style: .none, names: [], senderIsForeign: senderIsForeign)
        }
        let lowered = addressee.lowercased()
        let bareTokens = tokens.map { $0.lowercased().trimmingCharacters(in: .punctuationCharacters) }
        if bareTokens.contains("and") || addressee.contains("&")
            || lowered.hasPrefix("messrs") || lowered.hasPrefix("señores") || lowered.hasPrefix("senores") {
            return CentralFilesAddressee(style: .multiple, names: [], senderIsForeign: senderIsForeign)
        }
        if ocrMisterForms.contains(first.lowercased()) { tokens[0] = "Mr." }
        let head = normalizedToken(tokens[0])

        if head == "the" {
            let excludesUnitedStates = lowered.range(
                of: #"^the (?:united states|american|u\. ?s\.)\b"#, options: .regularExpression) != nil
            let namesEnvoy = lowered.range(
                of: #"^the (?:[\p{L}’'-]+ )+(?:minister|ambassador|chargé|charge|legation|embassy|envoy|consul|government|secretary)"#,
                options: .regularExpression) != nil
            let titled = tokens.count > 1 && isForeignHonorific(tokens[1], exceptingOCRMister: false)
            return CentralFilesAddressee(style: .descriptive(foreignEnvoy: !excludesUnitedStates && (namesEnvoy || titled)),
                                         names: [], senderIsForeign: senderIsForeign)
        }

        var style: CentralFilesAddressee.Style
        var rest: [String]
        if isForeignHonorific(tokens[0], exceptingOCRMister: false) {
            style = .foreign
            rest = Array(tokens.dropFirst())
        } else if usStyleHonorifics.contains(head) {
            style = .usStyle
            rest = Array(tokens.dropFirst())
        } else {
            style = .none
            rest = tokens
        }
        if rest.contains(where: { foreignNameSuffixes.contains(foldName($0)) }) { style = .foreign }
        let names = rest
            .filter { $0.range(of: #"^[A-Z]\.?$"#, options: .regularExpression) == nil }
            .filter { !["jr", "sr", "jun", "junior"].contains(foldName($0)) }
            .flatMap { foldName($0).split(separator: " ").map(String.init) }
        return CentralFilesAddressee(style: style, names: names, senderIsForeign: senderIsForeign)
    }

    /// Reads the sender from a document header as ``addressee(inHeader:)`` reads the addressee, or `nil` when the
    /// header names no addressee and so doesn't say which part is the sender (#2316).
    static func sender(inHeader header: String) -> CentralFilesAddressee? {
        parties(inHeader: header).flatMap { addressee(inHeader: "The Secretary of State to \($0.sender)") }
    }

    /// A header's two sides, split at the first ` to `, less its whitespace runs and leading serial.
    static func parties(inHeader header: String) -> (sender: String, addressee: String)? {
        var h = header.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if let r = h.range(of: #"^\[?No\.?\s*[\dIVXL]+[½a-z]?\s*\.?\]?\s*"#, options: .regularExpression) {
            h = String(h[r.upperBound...])
        }
        guard let toRange = h.range(of: " to ") else { return nil }
        return (String(h[..<toRange.lowerBound]), String(h[toRange.upperBound...]))
    }

    /// Whether a token is a foreign title, with or without its trailing dot. `M.` and `MM.` count only
    /// in their dotted form, and `exceptingOCRMister` drops `M.` altogether — the sender check's
    /// exception, because `M. Seward` is an OCR'd `Mr. Seward`.
    static func isForeignHonorific(_ token: String, exceptingOCRMister: Bool) -> Bool {
        let t = normalizedToken(token)
        if exceptingOCRMister, t == "m." { return false }
        if foreignHonorifics.contains(t) { return true }
        let undotted = t.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return foreignHonorifics.contains { $0 != "m." && $0 != "mm." && $0.trimmingCharacters(in: CharacterSet(charactersIn: ".")) == undotted }
    }

    /// A token lower-cased and composed, so a decomposed `é` from the text layer matches the table.
    private static func normalizedToken(_ token: String) -> String {
        token.precomposedStringWithCanonicalMapping.lowercased()
    }

    /// A name folded for matching: diacritics and case removed, apostrophes dropped, a hyphen and any
    /// other non-letter read as a space (`D’Avezac` → `davezac`, `Pérez-Gómez` → `perez gomez`).
    static func foldName(_ raw: String) -> String {
        let folded = raw.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .lowercased()
            .replacingOccurrences(of: "’", with: "")
            .replacingOccurrences(of: "'", with: "")
        let letters: ClosedRange<Character> = "a"..."z"
        let spaced = String(folded.map { letters.contains($0) ? $0 : " " })
        return spaced.split(separator: " ").joined(separator: " ")
    }
}

// MARK: - ChiefsOfMissionRoster (1.4)

/// The U.S. chiefs of mission the Office of the Historian's register records for 1861–1906, keyed by
/// the chapter geo keys the classifier emits — the one fact that tells a Department letter to the U.S.
/// minister (an instruction) from one to a foreign minister in Washington (a note).
///
/// Built from `POCOMIndex.chiefs(territoryId:)` and nothing else. A territory id's keys are
/// `GeoKeyNormalizer.keys(from:)` of its words, plus `territoryKeyOverrides` for the places FRUS
/// names by a historical title the normalizer does not reach from POCOM's modern id.
public struct ChiefsOfMissionRoster: Sendable {

    /// Chapter geo key → the chiefs whose territory reaches it, in territory then register order.
    let chiefsByGeoKey: [String: [POCOMChiefOfMission]]

    /// Days after the register's last day that a letter still reaches a chief (owner decision D6).
    ///
    /// Measured: 0 → 90 days adds 26 decisions, every one the same chief shortly after the recorded end
    /// (Seward to Dayton three days after Dayton died at post). None is granted BEFORE the first day:
    /// the 19 that would add are mostly letters to Bigelow while he headed the Paris legation before
    /// his appointment, and the register does not make him its chief then.
    ///
    /// **The bundled table is cut to this.** The generator admits rows whose last day falls up to 90 days
    /// before 1861 (`POCOMIndexBuilder.chiefsWindowEarliestLastDay`, `1860-10-03`), so a letter of early
    /// 1861 still sees every chief it could reach and the rule's one-person count is complete. Raising
    /// this past 90 needs a regeneration with a wider window; `POCOMIndexTests` pins the pair.
    static let graceDaysAfterLastDay = 90

    /// Territory ids FRUS names by a different chapter title (the plan's measured list). Without
    /// these, 202 decisions are lost. Prussia has the ministers to Germany of before the Empire alone (``germanEmpireBegan``).
    static let territoryKeyOverrides: [String: [String]] = [
        "holy-see": ["papal states"],
        "iran": ["persia"],
        "thailand": ["siam"],
        "guatemala": ["central america"],
        "costa-rica": ["central america"],
        "honduras": ["central america"],
        "nicaragua": ["central america"],
        "el-salvador": ["central america"],
    ]

    /// The day the German Empire began, January 18, 1871. The register has every minister at Berlin under Germany, and those appointed
    /// before that day were ministers to Prussia. Only they are looked for in a chapter on Prussia (row L214).
    static let germanEmpireBegan = "1871-01-18"

    /// A roster with nobody in it: the rule decides nothing.
    public static let empty = ChiefsOfMissionRoster(chiefsByTerritory: [:])

    /// Keys a set of chiefs, grouped by POCOM territory id, under the chapter geo keys.
    init(chiefsByTerritory: [String: [POCOMChiefOfMission]]) {
        var byKey: [String: [POCOMChiefOfMission]] = [:]
        for territoryId in chiefsByTerritory.keys.sorted() {
            let chiefs = chiefsByTerritory[territoryId] ?? []
            for key in Self.geoKeys(forTerritoryId: territoryId) {
                byKey[key, default: []].append(contentsOf: chiefs)
            }
            if territoryId == "germany" {
                byKey["prussia", default: []] += chiefs.filter { $0.firstDayISO < Self.germanEmpireBegan }
            }
        }
        chiefsByGeoKey = byKey
    }

    /// The roster a POCOM index's `chiefs` table describes.
    public init(index: POCOMIndex?) {
        var byTerritory: [String: [POCOMChiefOfMission]] = [:]
        for territoryId in index?.chiefTerritoryIds ?? [] {
            byTerritory[territoryId] = index?.chiefs(territoryId: territoryId) ?? []
        }
        self.init(chiefsByTerritory: byTerritory)
    }

    /// The chapter geo keys a POCOM territory id reaches: its words through `GeoKeyNormalizer`, then
    /// any override (`iran` → `iran`, `persia`; `united-kingdom` → `great britain`).
    static func geoKeys(forTerritoryId territoryId: String) -> [String] {
        var keys = GeoKeyNormalizer.keys(from: territoryId.replacingOccurrences(of: "-", with: " "))
        for extra in territoryKeyOverrides[territoryId] ?? [] where !keys.contains(extra) {
            keys.append(extra)
        }
        return keys
    }

    /// The chief of mission a Department letter was written to, or `nil` when the rule cannot say.
    ///
    /// Returns a chief only when ALL of these hold:
    /// 1. the addressee is U.S.-styled and has a name;
    /// 2. the sender carries no foreign title (`M.` excepted);
    /// 3. the dateline is not a foreign ministry's `Department of State for/and Foreign …`;
    /// 4. the letter has a date (``letterDayISO(dateline:rollDates:)``): the dateline's own, or the Office
    ///    of the Historian's where the dateline misprints it, and never the index date otherwise (D7);
    /// 5. exactly ONE register person across the chapter's geo keys both matches the name and covers
    ///    the date, from their first day to `graceDaysAfterLastDay` after their last. A chief with no
    ///    last day never matches. Persons are counted, not chiefs at post: two chiefs of different
    ///    surnames during a turnover still decide, and two people sharing a surname (Thomas and
    ///    William H. Corwin, Mexico, April 1864) refuse.
    ///
    /// A missing match is not evidence of a note: the caller leaves both readings as they were.
    ///
    /// - Parameter rollDates: The days the caller looks the letter's rolls up by, or `nil` to read the
    ///   dateline alone. The rule reads only their `.corrected` case, a misprinted dateline's (#2255).
    func decide(header: String, dateline: String, geoKeys: [String],
                rollDates: CountrySeriesRollDates? = nil) -> POCOMChiefOfMission? {
        guard let names = namesOfOurs(header: header, dateline: dateline) else { return nil }
        return chief(named: names, geoKeys: geoKeys, dayISO: Self.letterDayISO(dateline: dateline, rollDates: rollDates))
    }

    /// The one chief of mission, of any country, whom a Department letter's header names on its day, and the geo key of his post; or
    /// `nil` where none or several do (row L214). ``decide(header:dateline:geoKeys:rollDates:)``'s rule, over every post.
    func decideAnywhere(header: String, dateline: String,
                        rollDates: CountrySeriesRollDates? = nil) -> (chief: POCOMChiefOfMission, geoKey: String)? {
        guard let names = namesOfOurs(header: header, dateline: dateline) else { return nil }
        let day = Self.letterDayISO(dateline: dateline, rollDates: rollDates), posts = chiefsByGeoKey.keys.sorted()
        guard chief(named: names, geoKeys: posts, dayISO: day) != nil else { return nil }
        return posts.lazy.compactMap { post in chief(named: names, geoKeys: [post], dayISO: day).map { (chief: $0, geoKey: post) } }.first
    }

    /// The addressee's names where the header can name a minister of ours: rules 1 to 3 of ``decide(header:dateline:geoKeys:rollDates:)``.
    private func namesOfOurs(header: String, dateline: String) -> [String]? {
        guard let addressee = CentralFilesClassifier.addressee(inHeader: header),
              addressee.style == .usStyle, !addressee.names.isEmpty, !addressee.senderIsForeign,
              dateline.range(of: #"department of state\s+(?:for|and)\s+foreign"#,
                             options: [.regularExpression, .caseInsensitive]) == nil else { return nil }
        return addressee.names
    }

    /// The chief of mission who wrote a letter, or `nil` when the register can't say (#2316): the sender is
    /// U.S.-styled, and names exactly one chief of the geo keys on the letter's day, as
    /// ``decide(header:dateline:geoKeys:rollDates:)`` reads an addressee's name and day.
    func author(header: String, dateline: String, geoKeys: [String],
                rollDates: CountrySeriesRollDates? = nil) -> POCOMChiefOfMission? {
        guard let sender = CentralFilesClassifier.sender(inHeader: header), sender.style == .usStyle else { return nil }
        return chief(named: sender.names, geoKeys: geoKeys,
                     dayISO: Self.letterDayISO(dateline: dateline, rollDates: rollDates))
    }

    /// The one chief of mission of the geo keys whom these folded names match on the day, or `nil` where none or
    /// several do, or there is no day.
    private func chief(named names: [String], geoKeys: [String], dayISO: String?) -> POCOMChiefOfMission? {
        guard let dayISO, let day = Self.dayNumber(iso: dayISO) else { return nil }
        var bySlug: [String: [POCOMChiefOfMission]] = [:]
        var slugOrder: [String] = []
        for key in geoKeys {
            for chief in chiefsByGeoKey[key] ?? [] where Self.covers(chief, day: day)
                && Self.nameMatches(names, chief: chief) {
                if bySlug[chief.slug] == nil { slugOrder.append(chief.slug) }
                bySlug[chief.slug, default: []].append(chief)
            }
        }
        guard slugOrder.count == 1, let rows = bySlug[slugOrder[0]] else { return nil }
        // One person, possibly several rows (Washburn was commissioner, then minister resident): name
        // the row the date falls inside rather than a grace period, and of those the latest appointed.
        return rows.max { a, b in
            let aInside = Self.dayNumber(iso: a.lastDayISO ?? "").map { day <= $0 } ?? false
            let bInside = Self.dayNumber(iso: b.lastDayISO ?? "").map { day <= $0 } ?? false
            if aInside != bInside { return !aInside }
            return a.firstDayISO < b.firstDayISO
        }
    }

    /// The day the rule reads a letter by: the Office of the Historian's where the dateline misprints its
    /// date, else the dateline's own, else none (#2255).
    ///
    /// Since L105 (#2071) a dateline that misprints its year (`DatelineMisprint`) has its rolls looked up
    /// by the Office's days, `CountrySeriesRollDates.corrected`, and the rule reads the first of them, the
    /// day Source Explorer takes the letter's year from. Read as printed, `frus1867p1` d36's *February 15,
    /// 1857* and `frus1881` d458's *June 16, 1811* fell before Adams reached London and Morgan Mexico, so
    /// the rule found no chief and left each letter between instruction and note. Where a dateline prints
    /// no date, the index's days find the rolls (#1976), and the rule still reads none: the dateline's own
    /// date, never the index's (#1300's D7).
    ///
    /// - Parameters:
    ///   - dateline: The letter's printed dateline.
    ///   - rollDates: The days the letter's rolls are looked up by, or `nil` to read the dateline alone.
    /// - Returns: The day, `yyyy-MM-dd`, or `nil`.
    static func letterDayISO(dateline: String, rollDates: CountrySeriesRollDates?) -> String? {
        if case .corrected(let from, _) = rollDates { return from }
        return CentralFilesClassifier.datelineDateISO(from: dateline)
    }

    /// Whether `day` falls from the chief's first day through `graceDaysAfterLastDay` past the last.
    static func covers(_ chief: POCOMChiefOfMission, day: Int) -> Bool {
        guard let first = dayNumber(iso: chief.firstDayISO),
              let lastISO = chief.lastDayISO, let last = dayNumber(iso: lastISO) else { return false }
        return first <= day && day <= last + graceDaysAfterLastDay
    }

    /// Whether folded addressee names are the chief: the chief's surname equals the trailing tokens,
    /// and every leading token is one of the forenames (`Mr. Dayton`, `Mr. W. L. Dayton`, `Mr.
    /// William Dayton`). A surname with a parenthesised variant (`Davezac (D’Avezac)`) matches either.
    static func nameMatches(_ names: [String], chief: POCOMChiefOfMission) -> Bool {
        let forenames = Set(CentralFilesClassifier.foldName(chief.forename).split(separator: " ").map(String.init))
        var surnames = [chief.surname]
        if let open = chief.surname.firstIndex(of: "("), let close = chief.surname.lastIndex(of: ")"), open < close {
            surnames = [String(chief.surname[..<open]),
                        String(chief.surname[chief.surname.index(after: open)..<close])]
        }
        for surname in surnames {
            let tokens = CentralFilesClassifier.foldName(surname).split(separator: " ").map(String.init)
            guard !tokens.isEmpty, names.count >= tokens.count,
                  Array(names.suffix(tokens.count)) == tokens else { continue }
            if names.dropLast(tokens.count).allSatisfy(forenames.contains) { return true }
        }
        return false
    }

    /// Days since 1970-01-01 for a `yyyy-MM-dd` string, or `nil` when it does not read as one.
    ///
    /// Arithmetic rather than `Calendar`, so the rule has no locale or time zone to disagree about.
    static func dayNumber(iso: String) -> Int? {
        let parts = iso.split(separator: "-")
        guard parts.count == 3, let y0 = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...12).contains(m), (1...31).contains(d) else { return nil }
        let y = m <= 2 ? y0 - 1 : y0
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }
}

// MARK: - CentralFilesResolution

/// One archival home Source Explorer shows for a pre-1906 document: a classification, the rolls it
/// resolves to, whose dateline produced it, and — when the addressee rule promoted it — the chief of
/// mission who decided it.
///
/// Shared by both Source Explorer views (each keeps a `CountrySeriesResolution` typealias), because
/// the two are hand-maintained twins and a type written twice is two places to drift.
public struct CentralFilesResolution: Identifiable, Sendable, Equatable {
    /// The series and country the document placed in.
    public let classification: CentralFilesClassification
    /// The digitized rolls that series resolves to for this document's date.
    public let rolls: [CountryRoll]
    /// Whose dateline produced this home — the document's, or one enclosure's (B-5).
    public var part: CentralFilesDocumentPart = .document
    /// The chief of mission the register named when it made this home "Likely", or `nil`: the one an instruction
    /// went to, or the one who wrote a despatch (#2316). A surface badges the row with the register it came from.
    public var chiefOfMission: POCOMChiefOfMission? = nil
    /// Keyed on the part as well as the category: a document and its enclosure can resolve to the
    /// SAME series, and an id of the category alone silently drops one of the two rows.
    public var id: String { "\(part.key)|\(classification.category.rawValue)" }
}

// MARK: - CentralFilesSerialLabel (fix 4)

/// What to call the serial FRUS prints above a pre-1906 document, from the direction of the home
/// Source Explorer leads with.
///
/// A Department instruction carries the Department's number for it, a despatch the post's, and a note
/// its sender's. Labelling every serial "Despatch No." — as the views did — named the wrong side for
/// 7,392 Department-outbound documents.
///
/// **It claims no more than the section does.** A Department letter the addressee rule did not decide lists
/// Notes to Foreign Missions beside its Instructions reel, both at "Possible", and it may well be a note:
/// `Mr. Olney to Baron Thielmann.` (frus1895p1/d458, No. 42) went to the German ambassador. The number is the
/// Department's either way, so such a pair reads plain "No.", and "Instruction No." only once the rule names
/// the U.S. chief of mission and drops the notes reel.
public enum CentralFilesSerialLabel: Sendable, Equatable {
    /// An instruction from the Department (Diplomatic, Consular or Special Agents Instructions).
    case instruction
    /// A despatch to the Department (Diplomatic, Consular or Special Agents Despatches).
    case despatch
    /// A note or a letter, where "Instruction" and "Despatch" would both be wrong.
    case neutral

    /// The label for a set of homes: the first DOCUMENT home's series, after the addressee rule, and
    /// never an enclosure's, which can run the other way. Only enclosure homes → `.neutral`. An instruction
    /// series listed beside its own notes twin (Notes to Foreign Missions; Notes to Foreign Consuls for
    /// Consular Instructions) is a pair the rule did not decide → `.neutral`.
    init(homes: [CentralFilesResolution]) {
        guard let lead = homes.first(where: { !$0.part.isEnclosure }) else {
            self = .neutral
            return
        }
        switch lead.classification.category {
        case .instructions, .consularInstructions, .specialAgentsInstructions:
            let twin: CentralFilesSeriesCategory? = switch lead.classification.category {
            case .instructions: .notesTo
            case .consularInstructions: .notesToForeignConsuls
            default: nil
            }
            let undecidedPair = homes.contains { !$0.part.isEnclosure && $0.classification.category == twin }
            self = undecidedPair ? .neutral : .instruction
        case .despatches, .consularDespatches, .specialAgentsDespatches:
            self = .despatch
        case .notesFrom, .notesTo, .notesToForeignConsuls, .notesFromForeignConsuls,
             .domesticLetters, .lettersReceived:
            self = .neutral
        }
    }

    /// The row's title: `Instruction No. 428`, `Despatch No. 74`, or `No. 12`.
    public func title(serial: String) -> String {
        switch self {
        case .instruction:
            return String(format: String(localized: "source.explorer.countrySeries.serial.instruction %@",
                                         defaultValue: "Instruction No. %@"), serial)
        case .despatch:
            return String(format: String(localized: "source.explorer.countrySeries.serial %@",
                                         defaultValue: "Despatch No. %@"), serial)
        case .neutral:
            return String(format: String(localized: "source.explorer.countrySeries.serial.neutral %@",
                                         defaultValue: "No. %@"), serial)
        }
    }

    /// The caption under the title, saying whose number it is and that it is not a NARA identifier.
    public var caption: String {
        switch self {
        case .instruction:
            return String(localized: "source.explorer.countrySeries.serial.instruction.caption",
                          defaultValue: "FRUS prints this number above the document. It’s the Department’s own number for its instruction, not the National Archives’, so look for it on the images, beside the date.")
        case .despatch:
            return String(localized: "source.explorer.countrySeries.serial.caption",
                          defaultValue: "FRUS prints this number above the document. It’s the post’s own number for its despatch, not the National Archives’, so look for it on the images, beside the date.")
        case .neutral:
            return String(localized: "source.explorer.countrySeries.serial.neutral.caption",
                          defaultValue: "FRUS prints this number above the document. It’s the sender’s own number, not the National Archives’, so look for it on the images, beside the date.")
        }
    }
}

// MARK: - CountrySeriesOutcome (fix 5)

/// What Source Explorer's pre-1906 section knows about a document, as distinct states.
///
/// Before this, an empty list of homes meant loading, not checked (for any of nine reasons), nothing
/// found, and "this is not a pre-1906 document" all at once, and every one of them printed "couldn't be
/// predicted from its dateline and FRUS chapter" — false in all but one.
public enum CountrySeriesOutcome: Sendable, Equatable {

    /// Why the check did not run.
    public enum NotCheckedReason: Sendable, Equatable, CaseIterable {
        /// The search index has not been created yet.
        case indexStarting
        /// The host couldn't open its search index, so waiting won't bring it (row L198, issue 2407).
        case indexFailed
        /// The host passed no volume or document id.
        case noDocumentIdentity
        /// Reading the document's row from the index threw.
        case indexReadFailed
        /// The route supplied no dateline and the document has no index row.
        case documentNotIndexed
        /// The document has an index row, and neither it nor the route has a dateline.
        case noDateline
        /// The dateline gives no year.
        case noYear
        /// The bundled central-files index did not load.
        case centralFilesIndexMissing
        /// The volume's chapter structure is not in the index.
        case noVolumeStructure
        /// The document is not among its volume's chapters.
        case documentNotInStructure

        /// The sentence the section shows for this reason.
        public var message: String {
            switch self {
            case .indexStarting:
                return String(localized: "source.explorer.countrySeries.state.notChecked.indexStarting",
                              defaultValue: "Not checked yet — the search index is still starting. This section fills in when it is ready.")
            case .indexFailed:
                return String(localized: "source.explorer.countrySeries.state.notChecked.indexFailed",
                              defaultValue: "Not checked — the app couldn’t open its search index. Quit the app and open it again. If that doesn’t help, choose Rebuild From Scratch in Settings → Volumes & Storage.")
            case .noDocumentIdentity:
                return String(localized: "source.explorer.countrySeries.state.notChecked.noDocumentIdentity",
                              defaultValue: "Not checked — Source Explorer was opened without a document to look up, so there is no dateline or FRUS chapter to read.")
            case .indexReadFailed:
                return String(localized: "source.explorer.countrySeries.state.notChecked.indexReadFailed",
                              defaultValue: "Not checked — the search index could not be read. Close Source Explorer and open it again.")
            case .documentNotIndexed:
                return String(localized: "source.explorer.countrySeries.state.notChecked.documentNotIndexed",
                              defaultValue: "Not checked — this document is not in the search index on this device, so its dateline and FRUS chapter could not be read.")
            case .noDateline:
                return String(localized: "source.explorer.countrySeries.state.notChecked.noDateline",
                              defaultValue: "Not checked — this document prints no dateline, and the app needs one to place the document in a series.")
            case .noYear:
                return String(localized: "source.explorer.countrySeries.state.notChecked.noYear",
                              defaultValue: "Not checked — this document’s dateline gives no year, so no roll’s dates can be compared.")
            case .centralFilesIndexMissing:
                return String(localized: "source.explorer.countrySeries.state.notChecked.centralFilesIndexMissing",
                              defaultValue: "Not checked — the app’s list of digitized rolls could not be loaded.")
            case .noVolumeStructure:
                return String(localized: "source.explorer.countrySeries.state.notChecked.noVolumeStructure",
                              defaultValue: "Not checked — this volume’s chapters are not in the search index on this device, and the chapter is what names the country.")
            case .documentNotInStructure:
                return String(localized: "source.explorer.countrySeries.state.notChecked.documentNotInStructure",
                              defaultValue: "Not checked — this document was not found among its volume’s chapters, so no chapter names its country.")
            }
        }
    }

    /// The check has not finished.
    case loading
    /// The check could not run, and why.
    case notChecked(NotCheckedReason)
    /// The check ran and no roll matched.
    case noMatch
    /// The document is from August 15, 1906, or later, where this section's rule does not apply.
    case notApplicable
    /// The homes found, with the serial label their lead home implies.
    case resolved([CentralFilesResolution], serialLabel: CentralFilesSerialLabel)

    /// The homes when resolved, otherwise none.
    public var homes: [CentralFilesResolution] {
        if case .resolved(let homes, _) = self { return homes }
        return []
    }

    /// The sentence shown while the check runs.
    public static var loadingMessage: String {
        String(localized: "source.explorer.countrySeries.state.loading",
               defaultValue: "Checking the digitized records for this document…")
    }

    /// The sentence shown for a note-less document from August 15, 1906, or later, where nothing ran.
    public static var notApplicableMessage: String {
        String(localized: "source.explorer.countrySeries.state.notApplicable",
               defaultValue: "This document has no archival source note. Without one, the app can suggest digitized rolls only for documents from before August 15, 1906, when the Department of State changed how it filed its correspondence.")
    }
}

// MARK: - The gate, the homes, and evaluate (fixes 1–5)

/// What the opening route handed Source Explorer about the document.
public struct CountrySeriesRoute: Sendable, Equatable {
    /// The header the host passed; on several routes it is the xml:id, not the printed header.
    public let header: String?
    /// The dateline the host passed, or `nil` (History, related-document taps, restored windows).
    public let dateline: String?
    /// The year the host derived, or `nil`.
    public let year: Int?
    /// The document's volume id.
    public let volumeId: String?
    /// The document's xml:id.
    public let documentId: String?

    /// What the route passed: the memberwise initializer, public for a host outside the module.
    public init(header: String?, dateline: String?, year: Int?, volumeId: String?, documentId: String?) {
        self.header = header
        self.dateline = dateline
        self.year = year
        self.volumeId = volumeId
        self.documentId = documentId
    }
}

/// The days the pre-1906 section looks a document's own rolls up by, and where they came from (#1976).
///
/// A roll holds the correspondence of a span of dates, so a document is matched to its rolls by date. Of
/// the pre-1906 documents of the 553 catalogue volumes, 462 print a dateline with no year (`undated`,
/// `Vienna, November 14.`) and 266 a year alone (`Washington, 1861.`), and the index stores a date for
/// each. Before L31 the section said it could not check the first, and matched the second against every
/// roll of the country's series. The owner's choice of 2026-11-26 was to look both up by the index's date.
/// The enclosures keep their own datelines' dates.
///
/// Version history:
///   1.0 — 2026-11-26 (#1976, plan of record row L31): initial implementation
///   1.1 — 2026-12-05 (#2071, plan of record row L105, the owner's answer 210): `corrected(from:through:)`, the
///         index's days for a dateline that misprints its date (`DatelineMisprint`), and `correctedNote`
public enum CountrySeriesRollDates: Sendable, Equatable {
    /// The dateline's own date, `yyyy-MM-dd`.
    case dateline(String)
    /// The first and last day the index stores for the document (`document_dates`), where the dateline
    /// prints no date: one day for most, several where the editors date it across a range or approximately.
    case indexed(from: String, through: String)
    /// The first and last day the index stores for the document, where the dateline misprints its date
    /// (``DatelineMisprint``, #2071): `frus1864p3` d186, Dayton's despatch from Paris printed *August 9, 1846*,
    /// is looked up by 9 August 1864, the date the Office gives it.
    case corrected(from: String, through: String)
    /// No day: no dateline, no index date, or a dateline that prints a year the index's days do not fall
    /// in, which is matched against every roll of its series, as before.
    case undated

    /// The days for a document's dateline and its index row: the index's where the dateline misprints its date
    /// (``DatelineMisprint``); else the dateline's date where it prints one; else the index's, unless the dateline
    /// prints a year they do not fall in; else none.
    ///
    /// - Parameter volumeId: The document's volume, whose years tell a misprinted year, or `nil`.
    static func reading(dateline: String?, indexed: IndexingPipeline.SourceExplorerFacts?,
                        volumeId: String? = nil) -> CountrySeriesRollDates {
        guard let dateline else { return .undated }
        let printed = CentralFilesClassifier.documentYear(fromDateline: dateline)
        if let from = indexed?.dateISO, let office = Int(from.prefix(4)),
           DatelineMisprint.officeDateWins(printedYear: printed, officeYear: office, volumeId: volumeId,
                                           apparentTypo: indexed?.datelineApparentTypo ?? false) {
            return .corrected(from: from, through: max(indexed?.dateISOMax ?? from, from))
        }
        if let day = CentralFilesClassifier.datelineDateISO(from: dateline) { return .dateline(day) }
        guard let from = indexed?.dateISO, let first = Int(from.prefix(4)) else { return .undated }
        let through = max(indexed?.dateISOMax ?? from, from)
        if let printed {
            guard let last = Int(through.prefix(4)), (first...last).contains(printed) else { return .undated }
        }
        return .indexed(from: from, through: through)
    }

    /// The first and last day a lookup matches rolls against, or `nil` for an undated lookup.
    var span: (from: String, through: String)? {
        switch self {
        case .dateline(let day): return (day, day)
        case .indexed(let from, let through), .corrected(let from, let through): return (from, through)
        case .undated: return nil
        }
    }

    /// What the pre-1906 section says when it lists rolls for the index's date rather than the dateline's.
    public static var indexedNote: String {
        String(localized: "centralFiles.rolls.indexedNote",
               defaultValue: "This document’s dateline prints no date, so its rolls below are those that cover the date the Office of the Historian’s editors gave it.")
    }

    /// What the pre-1906 section says when it lists rolls for the index's date because the dateline misprints its
    /// own (#2071).
    public static var correctedNote: String {
        String(localized: "centralFiles.rolls.correctedNote",
               defaultValue: "This document’s dateline misprints its date, so its rolls below are those that cover the date the Office of the Historian’s editors gave it.")
    }

    /// What the pre-1906 section says above the document's own rolls about the day they were matched to, or `nil`
    /// where that is the dateline's own date: ``indexedNote`` or ``correctedNote``.
    public var note: String? {
        switch self {
        case .indexed: return Self.indexedNote
        case .corrected: return Self.correctedNote
        case .dateline, .undated: return nil
        }
    }
}

/// What reading the document's row from the index produced.
enum SourceExplorerFactsLookup: Sendable, Equatable {
    /// Nothing was read: no pipeline, or no ids to read by.
    case notAttempted
    /// The read threw.
    case failed
    /// The document has no row.
    case missing
    /// The row.
    case found(IndexingPipeline.SourceExplorerFacts)

    /// The row, when there is one.
    var facts: IndexingPipeline.SourceExplorerFacts? {
        if case .found(let facts) = self { return facts }
        return nil
    }
}

/// Whether the volume structure has been read, and what it gave.
enum CountrySeriesSectionPathRead: Sendable, Equatable {
    /// Not read yet: the gate's structure checks pass.
    case unread
    /// The volume has no cached structure.
    case noStructure
    /// Reading the structure threw: an I/O or corruption fault, which is not the same as no row.
    case readFailed
    /// The chain of section titles to the document; empty when the document is not in it.
    case path([String])
}

/// Everything the gate decides on, so each refusal can be tested one condition at a time.
struct CountrySeriesGateInput: Sendable, Equatable {
    /// The year the host passed.
    var routeYear: Int?
    /// The document's volume id.
    var volumeId: String?
    /// The document's xml:id.
    var documentId: String?
    /// Whether the indexing pipeline exists.
    var pipelineAvailable: Bool
    /// What reading the document's row produced.
    var facts: SourceExplorerFactsLookup
    /// The document after hydration.
    var context: SourceExplorerDocumentContext
    /// Whether the bundled central-files index loaded.
    var centralFilesIndexAvailable: Bool
    /// The section path, once read.
    var sectionPath: CountrySeriesSectionPathRead
    /// Whether the document prints a source note, which says where a document of 1906 is.
    var hasSourceNote = false
    /// Whether the host couldn't open its search index, where there is no pipeline.
    var indexFailed = false
}

extension CentralFilesClassifier {

    /// The first day of the Numerical File, which took the place of the files this section reads. The Department of State filed its
    /// correspondence by country until then, and its last volumes say so: roll after roll of the bundled list ends on
    /// August 14, 1906.
    static let numericalFileOpened = "1906-08-15"

    /// Whether a document is from when the Department filed its correspondence by country.
    ///
    /// The year alone tells for every other one. In 1906 the day does, from the days the rolls are looked up by, or from the
    /// index's where the document prints no dateline. Until row L175 the section stopped at the year, and 882 documents of that
    /// January to August with no source note, 872 of them in *FRUS*, 1906, were told that no rolls are suggested for a later document.
    ///
    /// Twelve more of those months do print one, and it cites a case of the Numerical File: the Department filed them there later, so
    /// the country's rolls aren't where they are.
    ///
    /// - Parameters:
    ///   - year: The document's year.
    ///   - lastDay: The last day it may be dated to, `yyyy-MM-dd`, or `nil`.
    ///   - hasSourceNote: Whether the document prints a source note.
    static func isFiledByCountry(year: Int, lastDay: String?, hasSourceNote: Bool) -> Bool {
        year < 1906 || (year == 1906 && !hasSourceNote && lastDay.map { $0.prefix(10) < numericalFileOpened } ?? false)
    }

    /// The outcome when the check cannot or need not run, or `nil` to proceed.
    ///
    /// In order: a host year after 1906 is not applicable; no ids; no pipeline; a document from the Numerical File's first day
    /// on is not applicable (``isFiledByCountry(year:lastDay:hasSourceNote:)``), since the index's own date places a document with no
    /// dateline as surely as a dateline would (#1976); no dateline (split by what the index read gave:
    /// it threw, there is no row, or the row has none); no year; no central-files index; no volume
    /// structure (or reading it threw); the document is not in it. `sectionPath == .unread` passes the
    /// last two, so `evaluate` can refuse cheaply before it reads the structure and then ask again.
    static func gate(_ input: CountrySeriesGateInput) -> CountrySeriesOutcome? {
        if let year = input.routeYear, year > 1906 { return .notApplicable }
        guard input.volumeId != nil, input.documentId != nil else { return .notChecked(.noDocumentIdentity) }
        guard input.pipelineAvailable else { return .notChecked(input.indexFailed ? .indexFailed : .indexStarting) }
        let indexed = input.facts.facts
        let lastDay = input.context.rollDates.span?.through ?? indexed?.dateISOMax ?? indexed?.dateISO
        if let year = input.context.year, !isFiledByCountry(year: year, lastDay: lastDay, hasSourceNote: input.hasSourceNote) {
            // In 1906 the day decides. Where the index wasn't read and the dateline prints none, that's what is missing.
            guard year == 1906, lastDay == nil, !input.hasSourceNote, indexed == nil else { return .notApplicable }
            return .notChecked(input.facts == .failed ? .indexReadFailed : .documentNotIndexed)
        }
        if input.context.dateline == nil {
            switch input.facts {
            case .failed: return .notChecked(.indexReadFailed)
            case .missing, .notAttempted: return .notChecked(.documentNotIndexed)
            case .found: return .notChecked(.noDateline)
            }
        }
        guard input.context.year != nil else { return .notChecked(.noYear) }
        guard input.centralFilesIndexAvailable else { return .notChecked(.centralFilesIndexMissing) }
        switch input.sectionPath {
        case .unread:
            return nil
        case .noStructure:
            return .notChecked(.noVolumeStructure)
        case .readFailed:
            return .notChecked(.indexReadFailed)
        case .path(let path):
            return path.isEmpty ? .notChecked(.documentNotInStructure) : nil
        }
    }

    /// The rolls a classification resolves to for one day: ``rolls(for:index:span:)`` over that day alone.
    static func rolls(for classification: CentralFilesClassification, index: CentralFilesIndex,
                      dateISO: String?) -> [CountryRoll] {
        rolls(for: classification, index: index, span: dateISO.map { (from: $0, through: $0) })
    }

    /// The rolls a classification resolves to for the days from `span.from` through `span.through`: by
    /// date alone for a chronological run (and only with dates — an undated query would list the whole
    /// series), otherwise by its first geo key and the days; a roll is matched when it covers any of them. A Central American
    /// state with no roll of its own for those days has Central America's, less those of the other states' missions (#2358,
    /// ``geoKeys(ofChapter:)`` and ``centralAmericanRolls(_:ofStates:index:)``).
    static func rolls(for classification: CentralFilesClassification, index: CentralFilesIndex,
                      span: (from: String, through: String)?) -> [CountryRoll] {
        guard let series = index.series(category: classification.category) else { return [] }
        if classification.category.isChronologicalRun {
            guard let span else { return [] }
            return series.rolls(from: span.from, through: span.through)
        }
        guard let geoKey = classification.geoKeys.first else { return [] }
        if berlinKeys.contains(geoKey) {
            return series.rolls.filter { roll in berlinKeys.contains { roll.matches(geoKey: $0, from: span?.from, through: span?.through) } }
        }
        let own = series.rolls(geoKey: geoKey, from: span?.from, through: span?.through)
        guard own.isEmpty, classification.geoKeys.contains("central america") else { return own }
        return centralAmericanRolls(series.rolls(geoKey: "central america", from: span?.from, through: span?.through),
                                    ofStates: classification.geoKeys, index: index)
    }

    /// The names that the Archives files our correspondence with Berlin under, which is one mission's whatever a volume calls the country.
    ///
    /// The Department's notes to Prussia's envoy are under Prussia until March 1874, and its instructions to our minister under the
    /// German States until July 1869. So until row L214 the instructions in a chapter on Prussia were taken for notes to its envoy, and
    /// those of 1870 in the one on North Germany had no roll: 68 letters to Judd, Wright, Kreismann and Bancroft.
    private static let berlinKeys = ["germany", "german states", "prussia"]

    /// The document's own homes: each title in the section path from the root, until one yields rolls.
    ///
    /// Per title it classifies, looks up the rolls, then applies the addressee rule — AFTER the roll
    /// lookup, so the rule sees which reels exist. The country is usually a parent chapter (`France.`
    /// under `Supplement.`), which is why every title is tried. A foreign legation's chapter decides the
    /// documents printed in it (1.3): a note to or from the legation, or nothing. So where one lies below a
    /// title, that title's guess that a letter datelined abroad is a U.S. despatch yields nothing, and the walk goes on (L138).
    /// So does its guess between an instruction and a note, for a letter of the Department's (row L214): the country came first and
    /// answered with both, for 1,157 letters in 21 volumes.
    ///
    /// Where the dateline names a mission, only the titles that name one of its countries count, and those countries
    /// follow them (``DatelineMission/titles(in:)``, #2316). Where it names none and can't place the letter, the
    /// header may say who wrote it: a U.S. minister (`homeByAuthor`) or a foreign envoy in Washington (`homeByEnvoy`). It may say
    /// whom a letter of the Department's went to, as well (`homesByAddressee`).
    ///
    /// The rolls are looked up by `rollDates` (the hydrated document's, which falls back to the index's date where the dateline
    /// prints none, #1976), or by the dateline's own date where the caller passes none. The addressee rule reads the
    /// dateline's own date, or the Office's where the dateline misprints it (#2255), and never the
    /// index's otherwise (`ChiefsOfMissionRoster.letterDayISO(dateline:rollDates:)`).
    static func documentHomes(header: String, dateline: String, sectionPath: [String],
                              index: CentralFilesIndex, roster: ChiefsOfMissionRoster,
                              rollDates: CountrySeriesRollDates? = nil) -> [CentralFilesResolution] {
        let span = (rollDates ?? .reading(dateline: dateline, indexed: nil)).span
        let mission = mission(inDateline: dateline, header: header)
        if mission == nil, let home = homeByAuthor(header: header, dateline: dateline, sectionPath: sectionPath,
                                                   index: index, roster: roster, rollDates: rollDates, span: span)
            ?? homeByEnvoy(header: header, dateline: dateline, sectionPath: sectionPath, index: index, rollDates: rollDates, span: span) {
            return [home]
        }
        if mission == nil, let homes = homesByAddressee(header: header, dateline: dateline, sectionPath: sectionPath, index: index,
                                                        roster: roster, rollDates: rollDates, span: span) { return homes }
        let titles = mission?.titles(in: sectionPath) ?? sectionPath
        for (depth, title) in titles.enumerated() {
            let classifications = classify(header: header, dateline: dateline, chapterCountry: title,
                                           mission: mission)
            var homes: [CentralFilesResolution] = []
            for classification in classifications {
                var found = rolls(for: classification, index: index, span: span)
                if let mission, classification.category == .despatches {
                    if classification.geoKeys.first == "italian states" { found = italianRolls(found, of: mission) }
                    found = centralAmericanRolls(found, ofStates: mission.geoKeys, index: index)   // a chapter `Central America` names none
                }
                if !found.isEmpty {
                    homes.append(CentralFilesResolution(classification: classification, rolls: found))
                }
            }
            homes = applyAddresseeRule(homes: homes, classifications: classifications, header: header,
                                       dateline: dateline, chapterTitle: title, roster: roster,
                                       rollDates: rollDates)
            guard !homes.isEmpty else { continue }
            let legationBelow = titles[(depth + 1)...].contains {
                GeoKeyNormalizer.foreignLegationName(inChapterTitle: $0) != nil
            }
            if legationBelow, homes.allSatisfy({ $0.classification.confidence == .medium }) { continue }
            return homes
        }
        return []
    }

    /// The despatch home of a U.S. minister's letter that its dateline can't place, or `nil` (#2316).
    ///
    /// Some ministers wrote to the Secretary of State from home, and frus1865p3 prints nineteen of Dayton's despatches
    /// from Paris, and one of Corwin's from Mexico, with the French legation's notes. So a letter to the Secretary that
    /// names a place in the United States, or none, or that sits in a foreign legation's chapter, is checked against the
    /// register of chiefs of mission. One from a city abroad in its own country's chapter isn't: that is the guess
    /// `classify` makes.
    ///
    /// The register lists neither man of the U.S. legation to Mexico of 1866–67, which wrote forty-seven letters from
    /// Ohio, New York, Texas and New Orleans while the French held the City of Mexico: Lewis D. Campbell, the minister,
    /// and Edward Lee Plumb, his secretary.
    private static func homeByAuthor(header: String, dateline: String, sectionPath: [String], index: CentralFilesIndex,
                                     roster: ChiefsOfMissionRoster, rollDates: CountrySeriesRollDates?,
                                     span: (from: String, through: String)?) -> CentralFilesResolution? {
        let headerL = header.lowercased()
        let place = place(inDateline: dateline, header: header)
        guard secretaryOfStateAddressee(inHeader: headerL), place != .capital,
              place != .abroad || sectionPath.contains(where: { GeoKeyNormalizer.foreignLegationName(inChapterTitle: $0) != nil })
        else { return nil }
        let isOfTheLegationToMexico = place == .unitedStates
            && (headerL.hasPrefix("mr. campbell to ") || headerL.hasPrefix("mr. plumb to "))
            && span.map { $0.from >= "1866-11-02" && $0.through <= "1867-07-03" } ?? false
        for title in sectionPath {
            let geoKeys = Self.geoKeys(ofChapter: title)
            let chief = roster.author(header: header, dateline: dateline, geoKeys: geoKeys, rollDates: rollDates)
            let classification: CentralFilesClassification
            if let chief {
                classification = CentralFilesClassification(
                    category: .despatches, geoKeys: geoKeys, confidence: .high,
                    // The owner chose this sentence (answer 736). Its twin for an instruction is `applyAddresseeRule`'s.
                    rationale: rationale(
                        String(localized: "centralFiles.rationale.despatchFromChiefOfMission %@ %@ %@ %@",
                               defaultValue: "From %1$@, U.S. %2$@ to %3$@ (%4$@), to the Department of State: a despatch."),
                        naming: chief, country: country(ofChapter: title)))
            } else if isOfTheLegationToMexico, geoKeys == ["mexico"] {
                classification = CentralFilesClassification(
                    category: .despatches, geoKeys: geoKeys, confidence: .medium,
                    // The owner chose this sentence (answer 736).
                    rationale: String(localized: "centralFiles.rationale.legationToMexico",
                                      defaultValue: "The U.S. legation to Mexico was in the United States when this was written, so this is likely its despatch."))
            } else {
                continue
            }
            let found = rolls(for: classification, index: index, span: span)
            if !found.isEmpty {
                return CentralFilesResolution(classification: classification, rolls: found, chiefOfMission: chief)
            }
        }
        return nil
    }

    /// The note of a foreign envoy whose dateline names no legation, or `nil` (#2358): ``envoy(writing:dateline:rollDates:)`` says
    /// whose he was, and his country's roll of notes holds it.
    ///
    /// Not asked in his own legation's chapter, where the chapter says it. In another's it's asked first: three of Mexico's Mr.
    /// Romero's notes, printed with the French legation's (frus1865p3/d478, d574, d576), were given France's roll.
    private static func homeByEnvoy(header: String, dateline: String, sectionPath: [String], index: CentralFilesIndex,
                                    rollDates: CountrySeriesRollDates?, span: (from: String, through: String)?) -> CentralFilesResolution? {
        guard let envoy = envoy(writing: header, dateline: dateline, rollDates: rollDates),
              !isInLegationChapter(of: envoy, sectionPath) else { return nil }
        let classification = CentralFilesClassification(
            category: .notesFrom, geoKeys: envoy.geoKeys, confidence: .medium,
            // The owner's words (answer 957).
            rationale: String(format: String(localized: "centralFiles.rationale.noteFromEnvoy %@",
                                             defaultValue: "The writer represented %@ in Washington at the time, so this is a note from that mission."),
                              envoy.country))
        let found = rolls(for: classification, index: index, span: span)
        return found.isEmpty ? nil : CentralFilesResolution(classification: classification, rolls: found)
    }

    /// The homes of a letter from the Department by whom it went to, or `nil` where its chapters place it as they do any other's
    /// (row L214).
    ///
    /// **In a foreign legation's chapter** a letter is a note to that legation, but for those whose header says otherwise. The register
    /// of chiefs of mission is asked first, for the countries of the letter's chapters: Mr. Seward's to Mr. Bigelow in Paris
    /// (frus1865p3/d738) is printed with the French legation's notes, and is an instruction. That chapter stands in the one on Mexico
    /// and holds the correspondence of nine more of our missions, so there the whole register is asked. A dozen letters in these
    /// chapters went to people at home (``lettersAtHome``).
    ///
    /// **A letter to a foreign envoy** is a note to his mission, wherever it's printed: Mexico's Mr. Romero's in that same chapter,
    /// and the British ambassador's among the papers on the war with Spain (frus1898/d921), which were given Spain's rolls. He is
    /// known as the writer of a note is (``envoy(addressedIn:dateline:rollDates:)``). Where the register has a chief of his name on that
    /// day, in any country, the header can't tell the two apart, and both readings stay.
    private static func homesByAddressee(header: String, dateline: String, sectionPath: [String], index: CentralFilesIndex,
                                         roster: ChiefsOfMissionRoster, rollDates: CountrySeriesRollDates?,
                                         span: (from: String, through: String)?) -> [CentralFilesResolution]? {
        let headerL = header.lowercased()
        let legation = sectionPath.last { GeoKeyNormalizer.foreignLegationName(inChapterTitle: $0) != nil }
        guard isFromTheDepartment(header: headerL, dateline: dateline, inLegationChapter: legation != nil) else { return nil }
        func homes(_ classification: CentralFilesClassification, chief: POCOMChiefOfMission? = nil) -> [CentralFilesResolution] {
            let found = rolls(for: classification, index: index, span: span)
            return found.isEmpty ? [] : [CentralFilesResolution(classification: classification, rolls: found, chiefOfMission: chief)]
        }
        func instruction(to chief: POCOMChiefOfMission, geoKeys: [String], country: String) -> [CentralFilesResolution] {
            homes(CentralFilesClassification(category: .instructions, geoKeys: geoKeys, confidence: .high,
                                             rationale: rationale(instructionToChiefOfMission, naming: chief, country: country)),
                  chief: chief)
        }
        if legation != nil {
            let letter = parties(inHeader: header).map { "\($0.sender) to \($0.addressee)".lowercased() } ?? headerL
            if let sent = lettersAtHome.first(where: { letter.hasPrefix($0.opening) }) {
                return sent.isToAnOfficial ? homes(domesticLetter) : []
            }
            for title in sectionPath {
                let geoKeys = Self.geoKeys(ofChapter: title)
                if let chief = roster.decide(header: header, dateline: dateline, geoKeys: geoKeys, rollDates: rollDates) {
                    return instruction(to: chief, geoKeys: geoKeys, country: country(ofChapter: title))
                }
            }
        }
        let anywhere = roster.decideAnywhere(header: header, dateline: dateline, rollDates: rollDates)
        if legation != nil, isLegationInAnotherCountrysChapter(sectionPath) {
            if let anywhere {
                // The chapter's letters are of 1862 to 1866, when the mission at Berlin was to Prussia.
                let named = ["germany": "Prussia", "netherlands": "the Netherlands"][anywhere.geoKey] ?? anywhere.geoKey.capitalized
                return instruction(to: anywhere.chief, geoKeys: [anywhere.geoKey], country: named)
            }
            // A paper with no addressee may be any of theirs, as what Mr. Seward read to Mr. Corwin is (frus1865p3/d476).
            if addressee(inHeader: header) == nil { return [] }
        }
        guard let envoy = envoy(addressedIn: header, dateline: dateline, rollDates: rollDates), anywhere == nil || envoy.isNamedByTitle,
              !isInLegationChapter(of: envoy, sectionPath) else { return nil }
        return homes(CentralFilesClassification(
            category: .notesTo, geoKeys: envoy.geoKeys, confidence: .medium,
            rationale: String(format: String(localized: "centralFiles.rationale.noteToEnvoy %@",
                                             defaultValue: "This went to someone who represented %@ in Washington at the time, so it’s a note to that mission."),
                              envoy.country)))
    }

    /// Promotes the Instructions home when the roster names the addressee as the U.S. chief of mission.
    ///
    /// Applies only when the title classified to BOTH Instructions and Notes to Foreign Missions and
    /// `ChiefsOfMissionRoster.decide` returns a chief. Then an Instructions home is rebuilt at `.high`
    /// with a rationale naming the chief, and the Notes-to home is dropped — but only when an
    /// Instructions home exists: a title whose only reel is Notes-to keeps it, at "Possible" (D2),
    /// because removing a document's only reel would turn a decided letter into "no match". Consular
    /// and domestic candidates are never touched. `rollDates` are the days the rolls were looked up by,
    /// whose Office's date the rule reads for a misprinted dateline (#2255).
    static func applyAddresseeRule(homes: [CentralFilesResolution], classifications: [CentralFilesClassification],
                                   header: String, dateline: String, chapterTitle: String,
                                   roster: ChiefsOfMissionRoster,
                                   rollDates: CountrySeriesRollDates? = nil) -> [CentralFilesResolution] {
        guard let instruction = classifications.first(where: { $0.category == .instructions }),
              classifications.contains(where: { $0.category == .notesTo }),
              let at = homes.firstIndex(where: { $0.classification.category == .instructions }),
              let chief = roster.decide(header: header, dateline: dateline, geoKeys: instruction.geoKeys,
                                        rollDates: rollDates)
        else { return homes }
        let rationale = rationale(instructionToChiefOfMission, naming: chief, country: country(ofChapter: chapterTitle))
        var promoted = homes
        promoted[at] = CentralFilesResolution(
            classification: CentralFilesClassification(category: .instructions, geoKeys: instruction.geoKeys,
                                                       confidence: .high, rationale: rationale),
            rolls: homes[at].rolls, part: homes[at].part, chiefOfMission: chief)
        promoted.removeAll { $0.classification.category == .notesTo }
        return promoted
    }

    /// The sentence of an instruction to a chief of mission whom the register names.
    private static var instructionToChiefOfMission: String {
        String(localized: "centralFiles.rationale.instructionToChiefOfMission %@ %@ %@ %@",
               defaultValue: "From the Department of State to %1$@, U.S. %2$@ to %3$@ (%4$@): an instruction.")
    }

    /// The Department's letter to a U.S. official at home, which its series files by date.
    private static var domesticLetter: CentralFilesClassification {
        CentralFilesClassification(
            category: .domesticLetters, geoKeys: [], confidence: .medium,
            rationale: String(localized: "centralFiles.rationale.domesticLetter",
                              defaultValue: "From the Department of State to a U.S. official at home: a letter in Domestic Letters, which is filed by date. The app chose the roll by the document’s date."))
    }

    /// A chapter's country as a sentence names it: as printed, or by its geo key where the chapter is a foreign legation's.
    private static func country(ofChapter title: String) -> String {
        let isLegationChapter = GeoKeyNormalizer.foreignLegationName(inChapterTitle: title) != nil
        return (isLegationChapter ? GeoKeyNormalizer.keys(from: title).first?.capitalized : nil) ?? printedCountry(fromChapterTitle: title)
    }

    /// A sentence that names a chief of mission, from its format: who, his rank, the country and his years there.
    private static func rationale(_ format: String, naming chief: POCOMChiefOfMission, country: String) -> String {
        let lastYear = String((chief.lastDayISO ?? chief.firstDayISO).prefix(4))
        let firstYear = String(chief.firstDayISO.prefix(4))
        let years = firstYear == lastYear ? firstYear : String(
            format: String(localized: "centralFiles.rationale.tenureYears %@ %@", defaultValue: "%1$@–%2$@"),
            firstYear, lastYear)
        return String(format: format, chief.displayName, chief.roleLabel, country, years)
    }

    /// A chapter title as printed, for a sentence: its chapter number and `(Continued.)` removed and
    /// its trailing period, colon, semicolon or comma dropped (`XXIX.—Spain.` → `Spain`, `Denmark:` →
    /// `Denmark`). Measured, 20 decided documents sit under `Denmark:`.
    static func printedCountry(fromChapterTitle title: String) -> String {
        var text = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if let r = text.range(of: #"^(?:\[\d+\]\s*)?\*?\s*(?:[IVXLCDM]+|\d{1,3})\.\s*[—–-]\s*"#, options: .regularExpression) {
            text = String(text[r.upperBound...])
        }
        if let r = text.range(of: #"\s*\(\s*continued\.?\s*\)\s*$"#, options: [.regularExpression, .caseInsensitive]) {
            text = String(text[..<r.lowerBound])
        }
        return text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ".:;,")))
    }

    /// The enclosures' homes with their rolls, each matched by the enclosure's OWN date (B-5).
    ///
    /// The rule of what an enclosure resolves to is `enclosureHomes`; this adds the roll lookup both
    /// views used to repeat. A chronological run is matched by the enclosure's date alone, and using
    /// the parent's would file the enclosure under the covering document's date.
    ///
    /// The date is the one its own dateline prints. Until row L187 it was the last that any enclosure of its number printed, and most
    /// have no number, or one that an appendix uses again. So Morse's letter from London of January 1863 (frus1863p1/d60) was offered
    /// 66 rolls, all that are filed under London, since the last enclosure there prints no year, and Hastings's from Honolulu of
    /// 1880 (frus1880/d389) the roll of an appendix of 1877. An enclosure that prints no full date (`French Consulate, Ningpo,
    /// August, 1862`, frus1863p2/d257) is still given that last one's.
    static func enclosureRolls(openers: [IndexingPipeline.EnclosureOpener],
                               index: CentralFilesIndex) -> [CentralFilesResolution] {
        var last: [String: String] = [:]
        for opener in openers {
            last[CentralFilesDocumentPart.enclosure(label: opener.label).key] = datelineDateISO(from: opener.dateline)
        }
        var found: [CentralFilesResolution] = []
        for home in enclosureHomes(openers: openers) {
            let homeRolls = rolls(for: home.classification, index: index, dateISO: home.dateISO ?? last[home.part.key])
            guard !homeRolls.isEmpty else { continue }
            found.append(CentralFilesResolution(classification: home.classification, rolls: homeRolls, part: home.part))
        }
        return found
    }

    /// The document's enclosure openers, from the shared AST cache, else from parsing the volume.
    ///
    /// Cache hit, else parse — the `CollectionContentResolver.cachedAST` shape. The cache is a 24-slot
    /// LRU that empties on an iOS memory warning, so an open document's AST is probably, not certainly,
    /// cached; without the parse an eviction or a restored scene would give two readers of the same
    /// document different answers. Takes the actor and a URL rather than `AppState`, which is
    /// main-actor isolated and cannot be read from here. The actor is the app's `DocumentASTCache`,
    /// read through `DocumentASTSource`, the two calls made here, since the cache is the app's.
    static func enclosureOpeners(volumeId: String, documentId: String, astCache: any DocumentASTSource,
                                 volumeURL: URL?) async -> [IndexingPipeline.EnclosureOpener] {
        var cached = await astCache.ast(volumeId: volumeId, documentId: documentId)
        if cached == nil, let volumeURL, FileManager.default.fileExists(atPath: volumeURL.path),
           let parsed = try? await FRUSDocumentParser().parseDocument(documentId: documentId, volumeURL: volumeURL) {
            await astCache.store([parsed], volumeId: volumeId)
            cached = parsed
        }
        guard let ast = cached else { return [] }
        return IndexingPipeline.extractEnclosureOpeners(from: ast.nodes)
    }

    /// Everything the pre-1906 section shows for a document, for both Source Explorer views.
    ///
    /// A host year after 1906 is answered at once, reading nothing. Otherwise: reads the
    /// document's row, hydrates what the route left out, gates, reads the volume structure, gates
    /// again, then finds the document's homes (with the addressee rule) and its enclosures'.
    /// Nonisolated: each view's load reads `DocumentASTCache` and the volume URL on the main actor
    /// (`SourceExplorerResolution.Dependencies.app`), and `SourceExplorerResolution.resolved` passes them
    /// in; the view writes the result only if its task was not cancelled.
    ///
    /// - Parameter hasSourceNote: Whether the document prints a source note, which the gate reads for a document of 1906.
    /// - Parameter roster: The chiefs of mission the addressee rule reads; the app passes its bundled
    ///   register (`ChiefsOfMissionRoster.bundled`). An autoclosure, read here, after both gates,
    ///   rather than by the caller: `.bundled` decodes `pocom-index.json` on first use, and a view
    ///   passing its value would do that on the main actor — for a document the rule never reads, too.
    /// - Parameter indexFailed: Whether the host couldn't open its search index, which the section then says.
    static func evaluate(route: CountrySeriesRoute, hasSourceNote: Bool = false, pipeline: IndexingPipeline?,
                         indexFailed: Bool = false, index: CentralFilesIndex?,
                         roster: @autoclosure @Sendable () -> ChiefsOfMissionRoster, astCache: any DocumentASTSource,
                         volumeURL: URL?) async -> (context: SourceExplorerDocumentContext, outcome: CountrySeriesOutcome) {
        if let year = route.year, year > 1906 {
            // The gate's first refusal, before the index read: awaiting the pipeline actor, which may be
            // busy indexing, would show "Checking…" for a check that cannot run.
            let context = SourceExplorerDocumentContext.hydrate(
                routeHeader: route.header, routeDateline: route.dateline, routeYear: year,
                volumeId: route.volumeId, documentId: route.documentId, indexed: nil)
            return (context, .notApplicable)
        }
        var lookup = SourceExplorerFactsLookup.notAttempted
        if let pipeline, let volumeId = route.volumeId, let documentId = route.documentId {
            do {
                if let facts = try await pipeline.sourceExplorerFacts(volumeId: volumeId, documentId: documentId) {
                    lookup = .found(facts)
                } else {
                    lookup = .missing
                }
            } catch {
                lookup = .failed
            }
        }
        let context = SourceExplorerDocumentContext.hydrate(
            routeHeader: route.header, routeDateline: route.dateline, routeYear: route.year,
            volumeId: route.volumeId, documentId: route.documentId, indexed: lookup.facts)
        var input = CountrySeriesGateInput(
            routeYear: route.year, volumeId: route.volumeId, documentId: route.documentId,
            pipelineAvailable: pipeline != nil, facts: lookup, context: context,
            centralFilesIndexAvailable: index != nil, sectionPath: .unread, hasSourceNote: hasSourceNote,
            indexFailed: indexFailed)
        if let refused = gate(input) { return (context, refused) }
        // The gate has refused each of these already; the fallback is unreachable.
        guard let pipeline, let volumeId = route.volumeId, let documentId = route.documentId,
              let dateline = context.dateline, let index else {
            return (context, .notChecked(.noDocumentIdentity))
        }
        var path: [String] = []
        do {
            if let structure = try await pipeline.cachedVolumeStructure(forVolumeId: volumeId) {
                path = documentSectionPath(in: structure, documentId: documentId)
                input.sectionPath = .path(path)
            } else {
                input.sectionPath = .noStructure
            }
        } catch {
            input.sectionPath = .readFailed
        }
        if let refused = gate(input) { return (context, refused) }

        let homes = documentHomes(header: context.header, dateline: dateline, sectionPath: path,
                                  index: index, roster: roster(), rollDates: context.rollDates)
        let openers = await enclosureOpeners(volumeId: volumeId, documentId: documentId,
                                             astCache: astCache, volumeURL: volumeURL)
        let all = homes + enclosureRolls(openers: openers, index: index)
        guard !all.isEmpty else { return (context, .noMatch) }
        return (context, .resolved(all, serialLabel: CentralFilesSerialLabel(homes: all)))
    }
}

// MARK: - HistoricalMonth

/// Month-name → number, shared by the classifier's dateline parsing.
enum HistoricalMonth {
    static func number(_ name: String) -> Int? {
        switch name.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")) {
        case "jan", "january":           return 1
        case "feb", "february":          return 2
        case "mar", "march":             return 3
        case "apr", "april":             return 4
        case "may":                      return 5
        case "jun", "june":              return 6
        case "jul", "july":              return 7
        case "aug", "august":            return 8
        case "sep", "sept", "september": return 9
        case "oct", "october":           return 10
        case "nov", "november":          return 11
        case "dec", "december":          return 12
        default:                         return nil
        }
    }
}
