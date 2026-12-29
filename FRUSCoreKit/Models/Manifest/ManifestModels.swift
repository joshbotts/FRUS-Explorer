// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(TEIHeaderKit)
import TEIHeaderKit
#endif

// MARK: - Volume Manifest Entry

/// Rich metadata for a single FRUS volume, decoded from the bundled `manifest.json`.
///
/// The manifest is generated at release time by the `ManifestGenerator` SPM tool and
/// committed to the repository. At app launch, `ManifestStore` decodes this from the
/// app bundle and merges it with the live GitHub API response.
///
/// The `tags` array contains volume-level subject tag slugs curated by OH staff and
/// embedded in each volume's published TEI (resolved via `VolumeLevelTag`). An empty
/// array is valid — some volumes predate the tagging system.
///
/// Version history:
///   1.0 — Session 02: initial implementation
///   1.1 — #1504: the per-volume document count removed. No generator ever filled it — the TEI
///          header cannot say how many documents a volume holds — so it was 0 in all 553 rows, and
///          its one reader, Citation Lookup's nearest-document strategy, never answered (owner
///          decision D6). A volume's document count is
///          `AdministrationProfilesStore.documentCount(forVolumeId:)`.
///   1.2 — L119 (the owner's answer 238): ``displayTitle``, the title every screen shows, which is the title the
///          volume's full citation names, and ``titleMatchText``, the text a list's filter matches. ``title`` and
///          `manifest.json` are unchanged.
///   1.3 — L176 (the owner's answer 793): ``coveredYears``, the years the volume covers by TEIHeaderKit's one rule
///   1.4 — 2026-12-29 (row L211, the owner's answer 994): ``chapters``, for a volume that comes out in parts
public struct VolumeManifestEntry: Codable, Sendable, Identifiable, Equatable {
    /// Unique identifier derived from the volume filename without extension.
    /// e.g. `"frus1969-76v01"`. Acts as the stable primary key across all data layers.
    public let volumeId: String

    /// Bare filename, e.g. `"frus1969-76v01.xml"`.
    public let filename: String

    /// Chronological subseries identifier extracted from the filename.
    /// e.g. `"1969-76"`, `"1977-80"`, `"1861"`. Used to group volumes in the Browser view.
    public let subseries: String

    /// Full volume title from the TEI `<titleStmt>`, with whitespace normalized.
    /// The raw TEI XML preserves indentation inside the title element, producing embedded
    /// newlines and runs of spaces. These are collapsed to single spaces on decode.
    /// A screen shows ``displayTitle``, which says what eight of these titles leave out (L119).
    public let title: String

    /// Earliest and latest document dates within the volume.
    public let dateRange: DateRange

    /// Publication date as a free-form string from the TEI `<publicationStmt>`.
    /// Typically a year (`"2003"`) or ISO date. `nil` if absent from the TEI header.
    public let publicationDate: String?

    /// Publication status.
    public let status: VolumeStatus

    /// Primary editors, excluding the general editor.
    public let editors: [String]

    /// The general editor of the subseries, if listed.
    public let generalEditor: String?

    /// File size in bytes as reported by the GitHub API. Used for download size estimates.
    public let sizeBytes: Int

    /// Volume-level subject tag slugs from the TEI `<teiHeader>`.
    /// Resolve against `VolumeLevelTagStore` for display names and hierarchy.
    public let tags: [String]

    /// Where this entry came from — the published catalogue, or the user's own file (#777).
    ///
    /// Defaulted and **not decoded**, so `manifest.json` is unchanged and every one of its 553
    /// entries is `.publishedCatalogue` without a byte moving. Only `LocalVolumeCatalog` mints
    /// the other case.
    public var provenance: VolumeOrigin = .publishedCatalogue

    /// The volume's chapters, published and still to come, in its order, where the Office of the Historian publishes it in
    /// parts: `frus1969-76ve10`, `frus1977-80v27` and `frus1981-88v16` when this was written. `nil` for every other volume, whose
    /// entry in `manifest.json` says nothing of chapters.
    ///
    /// A chapter that the Office calls published and this doesn't is news to a reader (`NewVolumeCatalog.newChapters(in:by:)`).
    public var chapters: [VolumeChapter]? = nil

    public var id: String { volumeId }

