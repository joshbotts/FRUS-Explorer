// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - Manifest Entry

/// Rich metadata for a single FRUS volume in the bundled `manifest.json`.
///
/// Generated at release time by `ManifestGenerator` from each volume's `<teiHeader>`.
/// Decoded at app launch by `ManifestStore` to power the Browser view, download management,
/// and volume-level tag filtering.
///
/// The `tags` field contains volume-level subject tag slugs extracted from:
/// ```
/// /TEI/teiHeader/profileDesc/textClass/keywords[@scheme="https://history.state.gov/tags"]/term
/// ```
/// These are authoritative OH-curated tags embedded in published TEI. An empty array is valid
/// for volumes predating the tagging system — it is not an error or missing data.
/// Slugs resolve against `volume-tag-taxonomy.json` for display names and hierarchy.
///
/// The entry carries no document count: the `<teiHeader>` cannot say how many documents a volume
/// holds, and the always-zero `documentCount` it carried until #1504 is removed (owner decision D6).
///
/// Version history:
///   1.0 — Session 02: initial implementation
///   1.1 — #1504: `documentCount` removed
///   1.2 — 2026-12-29 (row L211): `chapters`, for a volume that comes out in parts
public struct VolumeManifestEntry: Codable, Sendable, Equatable {
    public let volumeId: String
    public let filename: String
    public let subseries: String
    public let title: String
    public let dateRange: DateRange
    public let publicationDate: String?     // ISO 8601 or free-form year; nil if absent
    public let status: VolumeStatus         // .published | .partiallyPublished | .planned
    public let editors: [String]
    public let generalEditor: String?
    public let sizeBytes: Int               // GitHub API size, or the local file's in overlay mode
    public let tags: [String]              // Volume-level tag slugs; [] is valid
    /// The volume's chapters, published and still to come, where the Office of the Historian publishes it in parts. `nil`, and
    /// absent from the file, for every other volume.
    public let chapters: [VolumeChapter]?

    public init(
        volumeId: String, filename: String, subseries: String, title: String,
        dateRange: DateRange, publicationDate: String?, status: VolumeStatus,
        editors: [String], generalEditor: String?,
        sizeBytes: Int, tags: [String], chapters: [VolumeChapter]? = nil
    ) {
        self.volumeId = volumeId
        self.filename = filename
        self.subseries = subseries
        self.title = title
        self.dateRange = dateRange
        self.publicationDate = publicationDate
        self.status = status
        self.editors = editors
        self.generalEditor = generalEditor
        self.sizeBytes = sizeBytes
        self.tags = tags
        self.chapters = chapters
    }
}

/// A chapter of a volume that the Office of the Historian publishes in parts (row L211).
///
/// The app decodes it as FRUSCoreKit's `VolumeChapter`, and tells a reader of a chapter that came out after the app was made by
/// what this says of it (`NewVolumeCatalog`).
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
public struct VolumeChapter: Codable, Sendable, Equatable {
    /// The chapter's `xml:id` in the volume's text: `ch2`.
    public let id: String
    /// Its title, as the text prints it: *Argentina*.
    public let title: String?
    /// The day the Office published it, as the header gives it: `2026-09-18`. `nil` for a chapter still to come.
    public let published: String?

    /// Creates a chapter.
    public init(id: String, title: String?, published: String?) {
        self.id = id
        self.title = title
        self.published = published
    }
}

/// Publication status of a FRUS volume.
public enum VolumeStatus: String, Codable, Sendable {
    /// Volume is fully published and available.
    case published

    /// Volume is partially published; some content is available but the volume is not complete.
    case partiallyPublished

    /// Volume is planned but not yet published. May appear in manifests as a placeholder.
    case planned
}

/// The earliest and latest document dates within a FRUS volume.
///
/// Both values are ISO 8601 date strings (`yyyy-MM-dd`). Either or both may be nil
/// if the `<teiHeader>` does not contain date-range information.
public struct DateRange: Codable, Sendable, Equatable {
    public let earliest: String?    // ISO 8601
    public let latest: String?      // ISO 8601

    public init(earliest: String?, latest: String?) {
        self.earliest = earliest
        self.latest = latest
    }
}

// MARK: - GitHub API

/// File metadata returned by the GitHub Contents API for a single file in a repository directory.
///
/// Entries with `size < 20_000` bytes are excluded from all download functionality.
/// This threshold filters out index/placeholder XML files that are not real FRUS volumes.
///
/// Version history:
///   1.0 — Session 02: initial implementation
public struct GitHubVolumeEntry: Codable, Sendable {
    public let name: String
    public let size: Int
    public let sha: String
    public let downloadUrl: String

    enum CodingKeys: String, CodingKey {
        case name, size, sha
        case downloadUrl = "download_url"
    }
}

// MARK: - Parsed TEI Header

/// Intermediate representation of metadata extracted from a FRUS `<teiHeader>`.
///
/// Produced by `TEIHeaderParser` and consumed by `ManifestGeneratorRunner` to assemble
/// a `VolumeManifestEntry`. Not part of the persisted manifest format.
///
