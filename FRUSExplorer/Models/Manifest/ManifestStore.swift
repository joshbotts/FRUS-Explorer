// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Observation

/// Why GitHub's listing of the published volumes was not read: it answered, with a status that
/// is not a success (#1660).
///
/// Thrown by the live fetch, and held in `ManifestStore.liveFetchError`, so Keeping Current can
/// say which of the causes it was. A transport failure (no connection, a timeout) is the
/// `URLError` itself.
///
/// Version history:
///   1.0 — #1660: initial implementation
public struct LiveListingError: Error, Sendable, Equatable {
    /// The HTTP status GitHub answered with.
    public let statusCode: Int
    /// Whether the answer was GitHub's request limit: a 429, or a 403 that says no requests
    /// remain. The listing is read without signing in, which GitHub allows 60 times an hour from
    /// one network address.
    public let isRateLimited: Bool
    /// When GitHub says requests may be made again, if it said.
    public let retryAfter: Date?

    /// Reads a non-success answer.
    ///
    /// - Parameters:
    ///   - response: GitHub's answer.
    ///   - now: The time a `Retry-After` counts from. Default: the current time.
    public init(response: HTTPURLResponse, now: Date = Date()) {
        statusCode = response.statusCode
        let remaining = response.value(forHTTPHeaderField: "X-RateLimit-Remaining")
        isRateLimited = response.statusCode == 429
            || (response.statusCode == 403 && remaining == "0")
        if let reset = response.value(forHTTPHeaderField: "X-RateLimit-Reset").flatMap(TimeInterval.init) {
            retryAfter = Date(timeIntervalSince1970: reset)
        } else if let seconds = response.value(forHTTPHeaderField: "Retry-After").flatMap(TimeInterval.init) {
            retryAfter = now.addingTimeInterval(seconds)
        } else {
            retryAfter = nil
        }
    }
}

/// Loads and manages the bundled volume manifest, and merges it with the live GitHub listing.
///
/// `ManifestStore` is the single source of truth for volume metadata in the app.
/// It is injected into the environment via `AppState` once initialised.
///
/// ## Bundled Manifest (Layer 1)
/// Loaded synchronously from the app bundle at init time. Always available, even offline.
/// Contains rich metadata for all volumes known at release time.
///
/// ## Live GitHub Manifest (Layer 2)
/// Fetched asynchronously at launch when the device is online. Provides the current
/// file listing to detect newly published volumes and confirm download URLs/SHAs.
/// The diff result populates `diffResult`, whose `known` bucket is the catalogue every browse,
/// download and analytics surface reads and whose `liveInfoByVolumeId` drives correction
/// detection. `noLongerPublished` is computed and unconsumed.
///
/// ## Volumes published since the app was made (Layer 3, row L205, the owner's answer 933)
/// The listing also names files the app was not built with. The store reads the beginning of each, once for each copy of it,
/// and from the day the file gives lists the volume among the others (`NewVolumeCatalog`, ``newVolumes``). What it learned is
/// kept on the device and read first at the next launch. Until L205 nothing offered such a volume before an update of the app
/// (D-1 of `Planning/New-Volume-Release-Plan.md`).
///
/// ## Chapters added to a volume since (row L211, the owner's answer 994)
/// Three volumes come out in parts, a chapter at a time. Where the listing's file of one isn't the one the app was made with, the
/// store reads its beginning in the same way, and a chapter that is out and that `manifest.json` doesn't have is in ``newChapters``
/// from its own day. It changes no list of volumes: the volume was in each of them already.
///
/// ## Which list to read
/// - ``catalogueEntries``: the volumes the app offers. A screen that lists volumes, counts them, or asks whether one can be
///   downloaded reads this.
/// - ``browsableEntries``: those, and the volumes the reader added from files of their own.
/// - ``citableEntries``: those a citation can name, whether or not the listing still does.
/// - ``bundledEntries``: the volumes the app was built with. Only what speaks of the data that ships with the app reads this,
///   and `CatalogueListsTests` names each place that does, with its reason.
///
/// Version history:
///   1.0 — Session 02: initial implementation
///   1.1 — Session 49: corpusDateRange computed property added
///   1.2 — Session 68b: frusSubseries(from:) updated to match VolumeIDParser Session 54 logic
///          (strips Vietnam-extras, bare part numbers, known suffixes, and conference/topic
///          name suffixes) so newly-available volumes in the live diff get correct subseries
///   1.3 — Session 69: frusSubseries(from:) simplified to single-step year-range extraction
///          (^\d{4}(-\d{2,4})?); fixes conference-suffix-on-volume-marker, mixed alphanumeric
///          edition suffixes (IranEd2), and single-letter sub-series identifiers (G in 1952-54G)
///   1.4 — Session 154: live GitHub listing now includes each file's git blob `sha`;
///          `ManifestDiffResult.liveInfoByVolumeId` exposes it (with size) for
///          `VolumeUpdateChecker` to detect upstream corrections
///   1.5 — FRUSCoreKit, part 2: conforms to the kit's `CitableVolumeCatalogue`, through which
///          Citation Lookup's engine, now in the kit, reads `citableEntries`
///   1.6 — #1660: a fetch asked for while one is under way waits for that one instead of
///          returning at once, so its caller reads the result it asked for; a non-success answer
///          is a `LiveListingError`, which keeps the status and GitHub's request limit
///   1.7 — Session 2026-11-08 (FRUS Explorer Light, S21a): the live listing's entry, its decode
///          and filter (`GitHubLiveEntry.volumes(inListing:)`), the diff
///          (`ManifestDiffResult.diff(bundled:live:)`), the diff's three result types and
///          `frusSubseries(from:)` moved into FRUSCoreKit (`Models/Manifest/ManifestLiveDiff.swift`),
///          unchanged but for access; the fetch calls them
///   1.8 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): ``listingReadAt``, when the
///          listing behind ``diffResult`` was read, in memory only, so an export that says its counts cover
///          the whole series names the day FRUS Explorer checked it online
///   1.9 — 2026-12-29 (row L205, the owner's answer 933): the volumes published since the app was made, listed from the
///          Office's own day (``newVolumes``), and ``catalogueEntries``, which 51 places had each written out for
///          themselves as `diffResult?.known ?? bundledEntries`
///   2.0 — 2026-12-29 (row L211, the owner's answer 994): the chapters added to a volume since the app was made
///          (``newChapters``)
@Observable
@MainActor
public final class ManifestStore {

