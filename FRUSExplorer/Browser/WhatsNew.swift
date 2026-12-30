// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - WhatsNewNote

/// One thing a version of the app brings, as the bundled `whats-new.json` names it (L133, decisions 848 and 849).
///
/// ## Where the notes come from
/// The notes come with the app's updates, and nothing is read from the network to know what to show (decision 849). The
/// release that takes in what the Office has published writes its notes into the file (the release runbook's step,
/// `Planning/New-Volume-Release-Plan.md`). Since row L205 a whole new volume is told of before that, from the Office's own day
/// (`NewVolumeNotice`, the owner's answer 933), and since row L211 so are the chapters added to one (`NewChapterNotice`, the
/// owner's answer 994). A reader who is done with that isn't told again by the version's note.
///
/// A note names its volume by identifier and its chapters by the titles the volume prints, or a feature of the app by
/// name (`WhatsNewFeature`, the owner's answer 613). The sentences are the app's (`WhatsNewCopy`), so they are edited
/// in EditableContent like any other.
///
/// ## Who sees a note
/// - A reader who updates the app: one note at a time, the newest version's first (`WhatsNewRules.showingOrder(_:)`),
///   so a reader who skips a version still hears what it brought. Within a version, what the Office has published
///   comes before what the app does better.
/// - Not a new reader: their first run marks every bundled note as done (`WhatsNewLedger`).
/// - 1.1 kept no record of its version, so a device that had already finished the first run counts as one that
///   updated.
///
/// Version history:
///   1.0 — L133 (decisions 848 and 849): notes of documents added to a volume, of a new volume, and of a feature
///   1.1 — 2026-12-25 (R14, the owner's answers 899 and 900): 1.1.1's own note is on the longer lists, in place of the
///         Person filter's, which build 1866 showed its testers
struct WhatsNewNote: Codable, Equatable, Identifiable, Sendable {

    /// What a note announces.
    enum Kind: String, Codable, Sendable {
        /// Chapters the Office has added to a volume it had published in part: the ones `chapters` names.
        case documentsAdded
        /// A volume the Office has published, new to the catalogue.
        case volumeAdded
        /// Something the app does better since the version: the feature `feature` names (the owner's answer 613).
        case feature
    }

    /// The note's identifier: unique in the file, and never used again, since the device records it once the reader
    /// is done with the note.
    let id: String
    /// The version of the app that brought the note: "1.1.1".
    let version: String
    /// What the note announces.
    let kind: Kind
    /// The volume the note names, as the catalogue lists it: `frus1981-88v16`; `nil` for a feature's note.
    let volumeId: String?
    /// The chapters the Office has added, by the titles the volume prints, for `Kind.documentsAdded`; `nil` for a
    /// new volume.
    let chapters: [String]?
    /// The feature a `Kind.feature` note names; `nil` for the Office's notes.
    let feature: WhatsNewFeature?
}

// MARK: - WhatsNewFeature

/// A feature of the app that a note can name (L133, the owner's answer 613). What the row says of it is the app's
/// (`WhatsNewCopy.sentence(for:)`), and so is where its button goes (`WhatsNewOffer.of(_:)`), so a note names it alone.
enum WhatsNewFeature: String, Codable, Sendable {
    /// The longer lists: since 1.1.1 a search lists up to 15,000 results on every device, and a working corpus holds as
    /// many documents (L178).
    case longerLists
}

// MARK: - WhatsNewFile

/// The bundled file of notes: its format, and its notes in the order the release runbook wrote them.
struct WhatsNewFile: Codable, Equatable, Sendable {

    /// The format the file is written in. Only 1 exists.
    let formatVersion: Int
    /// The notes, every version's, in the file's order.
    let notes: [WhatsNewNote]

    /// The file's name in the app's bundle, without its extension.
    static let resourceName = "whats-new"

    /// Decodes a file's bytes.
    ///
    /// - Parameter data: The file's contents.
    /// - Returns: The file.
    static func decode(_ data: Data) throws -> WhatsNewFile {
        try JSONDecoder().decode(WhatsNewFile.self, from: data)
    }

    /// The launch key, read in a debug build only, whose value is a whole file of notes to show in place of the
    /// bundled ones: a look on a simulator or a UI test can then show a note the bundled file doesn't hold.
    static let notesSeamKey = "FRUS_UI_TEST_WHATS_NEW_NOTES"

