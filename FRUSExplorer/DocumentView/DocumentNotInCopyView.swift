// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - DocumentNotInCopyView

/// What the reader shows for a document the copy of its volume on this device doesn't hold as published (L133), on
/// iPhone, iPad and the Mac: `DocumentCopyOutcome.notInYourCopy` or `.notFound`.
///
/// A document the Office of the Historian published after the reader downloaded its volume can still be reached:
/// from Series Maps, from a link someone shares or a cross-reference, and from *Continue reading* and Handoff where
/// another device's copy is newer. Until L133 the reader drew what the copy held: the Office's placeholder for a
/// document of a chapter it hadn't released, or "Failed to Load" and "Document 'd460' was not found in the volume."
/// where the copy had no trace of the document. Now it says the document came after the copy and offers *Update
/// Volume*, and draws the document when the update arrives; or it says the copy has no such document, and where to
/// look for a newer one.
///
/// Version history:
///   1.0 — L133: the reader's sentence for a document the copy doesn't have, with *Update Volume*
///   1.1 — 2026-12-29 (row L211): a document of a chapter that came out after the app was made says so too
///   1.2 — 2026-12-30 (row L210): an update that fails says why, with **Retry**, as the volume's own page does
///          (`DownloadFailureNotice`). The page had gone back to *Update Volume* without a word
///   1.3 — 2026-12-31 (row L218): the button, the update as it goes and why one failed are `ReaderVolumeDownload`'s, which
///          the Mac's *Volume Not Downloaded* draws too
struct DocumentNotInCopyView: View {

    /// The document's volume.
    let volumeId: String
    /// The document.
    let documentId: String
    /// What to say: `.notInYourCopy` or `.notFound`.
    let outcome: DocumentCopyOutcome
    /// Loads the document again: called when the volume leaves the download queue, its update arrived.
    let reload: () -> Void

    @Environment(AppState.self) private var appState

    /// Whether the volume is downloading, from the queue the download manager publishes.
    private var isUpdating: Bool { appState.downloadQueue.contains(volumeId) }

    var body: some View {
        let entry = appState.manifestStore.entry(forVolumeId: volumeId)
        let volume = ReaderCopy.volumeName(volumeId, entry: entry)
        Group {
            if outcome == .notInYourCopy, let entry {
                ContentUnavailableView {
                    Label(DocumentNotInCopyCopy.olderTitle, systemImage: "doc.badge.clock")
                } description: {
                    Text(DocumentNotInCopyCopy.olderDetail(volume: volume))
                } actions: {
                    ReaderVolumeDownload(volumeId: volumeId, title: DocumentNotInCopyCopy.update, underWay: DocumentNotInCopyCopy.updating,
                                         identifier: "document.notInCopy.updateButton") { update(entry) }
                }
            } else {
                ContentUnavailableView {
                    Label(DocumentNotInCopyCopy.notFoundTitle, systemImage: "doc.questionmark")
                } description: {
                    Text(DocumentNotInCopyCopy.notFoundDetail(volume: volume, documentId: documentId))
                }
            }
        }
        // The update has arrived (or stopped): load the document again, from the new copy. The reader may have cached
        // the old copy's placeholder for it, so the volume's cached parses go first. An update that failed has brought
        // no copy to read.
        .onChange(of: isUpdating) { wasUpdating, updating in
            guard wasUpdating, !updating, appState.downloadFailures[volumeId] == nil else { return }
            let cache = appState.documentASTCache
            Task {
                await cache.removeVolume(volumeId)
                reload()
            }
        }
    }

    /// Asks for the volume's file again, over the copy that's here.
    private func update(_ volume: VolumeManifestEntry) {
        guard let downloads = appState.downloadManager else { return }
        Task { await downloads.enqueueDownload(volume, force: true) }
    }
}

// MARK: - ReaderVolumeDownload

/// How a reader's page gets its volume's file: the button that asks for it, the download as it goes, or why the last one failed,
/// with **Retry**.
///
/// *Not in Your Copy* asks for a volume's update with it, and since row L218 the Mac's *Volume Not Downloaded* for the volume.
/// The Mac's page had kept its button up while the download ran, and said nothing when one failed. The page draws the document
/// when the file arrives (`DocumentLoadFollower`).
///
/// Version history:
///   1.0 — 2026-12-31 (row L218, the owner's answer 1100): out of `DocumentNotInCopyView`
struct ReaderVolumeDownload: View {

