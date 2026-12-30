// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// The package builds TEIHeaderKit as a module of its own, which FRUSCoreKit depends on. Xcode
// compiles its sources directly INTO the app target (project.yml), like FTS5Store's and
// SourceNoteKit's, so there its types are already in this module and the import is compiled out.
#if canImport(TEIHeaderKit)
import TEIHeaderKit
#endif

// MARK: - LocalVolumeCatalog

/// The catalogue entry for a volume the published catalogue does not know: a side-loaded file.
///
/// ## The bug this exists to close (#777)
/// Side-loading did exactly two durable things — copy the XML into the volumes directory and index
/// it into SQLite. Neither records that *a volume exists*. Every navigation surface, meanwhile,
/// enumerates `manifest.json`, and `ManifestStore` has no mutation API at all. So a side-loaded
/// volume was fully searchable (index-keyed) and structurally unrepresentable in Browse
/// (manifest-keyed): not a failure, a missing half.
///
/// This is that half. It reads the volume's own `<teiHeader>` with **`TEIHeaderKit` — the same
/// parser that built `manifest.json`** — and mints a `VolumeManifestEntry` marked
/// `.sideloaded`. Every one of the ~53 `entry(forVolumeId:)` call sites then works: the volume has
/// a title instead of a raw id, a coverage range, editors, and a place in a subseries.
///
/// ## Why a sidecar file and not a `@Model`
/// Adding a stored property to a mirrored `@Model` trips the R-7 CloudKit schema-deploy gate, and
/// this data has no business syncing: it is **fully reconstructible from the XML sitting beside
/// it**, and a device that does not have the file has no use for its metadata. A JSON sidecar next
/// to the volume keeps the two together — delete the volume and its metadata goes with it, with no
/// orphan row to reconcile.
///
/// ## Why reconciliation parses only what it has never parsed
/// Volumes side-loaded before this shipped have no sidecar. ``reconcile(in:known:)`` parses only
/// files that are unknown *and* unparsed, so each header is parsed once and its sidecar read after
/// that. It runs on the boot path — synchronously, on the main actor, in `bootDownloadManager()`
/// through `AppState.reconcileSideloadedVolumes()`, before the indexing pipeline is built — and
/// from the corpus-change refresh that side-loading triggers. So the first launch after updating
/// pays one header parse per volume side-loaded before #777, at boot, once; every launch pays a
/// directory listing and a read of each sidecar. (Until lane STOR, 2026-10-01, it ran only from
/// the refresh, so a side-loaded volume was listed by its raw id until something triggered one.)
///
/// Version history:
///   1.0 — Session 2026-08-09: #777
///   1.1 — Lane STOR (2026-10-01): reconciliation also runs at boot; the cost notes say so
///   1.2 — Session 2026-11-08 (FRUS Explorer Light, S21a): moved into FRUSCoreKit from the app's
///          `Models/Manifest/`, unchanged; it imports TEIHeaderKit behind `canImport`, which the
///          package builds as a module
///   1.3 — 2026-12-29 (row L205): the entry is made in a function of its own, which a volume published since the app was made is
///          described by too (`NewVolumeCatalog`)
public struct LocalVolumeCatalog: Sendable {

    /// The sidecar's filename for a volume, e.g. `frus1969-76v01.frusmeta.json`.
    static func sidecarName(for volumeId: String) -> String { "\(volumeId).frusmeta.json" }

    // MARK: - Minting

