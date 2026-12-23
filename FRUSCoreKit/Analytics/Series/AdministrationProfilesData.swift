// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - AdministrationProfilesIndex

/// The bundled `administration-profiles-index.json` aggregate (Series Analytics
/// SA-2a), mirroring the artifact the `AdministrationProfilesIndexGenerator`
/// writes.
///
/// The generator attributes every dated FRUS document to the presidential
/// administration(s) whose term its coverage date falls within — under an
/// *any-overlap* rule, so a volume spanning two administrations counts in both.
/// Point-dated documents carry a single coverage date; editorial-note documents
/// carry a date *range* and are aggregated separately (`rangeDocCount`) so the
/// dashboard can include or exclude them via a toggle.
///
/// Every field is optional-tolerant on decode: a missing key must not crash. This
/// is a pure `Codable`/`Sendable` value with no SwiftUI dependency; the view
/// derives its chart-ready `AdministrationProfilesData` from it.
///
/// Version history:
///   1.0 — Analytics SA-2b: initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public, with
///          `init(contentsOf:)`, which decodes the aggregate at a URL as `AdministrationProfilesStore`
///          decodes the copy bundled with the app, for a host that keeps it elsewhere
public struct AdministrationProfilesIndex: Codable, Sendable {
    /// The artifact schema version (currently `1`).
    public let schemaVersion: Int
    /// The generation date (`yyyy-MM-dd`), for provenance display.
    public let generated: String
    /// Total point-dated documents attributed across all administrations.
    public let totalDocumentsPointDated: Int
    /// Total range-dated (editorial-note) documents attributed.
    public let totalDocumentsRangeDated: Int
    /// Total documents that could not be dated at all.
    public let totalDocumentsUndated: Int
    /// How many volumes contributed documents.
    public let volumesCovered: Int
    /// Per-administration profiles, in the artifact's order (chronological by
    /// `number`).
    public let administrations: [AdministrationProfile]
    /// Per-volume document totals, keyed by `volumeId` — the denominators for the
    /// per-administration volume-proportion breakdown.
    public let volumeTotals: [String: VolumeTotals]

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, generated
        case totalDocumentsPointDated, totalDocumentsRangeDated, totalDocumentsUndated
        case volumesCovered, administrations, volumeTotals
    }

    /// Decodes tolerantly: any missing key falls back to a benign default (zero,
    /// empty string, or empty collection) rather than throwing, so a partially
    /// written or older artifact still yields a usable — if empty — index.
    ///
    /// - Parameter decoder: The decoder to read from.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = (try? container.decode(Int.self, forKey: .schemaVersion)) ?? 0
        generated = (try? container.decode(String.self, forKey: .generated)) ?? ""
        totalDocumentsPointDated = (try? container.decode(Int.self, forKey: .totalDocumentsPointDated)) ?? 0
        totalDocumentsRangeDated = (try? container.decode(Int.self, forKey: .totalDocumentsRangeDated)) ?? 0
        totalDocumentsUndated = (try? container.decode(Int.self, forKey: .totalDocumentsUndated)) ?? 0
        volumesCovered = (try? container.decode(Int.self, forKey: .volumesCovered)) ?? 0
        administrations = (try? container.decode([AdministrationProfile].self, forKey: .administrations)) ?? []
        volumeTotals = (try? container.decode([String: VolumeTotals].self, forKey: .volumeTotals)) ?? [:]
    }

    /// Memberwise initializer for tests and previews that construct a fixture
    /// index directly.
    ///
    /// - Parameters mirror the stored properties.
    public init(
        schemaVersion: Int,
        generated: String,
        totalDocumentsPointDated: Int,
        totalDocumentsRangeDated: Int,
        totalDocumentsUndated: Int,
        volumesCovered: Int,
        administrations: [AdministrationProfile],
        volumeTotals: [String: VolumeTotals]
    ) {
        self.schemaVersion = schemaVersion
        self.generated = generated
        self.totalDocumentsPointDated = totalDocumentsPointDated
        self.totalDocumentsRangeDated = totalDocumentsRangeDated
        self.totalDocumentsUndated = totalDocumentsUndated
        self.volumesCovered = volumesCovered
        self.administrations = administrations
        self.volumeTotals = volumeTotals
    }
}

// MARK: - AdministrationProfile