    /// The volume.
    let volumeId: String
    /// The button's words.
    let title: String
    /// What stands in the button's place while the file is on its way.
    let underWay: String
    /// The button's identifier.
    let identifier: String
    /// Asks for the file. The button does, and **Retry**.
    let ask: () -> Void

    @Environment(AppState.self) private var appState

    var body: some View {
        // One view, whichever of the three is in it, so that what hears a failure is there before the failure is. On a `Group` it
        // would belong to each of the three, and the notice's would begin with the failure already there, and say nothing.
        VStack {
            if appState.downloadQueue.contains(volumeId) {
                ProgressView(underWay)
            } else if let failure = appState.downloadFailures[volumeId] {
                DownloadFailureNotice(failure: failure, onRetry: ask)
                    #if os(macOS)
                    .frame(maxWidth: 320)
                    #endif
            } else {
                Button(title, action: ask)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier(identifier)
            }
        }
        // Said as it arrives, as on the volume's page: nothing else here changes that VoiceOver would hear.
        .onChange(of: appState.downloadFailures[volumeId]) { previous, failure in
            guard previous == nil, let failure else { return }
            AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()
        }
    }
}

// MARK: - DocumentLoadGate

/// Why a document's page hasn't begun to load its document, when it hasn't (iPad review F-19).
///
/// The page before F-19 inferred this at render time from "no model and no error" and showed one spinner for every
/// cause, a volume the user deleted among them, which left a RESTORED Stage-Manager window on "Opening document…"
/// forever with no message and no door out. Recording the cause is what lets the view say it, and `DocumentLoadFollower`
/// is what lets each cause heal. The iPhone's and iPad's page has kept it since F-19, and the Mac's since L173.
enum DocumentLoadGate: Equatable {
    /// Nothing blocking: loading has been kicked, or is about to be.
    case open
    /// The app is starting, and has no download manager yet. The page loads when it has started.
    case awaitingBoot
    /// The volume is not on this device: the page says so, and loads when it arrives (L173).
    case volumeMissing
}

// MARK: - DocumentLoadFollower

/// Loads a document's page when what it waits for is here, and asks the index again once the index has read the
/// document's volume, on iPhone, iPad and the Mac (L173, the owner's answer 752).
///
/// **The volume.** A document opened from a note, a bookmark, a collection or History can be in a volume that isn't on
/// this device. Until L173 its page went on saying *Volume Not Downloaded* after the volume had arrived, and the Mac's
/// turned to *Could not load document*, until the reader opened the document again: each page asked the disk once, as
/// it opened, and no view hears the disk change. This asks `AppState.isVolumeDownloaded(_:)`, which a view does hear
/// (#2230).
///
/// **The app's start.** A window that comes back with the app can be drawn before there is a download manager to ask.
/// The iPhone's and iPad's page has loaded when there was one since F-19, by an observer of its own that this took the
/// place of. The Mac's looked for two seconds and then gave up, with its spinner still turning.
///
/// **The file arrives before the index has read it.** The page draws the document from the file, and what it shows from
/// the index has no answer yet: the documents before and after this one, and the change a volume update made to it. So
/// it asks for those again when the index has the volume.
///
/// **Only a page that waits hears its volume arrive.** One that has drawn its document isn't loaded again when the
/// volume is removed or downloaded once more: it stays as it is. An update moves neither answer, and a document that
/// the older copy doesn't hold has a reload of its own (`DocumentNotInCopyView`).
///
/// Version history:
///   1.0 — L173: initial implementation
struct DocumentLoadFollower: ViewModifier {

    /// The document's volume.
    let volumeId: String
    /// What wasn't here when the page last looked, if anything wasn't.
    let gate: DocumentLoadGate
    /// Loads the document: called once, when what the page waits for is here.
    let load: () -> Void
    /// Asks the index again for what the page shows from it: called when the index has the volume.
    let readIndexAgain: () -> Void

    @Environment(AppState.self) private var appState

