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

// MARK: - TripPacketBuilder

/// Turns a set of documents into a ``TripPacketModel`` (#830 T-2).
///
/// ## What is shared with the Sources block, precisely
/// The scope doc says both entry points "feed the same aggregation: documents → parses →
/// resolutions → repository/RG/series rollup", and `CollectionGeneratedBlocks` already walks that
/// for the Sources block. Two things are shared rather than re-derived:
///
/// - **the display label** (`tripPacketLabel`) — so a packet group reads like a Sources-block
///   group, but for a lot's name, which the packet reads from the notes that cite it (L167);
/// - **the query** — both reach `IndexingPipeline.documentSourcesByKey`, so neither can see a
///   different set of source notes.
///
/// **The grouping key deliberately diverges** (Phase 1, §2b): the Sources block's key rides the
/// per-document file identifier for central files (it lands in `seriesName`), which is document
/// grain, not unit grain — measured, a 30-document pre-1950 project minted ~25 groups where a
/// researcher consults perhaps three classes. The packet's targets key on the FORM-AWARE unit
/// (`targetKey(for:category:)`), because a target is the thing a researcher asks an archivist
/// about.
///
/// What is NOT shared is the data-source *instance*. The collection blocks' data source
/// (`CollectionContentAssembly`'s, in FRUSCoreKit since FRUS Explorer Light's S18b) is built around
/// a collection's `BatchContext`, and the Project Home entry point has no collection — it works
/// over a project's engaged set. So the packet supplies its own thin conformance
/// (``TripPacketDataSource``) over the same pipeline calls. The parts that could drift are shared;
/// the part that cannot is not.
///
/// ## What it adds that the Sources block does not need
/// The packet needs three things the block never asked for: the provenance CATEGORY (which decides
/// the facility), the series NAID (which reaches NARA's own restriction and reference-unit data),
/// and each document's YEAR (for the A4 date test). The first now rides on `SourceRecord`; the
/// other two come from the resolver and the date metadata the data source already vends.
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-2
///   1.1 — Session 2026-08-22: #830 T-3, per-document cited file numbers for chapter 4
///   1.2 — Archive Visits Phase 1: form-aware target keys (§2b — the class grain for central
///          files, `lotFileNorm` folding for lots) and the pointed-at channel
///          (`external_citations` through ``TripPacketReferenceDataSource``)
///   1.3 — #1392 review: a central-file designation is cut back to the file it names
///          (`centralFileDesignation(_:)`), so the citation appendix's NARA template no longer
///          reads "file 611.93/12–854. Secret., …"
///   1.4 — Build 48: a lot's, a library's or a named series' designation passes through
///          `folderDesignation(_:)`, which refuses the word "File" or "Files" the parser's
///          box-or-file scan lands on inside a collection's name ("— file Files.")
///   1.5 — #1406: the build reads the documents' printed numbers once
///          (`documentNumbers(for:)`) and every citation names one, so `d373a` is cited as
///          Document 373a instead of with no number
///   1.6 — #1407 review, round 1: each drawn-from row carries its document's own day, from the
///          dates the build already reads
///   1.7 — #1489: documentation only — `centralFileDesignation(_:)`'s doc marks its worked
///          example and first measurement as pre-#1460, states the parser's rule after #1460 and
///          #1489 (with #1460's two ends of the scan, a date and a stranded class), and measures
///          the cut against today's parser
///   1.8 — #1515: `centralFileDesignation(_:)` keeps the stop of an abbreviation of initials
///          (`DEF 15–3 IRAN-U.S.`), which the crib printed as `IRAN-U.S`
///   1.9 — #1543: `.subjectNumericFile` is a central category. A central-file row worded through
///          the National Archives keeps the key index v64 gave it (`coll|National
///          Archives|<series>`), so no stored Archive Visit key moves, and a roster row with no
///          parsed designation takes `CollectionKeying.centralFileDesignation(parsed:note:)`
///   1.10 — #1692: a collection target is labelled by what all its documents share
///          (`sharedRecord(of:)`), and a lot its documents cite through the National Archives is
///          the target's own when every document cites it, else stated apart (`citedLots(in:)`),
///          each read under the record group its notes name. No key moves
///   1.11 — decision 62 (A15): a central file worded through the Department keys on the class the
///          index stores for it (`CollectionKeying.centralFilesClass(parsed:note:)` where the scan
///          reads none), so 688 notes keyed on their text key on their file
///   1.12 — 2026-10-27 (FRUS Explorer Light, S18b): the comments name the collection blocks' data source and
///          citation path where they now are, FRUSCoreKit's `CollectionContentAssembly`; no code changes
///   1.13 — 2026-11-06 (#1856, index version 73): `centralFileDesignation(_:)` tests sentence 2 alone,
///          through `SourceNoteParser.secondSentenceClassificationMarking(fromSourceNote:)`, now that
///          the note's marking is also read from later sentences; what it returns is unchanged
///   1.14 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit with its data source, public; both
///          builds take the bundled indexes the packet reads (``TripPacketIndexes``), from which the lots
///          resolve and the model's lookups read, where the app's stores were read through its overload of
///          the resolution and the model's defaults; the app passes its stores' (`TripPacket+App.swift`)
///   1.15 — 2026-11-24 (FRUS Explorer Light, S30b): documentation only — the two-list entry's caller,
///          `ArchiveVisitDerivation`, is the kit's, and the app passes its stores through its form of `derive`
///   1.16 — 2026-11-26 (L26, decision 191): the pointed-at channel leaves out the Central Foreign Policy
///          File's rows as it leaves out the class anchor's, so the packet lists what it listed before; it
///          reads the rule from `ExternalCitation.isInPacketChannel`, as the plan editor and the sparsity
///          query do
///   1.17 — 2026-11-28 (L63, decision 235): the pointed-at channel takes a footnote's central-file class,
///          keyed `class|` as a source note's is (`referenceKey(for:)`), so a class cited both ways is one
///          target; both channels label a class by `TripPacketModel.Target.classLabel(_:)`
///   1.18 — 2026-11-29 (L72, the owner's answer "By class"): a note of the Paris Peace Conference's own file,
///          Record Group 256, keys on the class of the Commission's scheme, `rg256|184.01102`, where it keyed on
///          its text, and its target is answered by RG 256's General Records; a Numerical File case number
///          keys on its case, `nf|4478` (the owner's answer "Take L72's picks", D), answered by the Numerical
///          File's series; and the class read takes the volume's year (`volumeYear:`), as the index's does
///   1.19 — 2026-12-05 (L105, #2073): a class the packet's rows print two ways is one target, keyed by the spelling
///          more of them print over both channels (`ArchiveVisitTargetKeys.sharedClassKeys(_:)`) and labelled by it;
///          the drawn-from rows are grouped once both channels' keys are read
///   1.20 — L167 (the owner's answer 741, decision 1150): a lot is labelled by the name FRUS prints just before its
///          number (``PrintedLotName``), and by the number alone where its notes print none or don't agree. It was
///          labelled by what the index stores as its first document's series, most often nothing or a box. No key moves
///   1.21 — 2026-12-22 (L171, the owner's answer 810): documentation only — the parser no longer hands over the word
///          "File" or "Files" alone, so `folderDesignation(_:)`'s doc says what it still leaves out, measured again
///   1.22 — 2026-12-28 (row L182, the owner's answer 930, "By series"; issue 2347): the National Archives' records go by series,
///          and a series lists its boxes. Each box from 10 up was a target of its own, and boxes 1 to 9 the series', since the
///          key was what the index stores, the series and the box in one name. A note that prints a records center's accession
///          goes by its number, where notes with no series stored shared one target, or one for each box number ("Box 70")
///          (`SourceNoteParser.place(of:parsed:)`, `ArchiveVisitTargetKeys.entryKeys(_:)`). A target keeps the keys its
///          documents had (`TripPacketModel.Target.formerKeys`), so a stored tier or note follows them
///   1.23 — 2026-12-28 (row L182): a target knows how many of its documents their notes put at the Washington National Records
///          Center, in Suitland, whichever archive the index gives them (`SourceNoteParser.isAtRecordsCenter(_:)`)
///   1.24 — 2026-12-28 (row L182, the owner's answer 949): a library's collection lists its boxes too, each under the words its
///          notes print before it (`SourceNoteParser.boxes(of:parsed:)`). No key and no label moves
///   1.25 — 2026-12-28 (row L182): so do a lot cited through the Department of State and an agency's own files, by the same rule
///   1.26 — 2026-12-28 (row L182, the owner's answer 950, "An entry per job"): each job number of the Central Intelligence Agency's is
///          a target, with its boxes, where all of the Agency's records were one, and the notes that print no number share one. They
///          stand in a group of their own (`ResearchFacility.centralIntelligenceAgency`)
///   1.27 — 2026-12-28 (row L182, the owner's answer 965, "By number"): an agency's own files whose notes name the Washington National
///          Records Center go by their shipment's number, and into the National Archives' target of that number where the visit has
///          one (`SourceNoteParser.shipment(of:parsed:)`). They shared a target by their files' name, whichever shipments they were from
///   1.28 — 2026-12-28 (row L182): a document's own line says its box where the file it gives leaves it out (`boxLeftOut(of:printed:)`)
///   1.29 — 2026-12-31 (row L214): a series that one volume names in two ways under one number is one entry (`ArchivalPlace.namedTwoWays(_:)`)
@MainActor
public enum TripPacketBuilder {

