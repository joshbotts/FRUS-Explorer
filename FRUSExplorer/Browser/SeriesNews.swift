// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SeriesNews

/// One thing to tell a reader of the series that is newer than the app: a volume the Office of the Historian has published (row
/// L205), or the chapters it has added to one (row L211). `WhatsNewRow` shows one at a time, before what a version itself brings.
///
/// ## Which one shows
/// The one with the newest day, until the reader closes it or takes it. The chapters of one volume are told together. Where the
/// copy on this device has some of them already, by *Check for Corrections*, only the ones it lacks are named; where it has them all,
/// they are named as what the copy has. A volume that is new itself is told of whole, with whatever chapters it has by then.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation. A new volume's turn was `NewVolumeNotice.next(among:day:done:)` (row L205)
struct SeriesNews: Equatable {

    /// The volume.
    let volume: VolumeManifestEntry
    /// The chapters to name, or `nil` where the volume itself is the news.
    let chapters: [VolumeChapter]?
    /// The newest day in it, which its place among the others goes by.
    let day: PublicationDay?
    /// What the device records once the reader is done with it (`WhatsNewLedger`): the volume's identifier or its chapters', the ones
    /// that weren't named with the ones that were.
    let ids: [String]

    /// The news to show now.
    ///
    /// - Parameters:
    ///   - volumes: The volumes published since the app was made (`ManifestStore.newVolumes`).
    ///   - chapters: The chapters published since, by volume (`ManifestStore.newChapters`).
    ///   - day: The day of a new volume.
    ///   - entry: A volume's entry.
    ///   - missing: The chapters that a volume's copy on this device lacks (`VolumeChapterState.missingIds`).
    ///   - done: What this device is done with (`WhatsNewLedger`).
    /// - Returns: The news, or `nil` for none.
    static func next(volumes: [VolumeManifestEntry], chapters: [String: [VolumeChapter]], day: (String) -> PublicationDay?,
                     entry: (String) -> VolumeManifestEntry?, missing: (String) -> Set<String>, done: Set<String>) -> SeriesNews? {
        var news = volumes.filter { !done.contains(NewVolumeNotice.id(for: $0.volumeId)) }.map { volume in
            SeriesNews(volume: volume, chapters: nil, day: day(volume.volumeId),
                       ids: ids(volumes: [volume], chapters: chapters.filter { $0.key == volume.volumeId }))
        }
        let toldWhole = Set(news.map(\.volume.volumeId))
        for (volumeId, added) in chapters where !toldWhole.contains(volumeId) {
            let left = added.filter { !done.contains(NewChapterNotice.id(for: $0.id, of: volumeId)) }
            guard !left.isEmpty, let volume = entry(volumeId) else { continue }
            let lacking = missing(volumeId), lacked = left.filter { lacking.contains($0.id) }, named = lacked.isEmpty ? left : lacked
            news.append(SeriesNews(volume: volume, chapters: named, day: named.compactMap(\.day).max { $0.moment < $1.moment },
                                   ids: ids(volumes: [], chapters: [volumeId: left])))
        }
        return news.max { ($0.moment, $1.volume.volumeId) < ($1.moment, $0.volume.volumeId) }
    }

    /// Everything the device would record of these volumes and chapters: what a new reader's first run marks as done, since the app
    /// shows them all from the start.
    ///
    /// - Parameters:
    ///   - volumes: The volumes published since the app was made.
    ///   - chapters: The chapters published since, by volume.
    /// - Returns: The identifiers.
    static func ids(volumes: [VolumeManifestEntry], chapters: [String: [VolumeChapter]]) -> [String] {
        volumes.map { NewVolumeNotice.id(for: $0.volumeId) }
            + chapters.keys.sorted().flatMap { volumeId in
                (chapters[volumeId] ?? []).map { NewChapterNotice.id(for: $0.id, of: volumeId) }
            }
    }

    /// The moment its day comes; news with no day comes after all the rest.
    private var moment: Date { day?.moment ?? .distantPast }
}

// MARK: - VolumeChapterState

/// How a volume that comes out in parts stands on this device: the chapters that are out, against the ones its copy here holds
/// (row L211).
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
struct VolumeChapterState: Equatable {

    /// The chapters published since the app was made (`ManifestStore.newChapters`).
    var new: [VolumeChapter] = []
    /// The chapters that are out and that the copy on this device lacks, whether or not the app's own data has them: a reader who
    /// updates the app has an older copy of the volume until they update that too. None where the volume isn't here.
    var missing: [VolumeChapter] = []
    /// Whether the volume is on this device.
    var isHere = false

    /// The identifiers of the chapters the copy lacks.
    var missingIds: Set<String> { Set(missing.map(\.id)) }

