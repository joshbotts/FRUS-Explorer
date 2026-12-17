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
/// bundled with the app (`WhatsNewNote`), and offers what the copy on this device needs (`WhatsNewOffer`). It is a row
/// in the app, not a system notification, so it asks for no permission. It shows whether or not there is anything to
/// continue.
///
/// It goes when the reader dismisses it, with its close button or, in Browse on iPhone and iPad, a swipe, or takes
/// what it offers, and it never comes back (`WhatsNewLedger`). Then the next note shows, if there is one.
///
/// Version history:
///   1.0 — L133 (decisions 848 and 849): the notice, with *Update* or the volume's page
struct WhatsNewRow: View {

    /// Opens a volume's page: Browse's on iPhone and iPad, and the Corpus Browser's on the Mac.
    let onShowVolume: (String) -> Void

    @Environment(AppState.self) private var appState

    /// The notes this device is done with, as `WhatsNewLedger` keeps them. Read here so the row goes the moment its
    /// note is recorded.
    @AppStorage(WhatsNewLedger.key) private var doneStored = ""

    /// The bundled notes (`WhatsNewFile.notesToShow(environment:)`), read once.
    private static let notes = WhatsNewFile.notesToShow()

    /// Whether this run hides the notice: a UI test, or a capture (`WhatsNewSwitch`). Launch arguments don't change
    /// while the app runs, so it is read once.
    private static let isHidden = WhatsNewSwitch.isHidden()

    /// The note on show, with the volume's catalogue entry and the state of its copy on this device.
    private struct Shown {
        /// The note.
        let note: WhatsNewNote
        /// The catalogue's entry for its volume.
        let entry: VolumeManifestEntry
        /// How the volume's copy on this device stands against the catalogue's file.
        let copy: VolumeCopyState
    }

    /// The note to show, or `nil` while the app is booting and when there is none.
    private var shown: Shown? {
        guard !Self.isHidden, appState.isBootComplete, let downloads = appState.downloadManager else { return nil }
        let catalogue = appState.manifestStore
        guard let note = WhatsNewRules.current(in: Self.notes, done: WhatsNewLedger.ids(in: doneStored),
                                               isShowable: { catalogue.entry(forVolumeId: $0.volumeId) != nil }),
              let entry = catalogue.entry(forVolumeId: note.volumeId) else { return nil }
        let copy = VolumeCopyState.of(fileAt: downloads.volumeURL(for: entry.volumeId), catalogueSize: entry.sizeBytes)
        return Shown(note: note, entry: entry, copy: copy)
    }

    var body: some View {
        if let shown {
            let offer = WhatsNewOffer.of(shown.note.kind, copy: shown.copy)
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "doc.badge.plus")
                    .foregroundStyle(.secondary)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 4) {
                    Text(WhatsNewCopy.title(version: shown.note.version))
                        .font(.subheadline.weight(.medium))
                    Text(WhatsNewCopy.sentence(
                        for: shown.note,
                        volume: ReaderCopy.volumeName(shown.entry.volumeId, entry: shown.entry),
                        copy: shown.copy))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(offer == .update ? WhatsNewCopy.update : WhatsNewCopy.showVolume) {
                        take(offer, of: shown)
                    }
                    .font(.footnote.weight(.semibold))
                    .buttonStyle(.borderless)
                    .padding(.top, 2)
                    .accessibilityIdentifier("browse.whatsNew.offer")
                }
                Spacer(minLength: 0)
                Button {
                    markDone(shown.note)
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
                Button(WhatsNewCopy.dismiss, role: .destructive) { markDone(shown.note) }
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
            if let downloads = appState.downloadManager {
                let entry = shown.entry
                Task { await downloads.enqueueDownload(entry, force: true) }
            }
        case .showVolume:
            onShowVolume(shown.entry.volumeId)
        }
        markDone(shown.note)
    }

    /// Records `note` as done, which takes the row away for good.
    ///
    /// - Parameter note: The note.
    private func markDone(_ note: WhatsNewNote) {
        doneStored = WhatsNewLedger.adding([note.id], to: doneStored)
    }
}

// MARK: - WhatsNewPlacement (TEMPORARY)

/// TEMPORARY (L133), removed with the owner's answer on where the notice goes: `-L133NoticeAbove YES` puts it above
/// Continue reading instead of below, so that both places can be pictured from one build.
enum WhatsNewPlacement {
    /// Whether the notice goes above Continue reading.
    static let isAbove = UserDefaults.standard.bool(forKey: "L133NoticeAbove")
}

// MARK: - WhatsNewCopy

/// The notice's words (L133). The note gives the volume and the chapters' titles; these are the sentences around them.
///
/// The row joins two sentences with a space: what the Office has published, then what the reader's copy needs.
/// Each stands alone, and `WhatsNewTests` reads them joined, with real values.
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

    /// The close button's name, and the swipe's.
    static var dismiss: String {
        String(localized: "browser.whatsNew.dismiss", defaultValue: "Dismiss")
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
            let needs: String
            switch copy {
            case .differsFromCatalogue:
                needs = isOne
                    ? String(localized: "browser.whatsNew.chapter.update",
                             defaultValue: "Update the volume to read the chapter.")
                    : String(localized: "browser.whatsNew.chapters.update",
                             defaultValue: "Update the volume to read the chapters.")
            case .notOnDevice:
                needs = isOne
                    ? String(localized: "browser.whatsNew.chapter.download",
                             defaultValue: "Download the volume to read the chapter.")
                    : String(localized: "browser.whatsNew.chapters.download",
                             defaultValue: "Download the volume to read the chapters.")
            case .matchesCatalogue:
                needs = isOne
                    ? String(localized: "browser.whatsNew.chapter.current",
                             defaultValue: "Your copy already has the chapter.")
                    : String(localized: "browser.whatsNew.chapters.current",
                             defaultValue: "Your copy already has the chapters.")
            }
            return published + " " + needs
        case .volumeAdded:
            let published = String(localized: "browser.whatsNew.volume.published",
                                   defaultValue: "The Office of the Historian has published \(volume).")
            guard copy == .notOnDevice else { return published }
            return published + " " + String(localized: "browser.whatsNew.volume.download",
                                            defaultValue: "Download the volume to read it.")
        }
    }
}
