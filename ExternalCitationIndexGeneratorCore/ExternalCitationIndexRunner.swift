// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import CollectionAuthorityGeneratorCore
import GeneratorKit
import SourceExplorerExportGeneratorCore
import SourceNoteKit

// MARK: - ExternalCitationIndexRunner

/// Builds `external-citation-index.json` (#784) — where FRUS's editorial footnotes point outside
/// the printed record.
///
/// One pass over the shippable corpus, reusing the surfaces already pinned to the app:
/// `DocumentFootnoteExtractor` for the body footnotes, `FootnoteCitationScanner` for the
/// anchor-first grammar and its `Ibid.` state, `DocumentNoteExtractor` + `SourceNoteParser` for the
/// *citing* document's own unit, and `AuthorityLookup` for both ends of every pair. The local
/// `external_citations` table the app writes at index time runs the same grammar over the same
/// notes, so a row there is a reference here.
///
/// Entirely offline and deterministic: filename-sorted scan, sorted vocabularies, rows sorted by
/// key, `.sortedKeys` on the encoder.
///
/// Version history:
///   1.0 — Session 2026-08-10: #784
///   1.1 — 2026-11-26 (decision 191, index version 76): the class axis admits the subject-numeric
///          files of 1963–73 by the shared chain, an `Ibid.` naming one under its referent's
///          repository is inherited, and the Central Foreign Policy File is counted and joined to
///          nothing; both scanners are seeded from each document's own source note
///   1.2 — 2026-12 (plan of record row L171, decision 1105): a decimal class is admitted when it composes
///          under any of the three filing schedules, as the app's index has admitted it since version 79
public enum ExternalCitationIndexRunner {

    /// The artifact schema version.
    public static let schemaVersion = 2

    /// Reads configuration from the environment and runs the build.
    ///
    /// `MEASURE_DECIMAL=1` diverts to #834's measurement pass instead, which writes a report to
    /// `Planning/` and touches no bundled artifact. It is a separate mode rather than an extra
    /// output of the build because the two have different denominators and different scopes, and
    /// a run that quietly did both would invite the measurement's numbers into the artifact's
    /// coverage block. `MEASURE_IBID_GAP=1` diverts to #1014's bare-`Ibid.` gap measurement, a
    /// separate mode for the same reason.
    public static func run() throws {
        let env = ProcessInfo.processInfo.environment
        if env["MEASURE_IBID_GAP"] == "1" {
            try IbidGapMeasurement.run(
                volumesDir: URL(fileURLWithPath: env["VOLUMES_DIR"]
                    ?? "/Users/jbotts/Development/frus/volumes", isDirectory: true),
                manifestPath: env["MANIFEST"] ?? "FRUSExplorer/Resources/manifest.json",
                labelsPath: env["DECIMAL_LABELS"]
                    ?? "FRUSExplorer/Resources/decimal-class-labels.json",
                reportPath: env["MEASURE_OUTPUT"] ?? "Planning/ibid-gap-measurement.json",
                samplePath: env["SAMPLE_OUTPUT"],
                sampleEvery: Int(env["SAMPLE_EVERY"] ?? "") ?? 25,
                generated: generatorDateStamp(override: env["GENERATED_DATE"]))
            return
        }
        if env["MEASURE_DECIMAL"] == "1" {
            try DecimalChannelMeasurement.run(
                volumesDir: URL(fileURLWithPath: env["VOLUMES_DIR"]
                    ?? "/Users/jbotts/Development/frus/volumes", isDirectory: true),
                manifestPath: env["MANIFEST"] ?? "FRUSExplorer/Resources/manifest.json",
                labelsPath: env["DECIMAL_LABELS"]
                    ?? "FRUSExplorer/Resources/decimal-class-labels.json",
                reportPath: env["MEASURE_OUTPUT"]
                    ?? "Planning/decimal-channel-measurement.json",
                samplePath: env["SAMPLE_OUTPUT"],
                sampleEvery: Int(env["SAMPLE_EVERY"] ?? "") ?? 200,
                generated: generatorDateStamp(override: env["GENERATED_DATE"]))
            return
        }
        try run(
            volumesDir: URL(fileURLWithPath: env["VOLUMES_DIR"]
                ?? "/Users/jbotts/Development/frus/volumes", isDirectory: true),
            manifestPath: env["MANIFEST"] ?? "FRUSExplorer/Resources/manifest.json",
            collectionAuthorityPath: env["COLLECTION_AUTHORITY"]
                ?? "FRUSExplorer/Resources/collection-authority.json",
            labelsPath: env["DECIMAL_LABELS"]
                ?? "FRUSExplorer/Resources/decimal-class-labels.json",
            outputPath: env["OUTPUT"] ?? "FRUSExplorer/Resources/external-citation-index.json",
            samplePath: env["SAMPLE_OUTPUT"],
            sampleEvery: Int(env["SAMPLE_EVERY"] ?? "") ?? 200,
            generated: generatorDateStamp(override: env["GENERATED_DATE"]))
    }

