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

// MARK: - SemanticMapRequest

/// A semantic map, in the terms a Handoff payload can carry (UI review F-28).
///
/// The map's own state is mostly not portable — the camera is a live projection, the lasso path is
/// view points at the sender's surface size, and `SemanticAxis` carries a 256-float direction that
/// is rebuilt from two volume centroids anyway. What survives a trip between devices is the part
/// the reader chose: **which volumes are in scope, or which of the reader's own sets (L77), what
/// to call that scope, and the colour lens.**
///
/// `Codable` so it can round-trip through `NSUserActivity.userInfo`. The app's other analytics request types,
/// `AnalyticsParameters`, `ChronologyParameters`, `WordCloudScope` and `ArchivalScopeRequest`, are `Codable` too, but
/// only so that each can key a window of its own on the iPad (CW-9b, CW-9c and #752), a value SwiftUI keeps on the
/// device: Handoff carries none of them.
///
/// `Hashable` so the same value can key a `WindowGroup(for:)` (CW-9a). That conformance is what
/// made the iPad map window nearly free: `openWindow(value:)` and `AppState.openAuxWindow` both
/// require `Codable & Hashable`, and this type was already `Codable` for Handoff — so the window
/// reuses the identity Handoff had already been given rather than inventing a second one. The
/// equality semantics are the useful ones here too: `openWindow(value:)` focuses an existing
/// window for an equal request and opens a new one otherwise, so two different scopes get two
/// windows and re-opening the same scope raises the one already showing it.
///
/// Version history:
///   1.0 — CW-7c: initial implementation (scope + lens; see `AppActivityTypes.semanticMap` for
///         why the slice poles are excluded)
///   1.1 — CW-9a: `Hashable`, so it can key the iPad/macOS map window scene
///   1.2 — 2026-11-24: FRUS Explorer Light's S28a — moved into FRUSCoreKit out of `AppActivityTypes.swift`,
///         public, so a host builds and reads the links that name a document or a region as the app does
///   1.3 — 2026-11-30: row L77 of the plan of record from 2026-11-25 (#2120) — ``scopeRecord``, one of the reader's
///         own sets the map is scoped to, by its record's kind and id, in both encodings
///   1.4 — 2026-12-04: row L97 (#2157) — ``administrationID``, the president whose term the map is scoped to, in both
///         encodings
///   1.5 — 2026-12-05: row L100 — the comment says the app's other analytics request types are `Codable` too, to key an
///         iPad window, where it said none was (L102's finding)
///   1.6 — 2026-12-25: row L179 (the owner's answer 757) — ``dateRange``, the days the map is scoped to, in both encodings
///   1.7 — 2026-12-31: row L217 (the owner's answer 1126) — ``kindRawValue``, the kind of volume shown alone, in both encodings
public struct SemanticMapRequest: Codable, Equatable, Hashable, Sendable {

    /// The volumes the map is scoped to, or `nil` for the whole series, or for a map scoped to one of the reader's own
    /// sets (``scopeRecord``), which names documents and no volumes.
    public var volumeIDs: [String]?

    /// What to call the scope on screen, or `nil` when unscoped.
    public var scopeLabel: String?

    /// The colour lens's raw value. Stored as the raw string rather than the enum so an older
    /// build receiving a lens it does not have falls back rather than failing to decode.
    public var lensRawValue: String

    /// A document to reveal when the map opens, as `"volumeId/documentId"`.
    ///
    /// **Part of the identity, deliberately.** `SemanticMapRequest` keys the map's window scene, so
    /// including this means revealing a second document opens a second window rather than silently
    /// re-pointing the first — which is the behaviour this type already documents for scopes ("two
    /// different scopes get two windows"). Excluding it would be worse than either: `openWindow`
    /// would treat the two requests as equal, focus the existing window, and leave `continued`
    /// carrying the *first* document, so the control would appear to do nothing.
    ///
    /// Optional, and absent from every payload written before this field existed — an older
    /// Handoff activity decodes with `nil` and behaves exactly as it did.
    public var focusDocumentKey: String?

