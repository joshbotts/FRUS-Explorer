// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import OSLog

// MARK: - FailureWords

/// What the app says when something fails, and what it writes in the log (row L198, issue 2403; the owner's answer 977).
///
/// **The rule, for every screen.** An error of the app's own (`ReadableError`) keeps its sentence. For any other, the
/// caller gives one, which says what failed and what to do. Where two causes need two answers it reads `FailureCause`:
/// "Check your connection" is wrong over a full disk. The system's own sentence is never shown: it says "The operation
/// couldn’t be completed. (NSSQLiteErrorDomain error 13.)", or gives a file's name where it means the folder's.
///
/// **The log gets the error's domain and code,** through `note(_:_:)`, and never its text, which can hold the name of a
/// file or a record.
///
/// `SystemErrorTextTests` fails on the next place that reads an error's own text, and lists the few that may.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
enum FailureWords {

    /// The log's own category. In Console: subsystem `bottsywattsy.FRUS-Explorer`, category *Failures*.
    private static let log = Logger(subsystem: "bottsywattsy.FRUS-Explorer", category: "Failures")

    /// Writes in the log that `what` failed, with the error's domain and code.
    ///
    /// - Parameters:
    ///   - error: What stopped it.
    ///   - what: What the app was doing: a literal, so that nothing of the reader's can stand in it.
    ///   - step: Which step of it, by the app's own name for the step, and never by anything of the reader's.
    static func note(_ error: any Error, _ what: StaticString, during step: String? = nil) {
        let doing = [String(describing: what), step].compactMap { $0 }.joined(separator: ", ")
        log.error("\(doing, privacy: .public) failed: \(FailureCause.trace(of: error), privacy: .public)")
    }

    /// The sentence a reader is shown for `error`: the app's own where it has one, and else the one given here. Either
    /// way the failure goes in the log.
    ///
    /// - Parameters:
    ///   - error: What stopped it.
    ///   - what: What the app was doing, for the log.
    ///   - sentence: What failed and what to do, for the cause read from the error.
    static func sentence(for error: any Error, _ what: StaticString,
                         otherwise sentence: (FailureCause) -> String) -> String {
        note(error, what)
        if let said = (error as? any ReadableError)?.errorDescription, !said.isEmpty { return said }
        return sentence(FailureCause(error))
    }

    // MARK: A file the reader chose

    /// A file that couldn't be opened: one that has gone, one that iCloud hasn't brought down yet, or one the app may not
    /// read.
    static var fileNotOpened: String {
        String(localized: "failure.file.open",
               defaultValue: "The app couldn’t open this file. Make sure it’s still there. If it’s in iCloud, download it first.")
    }

    // MARK: The search index (the owner's answers 973 and 978)

    /// A search that the index couldn't answer.
    static var indexNotSearched: String {
        String(localized: "failure.index.search",
               defaultValue: "The app couldn’t search this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")
    }

    /// A citation that couldn't be looked for in the index.
    static var citationNotLookedFor: String {
        String(localized: "failure.index.citation",
               defaultValue: "The app couldn’t look for this citation in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")
    }

    /// The source notes that say what cites an archival collection, which couldn't be read.
    static var sourceNotesNotRead: String {
        String(localized: "failure.index.sourceNotes",
               defaultValue: "The app couldn’t read the source notes in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")
    }

    /// A volume's documents, in a list to choose from, which couldn't be read.
    static var volumeDocumentsNotRead: String {
        String(localized: "failure.index.volumeDocuments",
               defaultValue: "The app couldn’t read this volume’s documents from this device’s index. Try again in a moment, or index the volume again if this keeps happening.")
    }

    // MARK: Spotlight

    /// Spotlight wouldn't take the documents, or the app couldn't read them to hand over.
    static func spotlightNotRebuilt(_ error: any Error) -> String {
        sentence(for: error, "Rebuilding the Spotlight index") { _ in
            String(localized: "settings.hub.spotlight.failed.detail",
                   defaultValue: "The app couldn’t give Spotlight your documents. Try again in a moment. Searches in the app work as before.")
        }
    }

    // MARK: A volume that can't be indexed

    /// Why a volume couldn't be indexed, where the reader asked for it. A view draws it, so the log's line is written where
    /// the pass failed, and not here.
    static func volumeNotIndexed(_ error: any Error) -> String {
        if let said = (error as? any ReadableError)?.errorDescription { return said }
        // The index's own word for a file that has gone.
        if case IndexingError.volumeNotFound = error { return volumeFileNotOpened }
        return FailureCause(error) == .noSpace
            ? String(localized: "failure.index.volume.noSpace",
                     defaultValue: "The app couldn’t index this volume, because there isn’t enough space on this device. Free up some space, then try again.")
            : String(localized: "failure.index.volume.other",
                     defaultValue: "The app couldn’t index this volume. Try again. If it keeps failing, choose Rebuild From Scratch in Settings → Volumes & Storage.")
    }

    /// A volume's file that isn't there or can't be opened: the parser's own sentence for it.
    static var volumeFileNotOpened: String {
        FRUSParserError.fileUnreadable(URL(fileURLWithPath: "/")).errorDescription ?? ""
    }
}

// MARK: - The graphs

extension CrossReferenceError {

    /// What a graph says of `error`: the store's own sentence, which stands for anything else too, since a graph reads
    /// nothing but the cross-references.
    static func sentence(for error: any Error, _ what: StaticString) -> String {
        FailureWords.sentence(for: error, what) { _ in CrossReferenceError.queryFailed(message: "").errorDescription ?? "" }
    }
}