    /// The parameterized build, callable from tests without touching the environment.
    ///
    /// - Parameters:
    ///   - samplePath: When set, every `sampleEvery`-th harvested reference is written here as
    ///     JSON. This is the review artifact: #784's safety verdict rests on reading samples, and
    ///     a grammar whose output nobody can read is a grammar nobody can check.
    public static func run(volumesDir: URL, manifestPath: String,
                           collectionAuthorityPath: String, labelsPath: String,
                           outputPath: String,
                           samplePath: String?, sampleEvery: Int,
                           generated: String) throws {
        let authorityURL = URL(fileURLWithPath: collectionAuthorityPath)
        let authority = try AuthorityLookup(indexURL: authorityURL)
        let authorityCount = try authorityRecordCount(at: authorityURL)
        let shippable = try shippableVolumeIds(manifestPath: manifestPath)

        let allFiles = try VolumeCorpusEnumerator.volumeFiles(in: volumesDir)
        let files = allFiles.filter { shippable.contains(VolumeCorpusEnumerator.volumeId(for: $0)) }
        guard !files.isEmpty else { throw GeneratorError.noVolumes(volumesDir.path) }
        generatorLog("[ExternalCitations] \(files.count) shippable volumes of \(allFiles.count) on disk")

        let result = try build(files: files, authority: authority,
                               authorityCollectionCount: authorityCount,
                               schedule: try DecimalChannelMeasurement
                                   .ScheduleValidator(labelsPath: labelsPath),
                               sampleEvery: samplePath == nil ? 0 : max(1, sampleEvery),
                               generated: generated)

        // The decimal channel resolving nothing is a broken rule, not an empty corpus: measured
        // 2026-08-20, the shipped rule admits tens of thousands of candidates corpus-wide.
        //
        // **Checked here rather than in `build`**, which is where it first sat. `build` is the
        // unit-testable half and is legitimately called over three-volume fixtures that contain no
        // decimal citation at all; throwing there made a corpus-shaped guard fire on corpus-shaped
        // absence and forced every fixture to carry a decimal footnote whether or not its test was
        // about one. The guard exists to stop an EMPTY CHANNEL REACHING THE ARTIFACT — its own
        // message says "refusing to write" — so it belongs beside the write.
        guard !result.index.classTargetKeys.isEmpty else {
            throw ExternalCitationError.brokenDecimalChannel(
                candidates: result.index.coverage.decimalReferences, volumes: files.count)
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(result.index)
        try data.write(to: URL(fileURLWithPath: outputPath))

        if let samplePath {
            let sampleEncoder = JSONEncoder()
            sampleEncoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes, .prettyPrinted]
            try sampleEncoder.encode(result.samples)
                .write(to: URL(fileURLWithPath: samplePath))
            generatorLog("[ExternalCitations] \(result.samples.count) samples → \(samplePath)")
        }

        let c = result.index.coverage
        generatorLog("""
        [ExternalCitations] done — \(data.count) bytes
          volumes:    \(c.volumesScanned) scanned, \(c.volumesWithReferences) with references
          documents:  \(c.documentsScanned); body footnotes \(c.footnotesScanned), \
        \(c.footnotesExcluded) notes excluded \
        (\(c.headNestedExcluded) head-nested, \(c.headNestedExcludedWithAnchor) with an anchor)
          references: \(c.referencesFound) found — \(c.lotReferences) lot, \
        \(c.libraryReferences) library, \(c.referencesInherited) inherited via Ibid.
          decimal:    \(c.decimalReferences) class references, \
        \(c.decimalReferencesInherited) inherited via Ibid. (#1014)
          post-1963:  \(c.subjectNumericReferences) subject-numeric of them \
        (\(c.subjectNumericReferencesInherited) by Ibid.), \(c.decimalSubjectNumericRefused) refused; \
        \(c.foreignPolicyFileReferences) Central Foreign Policy File \
        (\(c.foreignPolicyFileReferencesInherited) by Ibid.), joined to nothing (decision 191)
          refused:    \(c.absenceClaimsRefused) absence claims
          joined:     \(c.referencesJoined) to the authority \
        (\(percent(c.referencesJoined, of: c.referencesFound))), \
        \(result.index.targetIds.count) distinct units of \(c.authorityCollectionCount)
          pairs:      \(result.index.pairs.count) over \(c.referencesWithBothEnds) two-ended \
        references, \(c.sameUnitReferences) of them same-unit
          output: \(outputPath)
        """)
    }