/// One presidential administration's document/volume attribution.
///
/// Administrations are **per-president** — Nixon and Ford are distinct entries,
/// as are Grover Cleveland's two non-consecutive terms. Later administrations for
/// which FRUS is not yet published carry all-zero counts and are hidden from the
/// dashboard's charts and lists.
///
/// Version history:
///   1.0 — Analytics SA-2b: initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
public struct AdministrationProfile: Codable, Sendable, Hashable {
    /// A stable slug (e.g. `"nixon"`, `"cleveland-1"`).
    public let id: String
    /// The presidency number (16 = Lincoln … 47 = Trump's second term), the
    /// chronological sort key.
    public let number: Int
    /// The president's display name.
    public let president: String
    /// The party label (`"Republican"` / `"Democratic"` / `"National Union"`).
    public let party: String
    /// The term's ISO start date (`yyyy-MM-dd`).
    public let start: String
    /// The term's ISO end date, or `nil` for the sitting administration.
    public let end: String?
    /// Point-dated documents attributed to this administration (any-overlap).
    public let pointDocCount: Int
    /// Range-dated (editorial-note) documents attributed to this administration.
    public let rangeDocCount: Int
    /// Volumes touching this administration (any-overlap, counting range docs).
    public let volumeCount: Int
    /// Volumes touching this administration counting point-dated docs only.
    public let volumeCountPointOnly: Int
    /// The earliest coverage year attributed here, or `nil` when none.
    public let coverageEarliest: Int?
    /// The latest coverage year attributed here, or `nil` when none.
    public let coverageLatest: Int?
    /// The per-volume breakdown, pre-sorted by `pointDocs` descending.
    public let volumes: [AdministrationVolume]

    private enum CodingKeys: String, CodingKey {
        case id, number, president, party, start, end
        case pointDocCount, rangeDocCount, volumeCount, volumeCountPointOnly
        case coverageEarliest, coverageLatest, volumes
    }

    /// Tolerant decode: missing scalar keys default to `0`/`""`/`nil`, missing
    /// `volumes` to `[]`.
    ///
    /// - Parameter decoder: The decoder to read from.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? container.decode(String.self, forKey: .id)) ?? ""
        number = (try? container.decode(Int.self, forKey: .number)) ?? 0
        president = (try? container.decode(String.self, forKey: .president)) ?? ""
        party = (try? container.decode(String.self, forKey: .party)) ?? ""
        start = (try? container.decode(String.self, forKey: .start)) ?? ""
        end = try? container.decodeIfPresent(String.self, forKey: .end)
        pointDocCount = (try? container.decode(Int.self, forKey: .pointDocCount)) ?? 0
        rangeDocCount = (try? container.decode(Int.self, forKey: .rangeDocCount)) ?? 0
        volumeCount = (try? container.decode(Int.self, forKey: .volumeCount)) ?? 0
        volumeCountPointOnly = (try? container.decode(Int.self, forKey: .volumeCountPointOnly)) ?? 0
        coverageEarliest = try? container.decodeIfPresent(Int.self, forKey: .coverageEarliest)
        coverageLatest = try? container.decodeIfPresent(Int.self, forKey: .coverageLatest)
        volumes = (try? container.decode([AdministrationVolume].self, forKey: .volumes)) ?? []
    }

    /// Memberwise initializer for fixtures.
    ///
    /// - Parameters mirror the stored properties.
    public init(
        id: String, number: Int, president: String, party: String,
        start: String, end: String?, pointDocCount: Int, rangeDocCount: Int,
        volumeCount: Int, volumeCountPointOnly: Int,
        coverageEarliest: Int?, coverageLatest: Int?, volumes: [AdministrationVolume]
    ) {
        self.id = id
        self.number = number
        self.president = president
        self.party = party
        self.start = start
        self.end = end
        self.pointDocCount = pointDocCount
        self.rangeDocCount = rangeDocCount
        self.volumeCount = volumeCount
        self.volumeCountPointOnly = volumeCountPointOnly
        self.coverageEarliest = coverageEarliest
        self.coverageLatest = coverageLatest
        self.volumes = volumes
    }
}

// MARK: - AdministrationVolume

/// One volume's contribution to an administration — the numerator of that
/// volume's proportion for the administration.
///
/// Version history:
///   1.0 — Analytics SA-2b: initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
public struct AdministrationVolume: Codable, Sendable, Hashable {
    /// The volume identifier (e.g. `"frus1969-76v01"`).
    public let volumeId: String
    /// Point-dated documents from this volume attributed to the administration.
    public let pointDocs: Int
    /// Range-dated documents from this volume attributed to the administration.
    public let rangeDocs: Int