    /// The notes the notice shows: the bundled file's, or in a debug build the ones `notesSeamKey` passes.
    ///
    /// - Parameter environment: The process's environment.
    /// - Returns: The notes.
    static func notesToShow(environment: [String: String] = ProcessInfo.processInfo.environment) -> [WhatsNewNote] {
        #if DEBUG
        if let passed = environment[notesSeamKey] {
            do {
                return try decode(Data(passed.utf8)).notes
            } catch {
                print("[WhatsNewFile] \(notesSeamKey) could not be read: \(error)")
                return []
            }
        }
        #endif
        return bundledNotes()
    }

    /// The notes bundled with the app; none where the file is missing or can't be read, since a notice is never
    /// worth a failure.
    ///
    /// - Parameter bundle: The bundle to read it from.
    /// - Returns: The notes.
    static func bundledNotes(in bundle: Bundle = .main) -> [WhatsNewNote] {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        do {
            return try decode(data).notes
        } catch {
            #if DEBUG
            print("[WhatsNewFile] \(resourceName).json could not be read: \(error)")
            #endif
            return []
        }
    }
}

// MARK: - VolumeCopyState

/// How the copy of a volume on this device stands against the file the catalogue describes (L133).
///
/// The catalogue that ships with the app gives each volume's file size, and the copy on the device has its own. The
/// two differ when the Office has changed the volume since the reader downloaded it, which is how a copy that lacks
/// the documents the Office has added since is told apart, with nothing read from the network (decision 849). The
/// notice offers *Update* by it, and so does the reader, for a document the copy doesn't hold.
enum VolumeCopyState: Equatable, Sendable {
    /// The volume isn't on this device.
    case notOnDevice
    /// The copy on this device isn't the size of the catalogue's file: older, almost always, so updating it brings in
    /// what the Office has added since.
    case differsFromCatalogue
    /// The copy on this device is the size of the catalogue's file, or the catalogue gives no size to compare.
    case matchesCatalogue

    /// The state, from the two sizes.
    ///
    /// - Parameters:
    ///   - fileSize: The size of the copy on this device, in bytes, or `nil` where there is none.
    ///   - catalogueSize: The size the catalogue gives the volume's file, in bytes; 0 where it gives none.
    /// - Returns: The state.
    static func of(fileSize: Int?, catalogueSize: Int) -> VolumeCopyState {
        guard let fileSize else { return .notOnDevice }
        return catalogueSize > 0 && fileSize != catalogueSize ? .differsFromCatalogue : .matchesCatalogue
    }

    /// The state of the copy at `url`.
    ///
    /// - Parameters:
    ///   - url: Where the volume's copy is kept on this device (`DownloadManager.volumeURL(for:)`).
    ///   - catalogueSize: The size the catalogue gives the volume's file, in bytes.
    ///   - fileManager: The file manager to read the copy's size with.
    /// - Returns: The state.
    static func of(fileAt url: URL, catalogueSize: Int, fileManager: FileManager = .default) -> VolumeCopyState {
        let size = (try? fileManager.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.intValue
        return of(fileSize: size, catalogueSize: catalogueSize)
    }
}

// MARK: - WhatsNewOffer

/// What the notice offers for its note: for the Office's notes, from the state of the volume's copy on this device,
/// and for a feature's, the way to it (L133).
enum WhatsNewOffer: Equatable, Sendable {
    /// *Update*: the copy on this device differs from the catalogue's, so updating it brings the documents in at once.
    case update
    /// The volume's page: to download it, where it isn't on this device, and to read what's new where the copy
    /// already has it.
    case showVolume
    /// Search: the Search tab on iPhone and iPad, and the Search window on the Mac (the owner's answer 613).
    case openSearch

    /// The offer for a note whose volume's copy stands as `copy`.
    ///
    /// A new volume is offered by its page however its copy stands: a copy the reader side-loaded before the app
    /// listed the volume is theirs, and the volume's page says what it is.
    ///
    /// - Parameters:
    ///   - kind: What the note announces.
    ///   - copy: How the volume's copy on this device stands.
    /// - Returns: The offer.
    static func of(_ kind: WhatsNewNote.Kind, copy: VolumeCopyState) -> WhatsNewOffer {
        kind == .documentsAdded && copy == .differsFromCatalogue ? .update : .showVolume
    }