    /// Constructs the GitHub raw download URL for this volume.
    ///
    /// Derived from `filename` at call time rather than stored in the manifest,
    /// since the URL scheme is stable and this avoids regenerating the manifest
    /// whenever GitHub changes the raw host (which it hasn't in a decade).
    ///
    /// Version history:
    ///   1.0 — New UI scaffolding: added so new macOS UI can enqueue downloads
    ///          without constructing the URL inline at every call site.
    ///   1.1 — Session 2026-08-09 (#777): **optional.** A side-loaded volume has no catalogue
    ///          URL, and this property is computed FROM THE FILENAME — so returning one anyway
    ///          would hand every repair path a plausible GitHub address that 404s, or, worse,
    ///          silently resolves to a *different* volume if that filename is later published.
    ///          The optionality is the mechanism, not a nicety: it makes every consumer confront
    ///          the missing URL at compile time.
    public var downloadUrl: String? {
        guard provenance == .publishedCatalogue else { return nil }
        return "https://raw.githubusercontent.com/HistoryAtState/frus/master/volumes/\(filename)"
    }
}

extension VolumeManifestEntry {

    /// The years the volume covers, by the one rule every surface that groups volumes by years reads (`VolumeYears`): the
    /// years in its title, narrowed to its documents' own. `nil` where nothing gives a year, as for a side-loaded file with
    /// neither dates nor a year in its name or title.
    ///
    /// ``dateRange`` stays what it was, the days of the volume's earliest and latest documents: a volume's own page prints
    /// it, and a scope that asks which volumes reach into some years reads it.
    public var coveredYears: VolumeYears? {
        VolumeYears(title: title, subseries: subseries, earliest: dateRange.earliest, latest: dateRange.latest)
    }
}

// MARK: - VolumeOrigin

// (Named `VolumeOrigin`, not `VolumeProvenance`: SA-3's `SourceProvenanceData` already owns
// that name for a per-volume archival-provenance row, an unrelated idea.)

/// Whether a volume entry describes something the app can fetch, or something the user supplied.
///
/// The distinction is not bookkeeping. It decides three things that would otherwise be wrong for a
/// side-loaded volume: whether a download URL exists at all (`downloadUrl`), whether Free Up Space
/// may offer to delete it (`StorageRemovalPlan`), and — the one that matters most — whether a
/// citation may claim the document is published (`FRUSVolumeMetadata`). A pre-release cited as
/// published, with a canonical `history.state.gov` URL that resolves to nothing, is worse than no
/// citation at all.
///
/// Version history:
///   1.0 — Session 2026-08-09: #777
public enum VolumeOrigin: String, Codable, Sendable, Equatable {
    /// From `manifest.json` — the published FRUS catalogue.
    case publishedCatalogue
    /// From a file the user side-loaded. Not necessarily unpublished, but the app cannot tell.
    case sideloaded
}

// Custom Decodable conformance in an extension so the synthesized memberwise
// initializer is preserved for test construction.
extension VolumeManifestEntry {
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        volumeId        = try c.decode(String.self, forKey: .volumeId)
        filename        = try c.decode(String.self, forKey: .filename)
        subseries       = try c.decode(String.self, forKey: .subseries)
        let rawTitle    = try c.decode(String.self, forKey: .title)
        title           = rawTitle
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        dateRange       = try c.decode(DateRange.self, forKey: .dateRange)
        publicationDate = try c.decodeIfPresent(String.self, forKey: .publicationDate)
        status          = try c.decode(VolumeStatus.self, forKey: .status)
        editors         = try c.decode([String].self, forKey: .editors)
        generalEditor   = try c.decodeIfPresent(String.self, forKey: .generalEditor)
        sizeBytes       = try c.decode(Int.self, forKey: .sizeBytes)
        let rawTags     = try c.decode([String].self, forKey: .tags)
        tags            = rawTags.reduce(into: [String]()) { seen, slug in
            if !seen.contains(slug) { seen.append(slug) }
        }
        chapters        = try c.decodeIfPresent([VolumeChapter].self, forKey: .chapters)
    }
}

// MARK: - VolumeChapter

/// A chapter of a volume that the Office of the Historian publishes in parts (row L211).
///
/// `manifest.json` gives every chapter of such a volume with its title, and the published ones with their day
/// (`ManifestGeneratorCore`'s type of the same name). The beginning of a file read since gives the published ones alone, by their
/// identifiers, since a chapter's title stands in the volume's text.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
public struct VolumeChapter: Codable, Sendable, Equatable, Identifiable {
    /// The chapter's `xml:id` in the volume's text: `ch2`.
    public let id: String
    /// Its title, as the volume prints it: *Argentina*. `nil` where only a file's beginning has been read.
    public let title: String?
    /// The day the Office published it, as the file gives it: `2026-09-18`. `nil` for a chapter still to come.
    public let published: String?