    // MARK: - Public State

    /// All entries from the bundled manifest: the volumes the app was built with. Available immediately at launch.
    ///
    /// What the app offers is ``catalogueEntries``.
    public private(set) var bundledEntries: [VolumeManifestEntry] = []

    /// The volumes the Office of the Historian has published since the app was made, from each one's own day, in the
    /// catalogue's order (row L205).
    public private(set) var newVolumes: [VolumeManifestEntry] = []

    /// The chapters the Office of the Historian has added to a volume since the app was made, from each one's own day, by the
    /// volume's identifier (row L211). A volume with none, as nearly every one is, isn't here.
    public private(set) var newChapters: [String: [VolumeChapter]] = [:]

    /// The bundled volumes with ``newVolumes`` in their places among them.
    private var offeredEntries: [VolumeManifestEntry] = []

    /// The volumes the app offers: the ones it was built with, but for any the Office has taken out of its repository since,
    /// and the ones the Office has published since.
    ///
    /// Every list and count of volumes the reader can open, download or choose reads this. Until the listing is read, or with
    /// no network, it is every volume the app knows of, a new one among them.
    public var catalogueEntries: [VolumeManifestEntry] { diffResult?.known ?? offeredEntries }

    /// The result of diffing the volumes the app offers against live. `nil` until the live fetch completes.
    public private(set) var diffResult: ManifestDiffResult? = nil

    /// When the live listing behind ``diffResult`` was read, or `nil` until a read succeeds (row L118, the owner's
    /// answer 263).
    ///
    /// An export that says its counts cover the whole series names the reader's calendar day of this moment, with no
    /// time (`AppState.seriesListing`). It is kept in memory only, like the listing itself: no `@Model` property, no
    /// CloudKit field and no index version, so a relaunch offline has none, and the export then names the volumes this
    /// version offers. A read that fails leaves it, with the listing it dates.
    public private(set) var listingReadAt: Date? = nil

    /// `true` while the live manifest fetch is in progress.
    public private(set) var isFetchingLive: Bool = false

    /// Non-nil if the last live manifest fetch failed: a `LiveListingError` when GitHub answered
    /// with a status that is not a success, otherwise the transport's error.
    public private(set) var liveFetchError: Error? = nil

    /// The fetch under way, which a second call waits for (#1660).
    private var liveFetch: Task<Void, Never>? = nil

