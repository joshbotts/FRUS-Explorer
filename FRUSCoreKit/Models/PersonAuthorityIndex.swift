// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - PersonAuthorityIndex

/// The bundled person-authority crosswalk, loaded from `person-authority-index.json`.
///
/// This is the app-side mirror of the model produced by the `PersonAuthorityIndexGenerator` SPM
/// tool (in a separate package target the app cannot import); the JSON is the contract between them.
/// It is derived from the Office of the Historian's public-domain (CC0) `HistoryAtState/people`
/// registry, which reconciles per-volume FRUS person entries to canonical identities.
///
/// `IndexingPipeline.consolidatePersonRollup` keys the rollup on these authoritative ids where a
/// `(volume, ref)` is covered (≈78% of indexed persons), falling back to heuristic clustering and
/// user corrections elsewhere.
///
/// Version history:
///   1.0 — Person rollup Phase 5: initial implementation
///   1.1 — Session 2026-08-07: schema v2 fields — POCOM slug, Wikidata QID, role text (#736)
///   1.2 — 2026-09-23 (#1370): `b`/`d` are life years for the person sheet only; the rollup no
///         longer takes its active span from them
///   1.3 — FRUSCoreKit, part 2: moved into the kit; `loadBundled(bundle:)` and
///         `PersonAuthorityIndexStore` stay in the app, in `PersonAuthorityIndexStore.swift`
///   1.4 — #1767: `apart`, the anchors that belong to no reconciled person (`standsApart(volumeId:ref:)`)
///   1.5 — L183: `apart` holds the entries that the registry itself gives to someone else, too
public struct PersonAuthorityIndex: Codable, Sendable {

    /// Index schema version.
    public let version: Int
    /// ISO date (`yyyy-MM-dd`) the index was generated.
    public let generated: String
    /// Provenance string (upstream repo + license).
    public let source: String
    /// `volumeId → (ref → canonicalId)` crosswalk over FRUS person anchors.
    public let crosswalk: [String: [String: Int]]
    /// `"canonicalId" → entry` for every canonical person referenced by the crosswalk.
    public let authority: [String: AuthorityEntry]
    /// `volumeId → [ref]`: the anchors that belong to no reconciled person (#1767). Each is an anchor
    /// the generator's corrections hold apart from the person an overlay entry, or since L183 the
    /// registry, wrongly gave it to, and that no registry record could be shown to be. The rollup
    /// never joins one to a covered person (`PersonClusterInput.standsApart`). Empty for a file
    /// generated before the key.
    public let apart: [String: [String]]

    /// A canonical person: preferred name, life years, and reconciled external identifiers.
    ///
    /// The three schema-v2 fields are optional in both senses — absent from a v1 file, and absent
    /// from most v2 entries. Decoding stays tolerant so a build carrying either file works.
    public struct AuthorityEntry: Codable, Sendable {
        /// Preferred display name ("Surname, Given").
        public let n: String
        /// Birth year, if known. Read by the person sheet's lifespan line (`PersonLifespan`) and
        /// never written into the rollup's active span, which until #1370 it was.
        public let b: Int?
        /// Death year, if known. Read the same way as `b`.
        public let d: Int?
        /// VIAF authority id, if reconciled.
        public let v: String?
        /// POCOM slug (v2) — the key into `pocom-index.json`.
        public let s: String?
        /// Wikidata QID (v2), e.g. `Q193236`.
        public let q: String?
        /// Short role text (v2), for a subtitle line.
        public let r: String?

        /// `https://www.wikidata.org/wiki/{QID}`, when the entry carries one.
        public var wikidataURL: URL? { q.flatMap { URL(string: "https://www.wikidata.org/wiki/\($0)") } }
        /// `https://viaf.org/viaf/{id}`, when the entry carries one.
        public var viafURL: URL? { v.flatMap { URL(string: "https://viaf.org/viaf/\($0)") } }

        /// The v2 fields default to absent so callers that predate them — and any test building a
        /// fixture entry — keep compiling. The synthesized memberwise init would have required
        /// all three at every construction site.
        public init(n: String, b: Int? = nil, d: Int? = nil, v: String? = nil,
                    s: String? = nil, q: String? = nil, r: String? = nil) {
            self.n = n
            self.b = b
            self.d = d
            self.v = v
            self.s = s
            self.q = q
            self.r = r
        }
    }

    public init(version: Int, generated: String, source: String,
                crosswalk: [String: [String: Int]], authority: [String: AuthorityEntry],
                apart: [String: [String]] = [:]) {
        self.version = version
        self.generated = generated
        self.source = source
        self.crosswalk = crosswalk
        self.authority = authority
        self.apart = apart
    }

    // Tolerate older/newer files: default missing fields rather than failing to decode.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        generated = try c.decodeIfPresent(String.self, forKey: .generated) ?? ""
        source = try c.decodeIfPresent(String.self, forKey: .source) ?? ""
        crosswalk = try c.decodeIfPresent([String: [String: Int]].self, forKey: .crosswalk) ?? [:]
        authority = try c.decodeIfPresent([String: AuthorityEntry].self, forKey: .authority) ?? [:]
        apart = try c.decodeIfPresent([String: [String]].self, forKey: .apart) ?? [:]
    }

    // MARK: - Lookups

    /// The canonical id reconciled for a per-volume person, or `nil` if not covered.
    public func canonicalId(volumeId: String, ref: String) -> Int? {
        crosswalk[volumeId]?[ref]
    }

    /// Whether a per-volume person belongs to no reconciled person (`apart`, #1767).
    public func standsApart(volumeId: String, ref: String) -> Bool {
        apart[volumeId]?.contains(ref) ?? false
    }

    /// The canonical record for an id, or `nil`.
    public func entry(for canonicalId: Int) -> AuthorityEntry? {
        authority[String(canonicalId)]
    }

    /// The POCOM slug for an id, when schema v2 supplied one (#736).
    public func pocomSlug(for canonicalId: Int) -> String? {
        entry(for: canonicalId)?.s?.isEmpty == false ? entry(for: canonicalId)?.s : nil
    }

    /// Total `(volume, ref)` entries in the crosswalk.
    public var crosswalkCount: Int { crosswalk.values.reduce(0) { $0 + $1.count } }
}