    /// What the page hears of its wait. It names the volume because an iPad's reader takes another document in place
    /// (#1301), and that document has its own load; and the gate, because one wait can give way to the other with both
    /// answers yes.
    private struct Wait: Equatable {
        var volumeId: String
        var gate: DocumentLoadGate
        var isHere: Bool
    }

    /// What the page hears of the index.
    private struct Index: Equatable {
        var volumeId: String
        var isRead: Bool
    }

    /// Whether what the page waits for is here.
    private var isHere: Bool {
        switch gate {
        case .open:          false
        case .awaitingBoot:  appState.isBootComplete
        case .volumeMissing: appState.isVolumeDownloaded(volumeId)
        }
    }

    /// The two are heard apart. SwiftUI runs one `onChange` twice in a frame at most, here for the volume's arrival and for
    /// the page's load. The index's answer, which for a small volume comes in the same frame, was the third, and was lost.
    func body(content: Content) -> some View {
        content
            .onChange(of: Wait(volumeId: volumeId, gate: gate, isHere: isHere)) { old, new in
                guard new.volumeId == old.volumeId else { return }
                if new.isHere, !old.isHere || new.gate != old.gate { load() }
            }
            .onChange(of: Index(volumeId: volumeId, isRead: appState.isVolumeIndexed(volumeId))) { old, new in
                if new.volumeId == old.volumeId, new.isRead { readIndexAgain() }
            }
    }
}

// MARK: - DocumentInCopy

/// How a document stands in the copy of its volume on this device, read from the copy's file (L133).
///
/// Since September 2026 the Office's files reserve the numbers of a chapter it hasn't released: each of its documents
/// is a `<div type="document-pending">` with its number, a heading ("Document 1") and the Office's notice ("This
/// document will be published once its chapter has been cleared for publication."). When the Office releases the
/// chapter, the same identifiers become documents. So a copy downloaded before then holds each of the chapter's
/// documents as a placeholder, which the parser reads as a division with no printed number. The Office's files before
/// September 2026 held such a chapter's heading alone, and a copy from then has no trace of its documents: v16's held
/// Venezuela so until the Office released it, with three other chapters, in September 2026.
enum DocumentInCopy: Equatable, Sendable {
    /// The copy holds the document: any element with its identifier but a placeholder.
    case published
    /// The copy holds only the Office's placeholder for it.
    case pending
    /// The copy has no element with its identifier.
    case absent

    /// How `documentId` stands in a volume's file.
    ///
    /// - Parameters:
    ///   - documentId: The document's identifier: "d460".
    ///   - data: The file's bytes.
    /// - Returns: How it stands.
    static func probe(documentId: String, in data: Data) -> DocumentInCopy {
        guard let hit = data.range(of: Data("xml:id=\"\(documentId)\"".utf8)) else { return .absent }
        // The tag that carries the identifier: from the `<` before it to the `>` after it.
        let open = data[..<hit.lowerBound].lastIndex(of: UInt8(ascii: "<")) ?? data.startIndex
        let close = data[hit.upperBound...].firstIndex(of: UInt8(ascii: ">")) ?? data.endIndex
        let tag = String(decoding: data[open..<close], as: UTF8.self)
        return tag.contains("type=\"document-pending\"") ? .pending : .published
    }

    /// How `documentId` stands in the volume's file at `url`; `.absent` where the file can't be read.
    ///
    /// - Parameters:
    ///   - documentId: The document's identifier.
    ///   - url: The copy's file.
    /// - Returns: How it stands.
    static func probe(documentId: String, fileAt url: URL) -> DocumentInCopy {
        guard let data = try? Data(contentsOf: url, options: .alwaysMapped) else { return .absent }
        return probe(documentId: documentId, in: data)
    }