    /// Creates a chapter.
    public init(id: String, title: String?, published: String?) {
        self.id = id
        self.title = title
        self.published = published
    }

    /// The day the Office published it, or `nil` for a chapter still to come, or one whose file gives something else.
    public var day: PublicationDay? { published.flatMap { PublicationDay($0) } }

    /// The chapters that a volume's file says are out, by their identifiers: what a copy on this device holds, asked of the
    /// copy itself. The beginning of the file is read, and no more.
    ///
    /// - Parameter url: The file.
    /// - Returns: The identifiers, none for a volume that didn't come out in parts, or `nil` where there is no file, or its
    ///   beginning can't be read.
    public static func published(inFileAt url: URL) -> Set<String>? {
        guard let file = try? Data(contentsOf: url, options: .alwaysMapped), let header = TEIHeaderFetcher.header(of: file),
              let parsed = try? TEIHeaderParser.parse(header) else { return nil }
        return Set(parsed.publishedParts.map(\.id))
    }
}

// MARK: - The Title a Screen Shows (L119)

extension VolumeManifestEntry {

    /// The volume's title as every screen shows it: the title its full citation names (``citationTitle``), so a
    /// screen names each volume as its citation does (L119, the owner's answer 238).
    ///
    /// For 545 of the 553 catalogue volumes it is ``title``. For eight it says what ``title`` leaves out:
    /// - `frus1877app`, whose ``title`` is `frus1877`'s word for word, is "…, December 3, 1877, Appendix";
    /// - `frus1894app2` is "Foreign Relations of the United States, 1894, Appendix II, Affairs in Hawaii", where
    ///   ``title`` stops at "1894";
    /// - `frus1961-63v07-09mSupp` says that it is a microfiche supplement: "…, Volumes VII, VIII, IX, Microfiche
    ///   Supplement, Arms Control; …";
    /// - the five 1872 Part II volumes end "…, Part II, Volume I, Papers Relating to the Treaty of Washington" to
    ///   "Volume V".
    ///
    /// It is the citation's rule, not a copy of it, so a change to one reaches the other. ``title`` is unchanged,
    /// still the TEI's complete title, and what reads it now reads the manifest's own words on purpose: the rule
    /// itself, the short citation, the citation matching engine, the reading history's test of a stored title
    /// (``displayTitle(of:volumeId:)``) and the filters' second line (``titleMatchText``).
    public var displayTitle: String { citationTitle }

    /// ``displayTitle`` for a volume known by its manifest title and its id alone: for a reader that keeps those and
    /// not the entry, as the reading history keeps a visit's.
    ///
    /// - Parameters:
    ///   - title: The volume's title in the manifest.
    ///   - volumeId: The volume's id.
    /// - Returns: The title a screen shows the volume by.
    public static func displayTitle(of title: String, volumeId: String) -> String {
        citationTitle(of: title, volumeId: volumeId)
    }

    /// The text a list's filter matches what a reader types against: ``displayTitle``, then, on a line of its own,
    /// ``title`` where the shown title does not contain it.
    ///
    /// So the words a screen adds find the volume ("Affairs in Hawaii", "Treaty of Washington"), and text that found
    /// it before still does. `frus1961-63v07-09mSupp`'s shown title puts "Microfiche Supplement" after its volume
    /// numbers, so "IX, Arms Control" is only in its manifest title; for the other 552 the shown title contains
    /// ``title`` whole and is the text itself. A filter field takes one line, so typed text never runs across the
    /// line break from one title into the other.
    public var titleMatchText: String {
        let shown = displayTitle
        return shown.contains(title) ? shown : shown + "\n" + title
    }
}

/// Publication status of a FRUS volume.
public enum VolumeStatus: String, Codable, Sendable {
    case published
    case partiallyPublished
    case planned
}

/// The date range of documents within a FRUS volume.
///
/// Both values are ISO 8601 strings. Either may be `nil` for volumes where the TEI
/// header does not contain date-range information.
public struct DateRange: Codable, Sendable, Equatable {
    public let earliest: String?
    public let latest: String?

    /// Memberwise, spelled out because `public` suppresses the synthesized one; public because a
    /// search's date filter (`SearchParameters.dateRange`) is one, and FRUS Explorer Light builds
    /// its searches from outside the kit (FRUSCoreKit, part 2).
    public init(earliest: String?, latest: String?) {
        self.earliest = earliest
        self.latest = latest
    }
}