    /// Entries for volumes on disk that the catalogue does not list — side-loaded files (#777).
    ///
    /// Kept separate from `bundledEntries` so nothing that means "the published FRUS series" can
    /// pick them up by accident: the corpus date range, the storage hero's denominator, and the
    /// download-update check all read the catalogue and must keep meaning what they mean. What
    /// *does* see them is ``browsableEntries`` — the volume universe the two browse surfaces
    /// enumerate — and ``entry(forVolumeId:)``, so a side-loaded volume has a title everywhere
    /// instead of a raw id.
    public private(set) var localEntries: [VolumeManifestEntry] = []

    /// Every volume the app can show: the catalogue, plus anything side-loaded.
    ///
    /// The catalogue wins a collision. A file named after a catalogue volume is that volume — the
    /// side-load duplicate check is a disk test, so this is reachable — and the catalogue's entry
    /// carries a download URL and a real publication status where the local one would not.
    public var browsableEntries: [VolumeManifestEntry] {
        let catalogue = catalogueEntries
        guard !localEntries.isEmpty else { return catalogue }
        let known = Set(catalogue.map(\.volumeId))
        return catalogue + localEntries.filter { !known.contains($0.volumeId) }
    }

    /// The volumes citation resolution answers for: the bundled catalogue with the volumes published since (row L205), and never
    /// a volume side-loaded from the reader's own file (#1523, owner decision D7).
    ///
    /// Citation Lookup and Add Documents' citations and links read this, through
    /// `CitationMatchingEngine`, because a citation is resolved by what the catalogue knows of a
    /// published volume — its subseries, its numbering, its title — and a side-loaded file's own
    /// header is not that record. Unlike ``browsableEntries`` it is not filtered by the live
    /// listing, so a volume no longer published is still found for a citation of it. The import
    /// tells the reader a side-loaded volume is left out (`SideloadCatalogueNotice`), deciding
    /// which volumes are by this same list.
    public var citableEntries: [VolumeManifestEntry] { offeredEntries }

    /// Re-reads the side-loaded volumes' sidecars, parsing headers for any that have none.
    ///
    /// Called through `AppState.reconcileSideloadedVolumes()`, from the corpus-change refresh that
    /// side-loading already triggers and once at boot, so a side-loaded volume has its title from
    /// launch and a volume side-loaded before #777 shipped gains its metadata on the next launch
    /// rather than needing to be re-imported. (Until 2026-10-01 no boot path called it, though
    /// this comment said one did.)
    ///
    /// Call ``openNewVolumes(keptIn:volumesDirectory:)`` before the first of these: a volume it lists is no file of the
    /// reader's own, whoever put it here.
    public func refreshLocalEntries(volumesDirectory: URL) {
        let known = Set(catalogueEntries.map(\.volumeId))
        localEntries = LocalVolumeCatalog.reconcile(in: volumesDirectory, known: known)
        rebuildEntryIndex()
    }

    // MARK: - Corpus Date Range

    /// The date range spanning the earliest to latest FRUS volume.
    ///
    /// The lower bound is the earliest subseries **start** year; the upper bound is the
    /// latest subseries **end** year (via `subseriesEndYear(_:)`), so a span like
    /// `"1989-92"` contributes 1992, not 1989 — the documents themselves run to the end
    /// of the span. Falls back to 1861-01-01…1992-12-31 when the manifest is empty.
    /// Recomputed whenever `diffResult` or `bundledEntries` changes (no manual caching
    /// needed because `@Observable` tracks property access automatically).
    ///
    /// Typical result for the full 553-volume corpus: `1861-01-01...1992-12-31`.
    public var corpusDateRange: ClosedRange<Date> {
        let source = catalogueEntries
        let minYear = source.compactMap { Int($0.subseries.prefix(4)) }.min() ?? 1861
        let maxYear = source.compactMap { Self.subseriesEndYear($0.subseries) }.max() ?? 1992
        return Self.corpusYearStart(minYear)...Self.corpusYearEnd(maxYear)
    }

    /// The four-digit **end** year of a FRUS subseries identifier.
    ///
    /// Subseries identifiers encode a coverage span: `"1969-76"`, `"1989-92"`,
    /// `"1993-2000"`, or a bare single year like `"1861"`. This returns the span's end
    /// year, expanding a two-digit end to four digits relative to the start century
    /// (`"1989-92"` → 1992) and handling century rollover (`"1899-01"` → 1901). A bare
    /// year returns itself. Returns `nil` when the leading year cannot be parsed.
    public static func subseriesEndYear(_ subseries: String) -> Int? {
        let parts = subseries.split(separator: "-", maxSplits: 1)
        guard let startPart = parts.first, startPart.count == 4, let start = Int(startPart) else {
            return nil
        }
        guard parts.count == 2 else { return start }   // bare single-year subseries
        let endPart = parts[1]
        if endPart.count == 4, let end = Int(endPart) { return end }
        if endPart.count == 2, let twoDigit = Int(endPart) {
            var end = (start / 100) * 100 + twoDigit
            if end < start { end += 100 }              // century rollover (e.g. 1899-01 → 1901)
            return end
        }
        return start
    }