    /// Builds the packet model for a document set — both channels over the same list.
    ///
    /// **No app code calls this since #1423**: the packet sheet's document-list and collection
    /// seeds were its only callers, nothing constructed either, and both are deleted. A plan's
    /// packet goes through the two-list entry below, from `ArchiveVisitDerivation`, with no
    /// question. It is kept because the builder's tests drive the model through it; a new app
    /// caller should make a plan instead, or it brings back a topic seeded at render time.
    ///
    /// - Parameters:
    ///   - documents: the reading list — a project's engaged set, or a collection's documents.
    ///   - researchQuestion: seeds the inquiry's topic sentence (D8).
    ///   - dataSource: the same source the collection blocks use, refined with the packet's
    ///     one extra query (the refs channel).
    ///   - indexes: the bundled indexes the packet reads, as the two-list entry below reads them.
    ///
    /// `@MainActor`, matching `CollectionGeneratedBlockDataSource` and every existing caller of it:
    /// the heavy work happens inside the awaited pipeline calls, off the main thread.
    public static func build(
        documents: [(volumeId: String, documentId: String)],
        researchQuestion: String?,
        dataSource: some TripPacketReferenceDataSource,
        indexes: TripPacketIndexes
    ) async -> TripPacketModel {
        await build(sourceDocuments: documents, referenceDocuments: documents,
                    researchQuestion: researchQuestion, dataSource: dataSource, indexes: indexes)
    }