    /// A cluster to focus when the map opens (#1051 B-7 — Browse's "See on the semantic
    /// map"), by the ARTIFACT's cluster id — meaningful only against the generation that
    /// minted it, which is why ``focusClusterDigest`` always travels with it.
    ///
    /// Part of the window identity for the same reason `focusDocumentKey` is. Optional and
    /// absent from every older payload, so old restorations decode with `nil` unchanged.
    public var focusClusterID: Int?

    /// The provenance digest of the artifact ``focusClusterID`` was minted against.
    ///
    /// Cluster ids re-mint per artifact generation (the never-persist rule), and this
    /// request can outlive one — it rides window restoration across launches, and an app
    /// update between them can regenerate the artifact. The map applies the focus only
    /// when this digest matches the loaded artifact's; a stale request opens the map
    /// unfocused rather than landing on whatever re-minted cluster now wears the number.
    public var focusClusterDigest: String?

    /// The volume at the axis's low end, when the sender had laid the corpus along a slice
    /// (W-2 — the F-28 remainder). Volume ids are stable across builds and artifact
    /// generations, unlike cluster ids, so no digest travels with them.
    ///
    /// Part of the window identity like every other field: two maps sliced along different
    /// axes are two windows. Optional and absent from every older payload, so old
    /// restorations decode with `nil` unchanged.
    public var axisNegativeVolumeID: String?

    /// The volume at the axis's high end. Meaningful only beside
    /// ``axisNegativeVolumeID`` — the receiver applies poles only when both are present,
    /// because a lone pole draws a half-finished axis card and no slice.
    public var axisPositiveVolumeID: String?

    /// One of the reader's own sets the map is scoped to, by its record's kind and id (L77, #2120), or `nil`.
    ///
    /// **A reference, never a copy of the set's documents**, as `WordCloudScope` names a collection or a working corpus:
    /// the device that opens the map reads the set from its own records, so a tag's map handed to another device draws
    /// that device's copy of the tag, and a record deleted on either reads as a scope of no documents. A map scoped to
    /// a set carries no ``volumeIDs``, since a set names documents and no volume is in scope whole.
    ///
    /// Part of the window identity, as every other field is: two maps scoped to two tags are two windows. Optional, and
    /// absent from every payload written before L77, which decodes with `nil` and opens the map as it opened before.
    public var scopeRecord: SemanticMapScopeRecord?

    /// The president whose term the map is scoped to (row L97, #2157), by the administration's id in the profiles index
    /// (`"kennedy"`), or `nil` for any other scope.
    ///
    /// **Beside ``volumeIDs``, never instead of them**: the request carries the administration's volumes on the map as
    /// well, which a build before L97 reads as it always did, scoping to them whole, and which the device falls back to
    /// where it cannot read the series' dates. Part of the window identity, and absent from every payload written before
    /// L97, which decodes with `nil`.
    public var administrationID: String?

    /// The range of dates the map is scoped to (row L179, the owner's answer 757), or `nil` for any other scope.
    ///
    /// **Beside ``volumeIDs``, for a build before L179**, as a term travels beside its volumes: such a build knows no
    /// document's date and does not read this field, so with nothing else to go by it would draw the whole series under the
    /// range's name. The request therefore carries the volumes that hold a document of the range, and in ``scopeLabel`` a
    /// name that says that is what they are (``SemanticMapDateRange/volumesName(locale:)``); a build that reads this field
    /// goes by it, and names the range itself. Part of the window's identity, and absent from every payload written before
    /// L179, which decodes with `nil`.
    public var dateRange: SemanticMapDateRange?

    /// The one kind of volume the maps show alone, by its name (``SemanticMapKind/rawValue``), or `nil` where they show every kind
    /// (row L217, the owner's answer 1126).
    ///
    /// Stored as the string, as ``lensRawValue`` is, so that a build without the kind opens the maps with all of them. A kind belongs to a lens, and
    /// the receiver shows one only under its own. Part of the window's identity, and absent from every payload written before L217.
    public var kindRawValue: String?

