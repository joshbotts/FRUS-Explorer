// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import TEIHeaderKit

/// The bundled aggregate of document source-note provenance by coverage decade (SA-3a).
///
/// Small enough (<~15 KB) to ship in the app bundle; the SA-3 dashboard renders it
/// offline / zero-index. Each `byDecade` bucket holds the total note count, the number
/// of distinct volumes contributing to that decade, and a per-`ProvenanceCategory` tally.
///
/// Version history:
///   1.0 — SA-3a (Session 2026-07-04): initial implementation
///   2.0 — Session 2026-08-08 (#267): adds `byVolume`, the per-volume breakdown the runner
///          already accumulated and discarded. `byDecade` is unchanged and still authoritative
///          for the whole series
///   2.1 — Session 2026-12-23 (L176, the owner's answer 793): a volume's decade goes by the years in its title, by
///          TEIHeaderKit's `VolumeYears`, the rule the app places volumes by. The schema is unchanged
public struct SourceProvenanceIndex: Codable, Sendable, Equatable {

    /// One coverage decade's provenance breakdown.
    public struct DecadeBucket: Codable, Sendable, Equatable {
        /// The decade's first year (e.g. `1910` for the 1910s).
        public let decade: Int
        /// Total source notes parsed for volumes whose middle year (`VolumeYears.middle`) falls in this decade.
        public let totalNotes: Int
        /// Number of distinct volumes contributing to this decade.
        public let volumeCount: Int
        /// Per-category note counts, keyed by `ProvenanceCategory.rawValue`. Categories
        /// with a zero count are omitted to keep the artifact small.
        public let counts: [String: Int]

        /// Creates a decade bucket.
        public init(decade: Int, totalNotes: Int, volumeCount: Int, counts: [String: Int]) {
            self.decade = decade
            self.totalNotes = totalNotes
            self.volumeCount = volumeCount
            self.counts = counts
        }
    }

    /// One volume's provenance breakdown (schema 2, #267).
    ///
    /// The decade axis is *derived* from this: every volume belongs to exactly one coverage
    /// decade, so a decade bucket is the sum of its volumes and any subset of volumes rolls up
    /// exactly. That is what makes true subseries scope possible on a dashboard whose data is
    /// otherwise pre-aggregated — the Session-3 decision was to withhold the scope control rather
    /// than fake it against a decade×category table, and this is the table that ends the trade.
    public struct VolumeBucket: Codable, Sendable, Equatable {
        /// The manifest volume id.
        public let volumeId: String
        /// The volume's coverage decade — the bucket it contributes to.
        public let decade: Int
        /// Total source notes parsed in this volume.
        public let totalNotes: Int
        /// Per-category note counts, keyed by `ProvenanceCategory.rawValue`; zeros omitted.
        public let counts: [String: Int]

        /// Creates a volume bucket.
        public init(volumeId: String, decade: Int, totalNotes: Int, counts: [String: Int]) {
            self.volumeId = volumeId
            self.decade = decade
            self.totalNotes = totalNotes
            self.counts = counts
        }
    }

    /// The artifact schema version.
    public let schemaVersion: Int
    /// The generation date stamp (`yyyy-MM-dd`).
    public let generated: String
    /// Total source notes parsed across every covered volume.
    public let totalSourceNotes: Int
    /// Number of volumes with at least one bucketed source note.
    public let volumesCovered: Int
    /// The provenance categories, in stable display order (`ProvenanceCategory.orderedCases`).
    public let categories: [String]
    /// The per-decade breakdown, sorted ascending by `decade`.
    public let byDecade: [DecadeBucket]
    /// The per-volume breakdown, sorted ascending by `volumeId` (schema 2, #267). Optional so a
    /// schema-1 file still decodes; `byDecade` remains the whole-series answer and is *not*
    /// derived from this at read time, so the unscoped dashboard is byte-for-byte unchanged.
    public let byVolume: [VolumeBucket]?

    /// Creates a source-provenance index.
    public init(schemaVersion: Int, generated: String, totalSourceNotes: Int,
                volumesCovered: Int, categories: [String], byDecade: [DecadeBucket],
                byVolume: [VolumeBucket]? = nil) {
        self.schemaVersion = schemaVersion
        self.generated = generated
        self.totalSourceNotes = totalSourceNotes
        self.volumesCovered = volumesCovered
        self.categories = categories
        self.byDecade = byDecade
        self.byVolume = byVolume
    }
}

// MARK: - Manifest decoding

/// The minimal slice of a bundled `manifest.json` entry the generator needs: the volume
/// id, and what its years are read from (its title, its subseries and its documents' dates).
public struct ManifestVolumeEntry: Decodable, Sendable {
    /// The coverage span (ISO-8601 timestamps).
    public struct DateRange: Decodable, Sendable {
        /// The earliest covered date (ISO-8601, e.g. `1920-01-01T00:00:00-05:00`).
        public let earliest: String?
        /// The latest covered date (ISO-8601).
        public let latest: String?
    }
    /// The stable volume id (e.g. `frus1920v01`).
    public let volumeId: String
    /// The volume's full title, as its header gives it.
    public let title: String?
    /// The subseries' name (e.g. `1920`, `1969-76`).
    public let subseries: String?
    /// The volume's coverage span, if present.
    public let dateRange: DateRange?
}

// MARK: - Coverage-decade bucketing

/// The decade one volume's source notes count in: that of the middle year the volume covers, by the rule the
/// app places every volume by (TEIHeaderKit's `VolumeYears`).
///
/// - Parameter entry: The volume's manifest entry.
/// - Returns: The decade's first year (e.g. `1910`), or `nil` when nothing gives the volume a year.
public func coverageDecade(for entry: ManifestVolumeEntry) -> Int? {
    VolumeYears(title: entry.title ?? "", subseries: entry.subseries ?? "",
                earliest: entry.dateRange?.earliest, latest: entry.dateRange?.latest)
        .map { $0.middle / 10 * 10 }
}
