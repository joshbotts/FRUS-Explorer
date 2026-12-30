// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - NewChapterNotice

/// What the app says of the chapters the Office of the Historian has added to a volume that comes out in parts, from each one's own
/// day (row L211, the owner's answer 994): the note in Browse (`WhatsNewRow`), and the line on the volume's page (`NewVolumeLine`).
///
/// A sentence is made of a phrase that names the chapters (``named(_:)``) and the sentence around it. `NewChapterNoticeTests` reads each
/// whole, with real chapters.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
enum NewChapterNotice {

    /// The identifier the device records once the reader is done with the news of a chapter.
    ///
    /// - Parameters:
    ///   - chapter: The chapter's identifier.
    ///   - volumeId: Its volume.
    /// - Returns: The identifier, which no version's note and no volume's has.
    static func id(for chapter: String, of volumeId: String) -> String { NewVolumeNotice.id(for: volumeId) + "-" + chapter }

    // MARK: The chapters

    /// The chapters in a phrase: "the Argentina chapter", or "the Argentina and Brazil chapters". Where the app doesn't know every
    /// one's title, "another chapter", or "more chapters": the three volumes that came out in parts when this was written have
    /// theirs in the bundled list, and one published since the app was made has none.
    ///
    /// - Parameters:
    ///   - chapters: The chapters, at least one.
    ///   - locale: The locale the list is written in.
    /// - Returns: The phrase, for the middle of a sentence.
    static func named(_ chapters: [VolumeChapter], locale: Locale = .autoupdatingCurrent) -> String {
        let titles = chapters.compactMap(\.title), isOne = chapters.count == 1
        guard titles.count == chapters.count else {
            return isOne ? String(localized: "browser.newChapter.unnamed.one", defaultValue: "another chapter")
                         : String(localized: "browser.newChapter.unnamed.several", defaultValue: "more chapters")
        }
        let names = titles.formatted(.list(type: .and).locale(locale))
        return String(format: isOne ? String(localized: "browser.newChapter.named.one %@", defaultValue: "the %@ chapter")
                                    : String(localized: "browser.newChapter.named.several %@", defaultValue: "the %@ chapters"), names)
    }

    /// The day the chapters came out, where they came out on one and the file gives it.
    private static func day(_ chapters: [VolumeChapter], locale: Locale) -> String? {
        let days = Set(chapters.map(\.day))
        return days.count == 1 ? days.first.flatMap { $0?.dayText(locale: locale) } : nil
    }

    // MARK: The note in Browse

    /// What the note says: which chapters the Office has published and when, then what the copy on this device needs, in the words
    /// of a version's own note of a chapter (`WhatsNewCopy.needs(_:isOne:)`). The two are joined by a space, and each stands alone.
    ///
    /// Chapters of different days are told together, for a reader who hasn't opened the app in between, without the days.
    ///
    /// - Parameters:
    ///   - chapters: The chapters, at least one.
    ///   - volume: Their volume, which goes by its title without the series' name, as a new volume does.
    ///   - copy: How the volume's copy on this device stands to the chapters (`VolumeChapterState.copy(for:)`).
    ///   - locale: The locale the day is written in.
    /// - Returns: The sentences.
    static func sentence(for chapters: [VolumeChapter], of volume: VolumeManifestEntry, copy: VolumeCopyState,
                         locale: Locale = .autoupdatingCurrent) -> String {
        let title = VolumeBarTitle.drawnTitle(for: volume.displayTitle), named = named(chapters, locale: locale)
        let published = if let day = day(chapters, locale: locale) {
            String(format: String(localized: "browser.newChapter.published %@ %@ %@",
                                  defaultValue: "The Office of the Historian published %1$@ of “%2$@” on %3$@."), named, title, day)
        } else {
            SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "browser.newChapter.published.noDay %@ %@",
                defaultValue: "The Office of the Historian has published %1$@ of “%2$@”."), named, title))
        }
        return published + " " + WhatsNewCopy.needs(copy, isOne: chapters.count == 1)
    }

    // MARK: The line on the volume's page

    /// What the volume's page says while the copy on this device lacks chapters that are out, over **Update Volume**.
    ///
    /// - Parameters:
    ///   - chapters: The chapters the copy lacks, at least one.
    ///   - locale: The locale the day is written in.
    /// - Returns: The sentences.
    static func missingLine(_ chapters: [VolumeChapter], locale: Locale = .autoupdatingCurrent) -> String {
        let named = atStart(named(chapters, locale: locale))
        let cameOut = if let day = day(chapters, locale: locale) {
            String(format: String(localized: "browser.newChapter.line.missing %@ %@",
                                  defaultValue: "%1$@ came out on %2$@."), named, day)
        } else {
            String(format: String(localized: "browser.newChapter.line.missing.noDay %@",
                                  defaultValue: "%@ came out after you downloaded the volume."), named)
        }
        return cameOut + " " + WhatsNewCopy.needs(.differsFromCatalogue, isOne: chapters.count == 1)
    }

    /// What the volume's page says of chapters that came out after the app was made, until an update of the app covers them: what
    /// the reader can do now, and what waits. It is what the page of a new volume says of the volume
    /// (`NewVolumeNotice.pageLine(day:locale:)`).
    ///
    /// - Parameters:
    ///   - chapters: The chapters, at least one.
    ///   - locale: The locale the day is written in.
    /// - Returns: The sentences.
    static func pageLine(_ chapters: [VolumeChapter], locale: Locale = .autoupdatingCurrent) -> String {
        let named = atStart(named(chapters, locale: locale))
        let cameOut = if let day = day(chapters, locale: locale) {
            String(format: String(localized: "browser.newChapter.line %@ %@",
                                  defaultValue: "%1$@ came out on %2$@, after your version of the app."), named, day)
        } else {
            String(format: String(localized: "browser.newChapter.line.noDay %@",
                                  defaultValue: "%@ came out after your version of the app."), named)
        }
        let now = chapters.count == 1
            ? String(localized: "browser.newChapter.line.now.one",
                     defaultValue: "You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update.")
            : String(localized: "browser.newChapter.line.now.several",
                     defaultValue: "You can read them, search them by keyword, and cite them now. Meaning searches, Series Maps, and Subjects will include them after an app update.")
        return cameOut + " " + now
    }

    /// A phrase as a sentence begins with it.
    private static func atStart(_ phrase: String) -> String { phrase.prefix(1).uppercased() + phrase.dropFirst() }
}