    /// Builds a `.sideloaded` entry from a volume's own TEI header.
    ///
    /// - Parameters:
    ///   - volumeId: The id the side-load derived from the filename.
    ///   - url: The volume XML, already copied into the volumes directory.
    ///   - sizeBytes: The file's size, so storage figures are right without a second `stat`.
    /// - Returns: An entry, or `nil` if the header could not be parsed — in which case the caller
    ///   should leave the volume unlisted rather than invent a title. A volume that will not parse
    ///   will not render either, and a browse row leading to a parse failure is worse than no row.
    public static func entry(volumeId: String, url: URL, sizeBytes: Int) -> VolumeManifestEntry? {
        guard let data = try? Data(contentsOf: url),
              let header = try? TEIHeaderParser.parse(data) else { return nil }
        return entry(
            volumeId: volumeId,
            filename: url.lastPathComponent,
            // The same filename→subseries derivation the manifest uses. A file that does not look
            // like a FRUS volume id lands in its own group rather than being dropped — see
            // `sideloadedSubseries`.
            subseries: subseries(for: volumeId),
            sizeBytes: sizeBytes,
            // Same two rules the manifest generator applies, so a side-loaded copy of a volume
            // and the catalogued one do not describe themselves differently. The printed year
            // wins where the volume prints one; `revisionDesc`'s publication date fills the gap
            // where it does not (`frus1981-88v16` did, stating 2026-09-18 there, until OH printed
            // its year at corpus cf8abf696; no shipped volume needs the fallback today).
            publicationDate: header.publicationDate ?? header.publishedWhen,
            header: header,
            provenance: .sideloaded)
    }

    /// An entry from a volume's parsed header: the one way a volume the bundled catalogue lacks is described, whether the reader
    /// added its file or the Office of the Historian has published it since the app was made (`NewVolumeRecord`).
    ///
    /// - Parameters:
    ///   - volumeId: The volume's identifier.
    ///   - filename: Its file's name.
    ///   - subseries: The subseries it belongs to.
    ///   - sizeBytes: The file's size.
    ///   - publicationDate: The year it was printed, or what stands for it.
    ///   - header: What the file's header says.
    ///   - provenance: Where the volume comes from, which decides whether the app has an address to download it from.
    /// - Returns: The entry, titled with the identifier where the header gives no title.
    static func entry(volumeId: String, filename: String, subseries: String, sizeBytes: Int, publicationDate: String?,
                      header: ParsedTEIHeader, provenance: VolumeOrigin) -> VolumeManifestEntry {
        // Whitespace-collapse to match `VolumeManifestEntry`'s own decoder: raw TEI indents the
        // title element, so an uncollapsed title arrives with embedded newlines.
        let title = header.title
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return VolumeManifestEntry(
            volumeId: volumeId,
            filename: filename,
            subseries: subseries,
            title: title.isEmpty ? volumeId : title,
            dateRange: DateRange(earliest: header.earliestDate, latest: header.latestDate),
            publicationDate: publicationDate,
            // Was hardcoded `.published` behind a comment saying the TEI header carries no
            // publication status. It does — `revisionDesc/@status` — and `isPartiallyPublished`
            // is the one definition of that word, shared with the generator. The generator's
            // fuller mapping is not needed here: a file the reader added is one they can open,
            // whatever stage its header claims.
            status: header.isPartiallyPublished ? .partiallyPublished : .published,
            editors: header.editors,
            generalEditor: header.generalEditor,
            sizeBytes: sizeBytes,
            tags: header.tags,
            provenance: provenance
        )
    }

    /// The subseries a side-loaded volume belongs to.
    ///
    /// A conventionally-named file (`frus1969-76v01.xml`) joins the era its neighbours are in, so
    /// an unpublished pre-release sits beside the published volumes it belongs with. Anything else
    /// gets ``sideloadedSubseries`` — its own group, rather than a silent drop or a wrong era.
    static func subseries(for volumeId: String) -> String {
        guard volumeId.hasPrefix("frus") else { return sideloadedSubseries }
        let rest = volumeId.dropFirst(4)
        guard let match = rest.range(of: #"^\d{4}(-\d{2,4})?"#, options: .regularExpression) else {
            return sideloadedSubseries
        }
        return String(rest[match])
    }

    /// The group for a file whose name says nothing about where it belongs.
    public static let sideloadedSubseries = "sideloaded"