    /// Creates a request.
    /// - Parameters:
    ///   - volumeIDs: Scope, or `nil` for the whole series.
    ///   - scopeLabel: The scope's name.
    ///   - lensRawValue: The colour lens's raw value.
    ///   - scopeRecord: One of the reader's own sets the map is scoped to (L77), or `nil`.
    ///   - administrationID: The president whose term the map is scoped to (L97), or `nil`.
    ///   - dateRange: The range of dates the map is scoped to (L179), or `nil`.
    ///   - kindRawValue: The one kind of volume shown alone (L217), or `nil`.
    public init(volumeIDs: [String]?, scopeLabel: String?, lensRawValue: String,
                focusDocumentKey: String? = nil,
                focusClusterID: Int? = nil, focusClusterDigest: String? = nil,
                axisNegativeVolumeID: String? = nil, axisPositiveVolumeID: String? = nil,
                scopeRecord: SemanticMapScopeRecord? = nil, administrationID: String? = nil,
                dateRange: SemanticMapDateRange? = nil, kindRawValue: String? = nil) {
        self.volumeIDs = volumeIDs
        self.scopeLabel = scopeLabel
        self.lensRawValue = lensRawValue
        self.focusDocumentKey = focusDocumentKey
        self.focusClusterID = focusClusterID
        self.focusClusterDigest = focusClusterDigest
        self.axisNegativeVolumeID = axisNegativeVolumeID
        self.axisPositiveVolumeID = axisPositiveVolumeID
        self.scopeRecord = scopeRecord
        self.administrationID = administrationID
        self.dateRange = dateRange
        self.kindRawValue = kindRawValue
    }

    /// The unscoped whole-series map at the default lens — what the Browse menu's Semantic
    /// Analytics item means (CW-9a).
    ///
    /// A named value rather than a defaulted `init`, because this is the request that keys the
    /// window: `openWindow(value:)` focuses an existing window for an **equal** request, so every
    /// caller meaning "the whole corpus" has to produce the *same* value or the app opens a
    /// second identical map. Spelling it once is what guarantees that.
    ///
    /// `lensRawValue` tracks `SemanticMapSpikeView`'s own default (`.cluster`); the view falls
    /// back to `.cluster` anyway when handed a lens its build does not have, so a drift here
    /// degrades to the same map rather than to a broken one.
    public static let wholeCorpus = SemanticMapRequest(volumeIDs: nil,
                                                       scopeLabel: nil,
                                                       lensRawValue: SemanticMapLens.cluster.rawValue)

    // MARK: - userInfo

    /// Keys used in the activity's `userInfo`.
    private enum Key {
        static let volumeIDs = "volumeIds"
        static let scopeLabel = "scopeLabel"
        static let lens = "lens"
        static let axisNegative = "axisNegative"
        static let axisPositive = "axisPositive"
        static let scopeRecordKind = "scopeRecordKind"
        static let scopeRecordID = "scopeRecordId"
        static let administration = "administration"
        static let rangeFirstDay = "rangeFirstDay"
        static let rangeLastDay = "rangeLastDay"
        static let kind = "kind"
    }

    /// The payload to hand to `NSUserActivity.userInfo`.
    ///
    /// Plist-safe types only — `[String]` and `String`. A `nil` scope is expressed by omitting the
    /// key rather than by encoding `NSNull`, because the receiver reads with `as?` and an absent
    /// key and a null both have to mean "whole series" anyway. A set's record travels as two
    /// strings, its kind and its id, both or neither; a president's term as the administration's id (L97); a range of dates
    /// as its two days' numbers, both or neither (L179); and the kind of volume shown alone as its name (L217).
    public var userInfo: [String: Any] {
        var info: [String: Any] = [Key.lens: lensRawValue]
        if let volumeIDs { info[Key.volumeIDs] = volumeIDs }
        if let scopeLabel { info[Key.scopeLabel] = scopeLabel }
        // Both poles or neither: a lone pole cannot draw a slice, only a half-finished card.
        if let axisNegativeVolumeID, let axisPositiveVolumeID {
            info[Key.axisNegative] = axisNegativeVolumeID
            info[Key.axisPositive] = axisPositiveVolumeID
        }
        if let scopeRecord {
            info[Key.scopeRecordKind] = scopeRecord.kindRawValue
            info[Key.scopeRecordID] = scopeRecord.id.uuidString
        }
        if let administrationID { info[Key.administration] = administrationID }
        if let dateRange {
            info[Key.rangeFirstDay] = Int(dateRange.firstDay)
            info[Key.rangeLastDay] = Int(dateRange.lastDay)
        }
        if let kindRawValue { info[Key.kind] = kindRawValue }
        return info
    }