    /// Returns `Jan 1` of the given year in the Gregorian calendar.
    public static func corpusYearStart(_ year: Int) -> Date {
        var c = DateComponents()
        c.year = year; c.month = 1; c.day = 1
        return Calendar(identifier: .gregorian).date(from: c) ?? .distantPast
    }

    /// Returns `Dec 31` of the given year in the Gregorian calendar.
    public static func corpusYearEnd(_ year: Int) -> Date {
        var c = DateComponents()
        c.year = year; c.month = 12; c.day = 31
        return Calendar(identifier: .gregorian).date(from: c) ?? .distantFuture
    }

    // MARK: - Testing

    /// Testing initializer — bypasses bundle I/O and uses provided entries directly.
    init(bundledEntries: [VolumeManifestEntry]) {
        setBundledEntries(bundledEntries)
    }

    // MARK: - Initialization

    public init() {
        setBundledEntries(Self.loadBundledManifest())
        #if DEBUG
        print("[FRUSExplorer] ManifestStore initialised with \(bundledEntries.count) bundled entries.")
        #endif
    }

    // MARK: - Convenience Lookups

    /// Returns the manifest entry for a given volume ID, or `nil` if not found.
    ///
    /// Searches `diffResult.known` when a live diff is available, otherwise falls
    /// back to `bundledEntries`. Used by the new macOS UI to resolve volume metadata
    /// from a `DocumentBrowserEntry` without requiring callers to search manually.
    ///
    /// Version history:
    ///   1.0 — New UI scaffolding
    /// The coverage era a volume falls into, by the middle of the years it covers.
    ///
    /// Uses the app's own `CoverageEra` banding rather than a scheme invented at the call site, so
    /// an era-coloured map, an era-split analytics chart and an era-banded feedback log all mean the
    /// same thing by "before 1900".
    ///
    /// The rule is FRUSCoreKit's since FRUS Explorer Light's S28a (`SemanticMapVolumes.era(of:)`), so a
    /// host bands a volume from its own catalogue as this does; this passes the store's entry.
    ///
    /// - Parameter volumeId: The volume to band.
    /// - Returns: The era, or `nil` when nothing gives the volume a year.
    func eraForVolume(_ volumeId: String) -> CoverageEra? {
        SemanticMapVolumes.era(of: entry(forVolumeId: volumeId))
    }

    public func entry(forVolumeId id: String) -> VolumeManifestEntry? {
        entryIndex[id]
    }

    /// `volumeId` → entry, over whichever list ``entry(forVolumeId:)`` is answering from.
    ///
    /// This was a `.first { $0.volumeId == id }` scan over all 553 manifest entries, and it
    /// is the O(n) primitive under a surprising amount of the render loop. During a
    /// subseries index the indexing banner alone resolved it once per queued volume for the
    /// word-cloud scope and once per download-queue entry for the pending list — five times
    /// over, because `MainTabView` attaches the banner to each of its five tabs — at roughly
    /// ten body evaluations a second. For a 66-volume subseries that is on the order of
    /// 10⁵ string comparisons per pass, on the main thread, while the indexer is writing
    /// FTS5 segments. Nobody wrote a slow lookup on purpose; it was written when the only
    /// caller was a detail view resolving one title.
    ///
    /// Rebuilt on the writes that can change the answer, which is why they funnel
    /// through ``setBundledEntries(_:)`` and ``relist()`` rather than assigning
    /// the stored properties directly.
    private var entryIndex: [String: VolumeManifestEntry] = [:]

    /// Replaces the bundled entries and rebuilds ``entryIndex``.
    private func setBundledEntries(_ entries: [VolumeManifestEntry]) {
        bundledEntries = entries
        relist()
    }