    /// The state of a volume that is on this device.
    ///
    /// **A copy can say nothing of chapters:** `frus1969-76ve10`'s file didn't before August 2025, and a file the reader added
    /// themselves can be any. It can't hold a chapter that came out after the app was made, and there's no telling which older ones it
    /// lacks, so only the new ones count as missing from it.
    ///
    /// - Parameters:
    ///   - out: Every chapter that is out (`ManifestStore.publishedChapters(of:)`).
    ///   - new: The ones published since the app was made.
    ///   - held: The ones the copy says are out, or `nil` where its beginning can't be read (`ChaptersInCopies`).
    /// - Returns: The state.
    static func here(out: [VolumeChapter], new: [VolumeChapter], held: Set<String>?) -> VolumeChapterState {
        let held = held ?? []
        return VolumeChapterState(new: new, missing: held.isEmpty ? new : out.filter { !held.contains($0.id) }, isHere: true)
    }

    /// How the copy stands to some of the chapters, in the terms the sentences on a chapter go by.
    ///
    /// - Parameter chapters: The chapters.
    /// - Returns: Whether the volume isn't here, or its copy lacks one of them, or it has them all.
    func copy(for chapters: [VolumeChapter]) -> VolumeCopyState {
        guard isHere else { return .notOnDevice }
        return chapters.contains { chapter in missing.contains { $0.id == chapter.id } } ? .differsFromCatalogue : .matchesCatalogue
    }
}

// MARK: - ChaptersInCopies

/// The chapters each copy on this device holds, by the copy's own beginning, read once for each copy of it (row L211).
///
/// The size of a copy says that it isn't the catalogue's file, and not which chapters it lacks: a correction changes it as well. The
/// copy says so itself, in the lines the app reads the Office's file by.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
@MainActor
final class ChaptersInCopies {

    /// What tells one copy of a file from the next: its size, and when it was put here.
    private struct Copy: Equatable {
        let size: Int
        let modified: Date
    }

    /// What was read of each file, and of which copy.
    private var read: [URL: (copy: Copy, chapters: Set<String>?)] = [:]

    /// The chapters a volume's file says are out.
    ///
    /// - Parameter url: The file.
    /// - Returns: Their identifiers, or `nil` where there is no file or its beginning can't be read.
    func chapters(inFileAt url: URL) -> Set<String>? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path) else { return nil }
        let copy = Copy(size: (attributes[.size] as? NSNumber)?.intValue ?? 0, modified: attributes[.modificationDate] as? Date ?? .distantPast)
        if let known = read[url], known.copy == copy { return known.chapters }
        let chapters = VolumeChapter.published(inFileAt: url)
        read[url] = (copy, chapters)
        return chapters
    }
}

// MARK: - AppState

extension AppState {

    /// How a volume that comes out in parts stands on this device. Every other volume has nothing to say here, and its file isn't
    /// looked at.
    ///
    /// - Parameter volumeId: The volume.
    /// - Returns: Its state, which a view that asks hears change as the volume arrives, leaves or is updated.
    func chapterState(of volumeId: String) -> VolumeChapterState {
        let out = manifestStore.publishedChapters(of: volumeId), new = manifestStore.newChapters[volumeId] ?? []
        guard !out.isEmpty else { return VolumeChapterState() }
        // An update puts the new file in place and then lets the volume out of the queue.
        _ = downloadQueue.contains(volumeId)
        guard isVolumeDownloaded(volumeId), let downloadManager else { return VolumeChapterState(new: new) }
        return .here(out: out, new: new, held: chaptersInCopies.chapters(inFileAt: downloadManager.volumeURL(for: volumeId)))
    }

    /// What there is to tell of the series now, or `nil` for nothing (`SeriesNews`).
    ///
    /// - Parameter done: What this device is done with (`WhatsNewLedger`).
    func seriesNews(done: Set<String>) -> SeriesNews? {
        SeriesNews.next(volumes: manifestStore.newVolumes, chapters: manifestStore.newChapters,
                        day: manifestStore.publicationDay(ofNewVolume:), entry: manifestStore.entry(forVolumeId:),
                        missing: { self.chapterState(of: $0).missingIds }, done: done)
    }

    /// How many documents a volume holds, for its row or its page, by the app's own data; `nil` where that data has no count that
    /// is true today.
    ///
    /// A volume published since the app was made isn't in the data (row L205). One that has gained a chapter since is, with the
    /// count of the chapters it had: 88 for `frus1981-88v16`, which holds 78 numbers for Argentina alone (row L211).
    ///
    /// - Parameter volumeId: The volume.
    /// - Returns: The count, or `nil` for a row or a page to leave it out.
    func documentCount(ofVolume volumeId: String) -> Int? {
        manifestStore.newChapters[volumeId] == nil ? administrationProfilesStore.documentCount(forVolumeId: volumeId) : nil
    }
}
