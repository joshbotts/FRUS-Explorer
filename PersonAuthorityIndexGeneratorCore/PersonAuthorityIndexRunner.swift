// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - PersonAuthorityIndexRunner

/// Orchestrates a build: reads the `HistoryAtState/people` checkout, optionally restricts the
/// crosswalk to volumes present in the app manifest, writes `person-authority-index.json`, and
/// prints a coverage report.
///
/// Environment variables:
/// - `PEOPLE_DATA_DIR` (required): path to the `data` directory of a `HistoryAtState/people` checkout.
/// - `OUTPUT_PATH` (optional): output JSON path. Default `FRUSExplorer/Resources/person-authority-index.json`.
/// - `MANIFEST_PATH` (optional): path to the app's `manifest.json`; when set, only volumes present
///    in the manifest are kept and unmatched volumes are reported.
/// - `PERSONS_COMPLETE` (optional, schema v2): `frus-name-authority/4_Outputs/persons-complete.xml`
///    — identifier enrichment plus the #260 crosswalk expansion.
/// - `MERGE_AUDIT_CSV` (optional, **required in practice** when `PERSONS_COMPLETE` is set):
///    `4_Outputs/merge_audit_report.csv`. Without it the audit guard cannot run and the build
///    refuses, rather than enriching from merges a human review rejected.
/// - `GENERATED_DATE` (optional): pins the `generated` stamp for a reproducible build.
/// - `ROLE_CHAR_LIMIT` (optional, default 120): the bundle-size lever for overlay role text.
///
/// With the overlay, the run also reads `PersonAuthorityIndexGenerator/persons-complete-corrections.json`
/// from the project root (`PersonsCompleteCorrections`, #1657): the overlay entries that merge two
/// people, and what of each to hold apart, the anchors no source answers with the records they
/// belong to (#1767), those that belong to no record and stand apart, the identifiers it keeps off
/// one record of an entry carrying several people, and the anchors the registry gives to a person they
/// are not (L183). A file it cannot read, or an entry of any of these
/// that no longer fits the registry or the overlay, stops the run before anything is written.
///
/// It reads `PersonAuthorityIndexGenerator/wikidata-snapshot.json` as well (`WikidataSnapshot`, #1767),
/// and takes the overlay's Wikidata and VIAF ids through `PersonIdentifierRule`, which stamps one only
/// where its item fits the record and something independent agrees. A snapshot it cannot read, or an
/// overlay id the rule would test that the snapshot has no facts for, stops the run as a misfit does:
/// refresh it with `tools/person-authority-facts/refresh_wikidata_snapshot.py`.
public enum PersonAuthorityIndexRunner {

    /// Current schema version of the generated index.
    ///
    /// v2 (#736) adds the POCOM slug (`s`), Wikidata QID (`q`) and role text (`r`) to each
    /// authority entry, and expands the crosswalk from `persons-complete.xml`.
    public static let indexVersion = 2