    private enum CodingKeys: String, CodingKey {
        case volumeId, pointDocs, rangeDocs
    }

    /// Tolerant decode.
    ///
    /// - Parameter decoder: The decoder to read from.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        volumeId = (try? container.decode(String.self, forKey: .volumeId)) ?? ""
        pointDocs = (try? container.decode(Int.self, forKey: .pointDocs)) ?? 0
        rangeDocs = (try? container.decode(Int.self, forKey: .rangeDocs)) ?? 0
    }

    /// Memberwise initializer for fixtures.
    ///
    /// - Parameters mirror the stored properties.
    public init(volumeId: String, pointDocs: Int, rangeDocs: Int) {
        self.volumeId = volumeId
        self.pointDocs = pointDocs
        self.rangeDocs = rangeDocs
    }
}

// MARK: - VolumeTotals

/// A single volume's document totals — the denominator of the per-administration
/// volume-proportion math.
///
/// Version history:
///   1.0 — Analytics SA-2b: initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
public struct VolumeTotals: Codable, Sendable, Hashable {
    /// Point-dated documents in the volume.
    public let pointDocs: Int
    /// Range-dated (editorial-note) documents in the volume.
    public let rangeDocs: Int
    /// Undated documents in the volume.
    public let undatedDocs: Int

    private enum CodingKeys: String, CodingKey {
        case pointDocs, rangeDocs, undatedDocs
    }

    /// Tolerant decode.
    ///
    /// - Parameter decoder: The decoder to read from.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pointDocs = (try? container.decode(Int.self, forKey: .pointDocs)) ?? 0
        rangeDocs = (try? container.decode(Int.self, forKey: .rangeDocs)) ?? 0
        undatedDocs = (try? container.decode(Int.self, forKey: .undatedDocs)) ?? 0
    }

    /// Memberwise initializer for fixtures.
    ///
    /// - Parameters mirror the stored properties.
    public init(pointDocs: Int, rangeDocs: Int, undatedDocs: Int) {
        self.pointDocs = pointDocs
        self.rangeDocs = rangeDocs
        self.undatedDocs = undatedDocs
    }
}

// MARK: - PoliticalParty

/// A stable mapping from the artifact's raw party string to a display label and a
/// chart color. The color is the app's, `color` in `PoliticalParty+Color.swift`, since it is
/// SwiftUI's `Color`; the kit carries the party and its label.
///
/// The color is deliberately routed through this enum so the two overview charts
/// share one party palette, and so the `chartForegroundStyleScale(domain:range:)`
/// call passes BOTH a domain (the display labels present) and a matching range
/// (their colors) — without an explicit range Swift Charts silently reassigns
/// its own hues (the CA-5 gotcha), which for a party palette would be misleading.
///
/// Version history:
///   1.0 — Analytics SA-2b: initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public, without `color`, a
///          SwiftUI `Color`, which stays the app's (`FRUSExplorer/SeriesAnalytics/PoliticalParty+Color.swift`)
public enum PoliticalParty: String, CaseIterable, Sendable, Hashable {
    /// The Republican Party.
    case republican
    /// The Democratic Party.
    case democratic
    /// The National Union Party (Andrew Johnson's 1864–68 ticket).
    case nationalUnion
    /// Any party string the mapping does not recognise.
    case other

    /// Maps a raw artifact party string to a `PoliticalParty`, case-insensitively.
    ///
    /// - Parameter raw: The `party` field from the artifact.
    /// - Returns: The matching case, or `.other` when unrecognised.
    public static func from(raw: String) -> PoliticalParty {
        switch raw.lowercased() {
        case "republican": return .republican
        case "democratic", "democrat": return .democratic
        case "national union": return .nationalUnion
        default: return .other
        }
    }

    /// The stable display label used on chart legends and profile cards.
    public var displayName: String {
        switch self {
        case .republican:
            return String(localized: "series.admin.party.republican", defaultValue: "Republican")
        case .democratic:
            return String(localized: "series.admin.party.democratic", defaultValue: "Democratic")
        case .nationalUnion:
            return String(localized: "series.admin.party.nationalUnion", defaultValue: "National Union")
        case .other:
            return String(localized: "series.admin.party.other", defaultValue: "Other")
        }
    }

