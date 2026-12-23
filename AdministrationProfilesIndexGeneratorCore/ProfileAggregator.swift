// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import struct FRUSCoreKit.PresidentialHandovers

/// Aggregates per-volume document dates into the `AdministrationProfilesIndex`.
///
/// Pure and filesystem-free so the attribution + aggregation rules are unit-testable
/// directly from in-memory fixtures. The runner supplies the decoded administrations, the
/// days two presidents share and, per volume, the list of extracted documents.
///
/// **Attribution rules.**
/// - A **point** document is attributed to the single administration whose half-open
///   `[start, end)` interval contains its date (`Administration.contains`), but for one dated
///   on the day the presidency changed. That one counts once, for the president in office when
///   it was written, by the list and the rule the app's Chronology places it by too
///   (`PresidentialHandovers`, row L168; decisions 1135 to 1143). Until then every such day was
///   the successor's.
/// - A **range** document is attributed to **every** administration whose interval
///   overlaps its `[start, end]` (`Administration.rangeOverlaps`) — the any-overlap rule.
/// - An **undated** document is attributed to no administration but is counted in that
///   volume's `undatedDocs` total.
///
/// Version history:
///   1.0 — SA-2a (Session 2026-07-05): initial implementation
///   1.1 — 2026-12-22 (plan of record row L168): a document dated on a day two presidents share counts for the one in
///          office when it was written, and `handoverReport(volumes:handovers:)` says what the list lacks
public enum ProfileAggregator {

    /// One volume's extracted documents and their dates, keyed by volume id.
    public struct VolumeDates: Sendable {
        /// The volume id (e.g. `frus1945v01`).
        public let volumeId: String
        /// The documents extracted from the volume, in document order.
        public let documents: [DatedDocument]

        /// Creates a per-volume list of documents.
        public init(volumeId: String, documents: [DatedDocument]) {
            self.volumeId = volumeId
            self.documents = documents
        }

        /// Creates a per-volume list from dates alone, of documents with no id, which no list can place.
        init(volumeId: String, dates: [DocumentDate]) {
            self.init(volumeId: volumeId, documents: dates.map { DatedDocument(id: "", date: $0) })
        }
    }

    /// Mutable per-(administration) accumulator.
    private struct AdminAccumulator {
        var pointDocs = 0
        var rangeDocs = 0
        /// Per-volume point/range tallies for this administration.
        var volumes: [String: (point: Int, range: Int)] = [:]
        var coverageEarliest: Int?
        var coverageLatest: Int?
    }

    /// Builds the full index from the administrations table and per-volume date lists.
    ///
    /// - Parameters:
    ///   - administrations: The decoded administrations, in chronological order.
    ///   - volumes: Per-volume extracted documents. Order does not affect output.
    ///   - handovers: The days two presidents share and the documents dated on them; with none, such a day is the
    ///     successor's.
    ///   - schemaVersion: The artifact schema version to stamp.
    ///   - generated: The `yyyy-MM-dd` generation stamp.
    /// - Returns: The assembled, deterministic `AdministrationProfilesIndex`.
    public static func aggregate(
        administrations: [Administration],
        volumes: [VolumeDates],
        handovers: PresidentialHandovers? = nil,
        schemaVersion: Int,
        generated: String
    ) -> AdministrationProfilesIndex {

        var accByAdmin: [String: AdminAccumulator] = [:]
        var volumeTotals: [String: AdministrationProfilesIndex.VolumeTotals] = [:]
        var totalPoint = 0, totalRange = 0, totalUndated = 0
        var volumesCovered = 0

        // Deterministic volume order for accumulation (does not affect the final sorted
        // output, but keeps intermediate iteration stable).
        let orderedVolumes = volumes.sorted { $0.volumeId < $1.volumeId }

        for vol in orderedVolumes {
            var volPoint = 0, volRange = 0, volUndated = 0

            for document in vol.documents {
                switch document.date {
                case .point(let day):
                    volPoint += 1
                    let year = Int(day.prefix(4))
                    let placed = handovers?.administrationID(volumeId: vol.volumeId, documentId: document.id,
                                                             first: day, last: day, printed: document.printed)
                    for admin in administrations where placed.map({ $0 == admin.id }) ?? admin.contains(day: day) {
                        var acc = accByAdmin[admin.id] ?? AdminAccumulator()
                        acc.pointDocs += 1
                        var vt = acc.volumes[vol.volumeId] ?? (0, 0)
                        vt.point += 1
                        acc.volumes[vol.volumeId] = vt
                        if let year {
                            acc.coverageEarliest = acc.coverageEarliest.map { Swift.min($0, year) } ?? year
                            acc.coverageLatest = acc.coverageLatest.map { Swift.max($0, year) } ?? year
                        }
                        accByAdmin[admin.id] = acc
                    }

                case .range(let start, let end):
                    volRange += 1
                    for admin in administrations
                    where admin.rangeOverlaps(rangeStart: start, rangeEnd: end) {
                        var acc = accByAdmin[admin.id] ?? AdminAccumulator()
                        acc.rangeDocs += 1
                        var vt = acc.volumes[vol.volumeId] ?? (0, 0)
                        vt.range += 1
                        acc.volumes[vol.volumeId] = vt
                        accByAdmin[admin.id] = acc
                    }

                case .undated:
                    volUndated += 1
                }
            }

            volumeTotals[vol.volumeId] = .init(
                pointDocs: volPoint, rangeDocs: volRange, undatedDocs: volUndated)
            totalPoint += volPoint
            totalRange += volRange
            totalUndated += volUndated
            if volPoint + volRange + volUndated > 0 { volumesCovered += 1 }
        }

        // Assemble profiles in the administrations.json order.
        let profiles = administrations.map { admin -> AdministrationProfilesIndex.AdministrationProfile in
            let acc = accByAdmin[admin.id] ?? AdminAccumulator()
            let breakdown = acc.volumes
                .map { AdministrationProfilesIndex.VolumeBreakdown(
                    volumeId: $0.key, pointDocs: $0.value.point, rangeDocs: $0.value.range) }
                .sorted { lhs, rhs in
                    if lhs.pointDocs != rhs.pointDocs { return lhs.pointDocs > rhs.pointDocs }
                    if lhs.rangeDocs != rhs.rangeDocs { return lhs.rangeDocs > rhs.rangeDocs }
                    return lhs.volumeId < rhs.volumeId
                }
            let pointOnlyVolumes = acc.volumes.values.filter { $0.point > 0 }.count
            return AdministrationProfilesIndex.AdministrationProfile(
                id: admin.id, number: admin.number, president: admin.president,
                party: admin.party, start: admin.startDay, end: admin.endDay,
                pointDocCount: acc.pointDocs, rangeDocCount: acc.rangeDocs,
                volumeCount: acc.volumes.count, volumeCountPointOnly: pointOnlyVolumes,
                coverageEarliest: acc.coverageEarliest, coverageLatest: acc.coverageLatest,
                volumes: breakdown)
        }

        return AdministrationProfilesIndex(
            schemaVersion: schemaVersion, generated: generated,
            totalDocumentsPointDated: totalPoint,
            totalDocumentsRangeDated: totalRange,
            totalDocumentsUndated: totalUndated,
            volumesCovered: volumesCovered,
            administrations: profiles,
            volumeTotals: volumeTotals)
    }

