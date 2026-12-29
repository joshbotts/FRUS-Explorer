// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// The package builds TEIHeaderKit as a module of its own; Xcode compiles its sources into the app target, as
// `LocalVolumeCatalog.swift` says.
#if canImport(TEIHeaderKit)
import TEIHeaderKit
#endif

// MARK: - PublicationDay

/// The day the Office of the Historian publishes a volume, as the volume's own file gives it (row L205): the `@when` of the
/// `<change>` in `revisionDesc` that calls the volume published (`ParsedTEIHeader.publishedWhen`), such as `2026-09-18`.
///
/// A file lands in the Office's repository before its day: `frus1981-88v16`'s did so nine days ahead, and the two volumes before
/// it a day and two days. So a file's being there says nothing of whether the volume is out, and the day does.
///
/// **The day starts at midnight in Washington,** where the Office is, whatever zone the reader is in.
///
/// **A file may give less than a day.** Of the 553 published files, 86 give a day, 466 a year alone and one nothing (corpus
/// `e971439bc`, 2026-12-29). They are older volumes. Such a day has come once the whole of the month or the year is over: the
/// volume is surely out by then, and until then nobody can say.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205, the owner's answer 933): initial implementation
public struct PublicationDay: Sendable, Hashable, Codable {

    /// The year.
    public let year: Int
    /// The month, 1 to 12, or `nil` where the file gives a year alone.
    public let month: Int?
    /// The day of the month, or `nil` where the file gives none.
    public let day: Int?

    /// The Office's own zone.
    public static let washington = TimeZone(identifier: "America/New_York") ?? TimeZone(secondsFromGMT: -5 * 3_600) ?? .gmt

    /// Reads a file's `@when`: `2026-09-18`, `2026-09`, `2026`, or a day with a time after it, whose day is what counts.
    ///
    /// - Parameter when: The attribute's value.
    /// - Returns: `nil` for anything else, a day that doesn't exist among it.
    public init?(_ when: String) {
        let fields = when.prefix { $0 != "T" }.split(separator: "-", omittingEmptySubsequences: false)
        guard (1...3).contains(fields.count), let year = Self.number(fields[0], digits: 4) else { return nil }
        let month = fields.count > 1 ? Self.number(fields[1], digits: 2) : nil
        let day = fields.count > 2 ? Self.number(fields[2], digits: 2) : nil
        guard (month == nil) == (fields.count < 2), (day == nil) == (fields.count < 3) else { return nil }
        self.year = year
        self.month = month
        self.day = day
        // A day that exists: built and read back, February 30 comes back as March 2.
        let back = Self.calendar.dateComponents([.year, .month, .day], from: noon)
        guard back.year == year, back.month == month ?? 1, back.day == day ?? 1 else { return nil }
    }

    /// The day as the file gives it: `2026-09-18`, `2026-09` or `2026`.
    public var text: String {
        ([String(format: "%04d", year)] + [month, day].compactMap { $0 }.map { String(format: "%02d", $0) })
            .joined(separator: "-")
    }

    /// The moment the day has come: midnight in Washington as a day begins, or, for less than a day, as the month or the year
    /// ends.
    public var moment: Date {
        let start = Self.calendar.startOfDay(for: noon)
        if day != nil { return start }
        return Self.calendar.date(byAdding: month == nil ? .year : .month, value: 1, to: start) ?? .distantFuture
    }

    /// Whether the day has come.
    ///
    /// - Parameter now: The moment to ask of.
    /// - Returns: `true` from the day's first moment on.
    public func hasCome(by now: Date) -> Bool { now >= moment }

    /// The day written for a reader, "September 18, 2026" in American English, or `nil` where the file gives no day.
    ///
    /// - Parameter locale: The locale it's written in.
    /// - Returns: The day.
    public func dayText(locale: Locale = .autoupdatingCurrent) -> String? {
        guard day != nil else { return nil }
        // The Office's day, and not the reader's: noon in Washington, written in Washington.
        return AnalyticsProvenance.dayText(of: noon, locale: locale, timeZone: Self.washington)
    }

    /// Noon, in Washington, of the day or of the first day of the month or the year.
    private var noon: Date {
        Self.calendar.date(from: DateComponents(year: year, month: month ?? 1, day: day ?? 1, hour: 12)) ?? .distantFuture
    }

    /// The Gregorian calendar in Washington.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = washington
        return calendar
    }()

    /// A field of exactly `digits` digits as a number.
    private static func number(_ field: Substring, digits: Int) -> Int? {
        guard field.count == digits, field.allSatisfy({ ("0"..."9").contains($0) }) else { return nil }
        return Int(field)
    }

    /// Reads the day from the text it's kept as.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let kept = try container.decode(String.self)
        guard let day = PublicationDay(kept) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "\(kept) is not a day")
        }
        self = day
    }

    /// Keeps the day as its text.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}

// MARK: - NewVolumeRecord

/// What the beginning of one new volume's file said, and which copy of the file it was read from (row L205).
///
/// A file that could not be read, or that gives no day, has a record too, so that it isn't asked for again at each launch: it is
/// read once for each version of it that the Office puts in place.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
public struct NewVolumeRecord: Codable, Sendable, Equatable {