    /// The parties in stable legend order.
    public static var ordered: [PoliticalParty] {
        [.republican, .democratic, .nationalUnion, .other]
    }
}

// MARK: - AdministrationProfilesData

/// Pure, deterministic derivation of per-administration FRUS coverage from the
/// bundled `AdministrationProfilesIndex`, parameterised by the editorial-note
/// toggle.
///
/// This carries no SwiftUI (the party palette is the app's) and depends only on the
/// decoded aggregate, so it is fully unit-testable. Everything it derives measures
/// **coverage** — which administration's foreign policy the published documents
/// concern — not production (when volumes were printed). Because attribution is
/// *any-overlap*, a volume spanning two administrations is counted in both, so
/// summed volume counts exceed the 553-volume corpus and per-volume proportions
/// can sum to over 100% across administrations. That is expected and disclosed.
///
/// Zero-document administrations (later presidencies FRUS has not yet published)
/// are hidden from every derived collection.
///
/// Version history:
///   1.0 — Analytics SA-2b: initial implementation
///   1.1 — Session 3 / #236: optional `scopeVolumeIds` recomputes every count and
///          proportion from each administration's per-volume breakdown; coverage spans
///          drop to `nil` under a scope (pre-aggregated scalars, not re-derivable)
///   1.2 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public; the party palette is
///          the app's
///   1.3 — 2026-12-06 (row L118, the owner's answer 261): ``seriesCount``, the artifact's own count and day, which an
///          export's corpus line names
public struct AdministrationProfilesData: Sendable {

    // MARK: Point types

    /// One administration's derived profile — the row behind both overview charts
    /// and the detail card.
    public struct Profile: Identifiable, Sendable, Hashable {
        /// The administration slug (also the `Identifiable` id).
        public let id: String
        /// The presidency number, the chronological sort key.
        public let number: Int
        /// The president's display name.
        public let president: String
        /// The mapped political party (drives chart color).
        public let party: PoliticalParty
        /// The ISO term start (`yyyy-MM-dd`).
        public let start: String
        /// The ISO term end, or `nil` for the sitting administration.
        public let end: String?
        /// Point-dated documents attributed to this administration.
        public let pointDocCount: Int
        /// Range-dated documents attributed to this administration.
        public let rangeDocCount: Int
        /// Documents counted under the current toggle (`pointDocCount` alone, or
        /// `+ rangeDocCount` when editorial notes are included).
        public let documentCount: Int
        /// Volumes touching this administration (any-overlap).
        public let volumeCount: Int
        /// The term length in years, derived from the ISO dates (`0` when the end
        /// is `nil` or the span is non-positive).
        public let termYears: Double
        /// `volumeCount / termYears`, or `0` when `termYears` is `0`.
        public let volumesPerAdministrationYear: Double
        /// The earliest attributed coverage year, or `nil`.
        public let coverageEarliest: Int?
        /// The latest attributed coverage year, or `nil`.
        public let coverageLatest: Int?
    }

    /// One volume's proportion within one administration — a row of the detail
    /// card's volume list.
    public struct VolumeShare: Identifiable, Sendable, Hashable {
        /// The volume identifier (also the `Identifiable` id).
        public let id: String
        /// Documents from this volume attributed to the administration, under the
        /// current toggle.
        public let documentCount: Int
        /// This administration's documents as a fraction of the *whole volume's*
        /// documents (under the same toggle), in `0.0...` — can exceed `1.0`
        /// summed across administrations under any-overlap, but never per row.
        public let proportion: Double
    }

    // MARK: Derived collections

    /// The populated administrations (any document under the *point* count, so the
    /// set is stable across the toggle), chronological by `number`.
    public let profiles: [Profile]

    /// Per-administration volume breakdowns, keyed by administration id; each
    /// array is sorted by `documentCount` descending, and holds the volumes that the
    /// administration's `volumeCount` counts: under the current toggle, none with no document.
    public let volumeShares: [String: [VolumeShare]]

    // MARK: Stats