    /// The chapter still to come that holds `documentId`'s placeholder in a volume's file (row L211).
    ///
    /// Chapters stand one after another, and each holds its documents, so the chapter that opens last before the placeholder is
    /// its own.
    ///
    /// - Parameters:
    ///   - documentId: The document's identifier: "d31".
    ///   - data: The file's bytes.
    /// - Returns: The chapter's identifier, "ch2", or `nil` where the copy holds the document, has no trace of it, or holds its
    ///   placeholder outside a chapter that is still to come.
    static func chapterToCome(holding documentId: String, in data: Data) -> String? {
        guard probe(documentId: documentId, in: data) == .pending, let hit = data.range(of: Data("xml:id=\"\(documentId)\"".utf8)),
              let type = data.range(of: Data(" type=\"chapter".utf8), options: .backwards, in: data.startIndex..<hit.lowerBound),
              let open = data[..<type.lowerBound].lastIndex(of: UInt8(ascii: "<")),
              let close = data[type.upperBound...].firstIndex(of: UInt8(ascii: ">")) else { return nil }
        let tag = String(decoding: data[open..<close], as: UTF8.self)
        guard tag.contains(" type=\"chapter-pending\""), let id = tag.range(of: "xml:id=\"")?.upperBound else { return nil }
        return String(tag[id...].prefix { $0 != "\"" })
    }

    /// ``chapterToCome(holding:in:)`` for the volume's file at `url`; `nil` where the file can't be read.
    static func chapterToCome(holding documentId: String, inFileAt url: URL) -> String? {
        (try? Data(contentsOf: url, options: .alwaysMapped)).flatMap { chapterToCome(holding: documentId, in: $0) }
    }
}

// MARK: - DocumentCopyOutcome

/// What the reader shows for a document, from how it stands in the copy on this device, how the copy stands against
/// the catalogue's file, and whether the app's own index of the catalogue's files lists it (L133).
enum DocumentCopyOutcome: Equatable, Sendable {
    /// *Not in Your Copy*, with *Update Volume*: the Office published the document after the copy was downloaded.
    case notInYourCopy
    /// *Document Not Found*: the copy has no such document, and nothing the app ships says a newer copy has it.
    case notFound
    /// The reader goes on as it would: it draws what the copy holds, or says the volume isn't on this device.
    case readAsUsual

    /// The outcome.
    ///
    /// *Update* is offered only where all three agree: the copy lacks the document or holds its placeholder, the copy
    /// isn't the catalogue's file, and the catalogue's file has the document. A placeholder in a copy that differs for
    /// another reason, such as a chapter published since that this document isn't in, is still the Office's word.
    ///
    /// - Parameters:
    ///   - inCopy: How the document stands in the copy.
    ///   - copy: How the copy stands against the catalogue's file.
    ///   - catalogueListsDocument: Whether the app's index of the catalogue's files lists the document.
    /// - Returns: The outcome.
    static func of(_ inCopy: DocumentInCopy, copy: VolumeCopyState, catalogueListsDocument: Bool) -> DocumentCopyOutcome {
        guard copy != .notOnDevice, inCopy != .published else { return .readAsUsual }
        if copy == .differsFromCatalogue && catalogueListsDocument { return .notInYourCopy }
        return inCopy == .absent ? .notFound : .readAsUsual
    }
}

// MARK: - DocumentCopyCheck

/// Works out the `DocumentCopyOutcome` of a document the reader opens (L133), with nothing read from the network
/// (decision 849).
@MainActor
enum DocumentCopyCheck {

    /// Whether the app's bundled index of the catalogue's files lists `documentId` in `volumeId`: the search-by-meaning
    /// index (`BundledSemanticVectors`), which holds every document of each catalogue file, and none of a chapter the
    /// Office hasn't released. `false` where the index isn't in the app.
    ///
    /// - Parameters:
    ///   - documentId: The document.
    ///   - volumeId: Its volume.
    /// - Returns: Whether it is listed.
    static func catalogueLists(_ documentId: String, inVolume volumeId: String) async -> Bool {
        await BundledSemanticVectors.prepare()
        return BundledSemanticVectors.index?.documentIDs(forVolume: volumeId)?.contains(documentId) ?? false
    }