// MARK: - A Day's Two Conversions (#2013, #2033)

/// A `yyyy-MM-dd` day and the date a date picker in a zone holds for it.
///
/// A day string names a calendar day, with no zone; the date a picker holds is a moment in the picker's zone, which is
/// the device's. Search's date filter on iPhone, iPad and the Mac converts between the two through this pair
/// (`SearchViewModel.filterDay(of:in:)`, `filterDate(ofDay:in:)`, which L57 wrote for #2013 and L62 moved here), and so
/// does the word cloud's date range (`WordCloudScope.isoDay(from:in:)`, `day(fromISO:in:)`).
extension DateRange {

    /// The `yyyy-MM-dd` day `date` falls on in `timeZone`: the day a date picker in that zone shows it on.
    ///
    /// - Parameters:
    ///   - date: A moment.
    ///   - timeZone: The zone to read its day in.
    /// - Returns: The day, as `yyyy-MM-dd`.
    public static func day(of date: Date, in timeZone: TimeZone) -> String {
        let day = dayCalendar(in: timeZone).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0)
    }

    /// The first moment of the day `day` names in `timeZone`, or `nil` when `day` is not a `yyyy-MM-dd` day there.
    ///
    /// The date a date picker in that zone shows `day` for. It is the day's noon taken back to the day's start, not a
    /// formatter's reading: where a change of clocks skips a day's midnight, the day starts at the first moment it has,
    /// where a strict `DateFormatter` reads no date at all (#2033). From 1861 to 2000 there are 27 such days in São
    /// Paulo, 42 in Havana and 4 in Tokyo, by L57's measurement on iOS 27.0's Foundation and L62's on macOS 27.2's. Most
    /// begin at 01:00, and a few minutes past midnight where a zone left a local mean time (São Paulo's 1 January 1914
    /// at 00:06:28). A noon that a change of clocks skips is read forward within its day (Havana's 19 July 1925), so
    /// that day still starts at its midnight; a day the clocks skip whole is no day (Samoa's 30 December 2011).
    ///
    /// - Parameters:
    ///   - day: A day, as `yyyy-MM-dd`.
    ///   - timeZone: The zone the day is in.
    /// - Returns: The day's first moment, or `nil` for a string that names no day there (`1962-02-30`, `1962-10-1`).
    public static func firstMoment(ofDay day: String, in timeZone: TimeZone) -> Date? {
        let fields = day.split(separator: "-", omittingEmptySubsequences: false)
        guard fields.count == 3, fields[0].count == 4, fields[1].count == 2, fields[2].count == 2,
              fields.allSatisfy({ field in field.allSatisfy { ("0"..."9").contains($0) } }),
              let year = Int(fields[0]), let month = Int(fields[1]), let dayOfMonth = Int(fields[2]) else { return nil }
        let calendar = dayCalendar(in: timeZone)
        guard let noon = calendar.date(from: DateComponents(year: year, month: month, day: dayOfMonth, hour: 12)) else {
            return nil
        }
        let start = calendar.startOfDay(for: noon)
        let named = calendar.dateComponents([.year, .month, .day], from: start)
        guard named.year == year, named.month == month, named.day == dayOfMonth else { return nil }
        return start
    }

    /// The month and year a volume's date range names `day` by in `timeZone`, in `locale`'s words ("Jan 1914"), or
    /// `nil` when `day` is not a `yyyy-MM-dd` day there (#2046). The indexing summary card and the Mac's Corpus Browser
    /// print a volume's range through it, in the device's zone and words.
    ///
    /// The day is read as its first moment there (``firstMoment(ofDay:in:)``), not by a strict formatter, which reads a
    /// day whose midnight a change of clocks skips as no date: the two labels then printed the day's string,
    /// `1914-01-01`, where they print *Jan 1914* on any other day.
    ///
    /// - Parameters:
    ///   - day: A day, as `yyyy-MM-dd`.
    ///   - timeZone: The zone the day is in.
    ///   - locale: The locale whose words name the month.
    /// - Returns: The month and year, or `nil`.
    public static func monthLabel(ofDay day: String, in timeZone: TimeZone, locale: Locale) -> String? {
        guard let date = firstMoment(ofDay: day, in: timeZone) else { return nil }
        let out = DateFormatter()
        out.locale = locale
        out.timeZone = timeZone
        out.dateFormat = "MMM yyyy"
        return out.string(from: date)
    }

    /// A Gregorian calendar in `timeZone`: the calendar a day's two conversions count in.
    private static func dayCalendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