    /// Total point-dated documents across the whole artifact.
    public let totalDocumentsPointDated: Int
    /// Total range-dated documents across the whole artifact.
    public let totalDocumentsRangeDated: Int
    /// The artifact's covered-volume count.
    public let volumesCovered: Int
    /// The artifact's own count and day, which an export's corpus line names (row L118, the owner's answer 261): the
    /// volumes it read documents from, of the series as published when it was counted, and its `generated` day. `nil`
    /// with no artifact, or with one whose stamp is not a calendar day (`AnalyticsProvenance.SeriesCount`).
    public let seriesCount: AnalyticsProvenance.SeriesCount?
    /// Whether editorial-note (range-dated) documents are included in the counts.
    public let includesEditorialNotes: Bool

    // MARK: Init

    /// Computes every derived collection and statistic from the decoded index,
    /// under the given editorial-note toggle.
    ///
    /// A `nil` index (resource missing/malformed) yields empty collections and
    /// zeroed stats — never a crash or divide-by-zero. Administrations with no
    /// point *and* no range documents are hidden. Term years and per-volume
    /// proportions guard against a `nil` end date, a zero-length term, and a
    /// zero-document volume total.
    ///
    /// - Parameters:
    ///   - index: The decoded `administration-profiles-index.json`, or `nil`.
    ///   - includeEditorialNotes: When `true`, range-dated documents are added to
    ///     every document count and to the proportion numerator/denominator.
    ///   - scopeVolumeIds: When non-nil, restricts every count and proportion to the
    ///     documents from these volumes, recomputing each administration's totals from
    ///     its per-volume breakdown (#236). Coverage spans are pre-aggregated scalars
    ///     that cannot be re-derived per scope, so `coverageEarliest`/`coverageLatest`
    ///     are dropped (`nil`) under a scope; the dashboard hides the span accordingly.
    public init(
        index: AdministrationProfilesIndex?,
        includeEditorialNotes: Bool,
        scopeVolumeIds: Set<String>? = nil
    ) {
        includesEditorialNotes = includeEditorialNotes

        guard let index else {
            profiles = []
            volumeShares = [:]
            totalDocumentsPointDated = 0
            totalDocumentsRangeDated = 0
            volumesCovered = 0
            seriesCount = nil
            return
        }

        totalDocumentsPointDated = index.totalDocumentsPointDated
        totalDocumentsRangeDated = index.totalDocumentsRangeDated
        volumesCovered = index.volumesCovered
        seriesCount = AnalyticsProvenance.SeriesCount(generated: index.generated, volumes: index.volumesCovered)

        // One administration's contribution under the active scope. Whole-series scope
        // uses the pre-aggregated counts directly; a subseries scope re-sums the
        // per-volume breakdown over the in-scope volumes only.
        //
        // The volume count follows `includeEditorialNotes` (#791). It did not until then: a
        // volume whose only tie to an administration was a range-dated editorial note was
        // counted as covering it even with the toggle off — the state the dashboard's own
        // caveats call "the firmer point-dated data". Measured on the shipped artifact, 14 of
        // the 26 populated administrations were affected and the series total fell from 879 to
        // 856, so the volumes-per-administration-year chart read high for more than half of them
        // while the toggle above it promised to govern "every count and proportion".
        //
        // The artifact has shipped `volumeCountPointOnly` for exactly this since SA-2a and
        // nothing read it. The two branches agree by construction — verified on the shipped
        // artifact, every administration's per-volume rows reproduce both of its scalars exactly.
        func contribution(_ admin: AdministrationProfile) -> (point: Int, range: Int, volumeCount: Int) {
            guard let scope = scopeVolumeIds else {
                return (admin.pointDocCount, admin.rangeDocCount,
                        includeEditorialNotes ? admin.volumeCount : admin.volumeCountPointOnly)
            }
            let inScope = admin.volumes.filter { scope.contains($0.volumeId) }
            let point = inScope.reduce(0) { $0 + $1.pointDocs }
            let range = inScope.reduce(0) { $0 + $1.rangeDocs }
            let vCount = inScope.reduce(0) {
                $0 + (($1.pointDocs > 0 || (includeEditorialNotes && $1.rangeDocs > 0)) ? 1 : 0)
            }
            return (point, range, vCount)
        }

        // Populated = at least one attributed document of either kind (under scope, so a
        // subseries that never touches an administration drops it from the charts).
        let populated = index.administrations
            .map { (admin: $0, contribution: contribution($0)) }
            .filter { $0.contribution.point > 0 || $0.contribution.range > 0 }
            .sorted { $0.admin.number < $1.admin.number }

        profiles = populated.map { pair in
            let admin = pair.admin
            let c = pair.contribution
            let docCount = c.point + (includeEditorialNotes ? c.range : 0)
            let years = Self.termYears(start: admin.start, end: admin.end)
            let perYear = years > 0 ? Double(c.volumeCount) / years : 0
            return Profile(
                id: admin.id,
                number: admin.number,
                president: admin.president,
                party: PoliticalParty.from(raw: admin.party),
                start: admin.start,
                end: admin.end,
                pointDocCount: c.point,
                rangeDocCount: c.range,
                documentCount: docCount,
                volumeCount: c.volumeCount,
                termYears: years,
                volumesPerAdministrationYear: perYear,
                coverageEarliest: scopeVolumeIds == nil ? admin.coverageEarliest : nil,
                coverageLatest: scopeVolumeIds == nil ? admin.coverageLatest : nil
            )
        }

        // Per-administration volume proportions (in-scope volumes only when scoped; the
        // per-volume denominators from `volumeTotals` stay correct because they are
        // per-volume regardless of scope).
        var shares: [String: [VolumeShare]] = [:]
        for pair in populated {
            let admin = pair.admin
            let volumes = scopeVolumeIds == nil
                ? admin.volumes
                : admin.volumes.filter { scopeVolumeIds!.contains($0.volumeId) }
            let rows: [VolumeShare] = volumes.compactMap { vol in
                let numerator = vol.pointDocs + (includeEditorialNotes ? vol.rangeDocs : 0)
                // With the toggle off, a volume whose only documents here are dated to a span has none to list. The volume
                // count has left it out since #791, and the list gave it a row of "0 documents" and "0%" until row L176.
                guard numerator > 0 else { return nil }
                let totals = index.volumeTotals[vol.volumeId]
                let denominator = (totals?.pointDocs ?? 0)
                    + (includeEditorialNotes ? (totals?.rangeDocs ?? 0) : 0)
                let proportion = denominator > 0 ? Double(numerator) / Double(denominator) : 0
                return VolumeShare(id: vol.volumeId, documentCount: numerator, proportion: proportion)
            }
            .sorted { $0.documentCount > $1.documentCount }
            shares[admin.id] = rows
        }
        volumeShares = shares
    }