    public static func run(environment: [String: String] = ProcessInfo.processInfo.environment) {
        guard let dataDirPath = environment["PEOPLE_DATA_DIR"], !dataDirPath.isEmpty else {
            FileHandle.standardError.write(Data("""
                error: set PEOPLE_DATA_DIR to the `data` directory of a HistoryAtState/people checkout.
                e.g. PEOPLE_DATA_DIR=/path/to/people/data swift run PersonAuthorityIndexGenerator

                """.utf8))
            exit(2)
        }
        let dataDir = URL(fileURLWithPath: dataDirPath, isDirectory: true)
        let outputPath = environment["OUTPUT_PATH"]
            ?? "FRUSExplorer/Resources/person-authority-index.json"
        let outputURL = URL(fileURLWithPath: outputPath)

        // Optional: restrict to volumes the app actually ships, from manifest.json.
        var keepVolume: ((String) -> Bool)?
        var manifestVolumes: Set<String> = []
        if let manifestPath = environment["MANIFEST_PATH"], !manifestPath.isEmpty {
            manifestVolumes = (try? Self.loadManifestVolumeIds(URL(fileURLWithPath: manifestPath))) ?? []
            if !manifestVolumes.isEmpty {
                keepVolume = { manifestVolumes.contains($0) }
                print("Loaded \(manifestVolumes.count) volume ids from manifest; restricting crosswalk to them.")
            }
        }

        let generated = environment["GENERATED_DATE"] ?? Self.isoDate()
        var source = "HistoryAtState/people (CC0 / public domain)"

        // Schema v2 overlay. Both inputs or neither: the audit guard is what keeps 32
        // human-rejected merges out of the index, and a build that quietly skipped it would look
        // identical to one that applied it.
        var overlay: PersonAuthorityIndexBuilder.Overlay?
        if let personsPath = environment["PERSONS_COMPLETE"], !personsPath.isEmpty {
            guard let auditPath = environment["MERGE_AUDIT_CSV"], !auditPath.isEmpty else {
                FileHandle.standardError.write(Data("""
                    error: PERSONS_COMPLETE is set but MERGE_AUDIT_CSV is not.
                    The overlay must not run without the audit guard — 32 flagged pairs in that CSV
                    are auto-merges a human review rejected or doubted, and enriching from them
                    attaches one person's identifiers to another person's record.

                    """.utf8))
                exit(2)
            }
            do {
                let personsXML = try String(contentsOf: URL(fileURLWithPath: personsPath),
                                            encoding: .utf8)
                let auditCSV = try String(contentsOf: URL(fileURLWithPath: auditPath),
                                          encoding: .utf8)
                let entries = PersonsCompleteOverlay.parse(xml: personsXML)
                let flagged = PersonsCompleteOverlay.flaggedPeopleIds(
                    auditCSV: auditCSV, entries: entries)
                guard !flagged.isEmpty else {
                    FileHandle.standardError.write(Data("""
                        error: the audit guard resolved 0 people-ids from \(auditPath).
                        That CSV keys on FRUS-NNNNN xml:ids, which are re-minted between drops — if
                        it no longer matches persons-complete.xml, the guard is silently inert and
                        the build must not proceed.

                        """.utf8))
                    exit(1)
                }
                let limit = environment["ROLE_CHAR_LIMIT"].flatMap(Int.init) ?? 120
                // The entries that merge two people (#1657). Checked against the registry and the
                // overlay inside the build, which throws before anything is written.
                let corrections = try PersonsCompleteCorrections.load(
                    path: PersonsCompleteCorrections.defaultPath)
                let assigned = try PersonsCompleteCorrections.loadAssignments(
                    path: PersonsCompleteCorrections.defaultPath)
                let standingApart = try PersonsCompleteCorrections.loadStandingApart(
                    path: PersonsCompleteCorrections.defaultPath)
                let withheld = try PersonsCompleteCorrections.loadWithheld(
                    path: PersonsCompleteCorrections.defaultPath)
                let separated = try PersonsCompleteCorrections.loadSeparated(
                    path: PersonsCompleteCorrections.defaultPath)
                // The facts each overlay identifier is tested against (#1767), read offline.
                let snapshot = try WikidataSnapshot.load(path: WikidataSnapshot.defaultPath)
                overlay = PersonAuthorityIndexBuilder.Overlay(
                    entries: entries, flaggedPeopleIds: flagged, roleCharacterLimit: limit,
                    corrections: corrections, takesIdentifiers: true, assigned: assigned,
                    identifierRule: PersonIdentifierRule(snapshot: snapshot), standingApart: standingApart,
                    withheld: withheld, separated: separated)
                // Pinned in provenance because it CANNOT be recomputed later: after the planned
                // upstream xml:id re-mint, the same CSV rows name different people.
                source += "; overlay frus-name-authority persons-complete.xml"
                    + " (\(entries.count) entries, audit-guarded ids: "
                    + flagged.sorted().joined(separator: ",") + ")"
                if !corrections.isEmpty {
                    source += "; held apart, by persons-complete-corrections.json: "
                        + corrections.map(\.peopleId).sorted().joined(separator: ",")
                }
                if !assigned.isEmpty {
                    source += "; assigned, by the same file: "
                        + assigned.map { "\($0.anchor) to \($0.peopleId)" }.sorted().joined(separator: ",")
                }
                if !standingApart.isEmpty {
                    source += "; standing apart, by the same file: "
                        + standingApart.map(\.anchor).sorted().joined(separator: ",")
                }
                if !withheld.isEmpty {
                    let kept = withheld.map { entry in
                        [entry.wikidata, entry.viaf].compactMap { $0 }.joined(separator: " ") + " off \(entry.peopleId)"
                    }
                    source += "; kept off one record, by the same file: " + kept.sorted().joined(separator: ",")
                }
                if !separated.isEmpty {
                    let taken = separated.flatMap { entry in
                        entry.anchors.map { "\($0) from \(entry.peopleId)" + (entry.joins.map { " to \($0.peopleId)" } ?? "") }
                    }
                    source += "; separated from the registry's record, by the same file: "
                        + taken.sorted().joined(separator: ",")
                }
                // Decision 55 took none: about 1,600 of the 3,769 Wikidata ids the overlay gave the
                // bundle, and about 580 of the 2,186 of its VIAF ids that could be checked, named
                // someone else. Since #1767 an id is taken where its item fits the record and agrees.
                source += "; the overlay's Wikidata and VIAF ids are taken only where the Wikidata "
                    + "snapshot of \(snapshot.fetched) fits the record and corroborates them"
                print("Overlay: \(entries.count) entries; audit guard resolved "
                    + "\(flagged.count) people-ids to skip; \(corrections.count) corrections "
                    + "hold apart what is not an entry's keyed person's, \(assigned.count) "
                    + "assignments place anchors no source answers, \(standingApart.count) such "
                    + "anchors stand apart, \(withheld.count) identifiers are kept off one record "
                    + "of an entry carrying several people, and \(separated.reduce(0) { $0 + $1.anchors.count }) "
                    + "anchors are separated from the registry's record; its Wikidata and VIAF ids "
                    + "are tested against the Wikidata snapshot of \(snapshot.fetched) "
                    + "(\(snapshot.items.count) items).")
            } catch {
                FileHandle.standardError.write(Data("error reading overlay inputs: \(error)\n".utf8))
                exit(1)
            }
        }

        do {
            print("Building person-authority index from \(dataDir.path) …")
            let (index, stats) = try PersonAuthorityIndexBuilder.build(
                dataDirectory: dataDir, version: indexVersion, generated: generated,
                source: source, keepVolume: keepVolume, overlay: overlay)

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            let data = try encoder.encode(index)
            try FileManager.default.createDirectory(
                at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: outputURL)

            print("""

                Wrote \(outputURL.path)  (\(ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)))
                  records parsed:            \(stats.recordsParsed)
                  with FRUS anchors (kept):  \(stats.recordsWithFRUSAnchors)
                  crosswalk (volume,ref)→id: \(stats.crosswalkEntries)
                  distinct volumes:          \(stats.distinctVolumes)
                  canonical ids with VIAF:   \(stats.withViaf)
                  with a POCOM slug:         \(stats.withPOCOMSlug)
                  with a Wikidata QID:       \(stats.withWikidata)
                  with role text:            \(stats.withRole)
                """)

            if overlay != nil {
                print("""
                      overlay entries read:      \(stats.overlayEntriesRead)
                      skipped by the audit guard:\(stats.overlayEntriesSkippedByAudit)
                      crosswalk pairs added:     \(stats.crosswalkPairsAdded)
                      crosswalk volumes added:   \(stats.crosswalkVolumesAdded)
                      anchors held apart:        \(stats.overlayAnchorsHeldApart)
                      identifiers withheld:      \(stats.overlayIdentifiersWithheld)
                      role texts withheld:       \(stats.overlayRolesWithheld)
                      identifiers not taken:     \(stats.overlayIdentifiersNotTaken)
                      withheld by the rule:      \(stats.identifiersWithheldByRule.count { $0.kind == .wikidata }) Wikidata, \(stats.identifiersWithheldByRule.count { $0.kind == .viaf }) VIAF
                      roles kept to their person:\(stats.multiPersonRolesKeptOff)
                      held apart, then joined:   \(stats.overlayAnchorsJoined)
                      anchors assigned:          \(stats.anchorsAssigned)
                      records kept for a join:   \(stats.recordsKeptForAJoin)
                      anchors standing apart:    \(stats.anchorsStandingApart)
                      kept off one record:       \(stats.identifiersKeptOffOneRecord)
                      separated from a record:   \(stats.registryAnchorsSeparated), \(stats.separatedAnchorsJoined) of them joined to another
                      anchors where the two sources DISAGREE (registry kept): \(stats.crosswalkConflicts.count)
                    """)
                if !stats.unknownOverlayIds.isEmpty {
                    print("      overlay anchors dropped — no registry entry for their people-id: "
                        + "\(stats.unknownOverlayIds.count) ids")
                }
                // Printed in full rather than counted: the issue's acceptance is that a human
                // reads these before the index ships.
                if !stats.crosswalkConflicts.isEmpty {
                    print("\n  --- conflicting anchors (registry id kept, overlay id shown) ---")
                    for c in stats.crosswalkConflicts.sorted(by: {
                        ($0.volumeId, $0.ref) < ($1.volumeId, $1.ref)
                    }) {
                        print("    \(c.volumeId)#\(c.ref)  registry=\(c.registry)  overlay=\(c.overlay)")
                    }
                }
                // Printed in full as well: the rule's word lists and thresholds decide these, and a
                // change to either is read here (#1767).
                if !stats.identifiersWithheldByRule.isEmpty {
                    print("\n  --- identifiers the rule withheld (people-id, name, id: why) ---")
                    for w in stats.identifiersWithheldByRule.sorted(by: {
                        (Int($0.peopleId) ?? 0, $0.kind.rawValue, $0.identifier)
                            < (Int($1.peopleId) ?? 0, $1.kind.rawValue, $1.identifier)
                    }) {
                        print("    \(w.peopleId)  \(w.name)  \(w.kind.rawValue) \(w.identifier): \(w.reason)")
                    }
                }
            }

            if !manifestVolumes.isEmpty {
                let covered = Set(index.crosswalk.keys)
                let manifestWithPersons = manifestVolumes.intersection(covered)
                print("  manifest volumes covered:  \(manifestWithPersons.count) / \(manifestVolumes.count)")
            }
        } catch {
            FileHandle.standardError.write(Data("error: \(error)\n".utf8))
            exit(1)
        }
    }

    // MARK: - Helpers

    /// Extracts the set of volume ids from the app's `manifest.json` (tolerant of its shape:
    /// any `"id"` / `"volumeId"` string values that look like FRUS volume ids are collected).
    static func loadManifestVolumeIds(_ url: URL) throws -> Set<String> {
        let data = try Data(contentsOf: url)
        let json = try JSONSerialization.jsonObject(with: data)
        var ids = Set<String>()
        func walk(_ node: Any) {
            if let dict = node as? [String: Any] {
                for key in ["id", "volumeId", "volume_id"] {
                    if let v = dict[key] as? String, v.hasPrefix("frus") { ids.insert(v) }
                }
                dict.values.forEach(walk)
            } else if let arr = node as? [Any] {
                arr.forEach(walk)
            }
        }
        walk(json)
        return ids
    }

    static func isoDate() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: Date())
    }
}