    /// The file's name in the Office's repository: `frus1981-88v16.xml`.
    public let filename: String
    /// The git blob SHA-1 the listing gave the file, where it gave one.
    public let sha: String?
    /// The file's size in bytes, by the listing.
    public let sizeBytes: Int
    /// The volume's entry for the catalogue, or `nil` where its header couldn't be read or isn't this volume's.
    public let entry: VolumeManifestEntry?
    /// The day the Office publishes the volume, or `nil` where the file gives none.
    public let day: PublicationDay?

    /// Creates a record.
    public init(filename: String, sha: String?, sizeBytes: Int, entry: VolumeManifestEntry?, day: PublicationDay?) {
        self.filename = filename
        self.sha = sha
        self.sizeBytes = sizeBytes
        self.entry = entry
        self.day = day
    }

    /// Reads the beginning of a new volume's file.
    ///
    /// The entry is the one the app would have been built with, by the rules the manifest is made by
    /// (`LocalVolumeCatalog.entry(volumeId:filename:subseries:sizeBytes:publicationDate:header:provenance:)`), but that a file
    /// with no print year yet has the year of its day. `frus1981-88v16`'s had none when it landed.
    ///
    /// - Parameters:
    ///   - volume: The file, as the listing names it.
    ///   - header: Its header, as `TEIHeaderFetcher` returns it, or anything else, which reads as no entry.
    public init(of volume: NewlyAvailableVolume, header: Data) {
        let volumeId = volume.volumeId
        let parsed = try? TEIHeaderParser.parse(header)
        var entry: VolumeManifestEntry?
        if let parsed, parsed.volumeIdno == volumeId, let subseries = volume.subseries {
            let minted = LocalVolumeCatalog.entry(
                volumeId: volumeId, filename: volume.filename, subseries: subseries, sizeBytes: volume.sizeBytes,
                publicationDate: parsed.publicationDate ?? parsed.publishedWhen.map { String($0.prefix(4)) },
                header: parsed, provenance: .publishedCatalogue)
            // No title is invented for a volume whose header has none.
            entry = minted.title == volumeId ? nil : minted
        }
        self.init(filename: volume.filename, sha: volume.sha, sizeBytes: volume.sizeBytes, entry: entry,
                  day: entry == nil ? nil : parsed?.publishedWhen.flatMap { PublicationDay($0) })
    }

    /// The volume the file is named for, which is the entry's own where there is one.
    var volumeId: String { filename.hasSuffix(".xml") ? String(filename.dropLast(4)) : filename }

    /// Whether the record was read from the copy of the file that `volume` names.
    func isOf(_ volume: NewlyAvailableVolume) -> Bool {
        filename == volume.filename && sha == volume.sha && sizeBytes == volume.sizeBytes
    }
}

// MARK: - NewVolumeCatalog

/// The volumes the Office of the Historian has published since the app was made, as this device has read of them (row L205, the
/// owner's answer 933): what the app lists beside its bundled catalogue from each one's own day.
///
/// ## Where it comes from
/// GitHub's listing names every file in the Office's repository, and `ManifestDiffResult.newlyAvailable` holds the ones the app
/// was not built with. The app reads the beginning of each, once for each copy of it, and keeps what it said here: one small
/// request for a new volume, and none at the next launch.
///
/// ## Why it's kept on the device
/// A launch matches the files on disk against the catalogue before it reads the listing, and a launch with no network never
/// reads it. Without the record such a launch would take a volume the reader downloaded for a file of their own
/// (`LocalVolumeCatalog`), and its citations would lose their link.
///
/// ## When the app's own data covers a volume
/// The bundled entry wins, and the record goes (``cover(with:isHere:)``). A volume that is on the device was indexed before the app
/// had its data, so its references to printed pages of other volumes were settled by a page map that had none of the pages it alone
/// cites. The host has it indexed once more, by `IndexingPipeline.markFileReplaced(_:in:)`. The same goes for a volume the reader
/// added from a file before any version listed it.
///
/// Rules over values: the host reads the listing, the headers and the clock, and keeps the file this is written to.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
public struct NewVolumeCatalog: Codable, Sendable, Equatable {

    /// What each new file said, by the file's name.
    public private(set) var records: [NewVolumeRecord] = []

    /// The volumes that have been indexed once more since the app's own data came to cover them, so that none is indexed again at
    /// each launch.
    public private(set) var indexedAgain: [String] = []

    /// An empty catalogue: a device that has met no new volume.
    public init() {}

    // MARK: Which volumes are out

    /// The new volumes whose day has come, in the catalogue's order, by the volume's identifier.
    ///
    /// - Parameters:
    ///   - now: The moment to ask of.
    ///   - bundled: The volumes the app was built with, whose own entries stand.
    /// - Returns: The volumes' entries.
    public func published(by now: Date, besides bundled: Set<String>) -> [VolumeManifestEntry] {
        records.filter { $0.day?.hasCome(by: now) ?? false }.compactMap(\.entry)
            .filter { !bundled.contains($0.volumeId) }
            .sorted { $0.volumeId < $1.volumeId }
    }

