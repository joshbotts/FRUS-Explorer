// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - NewVolumeNotice

/// What the app says of a volume that the Office of the Historian has published since the app was made (row L205, the owner's
/// answer 933): the note in Browse, which stands where a version's own notes do (`WhatsNewRow`), and the line on the volume's page
/// (`NewVolumeLine`). What it says of a chapter added to a volume is `NewChapterNotice`'s (row L211).
///
/// ## Who sees the note
/// A reader whose app lists a new volume (`ManifestStore.newVolumes`), from the volume's own day: the news with the newest day
/// first (`SeriesNews`), and any of it before what the version itself brings. It goes when they close it or take it, and never comes back on
/// that device, since `WhatsNewLedger` keeps it as it keeps a version's notes. An app update that covers the volume can bring a note
/// of its own (`WhatsNewNote.Kind.volumeAdded`), and a reader who is done with this one isn't told again (`WhatsNewRules`). A new
/// reader's first run marks the volumes then listed as done.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
///   1.1 — 2026-12-29 (row L211): which news shows first is `SeriesNews`'s to say, now that a new chapter is news too
enum NewVolumeNotice {

    /// The identifier the device records once the reader is done with a volume's note.
    ///
    /// - Parameter volumeId: The volume.
    /// - Returns: The identifier, which no version's note has.
    static func id(for volumeId: String) -> String { "published-\(volumeId)" }

    // MARK: The note in Browse

    /// The note's title.
    static var title: String {
        String(localized: "browser.newVolume.title", defaultValue: "New in the series")
    }

    /// What the note says: that the Office has published the volume, or part of it, and when; then, where the volume isn't on the
    /// device, what to do to read it.
    ///
    /// The volume goes by its title without the series' name, as its page's bar draws it (`VolumeBarTitle`), since a new volume's
    /// subject is what a reader wants to know. The two sentences are joined by a space, and each stands alone.
    ///
    /// - Parameters:
    ///   - volume: The volume.
    ///   - day: The day the Office published it.
    ///   - isHere: Whether its file is on this device: the reader can have added it themselves.
    ///   - locale: The locale the day is written in.
    /// - Returns: The sentences.
    static func sentence(for volume: VolumeManifestEntry, day: PublicationDay?, isHere: Bool,
                         locale: Locale = .autoupdatingCurrent) -> String {
        let title = VolumeBarTitle.drawnTitle(for: volume.displayTitle)
        let published = if let day = day?.dayText(locale: locale) {
            volume.status == .partiallyPublished
                ? String(format: String(localized: "browser.newVolume.published.part %@ %@",
                                        defaultValue: "The Office of the Historian published part of “%1$@” on %2$@."), title, day)
                : String(format: String(localized: "browser.newVolume.published %@ %@",
                                        defaultValue: "The Office of the Historian published “%1$@” on %2$@."), title, day)
        } else {
            // An older volume, new to the Office's repository, whose file gives a year and no day.
            SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "browser.newVolume.published.noDay %@",
                defaultValue: "The Office of the Historian has published “%@”."), title))
        }
        return isHere ? published : published + " " + WhatsNewCopy.downloadToRead
    }

    // MARK: The line on the volume's page

    /// What a new volume's page says of it, until an update of the app covers the volume: what the reader can do now, and what
    /// waits.
    ///
    /// It names the three things a reader would look for first. Browse's Administrations, Archives, Annotations and Clusters, the
    /// page's own Editors’ Annotations and Top subjects, and Archival Analytics wait for the update too.
    ///
    /// - Parameters:
    ///   - day: The day the Office published it.
    ///   - locale: The locale the day is written in.
    /// - Returns: The sentences.
    static func pageLine(day: PublicationDay?, locale: Locale = .autoupdatingCurrent) -> String {
        guard let day = day?.dayText(locale: locale) else {
            return String(localized: "browser.newVolume.line.noDay",
                          defaultValue: "This volume is newer than your version of the app. You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update.")
        }
        return String(format: String(localized: "browser.newVolume.line %@",
                                     defaultValue: "This volume came out on %@, after your version of the app. You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update."), day)
    }
}

// MARK: - NewVolumeLine