    /// Works out the lists again from what the app was built with, what it has read of the volumes published since, the clock,
    /// and the listing as it was last read.
    ///
    /// `known` takes over from the offered volumes as the lookup source the moment there is a listing.
    private func relist() {
        newVolumes = newVolumeCatalog.published(by: now(), besides: Set(bundledEntries.map(\.volumeId)))
        offeredEntries = bundledEntries.including(newVolumes)
        newChapters = chaptersAdded()
        if let listedFiles { diffResult = ManifestDiffResult.diff(bundled: offeredEntries, live: listedFiles) }
        rebuildEntryIndex()
    }

    /// Rebuilds the id → entry map from the current lookup source.
    ///
    /// Last-write-wins on a duplicate id, which matches `first { }`'s behaviour only when
    /// ids are unique — they are, and a duplicate would be a manifest defect either way.
    private func rebuildEntryIndex() {
        // `browsableEntries`, not the catalogue: a side-loaded volume needs a title, a coverage
        // range and editors at all ~53 `entry(forVolumeId:)` call sites, or it renders as a raw
        // id among titled neighbours and can never be a citation, a search scope, or a chart row.
        // The catalogue is listed first and wins the `uniquingKeysWith` tie.
        entryIndex = Dictionary(browsableEntries.map { ($0.volumeId, $0) },
                                uniquingKeysWith: { first, _ in first })
    }

    /// Convenience alias for `fetchLiveManifest()` used by the new app entry point.
    ///
    /// Version history:
    ///   1.0 — New UI scaffolding
    public func refresh(session: URLSession = .shared) async {
        await fetchLiveManifest(session: session)
    }

    // MARK: - Volumes published since the app was made (row L205)

    /// What this device has read of the new volumes.
    @ObservationIgnored private var newVolumeCatalog = NewVolumeCatalog()
    /// Where it's kept, once the launch has said; nothing is written before.
    @ObservationIgnored private var newVolumesFile: URL? = nil
    /// The listing's files as they were last read, to set the lists against again when a volume's day comes.
    @ObservationIgnored private var listedFiles: [GitHubLiveEntry]? = nil
    /// The time, which decides whether a volume's day has come. A test sets its own.
    @ObservationIgnored var now: () -> Date = ManifestStore.clock()

    /// How long GitHub may say nothing before the read of a new volume's header is given up, in seconds. The next read of the
    /// listing asks again.
    static let headerTimeout: TimeInterval = 20

    /// Reads what this device has kept of the volumes published since the app was made, and lists the ones whose day has come.
    ///
    /// A volume that the app's own data covers now is let go of. If it's on this device it's marked, for the launch to index it
    /// once more (`IndexingPipeline.markFileReplaced(_:in:)`): it was indexed with a page map that had none of the pages it alone
    /// cites (`NewVolumeCatalog.cover(with:addedFromFiles:isHere:)`). The same goes for a chapter, in a copy that has it.
    ///
    /// The launch calls this once, before it matches the files on disk (``refreshLocalEntries(volumesDirectory:)``) and before it
    /// asks the index which volumes to finish.
    ///
    /// - Parameters:
    ///   - file: Where it's kept.
    ///   - volumesDirectory: The volumes' folder.
    public func openNewVolumes(keptIn file: URL, volumesDirectory: URL) {
        newVolumesFile = file
        let kept = NewVolumeCatalog.load(from: file)
        newVolumeCatalog = kept
        Self.keepWhatAUITestAsks(in: &newVolumeCatalog, at: now())
        func copy(of volumeId: String) -> URL { volumesDirectory.appendingPathComponent("\(volumeId).xml") }
        let volumes = newVolumeCatalog.cover(
            with: Set(bundledEntries.map(\.volumeId)),
            addedFromFiles: LocalVolumeCatalog.load(from: volumesDirectory).map(\.volumeId),
            isHere: { FileManager.default.fileExists(atPath: copy(of: $0).path) })
        let withChapters = newVolumeCatalog.coverChapters(with: bundledEntries,
                                                          chaptersInCopy: { VolumeChapter.published(inFileAt: copy(of: $0)) })
        for volumeId in Set(volumes + withChapters).sorted() { IndexingPipeline.markFileReplaced(volumeId, in: volumesDirectory) }
        if newVolumeCatalog != kept { newVolumeCatalog.save(to: file) }
        relist()
    }

    /// How long the app waits before it reads the Office's list again by itself, in seconds: a day.
    static let askingInterval: TimeInterval = 86_400

    /// When the listing was last asked for, whatever came of it, or `nil` where it hasn't been since the app opened.
    @ObservationIgnored private var listingAskedAt: Date? = nil