    /// The outcome for a document of the copy at `fileURL`.
    ///
    /// The copy's size comes first, as it costs one look at the file's attributes: a copy that is the catalogue's file
    /// can't lack what that file publishes. The file itself is read only where the index lists the document.
    ///
    /// Before that, the chapters the copy lacks, for the volumes that come out in parts (row L211). The Office can have published
    /// one after the app was made. Neither the catalogue's size nor the index has it then, and the copy's placeholder would go on
    /// saying that the document will be published.
    ///
    /// - Parameters:
    ///   - documentId: The document.
    ///   - volumeId: Its volume.
    ///   - inCopy: How it stands in the copy, where the caller knows: `.absent` when the parse found no element with
    ///     its identifier. `nil` to read the file where that is needed.
    ///   - catalogueSize: The size the catalogue gives the volume's file, or `nil` where it doesn't list the volume.
    ///   - fileURL: The copy's file.
    ///   - chaptersMissing: The chapters that are out and that the copy lacks, by their identifiers (`VolumeChapterState.missing`).
    /// - Returns: The outcome.
    static func outcome(documentId: String, volumeId: String, inCopy: DocumentInCopy?, catalogueSize: Int?,
                        fileURL: URL, chaptersMissing: Set<String> = []) async -> DocumentCopyOutcome {
        if !chaptersMissing.isEmpty, inCopy == nil || inCopy == .pending {
            let chapter = await Task.detached(priority: .userInitiated) {
                DocumentInCopy.chapterToCome(holding: documentId, inFileAt: fileURL)
            }.value
            if let chapter, chaptersMissing.contains(chapter) { return .notInYourCopy }
        }
        let copy = catalogueSize.map { VolumeCopyState.of(fileAt: fileURL, catalogueSize: $0) } ?? .matchesCatalogue
        guard copy == .differsFromCatalogue, await catalogueLists(documentId, inVolume: volumeId) else {
            return DocumentCopyOutcome.of(inCopy ?? .published, copy: copy, catalogueListsDocument: false)
        }
        let standing: DocumentInCopy
        if let inCopy {
            standing = inCopy
        } else {
            standing = await Task.detached(priority: .userInitiated) {
                DocumentInCopy.probe(documentId: documentId, fileAt: fileURL)
            }.value
        }
        return DocumentCopyOutcome.of(standing, copy: copy, catalogueListsDocument: true)
    }
}

// MARK: - DocumentNotInCopyCopy

/// The reader's words for a document the copy of its volume doesn't hold (L133).
enum DocumentNotInCopyCopy {

    /// The title where the copy differs from the catalogue's file.
    static var olderTitle: String {
        String(localized: "document.notInCopy.title", defaultValue: "Not in Your Copy")
    }

    /// What the reader says where the copy differs from the catalogue's file.
    ///
    /// - Parameter volume: The volume's name (`ReaderCopy.volumeName(_:entry:)`).
    /// - Returns: The sentences.
    static func olderDetail(volume: String) -> String {
        String(localized: "document.notInCopy.detail",
               defaultValue: "The Office of the Historian published this document after you downloaded \(volume). Update the volume to read the document.")
    }

    /// The button that updates the volume.
    static var update: String {
        String(localized: "document.notInCopy.update", defaultValue: "Update Volume")
    }

    /// What the reader shows while the update runs.
    static var updating: String {
        String(localized: "document.notInCopy.updating", defaultValue: "Updating the volume…")
    }

    /// The title where the copy is the catalogue's file, or the catalogue doesn't list the volume.
    static var notFoundTitle: String {
        String(localized: "document.notFound.title", defaultValue: "Document Not Found")
    }

    /// What the reader says where the copy is the catalogue's file, or the catalogue doesn't list the volume.
    ///
    /// - Parameters:
    ///   - volume: The volume's name (`ReaderCopy.volumeName(_:entry:)`).
    ///   - documentId: The document's identifier: "d460" is named "document 460", and one with no number "this
    ///     document".
    /// - Returns: The sentences.
    static func notFoundDetail(volume: String, documentId: String) -> String {
        let missing: String
        if let number = CitableDocumentNumber.fromDocumentId(documentId) {
            missing = String(localized: "document.notFound.detail.number",
                             defaultValue: "The copy of \(volume) on this device has no document \(number).")
        } else {
            missing = String(localized: "document.notFound.detail",
                             defaultValue: "The copy of \(volume) on this device doesn’t have this document.")
        }
        return missing + " " + String(localized: "document.notFound.corrections",
                                      defaultValue: "You can look for a newer copy of the volume with Check for Corrections, in Settings → Volumes & Storage.")
    }
}