    /// The §5 two-list seam (Archive Visits Phase 3): an Archive Visit plan's per-document
    /// contribution flags project into TWO document lists — the documents whose own source
    /// notes feed the drawn-from channel, and the documents whose footnotes feed the
    /// pointed-at channel. The flags are resolved HERE, at the boundary, never threaded
    /// through the build loops — #783's separation held at the seam rather than by
    /// discipline inside it. The one-list entry above is the case where both lists are the
    /// same reading list, which only the tests now build.
    ///
    /// `indexes` are the bundled indexes the packet reads, as the host loaded them: each lot resolves
    /// through their archival three (``ArchivalResolver/documentResolution(lotFile:indexes:)``), and the
    /// model reads its series facts, divided lots, substitutes and footnote-only lots from them. The app
    /// passes its stores' (`TripPacketIndexes.bundled`, through its form of `ArchiveVisitDerivation.derive`).
    ///
    /// `indexedVolumeIds` are the volumes the host has indexed, for the two counts of what was read: the documents with no
    /// source note, and the documents whose footnotes were read. `nil` counts every document given, for a caller that gives only
    /// what it has read. A plan synced from another device gives documents of volumes this one hasn't indexed, and until row
    /// L175 both counts took them in: "FRUS Explorer read the footnotes of 12 documents" where it had read 9.
    public static func build(
        sourceDocuments: [(volumeId: String, documentId: String)],
        referenceDocuments: [(volumeId: String, documentId: String)],
        researchQuestion: String?,
        dataSource: some TripPacketReferenceDataSource,
        indexes: TripPacketIndexes,
        indexedVolumeIds: Set<String>? = nil
    ) async -> TripPacketModel {
        /// Whether the host has read a document's volume. A volume it hasn't indexed gives no source note and no footnotes, and
        /// its documents were counted as having none.
        func isRead(_ document: (volumeId: String, documentId: String)) -> Bool {
            indexedVolumeIds?.contains(document.volumeId) ?? true
        }
        // The seeded set — for the year test and the date lookups. A document contributes its
        // date whichever channel it feeds, so the pre-1946 flag describes the plan's seeds.
        var seenKeys = Set<String>()
        let allDocuments = (sourceDocuments + referenceDocuments).filter {
            seenKeys.insert("\($0.volumeId)/\($0.documentId)").inserted
        }

        let records = await dataSource.documentSources(for: sourceDocuments)
        let dates = await dataSource.dateMetadata(for: allDocuments)
        let externalCitations = await dataSource.externalCitations(for: referenceDocuments)
        // The volumes' printed numbers, which every citation below names (#1406).
        let printedNumbers = await dataSource.documentNumbers(for: allDocuments)

        let recordsByKey = Dictionary(
            records.map { ("\($0.volumeId)/\($0.documentId)", $0) },
            uniquingKeysWith: { first, _ in first })

        // ── The drawn-from channel, under the FORM-AWARE keys of §2b. Phase 0's packet
        // grouped by `tripPacketGroupKey`, which is the Sources block's key — and for
        // central files that key rides the per-document file identifier (it lands in
        // `seriesName`), so a 30-document pre-1950 project minted ~25 "targets" where a
        // researcher consults perhaps three classes. The target grain is the UNIT a
        // researcher asks an archivist about: the class for central files, the lot for lot
        // files (folded by `lotFileNorm`, the same normalizer `external_citations` stores,
        // so the two channels merge exactly), the repository|collection pair for libraries,
        // and the raw text when nothing parsed — claim-free, because the claim lives on the
        // seeding (§2).
        var grouped: [String: (record: CollectionGeneratedBlocks.SourceRecord,
                               label: String,
                               lotAsPrinted: String?,
                               records: [CollectionGeneratedBlocks.SourceRecord],
                               documents: [TripPacketModel.Group.DocumentRef])] = [:]
        var order: [String] = []
        // Each placed document's row, grouped once every row's key is known: a class the rows print two ways is
        // one target, under the spelling more of them print, whichever channel prints which (L105, #2073).
        var placedRows: [(keyed: (key: String, label: String, lotAsPrinted: String?),
                          record: CollectionGeneratedBlocks.SourceRecord,
                          place: ArchivalPlace?,
                          boxes: PrintedBoxes?,
                          document: TripPacketModel.Group.DocumentRef)] = []
        // The substitute lookup's input, one entry per PLACED document. A document with no
        // indexed source note contributes nothing rather than a nil: it was never testable,
        // and counting it as a tested miss would understate the coverage report. The year
        // rides along because it, not the number's form, is what separates the two
        // substitute routes; the document key is what lets the per-seeding markers land.
        var citedFiles: [MandatorySubstitutes.CitedFile] = []
        let parser = SourceNoteParser()
        for document in sourceDocuments {
            let documentKey = "\(document.volumeId)/\(document.documentId)"
            guard let record = recordsByKey[documentKey] else {
                continue   // no source note indexed — counted as unresolved below
            }
            // One parse per document, consumed twice: the substitute lookup keeps its
            // deliberately-narrow central-file identifier, and the seeding row keeps
            // whatever file or folder designation the note carries.
            let parsed = parser.parse(record.rawText)
            citedFiles.append(.init(
                identifier: Self.centralFileIdentifier(from: parsed),
                year: dates[documentKey].flatMap { Int($0.dateISO.prefix(4)) },
                documentKey: documentKey))
            let category = record.citationEra.map {
                SourceProvenanceCategory.from(citationEra: $0, repository: record.repository)
            }
            // Where a note of the National Archives' or the Central Intelligence Agency's says its document is, or an agency's that
            // cites a shipment by its number: what its target goes by, and its box (row L182).
            let place = Self.place(of: record, parsed: parsed)
            let keyed = Self.targetKey(for: record, category: category, parsed: parsed, place: place)
            let boxes = SourceNoteParser.boxes(of: record.rawText, parsed: parsed)
            // The parse's own designation, else the one the central-files rule reads from the
            // note (#1543): a citation worded through the National Archives parses as a
            // record-group collection, which carries no designation, and one the class grammar
            // refuses (`AID (US) S VIET`) stores none.
            let designation = Self.fileDesignation(from: parsed)
                ?? CollectionKeying.centralFileDesignation(parsed: parsed, note: record.rawText)
            placedRows.append((keyed, record, place, boxes, .init(
                volumeId: document.volumeId,
                documentId: document.documentId,
                citation: dataSource.citation(volumeId: document.volumeId,
                                              documentId: document.documentId,
                                              printedNumber: printedNumbers[documentKey]),
                fileDesignation: designation,
                documentDay: dates[documentKey].flatMap {
                    DecimalFileSegment.DocumentDay(iso: $0.dateISO, precision: $0.precision)
                },
                sourceNote: record.rawText,
                box: record.repository == nil || place == nil ? Self.boxLeftOut(of: designation, printed: boxes) : place?.box)))
        }
        // The key each such target is listed under: a series, or a job, that its notes print two ways is one target, and so is a
        // shipment, whether a note gives its record group or not.
        let entryKeys = ArchiveVisitTargetKeys.entryKeys(placedRows.compactMap { row in
            row.place.map { (key: row.keyed.key, place: $0, lot: row.record.lotFile) }
        })
        var places: [String: [(place: ArchivalPlace, record: CollectionGeneratedBlocks.SourceRecord)]] = [:]
        var printedBoxes: [String: [NoteBoxes]] = [:], atRecordsCenter: [String: Int] = [:]

        // The pointed-at channel's rows (below), in the packet's channel, and the key each carries: with the
        // drawn-from rows', what picks the one key a class printed two ways is listed under.
        let referenceRows = referenceDocuments.map { document in
            (document: document,
             citations: (externalCitations["\(document.volumeId)/\(document.documentId)"] ?? [])
                .filter(\.isInPacketChannel))
        }
        let sharedClassKeys = ArchiveVisitTargetKeys.sharedClassKeys(
            placedRows.map(\.keyed.key) + referenceRows.flatMap { $0.citations.map { Self.referenceKey(for: $0).key } })
        // Each lot's footnotes, for the name they print before its number (L167).
        let lotFootnotes = Dictionary(grouping: referenceRows.flatMap(\.citations), by: { Self.referenceKey(for: $0).key })
            .filter { $0.key.hasPrefix("lot|") }
            .mapValues { notes in notes.map { (lot: $0.lotFile, text: $0.rawText) } }
        for row in placedRows {
            let key = row.place.flatMap { entryKeys[$0.identity] } ?? sharedClassKeys[row.keyed.key] ?? row.keyed.key
            if let place = row.place {
                places[key, default: []].append((place, row.record))
            } else if let printed = row.boxes {
                printedBoxes[key, default: []].append(NoteBoxes(printed))
            }
            if SourceNoteParser.isAtRecordsCenter(row.record.rawText) { atRecordsCenter[key, default: 0] += 1 }
            if grouped[key] == nil {
                grouped[key] = (row.record, Self.label(of: key, keyed: row.keyed.key, label: row.keyed.label),
                                row.keyed.lotAsPrinted, [], [])
                order.append(key)
            } else if grouped[key]?.record.repository == nil, row.record.repository != nil {
                // A shipment is the National Archives' where any of its notes says so, whichever comes first.
                grouped[key]?.record = row.record
            }
            grouped[key]?.records.append(row.record)
            grouped[key]?.documents.append(row.document)
        }

        var citedLots: [String: TripPacketModel.CitedLots] = [:]
        var boxes: [String: TripPacketModel.GroupBoxes] = [:]
        let groups = order.compactMap { key -> (key: String, label: String,
                                                category: SourceProvenanceCategory?,
                                                repository: String?,
                                                lotAsPrinted: String?,
                                                resolution: ArchivalResolution?,
                                                documents: [TripPacketModel.Group.DocumentRef])? in
            guard let entry = grouped[key] else { return nil }
            let record = entry.record
            // The parser's own classification, never a second one derived from the parsed fields.
            let category = record.citationEra.map {
                SourceProvenanceCategory.from(citationEra: $0, repository: record.repository)
            }
            var label = entry.label
            var lotAsPrinted = entry.lotAsPrinted
            // The WHOLE resolution — reducing it to `.naId` here is exactly what starved chapters
            // 2, 3, 5 and 6 of the fields the app already knows.
            var resolution = ArchivalResolver.documentResolution(lotFile: record.lotFile,
                                                                 indexes: indexes.archival)
            // The Commission's file is RG 256's General Records, and a case is the Numerical File's, which no lot
            // resolves (L72).
            if key.hasPrefix("rg256|") { resolution = ParisPeaceRecords.generalRecordsResolution }
            if key.hasPrefix("nf|") { resolution = TripPacketBuilder.numericalFileResolution }
            // A library's, a lot's or an agency's; those of an entry that goes by its place are below.
            if let printed = printedBoxes[key] { boxes[key] = Self.boxes(of: printed) }
            // #1692: a collection's key is its repository and series, so its documents can differ
            // in everything else the label names. It names what they all share, and a lot cited
            // through the National Archives speaks for the target only when every document cites
            // it; otherwise each lot is stated apart.
            if key.hasPrefix("coll|") {
                // An agency's own note of a shipment gives no archive and no record group, and takes none away.
                let shared = Self.sharedRecord(of: entry.records.filter { $0.repository == record.repository })
                label = CollectionGeneratedBlocks.tripPacketLabel(for: shared)
                let rows = places[key] ?? []
                if !rows.isEmpty {
                    label = Self.entryLabel(of: rows, shared: shared)
                    boxes[key] = Self.boxes(of: rows.map { NoteBoxes(place: $0.place, record: $0.record) })
                }
                if record.repository == Self.centralIntelligenceAgency {
                    // Its job number stands where a lot's does in the index, and is no lot of the Department of State's.
                    lotAsPrinted = nil
                    resolution = nil
                } else if record.repository == Self.nationalArchives {
                    var lots = Self.citedLots(in: entry.records, indexes: indexes.archival)
                    let noted = rows.map { (lot: Self.lotFold($0.record.lotFile ?? ""), boxes: NoteBoxes(place: $0.place, record: $0.record)) }
                    if lots.count == 1, let lot = lots.first, lot.documentCount == entry.records.count {
                        lotAsPrinted = lot.lotAsPrinted
                        resolution = lot.resolution
                        citedLots[key] = .init(recordGroups: lot.recordGroups)
                    } else {
                        lotAsPrinted = nil
                        resolution = nil
                        // Each lot's boxes stand with it, and the rest with the target.
                        for index in lots.indices {
                            let lot = Self.lotFold(lots[index].lotAsPrinted)
                            lots[index].boxes = Self.boxes(of: noted.filter { $0.lot == lot }.map { $0.boxes }).lines
                        }
                        boxes[key] = .init(lines: Self.boxes(of: noted.filter { $0.lot.isEmpty }.map { $0.boxes }).lines,
                                           documentsWithout: noted.filter { $0.boxes.numbers.isEmpty }.count)
                        if !lots.isEmpty { citedLots[key] = .init(parts: lots) }
                    }
                }
            }
            // L167 (the owner's answer 741): a lot is called by the name FRUS prints just before its number. Its source
            // notes decide first, and its footnotes only where they print none or don't agree: counted together, the
            // footnotes would take away names the source notes agree on.
            if key.hasPrefix("lot|") {
                label = CollectionGeneratedBlocks.tripPacketLabel(
                    for: record,
                    lotName: PrintedLotName.agreed(in: entry.records.map { ($0.lotFile, $0.rawText) })
                        ?? PrintedLotName.agreed(in: lotFootnotes[key] ?? []))
            }
            return (key: key,
                    label: label,
                    category: category,
                    repository: record.repository,
                    lotAsPrinted: lotAsPrinted,
                    resolution: resolution,
                    documents: entry.documents)
        }

        // The groups whose documents the Department of State still holds (row L175, the owner's answer 816). A target of the
        // Central Foreign Policy File is one note's own words, or one film number, so its documents are all the
        // Department's or none is: over the series at index version 81, no target holds both kinds.
        let stillAtState = Set(groups.filter { group in
            guard group.category == .centralForeignPolicyFile, let entry = grouped[group.key] else { return false }
            return zip(entry.records, entry.documents).allSatisfy { record, document in
                ForeignPolicyFileCustody(note: record.rawText,
                                         year: dates[document.id].flatMap { Int($0.dateISO.prefix(4)) }).isStateDepartment
            }
        }.map(\.key))

        // A lot citation that produced no series is exactly A4's "lot numbers do not always carry
        // over" case. Counted at GROUP grain, because the criterion is about the citation.
        let unresolvedLots = groups.filter { $0.category == .lotFile && $0.resolution == nil }.count

        // ── The pointed-at channel (§2): footnotes citing archival units FRUS did not print
        // from. Lot, library and central-file class citations. The class was left out until
        // L63 (#784's scope, against a flood of the corpus's commonest footnote idiom). Keyed at
        // the class grain it is no flood: over a full index at version 76 a visit of a whole volume
        // gains a median of 2 targets (4,859 on 44,155 over the 553 volumes), and the owner took it
        // in (decision 235). The Central Foreign Policy File's anchor (decision 191,
        // index version 76) is still left out: its rows name no collection, so every one of them
        // would key to the one "Department of State" target. Keys share the drawn-from vocabulary
        // above, so a unit cited both ways becomes ONE target with both claims itemized inside it.
        var refGrouped: [String: (form: TripPacketModel.Target.Form, label: String,
                                  repository: String?, lotAsPrinted: String?,
                                  seedings: [TripPacketModel.RefSeeding])] = [:]
        var refOrder: [String] = []
        var documentsWithReferences = 0
        for (document, relevant) in referenceRows {
            let documentKey = "\(document.volumeId)/\(document.documentId)"
            guard !relevant.isEmpty else { continue }
            documentsWithReferences += 1
            for citation in relevant {
                let keyed = Self.referenceKey(for: citation)
                let key = sharedClassKeys[keyed.key] ?? keyed.key
                if refGrouped[key] == nil {
                    refGrouped[key] = (keyed.form, Self.label(of: key, keyed: keyed.key, label: keyed.label),
                                       citation.repository, keyed.lotAsPrinted, [])
                    refOrder.append(key)
                }
                refGrouped[key]?.seedings.append(.init(
                    volumeId: document.volumeId,
                    documentId: document.documentId,
                    noteOrdinal: citation.noteOrdinal,
                    citation: dataSource.citation(volumeId: document.volumeId,
                                                  documentId: document.documentId,
                                                  printedNumber: printedNumbers[documentKey]),
                    // The label the volume printed, stored beside the ordinal at harvest
                    // (#1322). Never `noteOrdinal + 1`: the ordinal skips the document's own
                    // source note, so that arithmetic was reliably one low in post-1945
                    // documents and arbitrarily wrong elsewhere.
                    footnoteLabel: citation.noteLabel,
                    rawText: citation.rawText,
                    inherited: citation.inherited))
            }
        }
        let references = refOrder.compactMap { key -> (key: String,
                                                       form: TripPacketModel.Target.Form,
                                                       label: String, repository: String?,
                                                       lotAsPrinted: String?,
                                                       seedings: [TripPacketModel.RefSeeding])? in
            guard let entry = refGrouped[key] else { return nil }
            // A lot only footnotes cite takes the name they print (L167).
            let lotName = PrintedLotName.agreed(in: lotFootnotes[key] ?? [])
            return (key: key, form: entry.form, label: [lotName, entry.label].compactMap { $0 }.joined(separator: ", "),
                    repository: entry.repository, lotAsPrinted: entry.lotAsPrinted,
                    seedings: entry.seedings)
        }

        return TripPacketModel.build(
            groups: groups,
            documentYears: allDocuments.map { document in
                dates["\(document.volumeId)/\(document.documentId)"]
                    .flatMap { Int($0.dateISO.prefix(4)) }
            },
            citedFiles: citedFiles,
            unresolvedLotCount: unresolvedLots,
            // Source-channel documents that print no source note. Reported rather than
            // dropped — the coverage report says so, because a packet silently covering part of a
            // reading list reads as a clean bill of health for the rest. A document of a volume that isn't indexed may
            // print one: the report's first line says how many of those there are.
            unresolvedDocumentCount: sourceDocuments.filter {
                isRead($0) && recordsByKey["\($0.volumeId)/\($0.documentId)"] == nil
            }.count,
            researchQuestion: researchQuestion,
            facts: indexes.facts(forNaId:),
            substitutes: indexes.substitutes(citedFiles:),
            references: references,
            // Scanned means the documents whose volume the host has indexed, so that their footnotes
            // could be read. The report's job is to keep a thin
            // channel reading as sparse data (references sit on a small minority of
            // documents corpus-wide), never as a failed scan.
            referenceCoverage: .init(documentsWithReferences: documentsWithReferences,
                                     documentsScanned: referenceRows.filter { isRead($0.document) || !$0.citations.isEmpty }.count),
            claimants: indexes.claimants(forRawLot:),
            lotResolution: indexes.lotResolution(lotFile:),
            citedLots: citedLots,
            stillAtState: stillAtState,
            boxes: boxes,
            formerKeys: places.mapValues { rows in Set(rows.map { Self.storedKey(of: $0.record) }) },
            atRecordsCenter: atRecordsCenter)
    }