    /// Rebuilds a request from an activity's `userInfo`.
    ///
    /// Returns `nil` only when the lens is missing, which is the one field with no sensible
    /// default: everything else legitimately absent means "whole series". An unknown lens string
    /// is kept rather than rejected — resolving it is the receiver's job, and a build that does
    /// not know the lens should still open the scoped map. A set's kind is kept the same way; a
    /// record without a kind, or whose id is not a UUID, is not read.
    ///
    /// - Parameter userInfo: The activity's payload.
    /// - Returns: The request, or `nil` if it carries no lens.
    public static func from(userInfo: [AnyHashable: Any]?) -> SemanticMapRequest? {
        guard let lens = userInfo?[Key.lens] as? String else { return nil }
        var record: SemanticMapScopeRecord?
        if let kind = userInfo?[Key.scopeRecordKind] as? String,
           let id = (userInfo?[Key.scopeRecordID] as? String).flatMap(UUID.init(uuidString:)) {
            record = SemanticMapScopeRecord(kindRawValue: kind, id: id)
        }
        var range: SemanticMapDateRange?
        if let first = (userInfo?[Key.rangeFirstDay] as? Int).flatMap(Int32.init(exactly:)),
           let last = (userInfo?[Key.rangeLastDay] as? Int).flatMap(Int32.init(exactly:)) {
            range = SemanticMapDateRange(first, last)
        }
        return SemanticMapRequest(
            volumeIDs: userInfo?[Key.volumeIDs] as? [String],
            scopeLabel: userInfo?[Key.scopeLabel] as? String,
            lensRawValue: lens,
            axisNegativeVolumeID: userInfo?[Key.axisNegative] as? String,
            axisPositiveVolumeID: userInfo?[Key.axisPositive] as? String,
            scopeRecord: record,
            administrationID: userInfo?[Key.administration] as? String,
            dateRange: range,
            kindRawValue: userInfo?[Key.kind] as? String)
    }
}

// MARK: - SemanticMapScopeRecord

/// One of the reader's own sets, named by its record's kind and id: what a map scoped to it carries in its request
/// (row L77 of the plan of record from 2026-11-25, #2120).
///
/// A tag, a collection, a working corpus and a saved search are records of the reader's research, which sync, so an id
/// names the same set on every device, and each device reads the set from its own records. A record deleted here or on
/// another device is read as a scope of no documents, never as the whole series
/// (``SemanticMapScopeReading/Source/gone``).
///
/// The kind is kept as its raw string, as ``SemanticMapRequest/lensRawValue`` keeps the lens: a build that meets a kind
/// it does not have still decodes the request, with a record whose ``kind`` is `nil`, rather than failing to decode it.
///
/// Version history:
///   1.0 — 2026-11-30: L77 — initial implementation
public struct SemanticMapScopeRecord: Codable, Hashable, Sendable {

    /// The four kinds of set the map can be scoped to.
    public enum Kind: String, CaseIterable, Sendable {
        /// A tag: the documents the reader has given it.
        case tag
        /// A collection: the documents its entries name, or, for one linked to a saved search, that search's results.
        case collection
        /// A working corpus: the documents it holds.
        case workingCorpus
        /// A saved search: its results on this device.
        case savedSearch
    }

    /// The kind's raw value, which the request's JSON writes as `kind`.
    public var kindRawValue: String
    /// The record's id.
    public var id: UUID

    /// The kind, or `nil` for one this build does not have.
    public var kind: Kind? { Kind(rawValue: kindRawValue) }

    /// A record of a kind this build has.
    ///
    /// - Parameters:
    ///   - kind: The kind of set.
    ///   - id: The record's id.
    public init(kind: Kind, id: UUID) {
        self.init(kindRawValue: kind.rawValue, id: id)
    }

    /// A record as a payload names it, whose kind this build may not have.
    ///
    /// - Parameters:
    ///   - kindRawValue: The kind's raw value.
    ///   - id: The record's id.
    init(kindRawValue: String, id: UUID) {
        self.kindRawValue = kindRawValue
        self.id = id
    }

    /// The JSON's keys: `kind` and `id`.
    private enum CodingKeys: String, CodingKey {
        case kindRawValue = "kind"
        case id
    }
}