    /// Whether the app may read the Office's list again by itself: it hasn't since it opened, or last did a day ago or more
    /// (``askingInterval``). GitHub allows 60 such reads an hour from one network address, and the reader's own can be shared.
    var asksAgain: Bool {
        listingAskedAt.map { now().timeIntervalSince($0) >= Self.askingInterval } ?? true
    }

    /// Lists a new volume, or a volume's new chapter, whose day has come since the lists were last worked out: an app can be open,
    /// or wait in memory, across midnight in Washington. It asks nothing of the network.
    public func listNewVolumesDue() {
        let due = newVolumeCatalog.published(by: now(), besides: Set(bundledEntries.map(\.volumeId)))
        if due != newVolumes || chaptersAdded() != newChapters { relist() }
    }

    /// What ``newChapters`` holds, by the clock as it is now.
    private func chaptersAdded() -> [String: [VolumeChapter]] {
        offeredEntries.filter { $0.status == .partiallyPublished }.reduce(into: [:]) { added, volume in
            let chapters = newVolumeCatalog.newChapters(in: volume, by: now())
            if !chapters.isEmpty { added[volume.volumeId] = chapters }
        }
    }

    /// Every chapter that is out of a volume that comes out in parts, whether the app was made with it or it came since: what a copy
    /// of the volume should hold. None for a volume that is out whole, or one of the reader's own files.
    ///
    /// - Parameter volumeId: The volume.
    /// - Returns: The chapters, in the volume's order.
    public func publishedChapters(of volumeId: String) -> [VolumeChapter] {
        guard let volume = entryIndex[volumeId], volume.status == .partiallyPublished,
              volume.provenance == .publishedCatalogue else { return [] }
        return newVolumeCatalog.publishedChapters(in: volume, by: now())
    }

    /// The day the Office of the Historian published one of ``newVolumes``, or `nil` for any other volume.
    public func publicationDay(ofNewVolume volumeId: String) -> PublicationDay? {
        newVolumes.contains { $0.volumeId == volumeId } ? newVolumeCatalog.day(of: volumeId) : nil
    }

    /// The published volumes the listing named, offered by this version or not, or `nil` until it is read: what an export that
    /// claims the whole series is checked against (row L118).
    ///
    /// A file that waits for its day is not a published volume. One that gives no day, or couldn't be read, counts as one: a
    /// wrong "not the entire FRUS series", never a wrong "whole series".
    public var publishedVolumeIds: Set<String>? {
        diffResult.map { $0.listedVolumeIds.subtracting(newVolumeCatalog.waiting(at: now())) }
    }

    /// Reads the beginning of each new volume's file that this device hasn't read, or that the Office has changed since; and of the
    /// file of each volume that comes out in parts, where it isn't the one the app was made with (row L211).
    ///
    /// A file with no header in it is recorded, and asked for again only when it changes. Where the network or the host fails,
    /// nothing is, so the next read of the listing asks again. With nothing to read, which is nearly every launch, nothing is
    /// written and no list is worked out again.
    private func readNewVolumes(session: URLSession) async {
        guard let listedFiles else { return }
        let kept = newVolumeCatalog
        newVolumeCatalog.keepOnly(listedIn: Set(listedFiles.map(\.name)))
        let newFiles = ManifestDiffResult.diff(bundled: bundledEntries, live: listedFiles).newlyAvailable
        for volume in newVolumeCatalog.unread(among: newFiles) {
            guard let header = await header(of: volume, session: session) else { continue }
            newVolumeCatalog.keep(NewVolumeRecord(of: volume, header: header), at: now())
        }
        for file in newVolumeCatalog.unreadParts(of: bundledEntries, among: listedFiles) {
            guard let volume = bundledEntries.first(where: { $0.filename == file.filename }),
                  let header = await header(of: file, session: session) else { continue }
            newVolumeCatalog.keepChapters(of: file, header: header, for: volume)
        }
        guard newVolumeCatalog != kept else { return }
        if let newVolumesFile { newVolumeCatalog.save(to: newVolumesFile) }
        relist()
    }

    /// The beginning of a file, as the Office has it now.
    ///
    /// - Parameters:
    ///   - file: The file, as the listing names it.
    ///   - session: The session to ask with.
    /// - Returns: The header, nothing at all for a file that has none, or `nil` where the network or the host failed.
    private func header(of file: NewlyAvailableVolume, session: URLSession) async -> Data? {
        guard let url = URL(string: file.downloadUrl) else { return nil }
        do {
            return try await TEIHeaderFetcher.fetch(from: url, session: session, userAgent: Self.userAgent,
                                                    timeout: Self.headerTimeout)
        } catch TEIHeaderFetcherError.headerNotFound {
            return Data()
        } catch {
            #if DEBUG
            print("[FRUSExplorer] ManifestStore: \(file.filename)'s header was not read — \(error)")
            #endif
            return nil
        }
    }