    // MARK: - The National Archives by series, and the Central Intelligence Agency by job (row L182)

    /// The repository the index gives every note of the National Archives' and of its records centers.
    nonisolated static let nationalArchives = "National Archives"

    /// The repository the index gives every note of the Central Intelligence Agency's.
    nonisolated static let centralIntelligenceAgency = "Central Intelligence Agency"

    /// What a note says of its place, where its target goes by that and not by the repository and the series the index stores: a
    /// National Archives note's and the Central Intelligence Agency's, and the shipment that an agency's own files are cited in, which
    /// the index gives no archive (`SourceNoteParser.shipment(of:parsed:)`, the owner's answer 965). `nil` for any other note.
    private static func place(of record: CollectionGeneratedBlocks.SourceRecord, parsed: ParsedSourceNote) -> ArchivalPlace? {
        switch record.repository {
        case nationalArchives, centralIntelligenceAgency: return SourceNoteParser.place(of: record.rawText, parsed: parsed)
        case nil: return SourceNoteParser.shipment(of: record.rawText, parsed: parsed)
        default: return nil
        }
    }

    /// The key such a note's target had before: a National Archives note's while each box of a series was a target of its own, the
    /// series and the box as the index stores them, in one name; the Agency's one key, which names no job; and an agency's files' name.
    static func storedKey(of record: CollectionGeneratedBlocks.SourceRecord) -> String {
        "coll|\(record.repository ?? "")|\(record.seriesName ?? "")"
    }

    /// What such a note's own target is called in its key, before the notes of one entry are read together: the series as the parse
    /// gives it, without the mark that ends it, so that a target with no box keeps the key it had; an accession where the parse names
    /// no series; the record group; a job; or, for the Agency's notes that print no number, that. The Agency's old key is none of
    /// these, so a choice saved on all of its records is never read as one on the last.
    static func entryName(of place: ArchivalPlace, parsed: ParsedSourceNote) -> String {
        switch place.unit {
        case .series(let name): return name
        case .accession(let accession):
            if case .naraCollection(_, let series?, _, _) = parsed, series.contains(accession.printed) {
                return series.trimmingCharacters(in: CharacterSet(charactersIn: ",;:").union(.whitespaces))
            }
            return "FRC \(accession.printed)"
        case .recordGroup: return "RG \(place.recordGroup)"
        case .job(let job): return "Job \(job.printed)"
        case .agency: return "No job number"
        }
    }

