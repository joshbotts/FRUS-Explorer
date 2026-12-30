// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - WhatsNewRow

/// The notice of what a new version brings, beside *Continue reading* (L133, decisions 848 and 849): at the top of
/// Browse on iPhone and iPad (`CorpusView`), and in the Mac's main window while no document is open
/// (`DocumentPlaceholderView`).
///
/// It names the volume the Office of the Historian has published, or the chapters it has added to one, from the notes
/// bundled with the app (`WhatsNewNote`), and offers what the copy on this device needs (`WhatsNewOffer`). A note can
/// also name something the app does better, with the way to it (`WhatsNewFeature`, the owner's answer 613). It is a
/// row in the app, not a system notification, so it asks for no permission. It shows whether or not there is anything
/// to continue.
///
/// It goes when the reader dismisses it, with its close button or, in Browse on iPhone and iPad, a swipe, or takes
/// what it offers, and never comes back on this device (`WhatsNewLedger`). Then the next note shows, if any.
///
/// A volume that the Office has published since the app was made comes before any of them, from the Office's own day, in words of
/// its own (`NewVolumeNotice`, row L205), and so do the chapters it has added to one (`NewChapterNotice`, row L211): `SeriesNews` says
/// which of them shows.
///
/// Version history:
///   1.0 — L133 (decisions 848 and 849): the notice, with *Update*, the volume's page or *Open Search*
///   1.1 — 2026-12-29 (row L205, the owner's answer 933): a volume published since the app was made
///   1.2 — 2026-12-29 (row L211, the owner's answer 994): the chapters added to a volume since the app was made
struct WhatsNewRow: View {

    /// Opens a volume's page: Browse's on iPhone and iPad, and the Corpus Browser's on the Mac.
    let onShowVolume: (String) -> Void
    /// Opens Search, for a feature found there: the Search tab on iPhone and iPad, and the Search window on the Mac.
    let onOpenSearch: () -> Void

    @Environment(AppState.self) private var appState

    /// The notes this device is done with, as `WhatsNewLedger` keeps them. Read here so the row goes the moment its
    /// note is recorded.
    @AppStorage(WhatsNewLedger.key) private var doneStored = ""

    /// The bundled notes (`WhatsNewFile.notesToShow(environment:)`), read once.
    private static let notes = WhatsNewFile.notesToShow()

    /// Whether this run hides the notice: a UI test, or a capture (`WhatsNewSwitch`). Launch arguments don't change
    /// while the app runs, so it is read once.
    private static let isHidden = WhatsNewSwitch.isHidden()

    /// The note on show: what the row says of it and what it offers.
    private struct Shown {
        /// What the device records once the reader is done with it: one identifier, but for chapters told together.
        let ids: [String]
        /// The row's title.
        let title: String
        /// What the row says (`WhatsNewCopy`, `NewVolumeNotice`, `NewChapterNotice`).
        let sentence: String
        /// What the row offers: for the Office's notes, from the state of the volume's copy on this device.
        let offer: WhatsNewOffer
        /// The catalogue's entry for the note's volume; `nil` for a feature's note.
        let entry: VolumeManifestEntry?
    }

    /// The note to show, or `nil` while the app is booting and when there is none.
    private var shown: Shown? {
        guard !Self.isHidden, appState.isBootComplete, let downloads = appState.downloadManager else { return nil }
        let catalogue = appState.manifestStore
        let done = WhatsNewLedger.ids(in: doneStored)
        if let news = appState.seriesNews(done: done) {
            let volume = news.volume
            if let chapters = news.chapters {
                let copy = appState.chapterState(of: volume.volumeId).copy(for: chapters)
                return Shown(ids: news.ids, title: NewVolumeNotice.title,
                             sentence: NewChapterNotice.sentence(for: chapters, of: volume, copy: copy),
                             offer: .of(.documentsAdded, copy: copy), entry: volume)
            }
            return Shown(ids: news.ids, title: NewVolumeNotice.title,
                         sentence: NewVolumeNotice.sentence(for: volume, day: news.day, isHere: appState.isVolumeDownloaded(volume.volumeId)),
                         offer: .showVolume, entry: volume)
        }
        guard let note = WhatsNewRules.current(
            in: Self.notes, done: done,
            isShowable: { WhatsNewRules.isShowable($0, isListed: { catalogue.entry(forVolumeId: $0) != nil }) },
            chapters: { catalogue.entry(forVolumeId: $0)?.chapters ?? [] })
        else { return nil }
        let title = WhatsNewCopy.title(version: note.version)
        if note.kind == .feature, let feature = note.feature {
            return Shown(ids: [note.id], title: title, sentence: WhatsNewCopy.sentence(for: feature), offer: .of(feature), entry: nil)
        }
        guard let volumeId = note.volumeId, let entry = catalogue.entry(forVolumeId: volumeId) else { return nil }
        let copy = VolumeCopyState.of(fileAt: downloads.volumeURL(for: entry.volumeId), catalogueSize: entry.sizeBytes)
        let volume = ReaderCopy.volumeName(entry.volumeId, entry: entry)
        return Shown(ids: [note.id], title: title, sentence: WhatsNewCopy.sentence(for: note, volume: volume, copy: copy),
                     offer: .of(note.kind, copy: copy), entry: entry)
    }