/// The line on a volume's page that says what is newer than the app, under the volume's details on iPhone and iPad and under its title
/// in the Mac's Corpus Browser. It draws nothing for a volume with nothing newer, so a page can always hold it.
///
/// It says one thing at a time:
/// - while the copy on this device lacks a chapter that is out, which it is, over **Update Volume** (row L211). That holds after an
///   update of the app has brought the chapter's data too, since the app updates itself and a volume waits for the reader;
/// - then, for a volume published since the app was made, what works and what waits (``NewVolumeNotice/pageLine(day:locale:)``);
/// - or the same of the chapters added since (``NewChapterNotice/pageLine(_:locale:)``).
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
///   1.1 — 2026-12-29 (row L211): the chapters added to a volume, with *Update Volume* where the copy lacks one
struct NewVolumeLine: View {

    /// The page's volume.
    let volumeId: String

    @Environment(AppState.self) private var appState
    @Environment(\.dynamicTypeSize) private var textSize

    /// Whether `volumeId`'s page has the line.
    ///
    /// - Parameters:
    ///   - volumeId: The page's volume.
    ///   - appState: The app's state, for the catalogue and the volume's copy on this device.
    /// - Returns: `true` for a volume published since the app was made, one with a chapter that was, and one whose copy here lacks
    ///   a chapter that is out.
    @MainActor
    static func isShown(for volumeId: String, in appState: AppState) -> Bool {
        if appState.manifestStore.newVolumes.contains(where: { $0.volumeId == volumeId }) { return true }
        let chapters = appState.chapterState(of: volumeId)
        return !chapters.new.isEmpty || !chapters.missing.isEmpty
    }

    var body: some View {
        let chapters = appState.chapterState(of: volumeId)
        if !chapters.missing.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                line(NewChapterNotice.missingLine(chapters.missing))
                UpdateVolumeControl(volumeId: volumeId)
            }
        } else if appState.manifestStore.newVolumes.contains(where: { $0.volumeId == volumeId }) {
            line(NewVolumeNotice.pageLine(day: appState.manifestStore.publicationDay(ofNewVolume: volumeId)))
        } else if !chapters.new.isEmpty {
            line(NewChapterNotice.pageLine(chapters.new))
        }
    }

    /// The words with their mark, read as the words alone.
    private func line(_ words: String) -> some View {
        drawn(words)
            .font(.callout)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(words)
            .accessibilityIdentifier("volume.newVolume.line")
    }

    @ViewBuilder
    private func drawn(_ words: String) -> some View {
        #if os(macOS)
        // No `fixedSize`: the page's column doesn't scroll, and a text that may not compress blanks it (L15).
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "info.circle")
                .foregroundStyle(.tint)
            Text(words)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        #else
        if textSize.isAccessibilitySize {
            // At these sizes a list sets a label's icon inside its first line, so the icon is part of the words here (L174).
            Text("\(Image(systemName: "info.circle")) \(words)")
        } else {
            Label(words, systemImage: "info.circle")
        }
        #endif
    }
}

// MARK: - UpdateVolumeControl

/// **Update Volume** on the page of a volume whose copy lacks a chapter that is out (row L211), in the reader's words for a document
/// that the copy lacks (`DocumentNotInCopyCopy`): it gets the volume's file again and has it indexed, as Keeping Current's *Update*
/// does, with the reader's research kept. While that runs its place says so, and where it fails, why, with **Retry**
/// (`DownloadFailureNotice`).
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
private struct UpdateVolumeControl: View {

    /// The volume.
    let volumeId: String

    @Environment(AppState.self) private var appState

    var body: some View {
        if appState.downloadQueue.contains(volumeId) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text(DocumentNotInCopyCopy.updating)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        } else if let failure = appState.downloadFailures[volumeId] {
            #if os(macOS)
            // `DownloadFailureNotice`'s words and its Retry, without its text that may not compress: this column doesn't scroll (L15).
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(FRUSTheme.warningText)
                        .accessibilityHidden(true)
                    Text(DownloadFailureNotice.line(for: failure))
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
                Button(KeepingCurrentCopy.retry, action: update)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("volume.download.retry")
            }
            #else
            DownloadFailureNotice(failure: failure, onRetry: update)
            #endif
        } else {
            Button(DocumentNotInCopyCopy.update, action: update)
                #if os(macOS)
                .buttonStyle(.bordered)
                #else
                .buttonStyle(.borderedProminent)
                #endif
                .accessibilityIdentifier("volume.newChapter.update")
        }
    }

    /// Asks for the volume's file again.
    private func update() {
        guard let downloads = appState.downloadManager,
              let volume = appState.manifestStore.downloadableEntry(forVolumeId: volumeId) else { return }
        Task { await downloads.enqueueDownload(volume, force: true) }
    }
}