    // MARK: - The days two presidents share

    /// What the corpus holds of the days two presidents share that the list doesn't, and the reverse, for a person to
    /// settle: a document it lacks is read and added to `presidential-handovers.json`.
    public struct HandoverReport: Sendable, Equatable {
        /// How many documents the list placed among those dated to one day.
        public var placedByList = 0
        /// How many of those it gave to the outgoing president.
        public var placedWithOutgoing = 0
        /// Each document the rule placed because the list lacks it: its volume, its id, how it is dated and the
        /// administration the rule gave it.
        public var placedByRule: [String] = []
        /// Each listed document the corpus doesn't hold, or doesn't date as the list says. `frus1901` ch4 is always
        /// here: a chapter, which a collection can hold and the profiles don't count.
        public var unmet: [String] = []
    }

    /// Compares the list with the corpus's documents.
    ///
    /// - Parameters:
    ///   - volumes: Per-volume extracted documents.
    ///   - handovers: The days two presidents share and the documents dated on them.
    /// - Returns: What the list placed, and what it lacks.
    public static func handoverReport(volumes: [VolumeDates], handovers: PresidentialHandovers) -> HandoverReport {
        var report = HandoverReport()
        let outgoing = Set(handovers.handovers.map { "\($0.day) \($0.outgoing)" })
        var met: Set<String> = []
        for volume in volumes.sorted(by: { $0.volumeId < $1.volumeId }) {
            for document in volume.documents {
                let first: String, last: String
                switch document.date {
                case .point(let day): (first, last) = (day, day)
                case .range(let start, let end): (first, last) = (start, end)
                case .undated: continue
                }
                if let listing = handovers.listing(volumeId: volume.volumeId, documentId: document.id,
                                                   first: first, last: last) {
                    met.insert("\(volume.volumeId) \(document.id)")
                    guard first == last else { continue }
                    report.placedByList += 1
                    if outgoing.contains("\(listing.day) \(listing.administrationID)") { report.placedWithOutgoing += 1 }
                } else if let id = handovers.administrationID(volumeId: volume.volumeId, documentId: document.id,
                                                              first: first, last: last, printed: document.printed) {
                    let dated = first == last ? first : "\(first) to \(last)"
                    report.placedByRule.append("\(volume.volumeId) \(document.id), dated \(dated): \(id)")
                }
            }
        }
        report.unmet = handovers.documents.map { "\($0.volumeId) \($0.documentId)" }.filter { !met.contains($0) }
        return report
    }

    /// Where the list of shared days and the administrations disagree: a handover that isn't the day one term ends and
    /// the next begins, a boundary with no handover, or a listed document given to a third president. The generator
    /// refuses to write while there are any.
    ///
    /// - Parameters:
    ///   - handovers: The list.
    ///   - administrations: The administrations, in chronological order.
    /// - Returns: Each disagreement, in words; none when the two files agree.
    public static func disagreements(between handovers: PresidentialHandovers,
                                     and administrations: [Administration]) -> [String] {
        let boundaries = zip(administrations, administrations.dropFirst()).filter { $0.endDay == $1.startDay }
            .map { "\($1.startDay): \($0.id) to \($1.id)" }
        let listed = handovers.handovers.map { "\($0.day): \($0.outgoing) to \($0.incoming)" }
        var found = Set(boundaries).symmetricDifference(listed).sorted().map {
            boundaries.contains($0) ? "no handover for \($0)" : "no such change of administration: \($0)"
        }
        let holders = Set(handovers.handovers.flatMap { ["\($0.day) \($0.outgoing)", "\($0.day) \($0.incoming)"] })
        found += handovers.documents.filter { !holders.contains("\($0.day) \($0.administrationID)") }
            .map { "\($0.volumeId) \($0.documentId) is given to \($0.administrationID), who didn't hold office on \($0.day)" }
        return found
    }
}