    var body: some View {
        if let shown {
            HStack(alignment: .top, spacing: 10) {
                // A document for the Office's notes; for a feature's, where its button goes.
                Image(systemName: shown.offer == .openSearch ? "magnifyingglass" : "doc.badge.plus")
                    .foregroundStyle(.secondary)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 4) {
                    Text(shown.title)
                        .font(.subheadline.weight(.medium))
                    Text(shown.sentence)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        take(shown.offer, of: shown)
                    } label: {
                        // On an iPhone SE at the largest text size this takes two lines, which the style centers unless the text itself
                        // says otherwise.
                        Text(WhatsNewCopy.button(for: shown.offer))
                            .multilineTextAlignment(.leading)
                    }
                    .font(.footnote.weight(.semibold))
                    .buttonStyle(.borderless)
                    .padding(.top, 2)
                    .accessibilityIdentifier("browse.whatsNew.offer")
                }
                Spacer(minLength: 0)
                Button {
                    markDone(shown)
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(WhatsNewCopy.dismiss)
                .help(WhatsNewCopy.dismiss)
                .accessibilityIdentifier("browse.whatsNew.dismiss")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
            .swipeActions(edge: .trailing) {
                Button(WhatsNewCopy.dismiss, role: .destructive) { markDone(shown) }
            }
        }
    }

    /// Takes what the notice offers, and records its note as done.
    ///
    /// - Parameters:
    ///   - offer: What it offered.
    ///   - shown: The note on show.
    private func take(_ offer: WhatsNewOffer, of shown: Shown) {
        switch offer {
        case .update:
            // Keeping Current's *Update*: the copy is downloaded again and indexed, with the reader's research kept.
            if let downloads = appState.downloadManager, let entry = shown.entry {
                Task { await downloads.enqueueDownload(entry, force: true) }
            }
        case .showVolume:
            if let entry = shown.entry { onShowVolume(entry.volumeId) }
        case .openSearch:
            onOpenSearch()
        }
        markDone(shown)
    }

    /// Records `shown` as done, which takes the row away for good.
    ///
    /// - Parameter shown: The note on show.
    private func markDone(_ shown: Shown) {
        doneStored = WhatsNewLedger.adding(shown.ids, to: doneStored)
    }
}

// MARK: - WhatsNewCopy

/// The notice's words (L133). The note gives the volume and the chapters' titles; these are the sentences around them.
///
/// For the Office's notes the row joins two sentences with a space: what the Office has published, then what the
/// reader's copy needs. Each stands alone, and `WhatsNewTests` reads them joined, with real values. A feature's note
/// says one sentence of its own (`sentence(for:)`).
enum WhatsNewCopy {

    /// The row's title, which names the version that brought the note: a reader who skipped a version sees its notes
    /// after the newer version's, so "this version" would not be true of them.
    ///
    /// - Parameter version: The note's version: "1.1.1".
    /// - Returns: The title.
    static func title(version: String) -> String {
        String(localized: "browser.whatsNew.title", defaultValue: "New in FRUS Explorer \(version)")
    }

    /// The button that updates the volume.
    static var update: String {
        String(localized: "browser.whatsNew.update", defaultValue: "Update")
    }