    // MARK: - Live Manifest Fetch

    /// The name the app gives GitHub.
    private static let userAgent = "FRUSExplorer/2.0"

    /// Fetches the live GitHub listing, computes the diff against the volumes the app offers, and reads the beginning of any new
    /// volume's file (row L205), and of any changed one that may hold a new chapter (row L211).
    ///
    /// Safe to call multiple times (e.g., when the user taps "Check for Corrections"). A call made
    /// while a fetch is under way waits for that fetch and starts none of its own (#1660): it
    /// used to return at once, so Check for Corrections, pressed while the fetch the pane starts
    /// on opening was still running, read no list and did nothing.
    ///
    /// - Parameter session: URLSession to use. Defaults to `.shared`. A call that waits for a
    ///   fetch under way gets that fetch's session.
    public func fetchLiveManifest(session: URLSession = .shared) async {
        if let liveFetch {
            await liveFetch.value
            return
        }
        let fetch = Task { await performLiveFetch(session: session) }
        liveFetch = fetch
        await fetch.value
        liveFetch = nil
    }

    /// One fetch of the live listing, run by `fetchLiveManifest(session:)`.
    private func performLiveFetch(session: URLSession) async {
        isFetchingLive = true
        liveFetchError = nil
        listingAskedAt = now()

        defer { isFetchingLive = false }

        #if DEBUG
        print("[FRUSExplorer] ManifestStore: fetching live GitHub listing…")
        #endif

        do {
            let liveEntries = try await fetchGitHubListing(session: session)
            listedFiles = liveEntries
            relist()
            listingReadAt = now()
            await readNewVolumes(session: session)
            #if DEBUG
            let d = diffResult!
            print("[FRUSExplorer] ManifestStore: diff complete — \(d.known.count) known, \(newVolumes.count) of them published since this build; \(d.newlyAvailable.count) not out, or not read; \(d.noLongerPublished.count) removed; new chapters \(newChapters.mapValues { $0.map(\.id) }).")
            #endif
        } catch {
            liveFetchError = error
            #if DEBUG
            print("[FRUSExplorer] ManifestStore: live fetch failed — \(error)")
            #endif
        }
    }

    // MARK: - Private

    /// Loads and decodes `manifest.json` from the main bundle.
    private static func loadBundledManifest() -> [VolumeManifestEntry] {
        guard let url = Bundle.main.url(forResource: "manifest", withExtension: "json") else {
            #if DEBUG
            print("[FRUSExplorer] ManifestStore: manifest.json not found in bundle.")
            #endif
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: data)
            return asMadeBefore(entries)
        } catch {
            #if DEBUG
            print("[FRUSExplorer] ManifestStore: failed to decode manifest.json — \(error)")
            #endif
            return []
        }
    }

    /// Fetches the GitHub directory listing for FRUS volumes (filenames + sizes + URLs).
    private func fetchGitHubListing(session: URLSession) async throws -> [GitHubLiveEntry] {
        guard let url = URL(string: "https://api.github.com/repos/HistoryAtState/frus/contents/volumes") else {
            preconditionFailure("Invalid GitHub volumes endpoint URL")
        }
        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200..<300).contains(http.statusCode) else { throw LiveListingError(response: http) }
        return try GitHubLiveEntry.volumes(inListing: data)
    }
}

// MARK: - Debug seams (row L205)

extension ManifestStore {

    /// The launch key, read in a debug build only, whose value names bundled volumes to leave out, between commas: a build that
    /// knows `frus1981-88v16` then meets it in the Office's own repository as one made before it would.
    static let unlistedVolumesKey = "FRUS_UI_TEST_UNLISTED_VOLUMES"

    /// The launch key, read in a debug build only, whose value is the moment the store takes for now, such as
    /// `2026-09-18T12:00:00Z`: the day before a volume's day, the day itself, or the day after. The clock stands still at it.
    static let nowKey = "FRUS_UI_TEST_NOW"

    /// The launch key, read in a debug build only, whose value names chapters to take as still to come, between commas, each as
    /// `frus1981-88v16/ch7`: a build that has the chapter then meets it in the Office's own file as one made before it would (row
    /// L211).
    static let chaptersToComeKey = "FRUS_UI_TEST_CHAPTERS_TO_COME"