    /// The index plus the review samples.
    public struct BuildResult: Sendable {
        /// The artifact.
        public let index: ExternalCitationIndex
        /// Every `sampleEvery`-th harvested reference, for reading.
        public let samples: [Sample]
    }

    /// One harvested reference, in a shape a human can check against the volume.
    public struct Sample: Codable, Sendable {
        /// Volume id.
        public let volumeId: String
        /// Document id.
        public let documentId: String
        /// `lotFile` or `presidentialLibrary`.
        public let anchor: String
        /// The clause the anchor was read from.
        public let citation: String
        /// Whether an `Ibid.` supplied the unit.
        public let inherited: Bool
        /// The authority collection it joined to, or `nil`.
        public let unitId: String?
        /// That collection's display name, or `nil`.
        public let unitName: String?
        /// The class an inherited decimal reference carries (#1014 W-1b), or `nil` for the
        /// lot/library rows.
        public var decimalClass: String?
        /// The clause that armed the inheritance, or `nil` — the reviewer needs both halves.
        public var armingClause: String?
    }

    // MARK: - The build

    /// Scans `files` and aggregates. Pure apart from reading the volume bytes.
    public static func build(files: [URL], authority: AuthorityLookup,
                             authorityCollectionCount: Int,
                             schedule: DecimalChannelMeasurement.ScheduleValidator,
                             sampleEvery: Int,
                             generated: String) throws -> BuildResult {
        let parser = SourceNoteParser()

        var byTarget: [String: [String: Int]] = [:]
        var byPair: [PairKey: Int] = [:]
        var volumesWithReferences: Set<String> = []
        var sourceIdSet: Set<String> = []
        var samples: [Sample] = []

        var documentsScanned = 0
        var footnotesScanned = 0
        var footnotesExcluded = 0
        var headNestedExcluded = 0
        var headNestedExcludedWithAnchor = 0
        var referencesFound = 0
        var referencesInherited = 0
        var absenceClaimsRefused = 0
        var lotReferences = 0
        var libraryReferences = 0
        var referencesJoined = 0
        var referencesWithBothEnds = 0
        var sameUnitReferences = 0
        // The class axis (#834). Keyed by class key rather than authority id: the authority has no
        // class records, so there is nothing to join to and the key IS the identity.
        var byClassTarget: [String: [String: Int]] = [:]
        var byClassPair: [ClassPairKey: Int] = [:]
        var classSourceKeySet: Set<String> = []
        var decimalReferences = 0
        var decimalReferencesInherited = 0
        var decimalReferencesWithBothEnds = 0
        var decimalSameClassReferences = 0
        var decimalSubjectNumericRefused = 0
        var decimalNotComposingRefused = 0
        var decimalNotInSharedVocabularyRefused = 0
        // Decision 191 (index version 76): the subject-numeric files of 1963–73, admitted into the
        // class axis, and the Central Foreign Policy File, counted and joined to nothing.
        var subjectNumericReferences = 0
        var subjectNumericReferencesInherited = 0
        var subjectNumericRefusedByReason: [String: Int] = [:]
        var foreignPolicyFileReferences = 0
        var foreignPolicyFileReferencesInherited = 0
        // The #1014 parity tripwire: the walker re-derives the direct channel as it walks, and
        // the two counts must agree EXACTLY — measured 28,703 + 18 = 28,721 over the whole
        // corpus before the rule shipped. A drift means the inheritance is riding a different
        // grammar than the direct pass, which is precisely the failure the walker's design
        // exists to prevent, so it is fatal rather than logged.
        var walkerDirectDerived = 0
        // The W-1b verdict closure — the shared shipped chain, so the walker inherits ONLY
        // what the direct pass would admit. The direct pass keeps its explicit guards because it
        // prices each refusal separately; the tripwire below keeps the two honest.
        let admissionVerdict = FootnoteIbidGapWalker.shippedAdmissionVerdict {
            schedule.composes($0)
        }

        for file in files {
            // An unreadable volume fails the run: a skipped one would shrink every count in the
            // artifact while the build still reported success.
            let data = try Data(contentsOf: file)
            let volumeId = VolumeCorpusEnumerator.volumeId(for: file)

            // The citing document's own archival unit — the source end of every pair. Keyed by
            // document id, exactly as the app's `document_sources` row is.
            var sourceUnit: [String: String] = [:]
            // The citing document's own CLASS, for the #834 axis. The identical call
            // `ProvenanceFlowIndexRunner` makes, so "own class" means here what it means there.
            var sourceClass: [String: String] = [:]
            let volumeYear = SourceNoteParser.volumeYear(ofVolumeId: volumeId)
            // Decision 191: each document's parsed source note, which seeds an `Ibid.` that names
            // a file of its own first in the document — as `IndexingPipeline` seeds it.
            var sourceNoteOf: [String: (parsed: ParsedSourceNote, note: String)] = [:]
            for note in DocumentNoteExtractor.extract(fromXML: data, volumeId: volumeId) where !note.documentId.isEmpty {
                let parsed = parser.parse(note.note)
                sourceNoteOf[note.documentId] = (parsed, note.note)
                if let record = authority.record(forParsed: parsed, note: note.note) {
                    sourceUnit[note.documentId] = record.id
                }
                // The SAME shared-vocabulary rule the target end applies. The citing document's
                // class arrives by a different route (`ExportClassification.derivedKeys` over its
                // own source note) which also admits bare dotless numbers, so filtering only the
                // target end left 16 unjoinable keys in `classSourceKeys` — caught by the artifact
                // test, not by inspection. A pair is only as joinable as its worse end.
                if let cls = ExportClassification
                    .derivedKeys(for: parsed, note: note.note, volumeYear: volumeYear).decimalClass,
                   SourceNoteParser.decimalClassKey(cls) != nil {
                    sourceClass[note.documentId] = cls
                }
            }

            var scanner = FootnoteCitationScanner()
            var ibidWalker = FootnoteIbidGapWalker(admissionVerdict: admissionVerdict)
            for document in DocumentFootnoteExtractor.extract(fromXML: data) {
                documentsScanned += 1
                footnotesScanned += document.footnotes.count
                footnotesExcluded += document.excluded.count
                // Split by reason: a `type="source"` note carrying an archival anchor is a source
                // note doing its job, not a citation this harvest lost. The head-nested count is
                // the one that measures a judgement call.
                for note in document.excluded where note.reason == .headNested {
                    headNestedExcluded += 1
                    if FootnoteCitationScanner.carriesArchivalAnchor(note.text) {
                        headNestedExcludedWithAnchor += 1
                    }
                }

                let before = scanner.absenceBlockedCount
                let seed = sourceNoteOf[document.documentId]
                scanner.beginDocument(sourceNote: seed?.parsed)
                ibidWalker.beginDocument(sourceNote: seed?.parsed, note: seed?.note)
                for note in document.footnotes {
                    // #1014 W-1b: the bare-`Ibid.` inheritance. The walker walks EVERY note in
                    // document order (its state is the point), and the harvest takes only the
                    // observations whose referent the direct pass would have admitted.
                    let walk = ibidWalker.scan(note: note)
                    walkerDirectDerived += walk.directAdmitted
                        + walk.directAdmittedInArchivalClauses
                    for observation in walk.observations {
                        // Decision 191: an `Ibid.` naming a subject-numeric file of its own under
                        // its referent's repository is inherited in the same sense.
                        let key: String
                        switch observation.outcome {
                        case let .inheritsAdmittedClass(admitted, _, _): key = admitted
                        case let .inheritsRepository(named, _): key = named
                        default: continue
                        }
                        if CollectionKeying.isSubjectNumericClass(key) {
                            subjectNumericReferences += 1
                            subjectNumericReferencesInherited += 1
                        }
                        decimalReferences += 1
                        decimalReferencesInherited += 1
                        volumesWithReferences.insert(volumeId)
                        byClassTarget[key, default: [:]][volumeId, default: 0] += 1
                        if let own = sourceClass[document.documentId] {
                            decimalReferencesWithBothEnds += 1
                            classSourceKeySet.insert(own)
                            if own == key { decimalSameClassReferences += 1 }
                            byClassPair[ClassPairKey(source: own, target: key), default: 0] += 1
                        }
                        if sampleEvery > 0, decimalReferencesInherited % sampleEvery == 1
                            || sampleEvery == 1 {
                            samples.append(Sample(
                                volumeId: volumeId, documentId: document.documentId,
                                anchor: "centralFileClass",
                                citation: observation.ibidClause,
                                inherited: true, unitId: nil, unitName: nil,
                                decimalClass: key,
                                armingClause: observation.armingClause))
                        }
                    }

                    // The decimal channel (#834). A separate pass over the same note rather than
                    // a third `Anchor` case: an Anchor carries a `ParsedSourceNote` the authority
                    // can answer, and a class has no authority record — folding it in would put a
                    // value into `FootnoteArchivalCitation.parsed` that no `AuthorityLookup` call
                    // can resolve, which is a shape that invites the wrong join later.
                    for candidate in FootnoteCitationScanner.classCandidates(inNote: note) {
                        // The SHIPPED RULE, owner-decided 2026-08-20 on the commit-1 measurement:
                        // the class must carry its document serial AND compose under one of the filing
                        // schedules (the 1910-1949 one alone until decision 1105); the harvest's own
                        // refusals apply.
                        guard candidate.refusal == nil else { continue }
                        if candidate.isSubjectNumeric {
                            // Decision 191: the subject-numeric half of the shared chain, its
                            // refusals priced by reason. The walker reads the same function.
                            if let reason = FootnoteIbidGapWalker.subjectNumericVerdict(candidate) {
                                decimalSubjectNumericRefused += 1
                                subjectNumericRefusedByReason[reason, default: 0] += 1
                                continue
                            }
                            subjectNumericReferences += 1
                        } else {
                            guard candidate.evidence.carriesSerial else { continue }
                            guard schedule.composes(candidate.classKey) else {
                                decimalNotComposingRefused += 1
                                continue
                            }
                        }
                        // The key must round-trip through the SHARED class vocabulary. This is not
                        // a claim that the refused keys are fake — measured, they are bare dotless
                        // numbers like `222`, which composes as Extradition/Ecuador and which the
                        // owner correctly identified as a real filing form. It is a JOINABILITY
                        // rule: the class lens merges this weight with the documents and volumes
                        // weights, and those are keyed by `collection-usage-index.json`'s
                        // vocabulary, which is built through `decimalClassKey`. `decimalClassKey`
                        // rejects bare dotless numbers while `decimalClassLocation` admits them via
                        // its `bareClassCandidate` path — so a key admitted here but absent there
                        // would rank with pointer counts against ZERO documents, an orphan row in a
                        // merged table. Measured 2026-08-20: 63 keys, 344 of 29,065 references
                        // (1.18%). Restoring them means giving them a home in the shared
                        // vocabulary first, not relaxing this guard.
                        guard SourceNoteParser.decimalClassKey(candidate.classKey) != nil else {
                            decimalNotInSharedVocabularyRefused += 1
                            continue
                        }
                        decimalReferences += 1
                        volumesWithReferences.insert(volumeId)
                        byClassTarget[candidate.classKey, default: [:]][volumeId, default: 0] += 1
                        if let own = sourceClass[document.documentId] {
                            decimalReferencesWithBothEnds += 1
                            classSourceKeySet.insert(own)
                            if own == candidate.classKey { decimalSameClassReferences += 1 }
                            byClassPair[ClassPairKey(source: own, target: candidate.classKey),
                                        default: 0] += 1
                        }
                    }

                    for citation in scanner.scan(note: note) {
                        // Decision 191: the Central Foreign Policy File is counted and joined to
                        // nothing — the authority holds no record for it, and a lot whose aliases
                        // name it would claim it by name — so the unit axis is as it was.
                        if citation.anchor == .centralForeignPolicyFile {
                            foreignPolicyFileReferences += 1
                            if citation.inherited { foreignPolicyFileReferencesInherited += 1 }
                            volumesWithReferences.insert(volumeId)
                            continue
                        }
                        referencesFound += 1
                        if citation.inherited { referencesInherited += 1 }
                        switch citation.anchor {
                        case .lotFile: lotReferences += 1
                        case .presidentialLibrary: libraryReferences += 1
                        case .centralForeignPolicyFile: break  // counted above
                        }
                        let record = authority.record(forParsed: citation.parsed,
                                                      note: citation.citation)
                        if sampleEvery > 0, referencesFound % sampleEvery == 0 {
                            samples.append(Sample(volumeId: volumeId,
                                                  documentId: document.documentId,
                                                  anchor: citation.anchor.rawValue,
                                                  citation: citation.citation,
                                                  inherited: citation.inherited,
                                                  unitId: record?.id, unitName: record?.name))
                        }
                        guard let record else { continue }
                        referencesJoined += 1
                        volumesWithReferences.insert(volumeId)
                        byTarget[record.id, default: [:]][volumeId, default: 0] += 1
                        if let source = sourceUnit[document.documentId] {
                            referencesWithBothEnds += 1
                            sourceIdSet.insert(source)
                            if source == record.id { sameUnitReferences += 1 }
                            byPair[PairKey(source: source, target: record.id), default: 0] += 1
                        }
                    }
                }
                absenceClaimsRefused += scanner.absenceBlockedCount - before
            }
        }

        // #1014 W-1b parity tripwire: the walker's re-derived direct channel must equal the
        // direct pass exactly (inherited references excluded from the comparison — they are the
        // walker's own contribution). Fatal, not logged: a drift means the inheritance rides a
        // different grammar than the rule it claims to extend.
        let directPassAdmitted = decimalReferences - decimalReferencesInherited
        guard walkerDirectDerived == directPassAdmitted else {
            throw ExternalCitationError.classParityBroken(
                walker: walkerDirectDerived, direct: directPassAdmitted)
        }

        // A run that joins nothing is a broken lookup, not an empty corpus — and an artifact of
        // zeroes disables the feature while the build exits 0.
        guard !byTarget.isEmpty, !byPair.isEmpty else {
            throw ExternalCitationError.brokenJoin(
                targets: byTarget.count, pairs: byPair.count,
                references: referencesFound, volumes: files.count)
        }

        let volumes = volumesWithReferences.sorted()
        let volumeIndex = Dictionary(uniqueKeysWithValues: volumes.enumerated().map { ($1, $0) })
        let targetIds = byTarget.keys.sorted()
        let targetIndex = Dictionary(uniqueKeysWithValues: targetIds.enumerated().map { ($1, $0) })
        let sourceIds = sourceIdSet.sorted()
        let sourceIndex = Dictionary(uniqueKeysWithValues: sourceIds.enumerated().map { ($1, $0) })

        let targets: [ExternalCitationIndex.UnitRow] = targetIds.enumerated().compactMap { i, id in
            guard let perVolume = byTarget[id], !perVolume.isEmpty else { return nil }
            let ordered = perVolume
                .compactMap { volumeId, count in volumeIndex[volumeId].map { ($0, count) } }
                .sorted { $0.0 < $1.0 }
            guard !ordered.isEmpty else { return nil }
            return ExternalCitationIndex.UnitRow(key: i, volumes: ordered.map(\.0),
                                                 counts: ordered.map(\.1))
        }

        let pairs: [ExternalCitationIndex.Pair] = byPair
            .compactMap { key, count in
                guard let source = sourceIndex[key.source],
                      let target = targetIndex[key.target] else { return nil }
                return ExternalCitationIndex.Pair(source: source, target: target, count: count)
            }
            .sorted { ($0.source, $0.target) < ($1.source, $1.target) }

        // The class axis. Its target vocabulary is independent of `targetIds` — a class key is not
        // an authority id and must never be indexed into one.
        let classTargetKeys = byClassTarget.keys.sorted()
        let classTargetIndex = Dictionary(
            uniqueKeysWithValues: classTargetKeys.enumerated().map { ($1, $0) })
        let classSourceKeys = classSourceKeySet.sorted()
        let classSourceIndex = Dictionary(
            uniqueKeysWithValues: classSourceKeys.enumerated().map { ($1, $0) })

        let classTargets: [ExternalCitationIndex.UnitRow] = classTargetKeys.enumerated()
            .compactMap { i, key in
                guard let perVolume = byClassTarget[key], !perVolume.isEmpty else { return nil }
                let ordered = perVolume
                    .compactMap { volumeId, count in volumeIndex[volumeId].map { ($0, count) } }
                    .sorted { $0.0 < $1.0 }
                guard !ordered.isEmpty else { return nil }
                return ExternalCitationIndex.UnitRow(key: i, volumes: ordered.map(\.0),
                                                     counts: ordered.map(\.1))
            }

        let classPairs: [ExternalCitationIndex.Pair] = byClassPair
            .compactMap { key, count in
                guard let source = classSourceIndex[key.source],
                      let target = classTargetIndex[key.target] else { return nil }
                return ExternalCitationIndex.Pair(source: source, target: target, count: count)
            }
            .sorted { ($0.source, $0.target) < ($1.source, $1.target) }

        let index = ExternalCitationIndex(
            schemaVersion: schemaVersion, generated: generated,
            volumes: volumes, targetIds: targetIds, sourceIds: sourceIds,
            targets: targets, pairs: pairs,
            classTargetKeys: classTargetKeys, classSourceKeys: classSourceKeys,
            classTargets: classTargets, classPairs: classPairs,
            coverage: ExternalCitationIndex.Coverage(
                volumesScanned: files.count,
                volumesWithReferences: volumes.count,
                documentsScanned: documentsScanned,
                footnotesScanned: footnotesScanned,
                footnotesExcluded: footnotesExcluded,
                headNestedExcluded: headNestedExcluded,
                headNestedExcludedWithAnchor: headNestedExcludedWithAnchor,
                referencesFound: referencesFound,
                referencesInherited: referencesInherited,
                absenceClaimsRefused: absenceClaimsRefused,
                lotReferences: lotReferences,
                libraryReferences: libraryReferences,
                referencesJoined: referencesJoined,
                referencesWithBothEnds: referencesWithBothEnds,
                sameUnitReferences: sameUnitReferences,
                authorityCollectionCount: authorityCollectionCount,
                decimalReferences: decimalReferences,
                decimalReferencesInherited: decimalReferencesInherited,
                decimalReferencesWithBothEnds: decimalReferencesWithBothEnds,
                decimalSameClassReferences: decimalSameClassReferences,
                decimalSubjectNumericRefused: decimalSubjectNumericRefused,
                decimalNotComposingRefused: decimalNotComposingRefused,
                decimalNotInSharedVocabularyRefused: decimalNotInSharedVocabularyRefused,
                // #1201: the vocabulary this run admitted through, so the pair cannot
                // drift again without a test noticing.
                decimalVocabulary: .init(classes: schedule.classCount,
                                         countries: schedule.countryCount,
                                         digest: schedule.vocabularyDigest),
                subjectNumericReferences: subjectNumericReferences,
                subjectNumericReferencesInherited: subjectNumericReferencesInherited,
                foreignPolicyFileReferences: foreignPolicyFileReferences,
                foreignPolicyFileReferencesInherited: foreignPolicyFileReferencesInherited))
        // Decision 191: what the subject-numeric half of the chain refused, by reason, so the
        // rule's reach is read off the run rather than assumed.
        print("subject-numeric refusals by reason: " + subjectNumericRefusedByReason
            .sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
        return BuildResult(index: index, samples: samples)
    }

    /// A (source, target) accumulator key.
    /// A (citing class -> cited class) edge key. Separate from `PairKey` because the two axes
    /// have different vocabularies — one is authority ids, the other class keys — and one struct
    /// serving both would let a class key be indexed into `targetIds` without a compile error.
    struct ClassPairKey: Hashable, Sendable {
        let source: String
        let target: String
    }

    struct PairKey: Hashable, Sendable {
        let source: String
        let target: String
    }

    // MARK: - Support

    /// The manifest's shippable volume-id set (the app's universe).
    static func shippableVolumeIds(manifestPath: String) throws -> Set<String> {
        struct ManifestVolume: Decodable { let volumeId: String }
        let url = URL(fileURLWithPath: manifestPath)
        let volumes = try JSONDecoder().decode([ManifestVolume].self, from: Data(contentsOf: url))
        return Set(volumes.map(\.volumeId))
    }

    /// How many records the authority carries.
    static func authorityRecordCount(at url: URL) throws -> Int {
        struct Envelope: Decodable {
            struct Record: Decodable { let id: String }
            let collections: [Record]
        }
        return try JSONDecoder().decode(Envelope.self, from: Data(contentsOf: url)).collections.count
    }

    /// `"42.0%"`, or `"—"` when the denominator is zero.
    private static func percent(_ value: Int, of total: Int) -> String {
        guard total > 0 else { return "—" }
        return String(format: "%.1f%%", Double(value) / Double(total) * 100)
    }
}

// MARK: - ExternalCitationError

/// The one fatal condition this generator adds to ``GeneratorError``.
public enum ExternalCitationError: Error, CustomStringConvertible {
    /// The scan finished with nothing joined — a broken lookup, not an empty corpus.
    case brokenJoin(targets: Int, pairs: Int, references: Int, volumes: Int)
    /// The decimal channel resolved nothing — a broken rule, not an empty corpus (#834).
    case brokenDecimalChannel(candidates: Int, volumes: Int)
    /// The `Ibid.` walker's re-derived direct channel disagrees with the direct pass (#1014).
    case classParityBroken(walker: Int, direct: Int)

    public var description: String {
        switch self {
        case .brokenJoin(let targets, let pairs, let references, let volumes):
            return """
            Refusing to write an empty index: \(references) references across \(volumes) volumes \
            produced \(targets) target units and \(pairs) pairs. An artifact of zeroes disables \
            the feature while the build exits 0 — check the authority path and the corpus first.
            """
        case .brokenDecimalChannel(let candidates, let volumes):
            return """
            Refusing to write an index whose decimal channel is empty: \(candidates) class \
            references across \(volumes) volumes produced no target keys. Measured 2026-08-20 the \
            shipped rule admits tens of thousands corpus-wide, so zero means the rule or the \
            schedule path is broken — check DECIMAL_LABELS first.
            """
        case .classParityBroken(let walker, let direct):
            return """
            Refusing to write: the Ibid. walker re-derived \(walker) direct class references \
            where the direct pass admitted \(direct). The two run the same guard chain over the \
            same clauses and were measured EXACTLY equal corpus-wide (28,721) before #1014 \
            shipped, so a drift means the inheritance is riding a different grammar than the \
            rule it claims to extend.
            """
        }
    }
}