    /// The button that opens the volume's page.
    static var showVolume: String {
        String(localized: "browser.whatsNew.showVolume", defaultValue: "View Volume")
    }

    /// The button that opens Search, for a feature found there (the owner's answer 613).
    static var openSearch: String {
        String(localized: "browser.whatsNew.openSearch", defaultValue: "Open Search")
    }

    /// The close button's name, and the swipe's.
    static var dismiss: String {
        String(localized: "browser.whatsNew.dismiss", defaultValue: "Dismiss")
    }

    /// What to do to read a new volume, after the sentence that says it's out.
    static var downloadToRead: String {
        String(localized: "browser.whatsNew.volume.download", defaultValue: "Download the volume to read it.")
    }

    /// The button for `offer`.
    ///
    /// - Parameter offer: What the row offers.
    /// - Returns: The button's title.
    static func button(for offer: WhatsNewOffer) -> String {
        switch offer {
        case .update: update
        case .showVolume: showVolume
        case .openSearch: openSearch
        }
    }

    /// What the row says of `feature`, in a sentence that stands alone (the owner's answers 613 and 900).
    ///
    /// - Parameter feature: The feature the note names.
    /// - Returns: The sentence.
    static func sentence(for feature: WhatsNewFeature) -> String {
        switch feature {
        case .longerLists:
            String(localized: "browser.whatsNew.feature.longerLists",
                   defaultValue: "A search now lists up to 15,000 results, and a working corpus can hold them all.")
        }
    }

    /// What the copy on this device needs for a reader to read new chapters: the second sentence of a note of them, a version's own or
    /// one told on the Office's day (`NewChapterNotice`, row L211).
    ///
    /// - Parameters:
    ///   - copy: How the volume's copy on this device stands: without the chapters, not here, or with them.
    ///   - isOne: Whether there is one chapter.
    /// - Returns: The sentence.
    static func needs(_ copy: VolumeCopyState, isOne: Bool) -> String {
        switch copy {
        case .differsFromCatalogue:
            isOne ? String(localized: "browser.whatsNew.chapter.update",
                           defaultValue: "Update the volume to read the chapter.")
                  : String(localized: "browser.whatsNew.chapters.update",
                           defaultValue: "Update the volume to read the chapters.")
        case .notOnDevice:
            isOne ? String(localized: "browser.whatsNew.chapter.download",
                           defaultValue: "Download the volume to read the chapter.")
                  : String(localized: "browser.whatsNew.chapters.download",
                           defaultValue: "Download the volume to read the chapters.")
        case .matchesCatalogue:
            isOne ? String(localized: "browser.whatsNew.chapter.current",
                           defaultValue: "Your copy already has the chapter.")
                  : String(localized: "browser.whatsNew.chapters.current",
                           defaultValue: "Your copy already has the chapters.")
        }
    }

    /// What the row says of `note`: what the Office has published, then what the copy on this device needs.
    ///
    /// - Parameters:
    ///   - note: The note.
    ///   - volume: The volume's name (`ReaderCopy.volumeName(_:entry:)`): "FRUS, 1981–1988, vol. XVI".
    ///   - copy: How the volume's copy on this device stands.
    /// - Returns: The sentences.
    static func sentence(for note: WhatsNewNote, volume: String, copy: VolumeCopyState) -> String {
        switch note.kind {
        case .documentsAdded:
            let chapters = note.chapters ?? []
            let names = chapters.formatted(.list(type: .and))
            let isOne = chapters.count == 1
            let published = isOne
                ? String(localized: "browser.whatsNew.chapter.published",
                         defaultValue: "The Office of the Historian has published the \(names) chapter of \(volume).")
                : String(localized: "browser.whatsNew.chapters.published",
                         defaultValue: "The Office of the Historian has published the \(names) chapters of \(volume).")
            return published + " " + needs(copy, isOne: isOne)
        case .volumeAdded:
            let published = String(localized: "browser.whatsNew.volume.published",
                                   defaultValue: "The Office of the Historian has published \(volume).")
            guard copy == .notOnDevice else { return published }
            return published + " " + downloadToRead
        case .feature:
            // A feature's note names no volume: the row says its own sentence, as `sentence(for:)` gives it.
            return note.feature.map { sentence(for: $0) } ?? ""
        }
    }
}