    /// Such a target's label: "Tehran Embassy Files, RG 84, National Archives", "OSD Files, FRC 330–76–0197, RG 330,
    /// National Archives", or "RG 263, National Archives" where its notes name nothing in the record group; "DDO Files, Job
    /// 79–01228A, Central Intelligence Agency", or "No job number, Central Intelligence Agency"; or "OSD Files, FRC 330–780002",
    /// where the visit has only an agency's own notes of the shipment, which name no archive.
    ///
    /// A series is called as most of its notes print it. An accession is called by the name more than half of its notes print
    /// just before the number, as a lot is (``PrintedLotName``), then by the number as most of them print it, the longer of two
    /// as common. Where they print no such name, all that more than half of them print before the number stands for it:
    /// "Department of the Treasury, Office of the Assistant Secretary for International Affairs". So is a job, whose notes print an
    /// office's files before its number, or "Files" alone, which names none. The lot and the record group are named where every
    /// note gives the same one, and a series the notes call by its lot alone ("Lot File 81D286") doesn't name it twice.
    static func entryLabel(of rows: [(place: ArchivalPlace, record: CollectionGeneratedBlocks.SourceRecord)],
                           shared: CollectionGeneratedBlocks.SourceRecord) -> String {
        // What more than half of the notes print before the number: an accession's office, or a job's files.
        let sharedOffice = PrintedLotName.closedUp(ArchivalPlace.sharedWords(of: rows.map { $0.place.wordsBeforeNumber }))
        // A number as most of the notes print it, the longer of two as common.
        func commonestNumber(_ printed: [String]) -> String? {
            Dictionary(grouping: printed) { $0 }.mapValues { $0.count }.min { ($1.value, $1.key.count, $0.key) < ($0.value, $0.key.count, $1.key) }?.key
        }
        var name: String?, lot = shared.lotFile
        switch rows.first?.place.unit {
        case .series:
            name = ArchivalPlace.commonest(rows.compactMap { row -> String? in
                guard case .series(let printed) = row.place.unit else { return nil }
                return printed
            })
        case .accession:
            let cited = rows.compactMap { row -> (number: String, text: String)? in
                guard case .accession(let accession) = row.place.unit else { return nil }
                return (accession.printed, row.record.rawText)
            }
            let office = PrintedLotName.agreed(beforeAccession: cited) ?? sharedOffice
            name = [office, commonestNumber(cited.map { $0.number }).map { "FRC \($0)" } ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
        case .job:
            name = PrintedLotName.isKindAlone(sharedOffice) ? nil : sharedOffice
            // A label gives a job number where it gives a lot's, as the index keeps one (`CollectionGeneratedBlocks`).
            lot = commonestNumber(rows.compactMap { row -> String? in
                guard case .job(let job) = row.place.unit else { return nil }
                return job.printed
            })
        case .agency:
            name = String(localized: "archiveVisit.target.noJob", defaultValue: "No job number")
        case .recordGroup, nil: name = nil
        }
        if case .series = rows.first?.place.unit, let cited = lot, !cited.isEmpty,
           name.map(ArchivalPlace.compared)?.contains(lotFold(cited).lowercased()) == true { lot = nil }
        return CollectionGeneratedBlocks.tripPacketLabel(
            for: .init(volumeId: shared.volumeId, documentId: shared.documentId, repository: shared.repository,
                       recordGroup: shared.recordGroup, lotFile: lot, seriesName: nil, rawText: shared.rawText),
            lotName: name)
    }

    /// The boxes one note prints, what it prints before them, and what they are numbered within: two notes of one target share a
    /// line where that is the same.
    struct NoteBoxes {
        let numbers: [String], words: String, numbering: String

        /// A National Archives note's. Boxes are numbered within an accession, a lot and an entry of the finding aids, so notes that
        /// print one share a line however they word the rest: "1973–77, Entry 5403" and "Entry 5403" are one. Others share it where
        /// they print the same words. The lot is left out of the words, since the target or the lot's own lines give it.
        ///
        /// Or the Central Intelligence Agency's, whose boxes are numbered within a job.
        init(place: ArchivalPlace, record: CollectionGeneratedBlocks.SourceRecord) {
            let lot = (record.lotFile ?? "").isEmpty ? nil : record.lotFile, printed = place.wordsBeforeBox(withoutLot: lot)
            numbers = place.box.map { [$0] } ?? []
            switch place.unit {
            case .accession, .job: (words, numbering) = ("", "number")
            case .agency: (words, numbering) = (printed, Self.sameWords(printed))
            case .series, .recordGroup:
                words = printed
                numbering = lot.map { "lot|\(TripPacketBuilder.lotFold($0))" } ?? place.entryNumber.map { "entry|\($0)" } ?? Self.sameWords(printed)
            }
        }

        /// A library's note's, or one's that cites a lot through the Department of State or an agency's own files. The words are all
        /// that says which boxes are numbered together: *National Security Affairs* has a box 38 of its *Trip File* and another of its
        /// *Subject File*. A lot's notes seldom print any (91 of the 1,543 that print a box), so its boxes nearly always share a line.
        init(_ printed: PrintedBoxes) {
            numbers = printed.numbers
            words = printed.wordsBefore
            numbering = Self.sameWords(printed.wordsBefore)
        }

        private static func sameWords(_ words: String) -> String { "words|\(ArchivalPlace.compared(words))" }
    }

    /// The boxes of `notes`, a line for those numbered together (``TripPacketModel/BoxLine``), and how many of the notes print none.
    static func boxes(of notes: [NoteBoxes]) -> TripPacketModel.GroupBoxes {
        let lines = Dictionary(grouping: notes.filter { !$0.numbers.isEmpty }, by: \.numbering).values.map { line in
            // One box printed two ways, "H–116" and "H116", or "SR–094" and "SR 94", is listed once.
            let printed = Dictionary(grouping: line.flatMap(\.numbers), by: boxCompared).values.compactMap(ArchivalPlace.commonest)
            // The files print some names with a space beside a dash: "NSC Institutional Files (H -Files)".
            var words = ArchivalPlace.sharedWords(of: line.map { PrintedLotName.closedUp($0.words) })
            // A short name stands in parentheses after a file's own, "NSC Institutional Files (H-Files)". Here it opens the line, and
            // stands without them: "H-Files: boxes 21 and 42".
            words = words.replacingOccurrences(of: #"^\(([^()]+)\)"#, with: "$1", options: .regularExpression)
            // The entry number is what numbers these boxes together, so it's said where the words they share leave it out.
            if ArchivalPlace.entry(in: words) == nil,
               let entry = ArchivalPlace.commonest(line.compactMap { ArchivalPlace.entry(in: $0.words)?.printed }) {
                words = words.isEmpty ? entry : "\(words), \(entry)"
            }
            return TripPacketModel.BoxLine(words: words, boxes: printed.sorted(by: inBoxOrder))
        }
        return .init(lines: lines.sorted { ($0.words == $1.words) ? inBoxOrder($0.boxes[0], $1.boxes[0]) : inPrintedOrder($0.words, $1.words) },
                     documentsWithout: notes.filter(\.numbers.isEmpty).count)
    }

    /// The box a note prints where the file its document's line gives leaves it out: 1, of "MSA – FOA Director’s files, FRC 56 A 632,
    /// box 1, “Bureau of the Budget 1953”", whose file is read as "FRC 56 A 632" (`frus1952-54v01p1` d167). A library's file is
    /// the box itself, or names it, so 25 of the 18,864 such notes that print a box need this, in five volumes (counted 2026-12-28).
    private static func boxLeftOut(of designation: String?, printed: PrintedBoxes?) -> String? {
        guard let printed, printed.numbers.count == 1,
              designation?.range(of: #"\bbox"#, options: [.regularExpression, .caseInsensitive]) == nil else { return nil }
        return printed.numbers[0]
    }

    /// What two forms of one box's number share: its letters and digits (`ArchivalPlace.compared(_:)`), without zeros before a number.
    private static func boxCompared(_ box: String) -> String {
        ArchivalPlace.compared(box).replacingOccurrences(of: #"(?<!\d)0+(?=\d)"#, with: "", options: .regularExpression)
    }

    /// Whether box `one` stands before box `other` in a list: by its letters, then by its number, whatever is printed between them,
    /// so that "SR–088" stands before "SR 94".
    private static func inBoxOrder(_ one: String, _ other: String) -> Bool { inPrintedOrder(boxCompared(one), boxCompared(other)) }

    /// Whether `one` stands before `other` in a list, their numbers read as numbers: box 9 before 10, and 1950 before 1953.
    private static func inPrintedOrder(_ one: String, _ other: String) -> Bool {
        let order = one.compare(other, options: [.numeric, .caseInsensitive])
        return order == .orderedSame ? one < other : order == .orderedAscending
    }

    /// A lot's number as the bundled lookups compare it.
    private nonisolated static func lotFold(_ lot: String) -> String { LotResolutionAcceptance.foldControlNumber(lot) }

    // MARK: - A collection's documents (#1692)

    /// A record carrying what every one of `records` shares, for a collection target's label:
    /// the repository and series its key names, and the lot and record group only where every
    /// document names the same one.
    ///
    /// The label was the first document's. Built over every document a full v69 index stores
    /// under the key (2026-10-20), `coll|National Archives|ARA Files` read "ARA Files, Lot 70 D
    /// 150, RG 59, National Archives" over documents citing four other lots, and the key with no
    /// series, 609 documents, read "RG 111, National Archives" over documents of sixteen other
    /// record groups. A Central Intelligence Agency target, whose job number the index stores as
    /// its lot, named its first document's job over every other the same way. Lots are compared
    /// as the bundled lookups fold them (`LotResolutionAcceptance.foldControlNumber`), so `83D066`
    /// and `83D66` are one lot.
    public static func sharedRecord(
        of records: [CollectionGeneratedBlocks.SourceRecord]
    ) -> CollectionGeneratedBlocks.SourceRecord {
        guard let first = records.first else {
            return .init(volumeId: "", documentId: "", repository: nil, recordGroup: nil,
                         lotFile: nil, seriesName: nil, rawText: "")
        }
        func lotFold(_ record: CollectionGeneratedBlocks.SourceRecord) -> String {
            LotResolutionAcceptance.foldControlNumber(record.lotFile ?? "")
        }
        func recordGroup(_ record: CollectionGeneratedBlocks.SourceRecord) -> String? {
            CollectionKeying.bareRG(record.recordGroup)
        }
        let sharesLot = records.allSatisfy { lotFold($0) == lotFold(first) }
        let sharesRecordGroup = records.allSatisfy { recordGroup($0) == recordGroup(first) }
        return .init(volumeId: first.volumeId, documentId: first.documentId,
                     repository: first.repository,
                     recordGroup: sharesRecordGroup ? first.recordGroup : nil,
                     lotFile: sharesLot ? first.lotFile : nil,
                     seriesName: first.seriesName, rawText: first.rawText,
                     citationEra: first.citationEra)
    }

    /// The lots `records` cite through the National Archives, each with how many of them cite it,
    /// the record groups their notes name and the lot's one series where the bundle holds it under
    /// them, in the order their first document was placed (#1692).
    ///
    /// The record-group rule is Source Explorer's (`TripPacketModel.lotFact(heldUnder:answers:)`).
    /// A divided lot has no one series (`ArchivalResolver.documentResolution(lotFile:indexes:)`, over
    /// `indexes`); its claimants are read by the model, under the same rule.
    public static func citedLots(
        in records: [CollectionGeneratedBlocks.SourceRecord],
        indexes: ArchivalIndexes
    ) -> [TripPacketModel.CitedLots.Part] {
        var order: [String] = []
        var byLot: [String: (lotAsPrinted: String, count: Int, recordGroups: Set<String>)] = [:]
        for record in records {
            guard let lot = record.lotFile?.trimmingCharacters(in: .whitespaces), !lot.isEmpty
            else { continue }
            let fold = LotResolutionAcceptance.foldControlNumber(lot)
            if byLot[fold] == nil {
                byLot[fold] = (lot, 0, [])
                order.append(fold)
            }
            byLot[fold]?.count += 1
            if let recordGroup = record.recordGroup {
                let number = SourceExplorerProvenance.recordGroupNumber(recordGroup)
                if !number.isEmpty { byLot[fold]?.recordGroups.insert(number) }
            }
        }
        return order.compactMap { fold in
            guard let lot = byLot[fold] else { return nil }
            let resolution = ArchivalResolver.documentResolution(lotFile: lot.lotAsPrinted, indexes: indexes)
                .flatMap {
                    TripPacketModel.lotFact(heldUnder: $0.recordGroup, answers: lot.recordGroups)
                        ? $0 : nil
                }
            return .init(lotAsPrinted: lot.lotAsPrinted, documentCount: lot.count,
                         recordGroups: lot.recordGroups, resolution: resolution)
        }
    }

    // MARK: - Target keys (§2b)

    /// The form-aware, claim-free key for a drawn-from source record, with its display label
    /// and — for lots — the citation as printed, which the claimants lookup folds itself.
    ///
    /// | form | key | why this grain |
    /// |---|---|---|
    /// | central file | `class\|611.51` | the class is what a researcher consults; the file number is the seeding's detail |
    /// | central file through the National Archives | `coll\|National Archives\|Central Files 1970–73` | the key index v64 gave the row, kept so a stored plan row stays on its target (#1543) |
    /// | a National Archives series | `coll\|National Archives\|Tehran Embassy Files` | the series is what a researcher asks for, and lists its boxes (row L182) |
    /// | a records center's accession | `coll\|National Archives\|FRC 330–76–0197` | the number a request names, where the note names no series |
    /// | a shipment that an agency's own files are cited in | `coll||FRC 330–780002` | the same number, where no note of the visit gives it an archive (row L182, the owner's answer 965) |
    /// | a job of the Central Intelligence Agency's | `coll\|Central Intelligence Agency\|Job 79–01228A` | the number a request to it names (row L182, the owner's answer 950) |
    /// | lot file | `lot\|60D627` | `lotFileNorm`, the normalizer `external_citations` stores — merge parity by construction |
    /// | library / collection | `coll\|repo\|series` | the box/folder is the seeding's detail |
    /// | unparsed | `r\|<raw>` | distinct notes must never merge on a guess |
    ///
    /// The model reads these prefixes back into ``TripPacketModel/Target/Form`` — the two
    /// switch statements must agree, and `TripPacketBuilderTests` pins the round trip.
    ///
    /// **A central file worded through the Department keys on the class the index stores for it**
    /// (decision 62, A15): the kit's citation scan (`SourceNoteParser.decimalClassLocation(inCitation:)`),
    /// and where the scan reads none, `CollectionKeying.centralFilesClass(parsed:note:)`, the one
    /// definition `document_sources.decimal_class` is stored from. The scan is that definition's
    /// own first step for these notes, so no key the scan gave moves. Until A15 the key was the
    /// scan's alone, and 688 notes that store a class keyed on their text (measured over a full v69
    /// index, 2026-10-20: 39 volumes, 200 classes): files with no subject number (`POL CHICOM -US`)
    /// and classifications run on after the file (`SOC 14-1 S VIET Secret; …`). A row stored on
    /// such a note's old key answers for its class target (`ArchiveVisitTargetKeys`), and so will the
    /// notes a later index version stores a class for.
    ///
    /// A lot's label here is its number alone. `build` puts its name before it, which all the notes that
    /// cite the lot decide (L167).
    ///
    /// - Parameters:
    ///   - record: the stored source note.
    ///   - category: its provenance category.
    ///   - parsed: the note's parse, when the caller holds it; parsed here when it doesn't.
    ///
    /// **A National Archives note keys on its series, without its box** (row L182, the owner's answer 930): `build` then lists
    /// the notes of one series under one key, whichever way each prints its name (`ArchiveVisitTargetKeys.entryKeys(_:)`), and
    /// reads the label from all of them (``entryLabel(of:shared:)``), so the one given here is this note's alone. So does a note of
    /// the Central Intelligence Agency's, on its job, and an agency's own on the shipment it cites.
    public static func targetKey(
        for record: CollectionGeneratedBlocks.SourceRecord,
        category: SourceProvenanceCategory?,
        parsed: ParsedSourceNote? = nil
    ) -> (key: String, label: String, lotAsPrinted: String?) {
        let parsed = parsed ?? SourceNoteParser().parse(record.rawText)
        return targetKey(for: record, category: category, parsed: parsed, place: place(of: record, parsed: parsed))
    }

    /// ``targetKey(for:category:parsed:)`` with the place the note was read to give (``place(of:parsed:)``).
    private static func targetKey(
        for record: CollectionGeneratedBlocks.SourceRecord,
        category: SourceProvenanceCategory?,
        parsed: ParsedSourceNote?,
        place: ArchivalPlace?
    ) -> (key: String, label: String, lotAsPrinted: String?) {
        // `where` on each pattern: in a multi-pattern case it binds only the pattern it follows.
        let keysAsCentralFile = record.repository != nationalArchives
        switch category {
        // #1543, owner decision 8: no stored key moves. A central-file row whose stored repository
        // is the National Archives was a `structured` row until index v65 and keyed on its series,
        // the block its note prints. It keeps that key in whichever central category it now sits
        // (a Subject-Numeric file, or a decimal number worded the same way), by falling to the
        // default arm. Re-keying the class-keyed half of a block to `class|…` would leave a stored
        // tier, exclusion or note on a shrunken target while most of its documents reappeared as
        // new ones: measured, 100 of 168 (volume, series) buckets mix class-keyed and class-less
        // notes.
        case .centralDecimalFile where keysAsCentralFile,
             .subjectNumericFile where keysAsCentralFile,
             .centralForeignPolicyFile where keysAsCentralFile:
            // The Paris Peace Conference's own file (L72, the owner's answer "By class"): the class of the
            // Commission's scheme, keyed with its record group, since its numbers are often the Department's and the
            // index stores none of them as a class. A note whose number names no class keys on its text, as before.
            if ParisPeaceRecords.applies(recordGroup: record.recordGroup ?? ""),
               let number = record.seriesName,
               let cls = ParisPeaceRecords.commissionClass(ofFileNumber: number) {
                return ("rg256|\(cls)", TripPacketModel.Target.parisPeaceConferenceLabel(cls), nil)
            }
            let volumeYear = SourceNoteParser.volumeYear(ofVolumeId: record.volumeId)
            // A Numerical File case (L72, D): the case, which is no class.
            if CollectionKeying.bareRG(record.recordGroup) == "59", let number = record.seriesName,
               let numericalCase = CollectionKeying.numericalFileCase(ofFileNumber: number, volumeYear: volumeYear) {
                return ("nf|\(numericalCase)", TripPacketModel.Target.numericalFileCaseLabel(numericalCase), nil)
            }
            // The class `document_sources.decimal_class` stores, so this grain matches the
            // archival-analytics vocabulary: the scan, then the rest of the one definition
            // (decision 62).
            if let cls = SourceNoteParser.decimalClassLocation(inCitation: record.rawText, volumeYear: volumeYear)
                ?? CollectionKeying.centralFilesClass(
                    parsed: parsed ?? SourceNoteParser().parse(record.rawText),
                    note: record.rawText, volumeYear: volumeYear) {
                // By the FORM of the designator, not the era field: a letter-led leaf is
                // subject-numeric whatever year the document carries. A footnote's class is
                // labelled by the same rule (`referenceKey(for:)`).
                return ("class|\(cls)", TripPacketModel.Target.classLabel(cls), nil)
            }
            return ("r|\(record.rawText)",
                    CollectionGeneratedBlocks.tripPacketLabel(for: record), nil)
        case .lotFile:
            if let lot = record.lotFile, !lot.isEmpty {
                return ("lot|\(SourceNoteParser.lotFileNorm(lot))",
                        CollectionGeneratedBlocks.tripPacketLabel(for: record, lotName: nil), lot)
            }
            return ("r|\(record.rawText)",
                    CollectionGeneratedBlocks.tripPacketLabel(for: record), nil)
        default:
            if let place, let parsed {
                return ("coll|\(record.repository ?? "")|\(entryName(of: place, parsed: parsed))",
                        entryLabel(of: [(place, record)], shared: record), nil)
            }
            let repository = record.repository ?? ""
            let series = record.seriesName ?? ""
            if !repository.isEmpty || !series.isEmpty {
                return ("coll|\(repository)|\(series)",
                        CollectionGeneratedBlocks.tripPacketLabel(for: record), nil)
            }
            return ("r|\(record.rawText)",
                    CollectionGeneratedBlocks.tripPacketLabel(for: record), nil)
        }
    }

    /// The label of a row's target: the row's own where the target is keyed as the row is, else the label of the
    /// class the target is listed under (``ArchiveVisitTargetKeys/sharedClassKeys(_:)``), so a class printed two
    /// ways is labelled by the spelling its key carries (L105, #2073).
    static func label(of key: String, keyed: String, label: String) -> String {
        guard key != keyed, key.hasPrefix(ArchiveVisitTargetKeys.classPrefix) else { return label }
        return TripPacketModel.Target.classLabel(String(key.dropFirst(ArchiveVisitTargetKeys.classPrefix.count)))
    }

    /// The series that answers an Archives Visit's target of a Numerical File case (L72, D): the Numerical File of
    /// 1906–1910, NAID 654171, reproduced on microfilm M862, as `NumericalFileIndex` names it, so the target's records
    /// line reads "RG 59 · Numerical File, 1906–1910 · NAID 654171". Each document's roll is the packet's substitute line.
    static let numericalFileResolution = ArchivalResolution(
        naId: "654171", catalogURL: NumericalFileIndex.numericalFileSeriesURL.absoluteString,
        title: "Numerical File, 1906–1910", recordGroup: "59", matchType: "manual", hmsMlrEntryNumbers: nil,
        levelOfDescription: "series", seriesNaId: nil, seriesTitle: nil, seriesHmsMlrEntryNumbers: nil)

    /// The same key vocabulary for a footnote citation — what makes a unit cited both ways
    /// land on ONE target.
    ///
    /// **A central-file class keys as a source note's does** (L63): `class|` and the class the
    /// row stores, `SourceNoteParser.decimalClassKey`'s spelling, which `document_sources.decimal_class`
    /// and the drawn-from key share, under the label a source note's class carries. So a class a
    /// seed's own source note names and its footnotes cite is one target with both claims, and one
    /// only footnotes cite is a target of its own. Measured over a full index at version 76: of the
    /// 6,094 classes footnotes cite, 3,524 are classes a source note names somewhere in the corpus,
    /// and 39 are another spelling of one, a case or a hyphen apart (`740.00119EW`, `740.00119-EW`).
    /// Index version 77 gave most classes one spelling (L72), and since L105 (#2073) a class the rows
    /// print two ways is one target all the same (`ArchiveVisitTargetKeys.sharedClassKeys(_:)`), which
    /// `build` keys it by over both channels' rows. The
    /// class is tested first, as the graph draws a class node for any row that names one
    /// (`CrossReferenceGraphDisplay.unitNodes(rowsByDocument:authority:)`), so every class the graph
    /// draws for a seed is a target of the visit.
    public static func referenceKey(
        for citation: ExternalCitation
    ) -> (key: String, form: TripPacketModel.Target.Form, label: String, lotAsPrinted: String?) {
        if let cls = citation.decimalClass, !cls.isEmpty {
            return ("class|\(cls)", .decimalClass, TripPacketModel.Target.classLabel(cls), nil)
        }
        if citation.anchor == "lotFile", let norm = citation.lotFileNorm, !norm.isEmpty {
            let label = citation.lotFile.map { "Lot \($0)" } ?? norm
            return ("lot|\(norm)", .lotFile, label, citation.lotFile)
        }
        let repository = citation.repository ?? ""
        let collection = citation.collection ?? ""
        if !repository.isEmpty || !collection.isEmpty {
            return ("coll|\(repository)|\(collection)", .collection,
                    citation.displayLabel, nil)
        }
        // A citation naming neither a lot nor a place: keyed on its raw text, exactly as an
        // unparsed source note is, so distinct citations never merge.
        return ("r|\(citation.rawText)", .raw, citation.displayLabel, nil)
    }

    /// The central-file number a source note cites, or `nil`.
    ///
    /// **Deliberately narrower than "any file identifier the parser found."** Chapter 4 has exactly
    /// two lookups — decimal serial ranges and 1906–1910 case numbers — and both live under
    /// ``ParsedSourceNote/centralFiles(recordGroup:fileIdentifier:)``. The other cases also carry a
    /// `fileIdentifier`, but a lot file's is a folder designation and a library's is a box or
    /// folder, so feeding either in would add documents to ``MandatorySubstitutes/documentsTested``
    /// that no route could ever match — inflating the denominator and making the chapter report a
    /// worse hit rate than it earned, over documents it never actually tested.
    ///
    /// `.cfpfFile` is excluded for a data reason rather than a shape one: the digitised-range index
    /// covers the Central Decimal File's NAIDs, and the CFPF is a different series, so a 1973–79
    /// citation cannot land in it.
    public static func centralFileIdentifier(in sourceNote: String,
                                             parser: SourceNoteParser = SourceNoteParser()) -> String? {
        centralFileIdentifier(from: parser.parse(sourceNote))
    }

    /// The same rule over an already-parsed note, so the builder parses once.
    public static func centralFileIdentifier(from parsed: ParsedSourceNote) -> String? {
        guard case .centralFiles(_, let fileIdentifier) = parsed else { return nil }
        return fileIdentifier
    }

    /// The file or folder designation for a roster row — DELIBERATELY WIDER than
    /// ``centralFileIdentifier(from:)``, and the two must not be merged: chapter 4's rule
    /// excludes lot folders and library boxes because they would inflate its tested
    /// denominator, while chapter 3's roster wants exactly those designations, because a
    /// pull slip is written against whatever the note names.
    ///
    /// A central-file identifier is cut back to the file it names
    /// (``centralFileDesignation(_:)``), because the packet prints it mid-sentence twice — on the
    /// drawn-from line and inside the citation appendix's NARA template. A CFPF identifier passes
    /// through as the parser returns it; a lot's, a library's or a named series' passes through
    /// ``folderDesignation(_:)``, which refuses prose the parser took for one.
    public static func fileDesignation(from parsed: ParsedSourceNote) -> String? {
        switch parsed {
        case .centralFiles(_, let fileIdentifier):
            return fileIdentifier.map(Self.centralFileDesignation)
        case .cfpfFile(let fileIdentifier):                      return fileIdentifier
        case .lotFile(_, _, let fileIdentifier):
            return fileIdentifier.flatMap(Self.folderDesignation)
        case .presidentialLibrary(_, _, let fileIdentifier):
            return fileIdentifier.flatMap(Self.folderDesignation)
        case .namedFileSeries(_, let fileIdentifier):
            return fileIdentifier.flatMap(Self.folderDesignation)
        default:                                                 return nil
        }
    }

    /// A lot's, a library's or a named series' designation, or `nil` when the parser's
    /// box-or-file scan landed on prose rather than on a designation (build 48).
    ///
    /// `SourceNoteParser`'s scan takes the first "Box", "Folder" or "File" it finds after the collection's
    /// repository or the lot's number, up to the next comma, so a collection's own name can hand it a phrase:
    /// "Johnson Library, Office Files of Harry McPherson, …" yields "Files of Harry McPherson". The packet printed it
    /// on a "Published from this file" line, "— file Files of Harry McPherson.". The parser's output is left alone
    /// there, as ``centralFileDesignation(_:)`` leaves it: the index, both Source Explorer views and the generators
    /// read it too. The word alone ("Files", from "Kennedy Library, National Security Files, Countries Series, …") is
    /// what this rule was written for, and since index version 81 the parser gives none for it (the owner's answer
    /// 810).
    ///
    /// Refused when ALL of these hold, each over the identifier's first sentence
    /// (`SourceNoteParser.firstSentence(of:)`), since what follows a stop is the note's next
    /// sentence ("File. Secret. Drafted on July 13 …"):
    /// 1. it carries no digit — "Box 1", "Folder 1]" and "files under 741.6111/10–1144." name a
    ///    unit by its number;
    /// 2. it opens with the word File, Files, Filed, Folder(s) or Box(es) — a folder with no
    ///    keyword ("IO, Membership") is the note's own designation;
    /// 3. the word introduces no title — a colon, a dash or an opening quote followed by text
    ///    ("File—Secretary’s Memoranda", "Folder “Delegation Documents”", "File: USSR").
    ///
    /// Measured on 2026-12-22 over the 264,793 source notes of the index, driven through `SourceNoteParser` with this
    /// rule copied verbatim: it refuses 36 of 17,045 library designations, 97 of 1,782 lot designations and 2 of 2,085
    /// named-series ones. Nearly all are a keyword followed by prose from a name or a remark ("Files of Harry McPherson",
    /// "files of the Policy Planning Staff"). A handful of real ones go with them ("File CIA", "SEATO Conference Folder
    /// II" read as "Folder II"), which costs the line its file clause, never a wrong one.
    public static func folderDesignation(_ identifier: String) -> String? {
        let head = SourceNoteParser.firstSentence(of: identifier.trimmingCharacters(in: .whitespaces))
        guard head.rangeOfCharacter(from: .decimalDigits) == nil,
              let keyword = head.range(of: #"^(?:files?|filed|folders?|box(?:es)?)\b"#,
                                       options: [.regularExpression, .caseInsensitive])
        else { return identifier }
        let introducesTitle = head[keyword.upperBound...]
            .range(of: #"^\s*[:—–“"‘]\s*\S"#, options: .regularExpression) != nil
        return introducesTitle ? identifier : nil
    }

    /// A central-file identifier without the sentences of the note that follow it (#1392
    /// review).
    ///
    /// When this was written, `SourceNoteParser`'s narrative central-files rule returned the first
    /// comma segment of the WHOLE note that held a digit, whole, so "Source: Department of State,
    /// Central Files, 611.93/12–854. Secret. Drafted by Young." yielded "611.93/12–854. Secret.
    /// Drafted by Young." The citation appendix interpolates the designation into NARA's template,
    /// where it printed "file 611.93/12–854. Secret., 1950–1954 Central Decimal File, RG 59 …" — a
    /// classification marking inside a citation — and the drawn-from line ended "— file
    /// 611.93/12–854. Secret.". The parser's output was left alone: the index, both Source
    /// Explorer views and the generators read it too.
    ///
    /// The parser has since stopped producing that shape. Its rule (`extractFirstIdentifier`)
    /// reads only the note's citation sentence, so a designator's segment ends at its own stop,
    /// and a date or a class the sentence split stranded (`790.` of `790. C11/6–558`) ends the
    /// scan with no file (#1460); it passes over a segment that holds a digit and names no
    /// file — the Central Files label with the series' era (`Central Files 1967–69`), a record
    /// group (`RG 59`), a count of withheld text — takes the file from behind a leading Central
    /// Files label, ends at `Vol. N` or at a lower-case segment holding a digit (prose, a URL),
    /// and joins a bare year to a folder title ending in one (`Guyana 1969, 1970`) (#1489).
    /// Driven over the 264,552 document source notes of the 553 manifest volumes on the #1489
    /// parser, with this body copied verbatim: of 193,792 central-files identifiers, it cuts
    /// NONE at a boundary and took a closing period off one (`DEF 15–3 IRAN-U.S.`, kept since #1515,
    /// below); 1,589 keep a
    /// boundary it does not cut at, every one before the item number's slash or, with no slash,
    /// inside a file's name (`740.0011 (E. W.)/11–742`, `123 Stuart, J. Leighton`). The cut stays
    /// as this function's own guarantee, since nothing else checks that a designation
    /// interpolated into a citation is one sentence.
    ///
    /// A sentence boundary is `SourceNoteParser`'s own (a stop, whitespace, then a capital), and
    /// it is honoured in two places only:
    ///
    /// 1. **After the first boundary, when the next sentence is a classification marking** — the
    ///    frus-sources sentence model's test,
    ///    `SourceNoteParser.secondSentenceClassificationMarking(fromSourceNote:)`. "POL 15 VIET S.
    ///    Secret; Limdis." → "POL 15 VIET S". A subject-numeric designator has no slash, so this is
    ///    the only rule that reaches it. The test reads sentence 2 alone: the index's reading
    ///    (`classificationMarking(fromSourceNote:)`) also reads later sentences since #1856, and a
    ///    marking found past a stop inside the citation would end the designation at that stop
    ///    ("…China, Vol. I. Secret." cut at "Vol.").
    /// 2. **Otherwise, only after the LAST "/"**, where the item number has ended: "751G.00/5–355.
    ///    Drafted by Young" → "751G.00/5–355". Before that point a "boundary" is an abbreviation
    ///    inside a pre-1950 class infix — "740.0011 (E. W.)/11–742", "882.6351 V. S. Steel
    ///    Corp./40" — and the slash has to be the last one, because "711.00111 Lic. Douglas/52
    ///    Aircraft Co. Inc./5" has its first slash inside the infix. With no slash and no marking
    ///    nothing is cut: "123 Stuart, J. Leighton" is a personnel file.
    ///
    /// Then one closing period comes off, since the packet always continues a designation — unless
    /// it closes an abbreviation of initials (`DEF 15–3 IRAN-U.S.`), which keeps it, by the
    /// parser's own rule (`SourceNoteParser.withoutClosingStop`, #1515): the crib interpolates the
    /// designation mid-sentence, where `IRAN-U.S` is a misprint, and the drawn-from line ends the
    /// sentence with one stop either way.
    ///
    /// Measured when it was written, before #1460, over the 268,435 source notes inside a document
    /// `<div>` in the 553 manifest volumes, driven through `SourceNoteParser` with this body copied
    /// verbatim (today's figures are above): 185,413 parsed as central files, **7,703**
    /// designations were cut at a boundary (every one in a volume whose id opens in 1955 or
    /// later), 970 more lost only a closing period, and 909 (some among those 970) kept a boundary
    /// it does not cut at — mostly the abbreviated infixes above and prose the narrative rule
    /// mistook for a designation ("December 25. Repeated to Cairo and London."), which no cut makes
    /// a file number, plus some markings `classificationMarking` does not recognise, which pass
    /// through whole. The rules are narrow on purpose: a missed cut leaves a designation long,
    /// while a wrong one would cut a real file number short.
    public static func centralFileDesignation(_ identifier: String) -> String {
        let text = identifier.trimmingCharacters(in: .whitespaces)
        var cut = text
        let firstSentence = SourceNoteParser.firstSentence(of: text)
        if firstSentence.count < text.count,
           SourceNoteParser.secondSentenceClassificationMarking(fromSourceNote: text) != nil {
            cut = firstSentence
        } else if let slash = text.lastIndex(of: "/") {
            let item = String(text[text.index(after: slash)...])
            let itemSentence = SourceNoteParser.firstSentence(of: item)
            if itemSentence.count < item.count {
                cut = String(text[...slash]) + itemSentence
            }
        }
        return SourceNoteParser.withoutClosingStop(cut.trimmingCharacters(in: .whitespaces))
    }
}

// MARK: - TripPacketReferenceDataSource

/// The packet's refs-channel requirement — a REFINEMENT of `CollectionGeneratedBlockDataSource`
/// rather than an addition to it, because a requirement there would force every collections
/// conformer to implement a query only the packet ran. `TripPacketBuilder.build` requires the
/// refinement, so there is no silent "data source without references" path: a caller either
/// supplies the query or does not compile.
///
/// Since L53 one collection block reads it too: *Archival Files Cited* lists the files the
/// documents' footnotes name, and the collections' own source conforms to this refinement rather
/// than lift the query into the blocks' protocol (the third review's J35), so a block source that
/// does not conform lists no file.
@MainActor
public protocol TripPacketReferenceDataSource: CollectionGeneratedBlockDataSource {
    /// The documents' `external_citations` rows, keyed `volumeId/documentId`, in
    /// `(noteOrdinal, citationIndex)` order within each document — where FRUS's editorial
    /// footnotes point OUTSIDE the printed record (#784). A document with no references is
    /// simply absent.
    func externalCitations(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: [ExternalCitation]]
}

// MARK: - TripPacketDataSource

/// The packet's own conformance to ``TripPacketReferenceDataSource`` (#830 T-2, refs Phase 1).
///
/// Exists because the collection blocks' data source (`CollectionContentAssembly`'s) is built around a
/// collection's `BatchContext`, and the Project Home entry point has no collection. It calls the **same pipeline methods**, so the
/// two cannot see different source notes; only the batch plumbing differs.
///
/// The three members the packet never reads return empty rather than trapping: this type conforms
/// to a protocol written for a richer consumer, and pretending otherwise would invite someone to
/// wire a packet chapter to a method that has never been exercised.
///
/// A read that fails answers as one that found nothing, and ``reads`` keeps it (row L210). **Whoever makes
/// a packet or a plan's targets through one looks there before showing either.** A plan whose source notes
/// couldn't be read said of each of its documents that it carries no source note, and listed every stored
/// target as one that nothing leads to any more, to be removed with its note.
@MainActor
public struct TripPacketDataSource: TripPacketReferenceDataSource {

    /// The pipeline every method reads through.
    public let pipeline: IndexingPipeline

    /// What has been asked of the index through this source, and the first of it that couldn't be read.
    let reads = IndexReads()

    /// The manifest entries the citation formatter reads — the same
    /// `ManifestStore.catalogueEntries` that `CollectionContentResolver` hands the assembly.
    public let manifestMap: [String: VolumeManifestEntry]

    /// The house citation style — a pure struct, so held rather than re-made per call.
    private let formatter = HistoryAtStateCitationFormatter()

    public init(pipeline: IndexingPipeline, manifestMap: [String: VolumeManifestEntry] = [:]) {
        self.pipeline = pipeline
        self.manifestMap = manifestMap
    }

    /// The history.state.gov-style citation — the exact mirror of
    /// `CollectionContentAssembly.shortCitation`, header-independent by the same design:
    /// the formatter reads only volume metadata and the document number, so no volume XML
    /// is ever needed. This used to return the protocol's documented UNKNOWN-VOLUME
    /// fallback unconditionally, so the first chapter to print a citation would have
    /// printed `frus1948v02/d123` for every document.
    ///
    /// The number is `CitableDocumentNumber.resolve` of the printed number the builder read
    /// through ``documentNumbers(for:)`` (#1406): parsing it from the id left `d373a` unnumbered.
    public func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        let docNum = CitableDocumentNumber.resolve(printed: printedNumber, documentId: documentId)
        let docMeta = FRUSDocumentMetadata(
            documentId: documentId, documentNumber: docNum,
            header: "", dateline: nil)
        return manifestMap[volumeId]
            .map { formatter.format(document: docMeta, volume: FRUSVolumeMetadata($0)) }
            ?? "\(volumeId)/\(documentId)"
    }

    public func dateMetadata(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: DocumentDateMetadata] {
        await reads.answer("Reading the dates of a visit’s documents", else: [:]) {
            try await pipeline.dateMetadataByDocumentKey(documents)
        }
    }

    public func documentNumbers(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: String] {
        await reads.answer("Reading the numbers of a visit’s documents", else: [:]) {
            try await pipeline.documentNumbersByKey(documents)
        }
    }

    public func externalCitations(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: [ExternalCitation]] {
        await reads.answer("Reading the archival files a visit’s documents cite", else: [:]) {
            try await pipeline.externalCitationsByKey(documents)
        }
    }

    public func documentSources(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [CollectionGeneratedBlocks.SourceRecord] {
        let rows = await reads.answer("Reading the source notes of a visit’s documents", else: [:]) {
            try await pipeline.documentSourcesByKey(documents)
        }
        return rows.values.map {
            CollectionGeneratedBlocks.SourceRecord(
                volumeId: $0.volumeId, documentId: $0.documentId, repository: $0.repository,
                recordGroup: $0.recordGroup, lotFile: $0.lotFile, seriesName: $0.seriesName,
                rawText: $0.rawText, citationEra: $0.citationEra)
        }
    }

    /// The document's cached header line, for a row LABEL (the Archive Visit editor's
    /// Documents tab) — where the full publication citation is export-grade verbosity and
    /// its Markdown italics markers would render literally. `nil` when the volume is not
    /// indexed or the header is empty or can't be read; callers fall back to the raw key.
    public func documentHeader(volumeId: String, documentId: String) async -> String? {
        (try? await pipeline.documentHeader(volumeId: volumeId, documentId: documentId)) ?? nil
    }

    /// The volume's display title from the manifest, for the same row's caption.
    public func volumeTitle(volumeId: String) -> String? {
        manifestMap[volumeId]?.displayTitle
    }

    // Unused by the packet — see the type's note.
    public func archivalResolution(recordGroup: String?, lotFile: String?)
        -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    public func personMentions(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [CollectionGeneratedBlocks.PersonMention] { [] }
    public func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}