    /// The offer for a note of `feature`: the way to it.
    ///
    /// - Parameter feature: The feature the note names.
    /// - Returns: The offer.
    static func of(_ feature: WhatsNewFeature) -> WhatsNewOffer {
        switch feature {
        case .longerLists: .openSearch
        }
    }
}

// MARK: - WhatsNewRules

/// Which note the notice shows (L133). Pure, so `WhatsNewTests` reads every case without a view.
enum WhatsNewRules {

    /// A version's numbers: "1.1.1" is `[1, 1, 1]`. A part that isn't a number counts as 0.
    ///
    /// - Parameter version: The version as the app writes it.
    /// - Returns: Its numbers.
    static func components(_ version: String) -> [Int] {
        version.split(separator: ".").map { Int($0) ?? 0 }
    }

    /// Whether `version` is later than `other`, number by number: "1.1.10" is later than "1.1.9", and "1.1.1" later
    /// than "1.1".
    ///
    /// - Parameters:
    ///   - version: One version.
    ///   - other: The version to compare it with.
    /// - Returns: Whether `version` is the later.
    static func isLater(_ version: String, than other: String) -> Bool {
        let a = components(version), b = components(other)
        for index in 0..<max(a.count, b.count) {
            let x = index < a.count ? a[index] : 0
            let y = index < b.count ? b[index] : 0
            if x != y { return x > y }
        }
        return false
    }

    /// The notes in the order the notice shows them: the newest version's first, and within a version the Office's
    /// before the app's features, each in the file's order. The owner's answer 613 put the Office's note first, so
    /// the order doesn't rest on where the release runbook writes a note in the file.
    ///
    /// - Parameter notes: The file's notes, in its order.
    /// - Returns: The same notes, in showing order.
    static func showingOrder(_ notes: [WhatsNewNote]) -> [WhatsNewNote] {
        notes.enumerated().sorted { lhs, rhs in
            if isLater(lhs.element.version, than: rhs.element.version) { return true }
            if isLater(rhs.element.version, than: lhs.element.version) { return false }
            let lhsIsFeature = lhs.element.kind == .feature, rhsIsFeature = rhs.element.kind == .feature
            if lhsIsFeature != rhsIsFeature { return rhsIsFeature }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }

    /// Whether this device can show `note`: one of the Office's names a volume the catalogue lists, and a feature's
    /// names a feature, which decoding the file has checked this build knows.
    ///
    /// - Parameters:
    ///   - note: The note.
    ///   - isListed: Whether the catalogue lists a volume, by identifier.
    /// - Returns: Whether the note can show.
    static func isShowable(_ note: WhatsNewNote, isListed: (String) -> Bool) -> Bool {
        switch note.kind {
        case .documentsAdded, .volumeAdded: note.volumeId.map(isListed) ?? false
        case .feature: note.feature != nil
        }
    }

    /// Whether this device is done with `note`: the reader closed it or took it, or it tells of a new volume that the app told
    /// them of on the Office's own day (`NewVolumeNotice`, row L205), or of chapters it told them of, every one (`NewChapterNotice`,
    /// row L211).
    ///
    /// - Parameters:
    ///   - note: The note.
    ///   - done: The notes this device is done with (`WhatsNewLedger`).
    ///   - chapters: A volume's chapters, by the catalogue, whose titles the note names its own by.
    /// - Returns: Whether it's done.
    static func isDone(_ note: WhatsNewNote, done: Set<String>, chapters: (String) -> [VolumeChapter] = { _ in [] }) -> Bool {
        if done.contains(note.id) { return true }
        guard let volumeId = note.volumeId else { return false }
        switch note.kind {
        case .volumeAdded:
            return done.contains(NewVolumeNotice.id(for: volumeId))
        case .documentsAdded:
            let titles = note.chapters ?? [], listed = chapters(volumeId)
            return !titles.isEmpty && titles.allSatisfy { title in
                listed.contains { $0.title == title && done.contains(NewChapterNotice.id(for: $0.id, of: volumeId)) }
            }
        case .feature:
            return false
        }
    }

    /// The note to show now: the first in showing order that this device isn't done with and that it can show.
    ///
    /// - Parameters:
    ///   - notes: The file's notes, in its order.
    ///   - done: The notes this device is done with (`WhatsNewLedger`).
    ///   - isShowable: Whether this device can show a note (`isShowable(_:isListed:)`).
    ///   - chapters: A volume's chapters, by the catalogue (`isDone(_:done:chapters:)`).
    /// - Returns: The note, or `nil` for none.
    static func current(in notes: [WhatsNewNote], done: Set<String>, isShowable: (WhatsNewNote) -> Bool,
                        chapters: (String) -> [VolumeChapter] = { _ in [] }) -> WhatsNewNote? {
        showingOrder(notes).first { !isDone($0, done: done, chapters: chapters) && isShowable($0) }
    }
}

// MARK: - WhatsNewLedger

/// The notes this device is done with (L133): the ones the reader dismissed or took, and every note bundled when they
/// finished the first run, so a new reader is told nothing as news.
///
/// Kept in `UserDefaults` under `key`, one identifier to a line, which a view reads with `@AppStorage` so the notice
/// goes the moment its note is recorded. It is this device's own record, never synced (the owner's answer 612).
enum WhatsNewLedger {

