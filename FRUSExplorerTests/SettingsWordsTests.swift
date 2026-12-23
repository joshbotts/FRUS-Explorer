// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - ResearchSettingsWordsTests (L174)

/// Texts of Settings → Research that depend on what the app knows (the owner's answer 811). A batch run's are
/// `BatchRunReceiptTests`', and the lists of recorded sessions `ResearchLoggingGateTests`'.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("Research's texts hold what they say (L174)")
struct ResearchSettingsWordsTests {

    /// It read "3", or "3 · 1 partly indexed", which counted a corpus with nothing indexed as well.
    @Test("The row of working corpora says what it counts, and how many aren't fully indexed")
    func corpora() {
        #expect(WorkingCorporaRow.detail(count: 1, notFullyIndexed: 0) == "1 corpus")
        #expect(WorkingCorporaRow.detail(count: 3, notFullyIndexed: 0) == "3 corpora")
        #expect(WorkingCorporaRow.detail(count: 3, notFullyIndexed: 1) == "3 corpora · 1 not fully indexed")
    }
}

// MARK: - MergeTagWordsTests (L174)

/// What the Merge Tag sheet says a merge does, whose last word is a name the reader gave.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("What merging a tag does (L174)")
struct MergeTagWordsTests {

    @Test("The period after the tag's name is inside its quotation mark, and isn't doubled",
          arguments: [("Berlin", "“Berlin.”"), ("U.S.S.R.", "“U.S.S.R.”"), ("Who lost China?", "“Who lost China?”")])
    func thePeriodIsInside(_ name: String, _ end: String) {
        #expect(MergeTagSheet.explanation(merging: name)
                == "The app switches every note, document, and saved search that uses “\(name)” to the tag you choose. Then it deletes \(end)")
    }
}

// MARK: - ClassificationQuestionTests (L174)

/// The question the Research rail asks before a classification correction, and before FRUS's classification is restored
/// (the owner's answer 800).
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("A classification correction and its undoing ask questions of their own (L174)")
struct ClassificationQuestionTests {

    @Test("Only a correction says that it can be undone, and where", arguments: [true, false])
    func undoing(hasOtherWindows: Bool) {
        let correction = ClassificationQuestion.message(restores: false, hasOtherWindows: hasOtherWindows)
        let restoring = ClassificationQuestion.message(restores: true, hasOtherWindows: hasOtherWindows)
        #expect(correction.contains("You can restore FRUS’s classification at any time, here or in Settings → Reading & Search → Search."))
        #expect(!restoring.contains("You can restore"), "it's what the reader is doing")
        #expect(correction.contains("The charts in the FRUS Research Guide won’t."), "#279: what can't follow a correction is said")
    }

    @Test("Only a device where the app can have other windows is told about them", arguments: [true, false])
    func otherWindows(restores: Bool) {
        let sentence = "Other open windows show the change when you reopen them."
        #expect(ClassificationQuestion.message(restores: restores, hasOtherWindows: true).contains(sentence))
        #expect(!ClassificationQuestion.message(restores: restores, hasOtherWindows: false).contains("window"))
    }
}

// MARK: - SystemSettingsWordsTests (L174)

/// Texts of Settings → System that depend on what the app knows (the owner's answer 815).
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("System's texts hold what they say (L174)")
struct SystemSettingsWordsTests {

    /// It read "Connected as your library" where Zotero gave no name with the key.
    @Test("Zotero's row names the account, and only where Zotero gave a name")
    func zotero() {
        let sends = "The app can send documents, tags, and notes to your Zotero library."
        #expect(ConnectionsView.zoteroDetail(isConnected: true, username: "jsmith") == "Connected as jsmith. " + sends)
        #expect(ConnectionsView.zoteroDetail(isConnected: true, username: nil) == "Connected. " + sends)
        #expect(ConnectionsView.zoteroDetail(isConnected: true, username: "") == "Connected. " + sends)
        #expect(ConnectionsView.zoteroDetail(isConnected: false, username: nil).hasPrefix("Not connected."))
    }

    /// The Settings row and the Mac's popover showed the code alone, "CKErrorDomain networkFailure".
    @Test("A failed sync says what happened and what to try, with the code under it")
    func syncFailed() {
        let text = SyncFailedCopy.fullDetail("CKErrorDomain networkFailure")
        #expect(text == SyncFailedCopy.detail + "\n\nDiagnostic: CKErrorDomain networkFailure")
        #expect(SyncFailedCopy.detail.contains("Your changes are kept on this device."))
        #expect(SyncFailedCopy.fullDetail("") == SyncFailedCopy.detail, "a line that ends in a colon says nothing")
    }

    /// It said that the copy "did not verify", and nothing about what to do.
    @Test("A copy of the index that fails its check says it was saved, what to do, and what was found")
    func integrity() {
        #expect(DataExportSections.integrityProblem(size: "2.96 GB", problems: ["frus_documents: malformed", "documents: missing"])
                == "The app saved the copy (2.96 GB), but something is wrong with it. Export it again. If the same thing happens, "
                + "choose Rebuild From Scratch, in Volumes & Storage, then export once more.\n\n"
                + "Diagnostic: frus_documents: malformed; documents: missing")
    }

    /// The marker is written "2026-11-29". Its day must not move with the reader's time zone, and the row and its screen print it.
    @Test("The iCloud schema's date reads as a date, and is the marker's own day")
    func schemaDate() throws {
        let parts = CloudKitSchemaInventory.deployedOn.split(separator: "-").compactMap { Int($0) }
        try #require(parts.count == 3, "the marker is written yyyy-MM-dd")
        let day = CloudKitSchemaInventory.deployedDay(locale: Locale(identifier: "en_US"))
        // A calendar made by hand has no language of its own, and calls November "M11".
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        #expect(day == "\(calendar.standaloneMonthSymbols[parts[1] - 1]) \(parts[2]), \(parts[0])")
    }
}