    /// The launch key, read in a debug build only, whose value is the day, such as `2026-09-18`, that the volumes
    /// ``unlistedVolumesKey`` names and the chapters ``chaptersToComeKey`` does have on this device: the app opens as if a launch
    /// before had read their files, so a UI test meets a new volume or a new chapter with no network. Without it the app reads them
    /// itself, as any launch does.
    static let newVolumeDayKey = "FRUS_UI_TEST_NEW_VOLUME_DAY"

    /// The volumes ``unlistedVolumesKey`` names; none in a build that isn't for debugging.
    private static var unlistedVolumes: Set<String> {
        #if DEBUG
        return Set((ProcessInfo.processInfo.environment[unlistedVolumesKey] ?? "").split(separator: ",").map(String.init))
        #else
        return []
        #endif
    }

    /// The chapters ``chaptersToComeKey`` names, by volume; none in a build that isn't for debugging.
    private static var chaptersToCome: [String: [String]] {
        #if DEBUG
        return (ProcessInfo.processInfo.environment[chaptersToComeKey] ?? "").split(separator: ",").reduce(into: [:]) { named, chapter in
            let parts = chapter.split(separator: "/").map(String.init)
            if parts.count == 2 { named[parts[0], default: []].append(parts[1]) }
        }
        #else
        return [:]
        #endif
    }

    /// `entries` as a build made before what ``unlistedVolumesKey`` and ``chaptersToComeKey`` name would have them: without those
    /// volumes, and with those chapters still to come, in a file of another size.
    private static func asMadeBefore(_ entries: [VolumeManifestEntry]) -> [VolumeManifestEntry] {
        let unlisted = unlistedVolumes, toCome = chaptersToCome
        guard !unlisted.isEmpty || !toCome.isEmpty else { return entries }
        return entries.filter { !unlisted.contains($0.volumeId) }.map { entry in
            guard let chapters = toCome[entry.volumeId] else { return entry }
            return VolumeManifestEntry(
                volumeId: entry.volumeId, filename: entry.filename, subseries: entry.subseries, title: entry.title,
                dateRange: entry.dateRange, publicationDate: entry.publicationDate, status: .partiallyPublished,
                editors: entry.editors, generalEditor: entry.generalEditor, sizeBytes: entry.sizeBytes - 1, tags: entry.tags,
                chapters: entry.chapters?.map {
                    chapters.contains($0.id) ? VolumeChapter(id: $0.id, title: $0.title, published: nil) : $0
                })
        }
    }

    /// Keeps in `catalogue` what a launch before would have read of the volumes ``unlistedVolumesKey`` names and the chapters
    /// ``chaptersToComeKey`` does, by ``newVolumeDayKey``; nothing without it.
    private static func keepWhatAUITestAsks(in catalogue: inout NewVolumeCatalog, at now: Date) {
        #if DEBUG
        guard let day = ProcessInfo.processInfo.environment[newVolumeDayKey].flatMap({ PublicationDay($0) }),
              let url = Bundle.main.url(forResource: "manifest", withExtension: "json"), let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([VolumeManifestEntry].self, from: data) else { return }
        let unlisted = unlistedVolumes, toCome = chaptersToCome
        for entry in entries {
            if unlisted.contains(entry.volumeId) {
                catalogue.keep(NewVolumeRecord(filename: entry.filename, sha: nil, sizeBytes: entry.sizeBytes, entry: entry, day: day),
                               at: now)
            } else if let chapters = toCome[entry.volumeId] {
                catalogue.keep(NewChapterRecord(filename: entry.filename, sha: nil, sizeBytes: entry.sizeBytes,
                                                chapters: chapters.map { VolumeChapter(id: $0, title: nil, published: day.text) }))
            }
        }
        #endif
    }

    /// The store's clock: the system's, or in a debug build the moment ``nowKey`` gives.
    private static func clock() -> () -> Date {
        #if DEBUG
        if let given = ProcessInfo.processInfo.environment[nowKey], let moment = try? Date(given, strategy: .iso8601) {
            return { moment }
        }
        #endif
        return { Date() }
    }
}

// MARK: - CitableVolumeCatalogue

/// The app's catalogue for Citation Lookup and Add Documents' citations and links: `citableEntries`,
/// the bundled entries (#1523) and the volumes published since (row L205). A lookup reads them on
/// the main actor, as it did when the engine held the store by its own type.
extension ManifestStore: CitableVolumeCatalogue {}