    /// The new volumes whose files are in the Office's repository ahead of their day: not published yet, though the listing names
    /// them.
    ///
    /// - Parameter now: The moment to ask of.
    /// - Returns: The volumes' identifiers.
    public func waiting(at now: Date) -> Set<String> {
        Set(records.filter { !($0.day?.hasCome(by: now) ?? true) }.compactMap(\.entry?.volumeId))
    }

    /// The day the Office gives a new volume.
    ///
    /// - Parameter volumeId: The volume.
    /// - Returns: The day, or `nil` for a volume there is no record of, or one that gives none.
    public func day(of volumeId: String) -> PublicationDay? {
        records.first { $0.entry?.volumeId == volumeId }?.day
    }

    // MARK: Reading the files

    /// The listing's new files that have still to be read: the ones there is no record of, and the ones the Office has changed
    /// since.
    ///
    /// - Parameter listed: The files the app was not built with (`ManifestDiffResult.newlyAvailable`).
    /// - Returns: The files to read, in the listing's order.
    public func unread(among listed: [NewlyAvailableVolume]) -> [NewlyAvailableVolume] {
        listed.filter { volume in !records.contains { $0.isOf(volume) } }
    }

    /// Keeps what a file said, in place of what its last copy did.
    ///
    /// Where a new copy can't be read, what the last one said of the volume stands, and the new one isn't asked for again: a slip in
    /// a file is no reason to take a volume away from a reader who has it. For the same reason a day that has come stands where the
    /// new copy gives none. One that hasn't come goes with it, since the Office may have taken it back.
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - now: The moment the file was read.
    public mutating func keep(_ record: NewVolumeRecord, at now: Date) {
        let last = records.first { $0.filename == record.filename }
        var entry = record.entry, day = record.day
        if entry == nil {
            entry = last?.entry
            day = last?.day
        } else if day == nil, last?.day?.hasCome(by: now) == true {
            day = last?.day
        }
        records.removeAll { $0.filename == record.filename }
        records.append(NewVolumeRecord(filename: record.filename, sha: record.sha, sizeBytes: record.sizeBytes, entry: entry, day: day))
        records.sort { $0.filename < $1.filename }
    }

    /// Lets go of a file the Office has taken out of its repository. A listing that names nothing at all is no evidence of that.
    ///
    /// - Parameter filenames: The files the listing names.
    public mutating func keepOnly(listedIn filenames: Set<String>) {
        guard !filenames.isEmpty else { return }
        records.removeAll { !filenames.contains($0.filename) }
    }

    // MARK: Once the app's data covers a volume

    /// Lets go of the volumes the app's own data covers now, and says which of them the host has to have indexed once more.
    ///
    /// - Parameters:
    ///   - bundled: The volumes the app was built with.
    ///   - addedFromFiles: The volumes the reader added from files of their own (`LocalVolumeCatalog.load(from:)`), which a
    ///     version before L205 kept no record of.
    ///   - isHere: Whether a volume's file is on this device. One that isn't has nothing to index.
    /// - Returns: The volumes to index once more, in the catalogue's order. A second call names none of them.
    public mutating func cover(with bundled: Set<String>, addedFromFiles: [String] = [],
                               isHere: (String) -> Bool) -> [String] {
        let known = Set(records.compactMap(\.entry?.volumeId)).union(addedFromFiles)
        let covered = known.intersection(bundled).subtracting(indexedAgain).filter(isHere).sorted()
        records.removeAll { bundled.contains($0.volumeId) }
        indexedAgain = (indexedAgain + covered).sorted()
        return covered
    }

    // MARK: On the device

    /// Reads the catalogue a device keeps.
    ///
    /// - Parameter url: The file.
    /// - Returns: What it holds, or an empty catalogue where there is none, or it can't be read: each file is then read again.
    public static func load(from url: URL) -> NewVolumeCatalog {
        guard let data = try? Data(contentsOf: url) else { return NewVolumeCatalog() }
        return (try? JSONDecoder().decode(NewVolumeCatalog.self, from: data)) ?? NewVolumeCatalog()
    }

    /// Writes the catalogue to the device.
    ///
    /// - Parameter url: The file.
    public func save(to url: URL) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(self) else { return }
        try? data.write(to: url, options: .atomic)
        // It can all be read again, so it has no place in a backup, as the volumes' own files haven't.
        try? (url as NSURL).setResourceValue(true, forKey: .isExcludedFromBackupKey)
    }
}

extension Array where Element == VolumeManifestEntry {

    /// The catalogue with `volumes` in their places in it, by identifier, as a manifest made with them would have them: Volume XIV
    /// between XIII and XV, and not after the last.
    ///
    /// - Parameter volumes: The volumes to put in, none of which the catalogue has.
    /// - Returns: The catalogue.
    public func including(_ volumes: [VolumeManifestEntry]) -> [VolumeManifestEntry] {
        var catalogue = self
        for volume in volumes {
            let place = catalogue.firstIndex { $0.volumeId > volume.volumeId } ?? catalogue.endIndex
            catalogue.insert(volume, at: place)
        }
        return catalogue
    }
}