    // MARK: Helpers

    /// The default focus administration — the most-documented one under the
    /// current toggle, or `nil` when there are none.
    public var mostDocumentedProfile: Profile? {
        profiles.max { $0.documentCount < $1.documentCount }
    }

    /// The volume-share rows for one administration, or `[]` when unknown.
    ///
    /// - Parameter id: The administration slug.
    /// - Returns: Its volume breakdown, sorted by document count descending.
    public func volumeShares(for id: String) -> [VolumeShare] {
        volumeShares[id] ?? []
    }

    /// Term length in years from ISO `yyyy-MM-dd` endpoints.
    ///
    /// Returns `0` when the end date is `nil` (the sitting administration), when
    /// either date fails to parse, or when the computed span is non-positive —
    /// so callers can divide by it only after a `> 0` guard.
    ///
    /// - Parameters:
    ///   - start: The ISO start date.
    ///   - end: The ISO end date, or `nil`.
    /// - Returns: The span in years (fractional), or `0`.
    public static func termYears(start: String, end: String?) -> Double {
        guard let end,
              let startDate = isoFormatter.date(from: start),
              let endDate = isoFormatter.date(from: end) else {
            return 0
        }
        let seconds = endDate.timeIntervalSince(startDate)
        guard seconds > 0 else { return 0 }
        return seconds / Self.secondsPerYear
    }

    /// Average seconds per year (accounts for leap years), the term-length divisor.
    private static let secondsPerYear: Double = 365.2425 * 24 * 60 * 60

    /// A fixed `yyyy-MM-dd` parser, UTC, POSIX — deterministic regardless of the
    /// device locale/time zone.
    private static let isoFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

// MARK: - Loading

extension AdministrationProfilesIndex {

    /// The aggregate in the `administration-profiles-index.json` at `url`, decoded as
    /// `AdministrationProfilesStore` decodes the copy bundled with the app, for a host that keeps the
    /// file elsewhere.
    ///
    /// - Parameter url: The file's location.
    /// - Throws: The read's or the decode's error; the app's store answers `nil` for either.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(AdministrationProfilesIndex.self, from: Data(contentsOf: url))
    }
}