    /// The `UserDefaults` key.
    static let key = "frus.whatsNew.done"

    /// The identifiers recorded in `stored`, the key's value.
    ///
    /// - Parameter stored: The key's value.
    /// - Returns: The identifiers.
    static func ids(in stored: String) -> Set<String> {
        Set(stored.split(whereSeparator: \.isNewline).map(String.init))
    }

    /// `stored` with `ids` added, one to a line in sorted order, so that the value changes only when an identifier is
    /// new.
    ///
    /// - Parameters:
    ///   - ids: The identifiers to add.
    ///   - stored: The key's value.
    /// - Returns: The new value.
    static func adding(_ ids: some Sequence<String>, to stored: String) -> String {
        Self.ids(in: stored).union(ids).sorted().joined(separator: "\n")
    }

    /// Records `ids` as done in `defaults`.
    ///
    /// - Parameters:
    ///   - ids: The identifiers.
    ///   - defaults: Where the record is kept.
    static func markDone(_ ids: some Sequence<String>, in defaults: UserDefaults = .standard) {
        let stored = defaults.string(forKey: key) ?? ""
        let updated = adding(ids, to: stored)
        if updated != stored { defaults.set(updated, forKey: key) }
    }

    /// Records every bundled note as done: what the first run does, so that a new reader is told nothing as news.
    ///
    /// - Parameters:
    ///   - notes: The bundled notes.
    ///   - defaults: Where the record is kept.
    static func markAllDone(_ notes: [WhatsNewNote] = WhatsNewFile.bundledNotes(),
                            in defaults: UserDefaults = .standard) {
        markDone(notes.map(\.id), in: defaults)
    }

    /// Forgets every note at the launch of a UI test that asks for it, so that a note an earlier run closed shows again. Nothing
    /// happens outside a UI test (`FRUS_UI_TEST_MODE`), or where the test doesn't ask (`FRUS_UI_TEST_FORGET_WHATS_NEW`).
    ///
    /// - Parameters:
    ///   - environment: The process's environment.
    ///   - defaults: Where the record is kept.
    static func forgetForUITest(environment: [String: String], defaults: UserDefaults = .standard) {
        guard environment["FRUS_UI_TEST_MODE"] == "1", environment["FRUS_UI_TEST_FORGET_WHATS_NEW"] == "1" else { return }
        defaults.removeObject(forKey: key)
    }
}

// MARK: - WhatsNewSwitch

/// The switch that keeps the notice out of UI tests and captures, as the tips have theirs (L133).
///
/// Every UI suite starts with the first run finished, so each would count as a device that updated, and Browse's first
/// page stands in most of the iPad captures of Browse. A UI test that means to see the notice sets
/// `FRUS_UI_TEST_SHOW_WHATS_NEW`; a capture launched by hand passes `-FRUSHideWhatsNew YES`.
enum WhatsNewSwitch {

    /// The launch argument, read from `UserDefaults`' argument domain, that hides the notice in a capture.
    static let hideKey = "FRUSHideWhatsNew"

    /// Whether the notice is hidden in this run.
    ///
    /// - Parameters:
    ///   - environment: The process's environment.
    ///   - defaults: The defaults the launch arguments are read from.
    /// - Returns: Whether it is hidden.
    static func isHidden(environment: [String: String] = ProcessInfo.processInfo.environment,
                         defaults: UserDefaults = .standard) -> Bool {
        if environment["FRUS_UI_TEST_MODE"] == "1" {
            return environment["FRUS_UI_TEST_SHOW_WHATS_NEW"] != "1"
        }
        return defaults.bool(forKey: hideKey)
    }
}