    // MARK: - Persistence

    /// Writes the entry beside its volume.
    static func write(_ entry: VolumeManifestEntry, in directory: URL) {
        let url = directory.appendingPathComponent(sidecarName(for: entry.volumeId))
        guard let data = try? JSONEncoder().encode(entry) else { return }
        try? data.write(to: url, options: .atomic)
        // Match the volume XML: re-derivable from a file the user already has, so it has no place
        // in a backup.
        try? (url as NSURL).setResourceValue(true, forKey: .isExcludedFromBackupKey)
    }

    /// Reads every sidecar in `directory`, dropping any that will not decode.
    ///
    /// A sidecar that fails to decode is treated as absent, not as an error: the next reconcile
    /// re-parses the volume and rewrites it. That keeps a format change from stranding a volume.
    public static func load(from directory: URL) -> [VolumeManifestEntry] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        let decoder = JSONDecoder()
        return names
            .filter { $0.hasSuffix(".frusmeta.json") }
            .compactMap { name -> VolumeManifestEntry? in
                guard let data = try? Data(contentsOf: directory.appendingPathComponent(name))
                else { return nil }
                return try? decoder.decode(VolumeManifestEntry.self, from: data)
            }
            // A sidecar decodes without a `provenance` (the property is not decoded), so it would
            // arrive as `.publishedCatalogue` — which would hand it a download URL. Everything read
            // from here is side-loaded by construction.
            .map { entry in
                var e = entry
                e.provenance = .sideloaded
                return e
            }
            .sorted { $0.volumeId < $1.volumeId }
    }

    // MARK: - Reconciliation

    /// Parses a sidecar for every volume on disk that the catalogue does not know and that has no
    /// sidecar yet, and returns the full local set.
    ///
    /// This is what repairs volumes side-loaded before #777 shipped. It runs at boot, on the main
    /// actor (`AppState.reconcileSideloadedVolumes()` in `bootDownloadManager()`), so it is kept to
    /// what has changed: it walks a directory listing, reads the sidecars, and *parses* only files
    /// that are both unknown and unparsed — once per volume side-loaded before #777. The
    /// steady-state cost is one `contentsOfDirectory` and a read of each sidecar.
    ///
    /// - Parameters:
    ///   - directory: The volumes directory.
    ///   - known: The catalogue's volume ids. Anything on disk outside this set is side-loaded.
    public static func reconcile(in directory: URL, known: Set<String>) -> [VolumeManifestEntry] {
        let fm = FileManager.default
        let names = (try? fm.contentsOfDirectory(atPath: directory.path)) ?? []
        var existing = Dictionary(uniqueKeysWithValues: load(from: directory).map { ($0.volumeId, $0) })

        for name in names where name.hasSuffix(".xml") {
            let volumeId = String(name.dropLast(4))
            guard !known.contains(volumeId), existing[volumeId] == nil else { continue }
            let url = directory.appendingPathComponent(name)
            // Two `??` are needed and only one was there: `try?` makes the whole expression
            // optional *and* the `as? Int` cast is itself optional, so the inner default was
            // unreachable and the compiler said so.
            let size = ((try? fm.attributesOfItem(atPath: url.path)[.size] as? Int) ?? nil) ?? 0
            guard let minted = entry(volumeId: volumeId, url: url, sizeBytes: size) else { continue }
            write(minted, in: directory)
            existing[volumeId] = minted
        }

        // A sidecar whose volume has been removed is dropped, and its file with it — the metadata
        // describes a file that is gone.
        for (volumeId, _) in existing where !fm.fileExists(
            atPath: directory.appendingPathComponent("\(volumeId).xml").path) {
            try? fm.removeItem(at: directory.appendingPathComponent(sidecarName(for: volumeId)))
            existing.removeValue(forKey: volumeId)
        }

        return existing.values.sorted { $0.volumeId < $1.volumeId }
    }
}
