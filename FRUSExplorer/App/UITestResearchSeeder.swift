// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

#if DEBUG
import Foundation
import SwiftData

/// Seeds one research note for UI tests, so drilled-into research lists have CONTENT (#312).
///
/// ## The gap this closes
/// `UIObstructionTests` scenario 5 gates the Research detail's push and its top chrome — but on
/// a fresh install every document list is legitimately empty and renders a *centered*
/// `ContentUnavailableView`, so there is no top-anchored row for a mis-computed safe area to
/// hide, and "no assertion over an empty list can distinguish the fix from the bug." The volume
/// seeder (`UITestVolumeSeeder`) closed the same shape of gap for Browse; nothing seeded
/// research data. This is that half.
///
/// ## Contract — mirrors `UITestVolumeSeeder` deliberately
/// Gated twice over: `#if DEBUG` (absent from AppStore and DirectDistribution builds), and inert
/// unless `FRUS_UI_TEST_SEED_NOTE` is set. The note's body is deliberately implausible as real
/// research so nobody mistakes a seeded store for a used one. Under `FRUS_UI_TEST_MODE` the
/// SwiftData store is in memory (`makeEphemeralContainer` in `ModelContainer+FRUS.swift`), so every
/// launch starts empty and the lookup on the body text only stops a second seed within one process.
/// This comment used to say the store survived between runs; it has not since that store landed.
///
/// ## Which document the note is on
/// `"d01"` by default: an id no fixture volume contains, so the row opens a document that cannot
/// load. That is all the obstruction and tab-scoped-reading suites need, and it keeps them clear of a
/// live WKWebView, whose queries time out on iPhone. A test that must READ the document — turn its
/// page, say — names a real one with `FRUS_UI_TEST_SEED_NOTE_DOCUMENT`, such as `d1` of the volume
/// `FRUS_UI_TEST_SEED_VOLUME` seeds.
///
/// Version history:
///   1.0 — #312: initial implementation
///   1.1 — #1273: `FRUS_UI_TEST_SEED_NOTE_DOCUMENT`, and the persistence note corrected
///   1.2 — R6a (F4): `FRUS_UI_TEST_NOTES_ON_SIGNAL`, a note added and the seeded one deleted on the
///          test's signals, through a second context
enum UITestResearchSeeder {

    /// The launch-environment key a UI test sets to request the seed.
    static let environmentKey = "FRUS_UI_TEST_SEED_NOTE"

    /// The launch-environment key that puts the note on a named document instead of `"d01"`.
    static let documentEnvironmentKey = "FRUS_UI_TEST_SEED_NOTE_DOCUMENT"

    /// The seeded note's body — the top-anchored row text scenario 5 asserts on.
    static let noteBody = "UI Test Research Note"

    /// Seeds the note if requested. Runs on the main-actor boot path that already holds the
    /// container's `mainContext` (beside `DuplicateRecordCleanup`), so it needs no new plumbing.
    @MainActor
    static func seedIfRequested(context: ModelContext) {
        let environment = ProcessInfo.processInfo.environment
        guard environment[environmentKey] == "1" else { return }
        let body = noteBody
        let existing = (try? context.fetchCount(FetchDescriptor<ResearchNote>(
            predicate: #Predicate { $0.bodyText == body }))) ?? 0
        guard existing == 0 else { return }
        let volumeId = environment[UITestVolumeSeeder.environmentKey] ?? "frus1961-63v06"
        let documentId = environment[documentEnvironmentKey].flatMap { $0.isEmpty ? nil : $0 } ?? "d01"
        let note = ResearchNote(documentId: documentId, volumeId: volumeId, bodyText: body)
        context.insert(note)
        try? context.save()
        print("[UITestResearchSeeder] Seeded one research note")
    }

    /// The launch-environment key that listens for the signals adding and deleting a note (R6a, F4).
    static let notesOnSignalKey = "FRUS_UI_TEST_NOTES_ON_SIGNAL"

    /// The body of the note ``UITestBrowseSeams/Signal/addNote`` adds.
    static let otherDeviceNoteBody = "A note from another device"

    /// Adds a note, and deletes the seeded one, when the test signals, as another device's changes
    /// arrive (R6a, F4): through a second context on the app's container, never through a screen.
    ///
    /// iCloud brings another device's notes in through a context of its own, and All Notes did not
    /// follow them while it was open (R6, X2 and X3). Each signal runs once.
    @MainActor
    static func changeNotesOnSignalIfRequested(container: ModelContainer) {
        let environment = ProcessInfo.processInfo.environment
        guard environment[notesOnSignalKey] == "1" else { return }
        let volumeId = environment[UITestVolumeSeeder.environmentKey] ?? "frus1961-63v06"
        UITestBrowseSeams.onSignal(.addNote) {
            let context = ModelContext(container)
            context.insert(ResearchNote(documentId: "d02", volumeId: volumeId, bodyText: otherDeviceNoteBody))
            try? context.save()
            print("[UITestResearchSeeder] Added a note through a second context")
        }
        UITestBrowseSeams.onSignal(.deleteNote) {
            let context = ModelContext(container)
            let body = noteBody
            let seeded = (try? context.fetch(FetchDescriptor<ResearchNote>(
                predicate: #Predicate { $0.bodyText == body }))) ?? []
            seeded.forEach { context.delete($0) }
            try? context.save()
            print("[UITestResearchSeeder] Deleted the seeded note through a second context")
        }
    }
}

/// Seeds thirteen highlights on the fixture volume's third document, for `ResearchRailHighlightsTests`, which finds them in the
/// Research rail (row L216).
///
/// ## What they are
/// Twelve are on the openings of the document's fifth paragraph, its tenth, and so on to its sixtieth
/// (`UITestVolumeSeeder.paragraphOpening(_:)`), at the places those words have in the text, in the seven colors by turns. The
/// second has a note. The third was made against an older text, so it needs review, and so was the thirteenth, whose places run
/// past the text's end, as an update that made the document shorter leaves them.
///
/// ## Contract — the other seeders' own
/// `#if DEBUG`, and inert unless `UITestVolumeSeeder.highlightsKey` is `1`, which also makes the document long enough. It reads
/// the document as the reader does, so it runs once the volumes are on disk. The rail's section is folded again too, as a reader
/// who is new to it finds it: the setting outlives a launch, where the store doesn't.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
enum UITestHighlightSeeder {

    /// The document they're on.
    static let documentId = "d3"
    /// The note on the second of them.
    static let noteBody = "A note on paragraph ten"
    /// The words of the thirteenth, which the document doesn't have.
    static let lostWords = "Words that a correction took out"

    /// Seeds the highlights if requested, once per store.
    @MainActor
    static func seedIfRequested(context: ModelContext, volumesDirectory: URL) async {
        let environment = ProcessInfo.processInfo.environment
        guard environment[UITestVolumeSeeder.highlightsKey] == "1",
              let volumeId = environment[UITestVolumeSeeder.environmentKey], !volumeId.isEmpty else { return }
        UserDefaults.standard.removeObject(forKey: "frus.document.researchPanel.highlights")
        guard (try? context.fetchCount(FetchDescriptor<DocumentHighlight>())) == 0 else { return }
        let reader = DocumentViewModel(entry: DocumentBrowserEntry(documentId: documentId, volumeId: volumeId, header: ""),
                                       volumeEntry: nil, parser: FRUSDocumentParser())
        await reader.load(volumeURL: volumesDirectory.appendingPathComponent("\(volumeId).xml"))
        guard let model = reader.renderModel else {
            print("[UITestHighlightSeeder] \(volumeId)/\(documentId) could not be read")
            return
        }
        let text = buildFlatText(from: model) as NSString
        let note = ResearchNote(documentId: documentId, volumeId: volumeId, bodyText: noteBody)
        context.insert(note)
        func highlight(_ words: String, at start: Int, place: Int) {
            context.insert(DocumentHighlight(
                volumeId: volumeId, documentId: documentId, startOffset: start, endOffset: start + words.utf16.count,
                colorTag: HighlightColor.allCases[place % HighlightColor.allCases.count].rawValue, noteId: place == 1 ? note.id : nil,
                selectedText: words,
                renderingVersion: place == 2 || place == 12 ? "uitest" : ASTToRenderNodeConverter.renderingVersion(for: model)))
        }
        for place in 0..<12 {
            let words = UITestVolumeSeeder.paragraphOpening((place + 1) * 5), found = text.range(of: words)
            guard found.location != NSNotFound else { continue }
            highlight(words, at: found.location, place: place)
        }
        highlight(lostWords, at: text.length + 40, place: 12)
        try? context.save()
        print("[UITestHighlightSeeder] Seeded thirteen highlights on \(volumeId)/\(documentId)")
    }
}

/// Seeds two custom volume scopes with FIXED ids, so a UI test can narrow the subseries hierarchy
/// to one of them (#1364).
///
/// ## Why the ids are fixed
/// The browse-within filter is a scope id in UserDefaults (`AppState.browseScopeFilterId`), and a
/// UI test that launches with the filter already on has to name that id in its launch arguments
/// before the scope exists. The UI-test store is in memory (see `UITestResearchSeeder`), so the
/// scopes are re-seeded on every launch and the same ids come back each time.
///
/// ## Why two
/// Everything My Scopes shows about the filter is per scope: the row mark, and the long-press menu
/// offering Stop Browsing Within on the scope the list is narrowed to and Browse Within This Scope
/// on every other. With one scope on screen, "marks the narrowed scope" and "marks every row while
/// any filter is on" look the same, so `BrowseWithinScopeTests` narrows to the first and asserts
/// the second reads as un-narrowed.
///
/// ## Contract — the two seeders' own
/// `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_SCOPE` is `1`. The first scope's two members
/// are real manifest volumes in two subseries, so it narrows the subseries list to two eras; the
/// second holds one volume from a third era. None needs to be downloaded, because Browse lists the
/// manifest, not the device.
///
/// Version history:
///   1.0 — #1364: initial implementation
///   1.1 — #1364 review round 1: a second scope, so a row mark on every row cannot pass for one
enum UITestScopeSeeder {

    /// The launch-environment key a UI test sets to request the seed.
    static let environmentKey = "FRUS_UI_TEST_SEED_SCOPE"

    /// The first seeded scope's id — the one the UI suite narrows to. `BrowseWithinScopeTests`
    /// repeats it, because a UI-test target cannot import the app.
    static let scopeIdString = "13640000-B4B4-4B4B-8B4B-000000001364"

    /// The first seeded scope's name.
    static let scopeName = "UI Test Scope"

    /// The first seeded scope's members: one Kennedy and one Nixon-Ford volume.
    static let volumeIds = ["frus1961-63v06", "frus1969-76v01"]

    /// The second seeded scope's id — the one the filter is NOT on while the suite narrows to the
    /// first.
    static let otherScopeIdString = "13640000-B4B4-4B4B-8B4B-000000002364"

    /// The second seeded scope's name. It does not begin with the first's, so a test can find
    /// either row by the start of its accessibility label.
    static let otherScopeName = "Other UI Test Scope"

    /// The second seeded scope's member: one 1945 volume.
    static let otherVolumeIds = ["frus1945v01"]

    /// Seeds both scopes if requested, each once per store. Runs at the top of the boot path,
    /// before its first `await` — not beside `UITestResearchSeeder`, which waits for the search
    /// pipeline (see the call site in `FRUSExplorerApp.bootDownloadManager`).
    @MainActor
    static func seedIfRequested(context: ModelContext) {
        guard ProcessInfo.processInfo.environment[environmentKey] == "1" else { return }
        for (idString, name, members) in [(scopeIdString, scopeName, volumeIds),
                                          (otherScopeIdString, otherScopeName, otherVolumeIds)] {
            guard let scopeId = UUID(uuidString: idString) else { continue }
            let existing = (try? context.fetchCount(FetchDescriptor<CustomVolumeScope>(
                predicate: #Predicate { $0.id == scopeId }))) ?? 0
            guard existing == 0 else { continue }
            let scope = CustomVolumeScope(name: name, volumeIds: members)
            scope.id = scopeId
            context.insert(scope)
            print("[UITestScopeSeeder] Seeded scope \(idString)")
        }
        try? context.save()
    }
}

/// Seeds one project with a FIXED id and one collection that is NOT in it, so a UI test can attach
/// the collection through Project Home's Manage and watch Plan a Visit (#1457).
///
/// ## Why the id is fixed
/// Project Home shows the active project, and the active project is an id in UserDefaults that the
/// launch sets (`UITestLaunch.arguments(activeProjectId:)`) before the store holds anything. The
/// UI-test store is in memory, so the project is re-seeded on every launch under the same id.
///
/// ## Why the collection is outside the project
/// Plan a Visit is enabled by the project's ENGAGED content. A collection created in the project would
/// enable it from the start; one attached through Manage is the case that stayed disabled until
/// Project Home was reopened. The collection holds one document entry, because an empty collection
/// engages nothing and would leave the button disabled for the right reason.
///
/// ## The export collection
/// With the value ``exportValue`` the seed also writes ``exportCollectionName``, whose export sheet says the most a
/// realistic collection's sentence says, for `CollectionExportSheetFitTests` (L35): six documents of the fixture volume,
/// two printed in full, two as summaries and two as citations; headnotes on, with a summary stored for four of them; one
/// summary not stored; a research note and a highlight that print; and the word cloud on. Launched with
/// `FRUS_UI_TEST_APPLE_INTELLIGENCE=notEnabled`, the sheet also says what this device lacks. Launched with
/// ``authorLineEnvironmentKey`` (L83), the collection takes that author line, the name a headnote its compiler writes is
/// stamped with, so `CollectionHeadnoteWriteYourOwnTests` can read the line an export prints under one, *Headnote by*
/// the name; without it the collection has none, as every other suite that seeds it expects.
///
/// ## The coverage collection
/// With the value ``coverageValue`` the seed also writes ``coverageCollectionName`` (L50): Run 1's collection of Wave 6
/// prep, the eight telegrams of `frus1946v06` (documents 470, 473 to 477, 480 and 486) with a Persons Index and a Sources
/// & Archives block, for `CollectionCoverageLineTests`. The volume's editors tagged no one, so the Persons Index's tick
/// and its row in the outline carry the line of coverage, which reads the bundled annotations file and no index. Since
/// L47 it also writes one saved template, ``savedTemplateName``, whose seven no other template has, for
/// `CollectionTemplateActionNamesTests`, which reads a saved card's actions.
///
/// ## The parts collection
/// With the value ``partsValue`` the seed also writes ``partsCollectionName`` (L191): a section's heading over a note block
/// and the fixture volume's `d1`, then a Chronology, with the colophon on, for `CollectionSettingsColumnTests`, which taps
/// each in the iPad's preview with *Show Parts* on. `CollectionFollowsOtherDevicesTests` (L212) has its heading and note changed
/// from another device while it stands open (``changeCollectionOnSignalIfRequested(container:)``).
///
/// ## The highlights collection
/// With the value ``highlightsValue`` the seed also writes ``highlightsCollectionName`` (L192): six documents of Kennedy's and
/// Khrushchev's exchanges, eight highlights in them in three colors, and one of those in the collection already, for
/// `CollectionHighlightChoiceTests` and `MenuRowTouchTests`. The passages are the volumes' own words. On a
/// simulator that has the two volumes indexed, their documents go by their headings, and otherwise by their ids.
///
/// ## The last rows
/// With the value ``lastRowsValue`` the seed also writes four collections (row L200), each of two documents and a last row of
/// one kind: a third document, a heading, a note block that's empty and one with text. With the one document of
/// ``collectionName`` they're what `EditingWhileIndexingTests` deletes the end of an outline in. Two of the documents have a
/// research note, which stays when its document leaves a collection.
///
/// ## Contract — the other seeders' own
/// `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_PROJECT` is `1`, ``exportValue``, ``coverageValue``, ``partsValue``,
/// ``highlightsValue`` or ``lastRowsValue``. Runs at the top of the boot path, beside ``UITestScopeSeeder``, for the reason given at that call
/// site.
///
/// Version history:
///   1.0 — #1457: initial implementation
///   1.1 — L35: ``exportValue`` and the export collection
///   1.2 — L50: ``coverageValue`` and the coverage collection
///   1.3 — L47: a saved template with the coverage collection (``savedTemplateName``)
///   1.4 — L83: the export collection's author line, when a test names one (``authorLineEnvironmentKey``)
///   1.5 — L174: the export collection's summary prompt is a record in the store, as an export that writes a summary needs,
///          unless a test asks for one that's gone (``missingPromptEnvironmentKey``)
///   1.6 — L191: ``partsValue`` and the parts collection
///   1.7 — L192: ``highlightsValue`` and the highlights collection
///   1.8 — 2026-12-31 (row L200): ``lastRowsValue`` and the four collections that end in each kind of row
///   1.9 — L212: the parts collection changed from another device, on a test's signals (``collectionOnSignalKey``)
enum UITestProjectSeeder {

    /// The launch-environment key a UI test sets to request the seed.
    static let environmentKey = "FRUS_UI_TEST_SEED_PROJECT"

    /// The seeded project's id. `ProjectHomePlanVisitGateTests` repeats it, because a UI-test target
    /// cannot import the app.
    static let projectIdString = "14570000-B4B4-4B4B-8B4B-000000001457"

    /// The seeded project's name.
    static let projectName = "UI Test Project"

    /// The seeded collection's name, which its row in Manage shows.
    static let collectionName = "UI Test Unattached Collection"

    /// The value that also asks for the export collection.
    static let exportValue = "export"

    /// The export collection's name.
    static let exportCollectionName = "UI Test Export Collection"

    /// The launch-environment key whose value, where a test sets one, is the export collection's author line (L83).
    static let authorLineEnvironmentKey = "FRUS_UI_TEST_SEED_AUTHOR_LINE"

    /// The launch-environment key that, at `1`, leaves the export collection's summary prompt out of the store, as a prompt
    /// deleted since (L174): its d4 has a summary to write, so the export sheet says that the prompt can't be found.
    static let missingPromptEnvironmentKey = "FRUS_UI_TEST_SEED_PROMPT_GONE"

    /// The value that also asks for the coverage collection (L50).
    static let coverageValue = "coverage"

    /// The coverage collection's name.
    static let coverageCollectionName = "UI Test Coverage Collection"

    /// The saved template the coverage value also writes (L47).
    static let savedTemplateName = "UI Test Template"

    /// The value that also asks for the parts collection (L191).
    static let partsValue = "parts"

    /// The parts collection's name.
    static let partsCollectionName = "UI Test Parts Collection"

    /// The value that also asks for the highlights collection (L192).
    static let highlightsValue = "highlights"

    /// The highlights collection's name.
    static let highlightsCollectionName = "UI Test Highlights Collection"

    /// The value that also asks for the collections that end in each kind of row (row L200).
    static let lastRowsValue = "rows"

    /// Seeds the project and the collection if requested, once per store, and the export collection when asked.
    @MainActor
    static func seedIfRequested(context: ModelContext) {
        let value = ProcessInfo.processInfo.environment[environmentKey]
        guard value == "1" || value == exportValue || value == coverageValue || value == partsValue
                || value == highlightsValue || value == lastRowsValue,
              let projectId = UUID(uuidString: projectIdString) else { return }
        let existing = (try? context.fetchCount(FetchDescriptor<Project>(
            predicate: #Predicate { $0.id == projectId }))) ?? 0
        guard existing == 0 else { return }
        let project = Project(name: projectName)
        project.id = projectId
        context.insert(project)
        let collection = Collection(name: collectionName)
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d1",
                                    volumeId: "frus1961-63v06", sortOrder: 0)
        entry.collection = collection
        context.insert(entry)
        if value == exportValue { seedExportCollection(context: context) }
        if value == coverageValue { seedCoverageCollection(context: context) }
        if value == lastRowsValue { seedLastRows(context: context) }
        if value == partsValue { seedPartsCollection(context: context) }
        if value == highlightsValue { seedHighlightsCollection(context: context) }
        try? context.save()
        print("[UITestProjectSeeder] Seeded project \(projectIdString) and one unattached collection"
              + (value == exportValue ? ", and \"\(exportCollectionName)\"" : "")
              + (value == coverageValue ? ", and \"\(coverageCollectionName)\"" : "")
              + (value == partsValue ? ", and \"\(partsCollectionName)\"" : "")
              + (value == highlightsValue ? ", and \"\(highlightsCollectionName)\"" : ""))
    }

    /// Writes the parts collection (the type's doc says what it holds and why).
    @MainActor
    private static func seedPartsCollection(context: ModelContext) {
        let collection = Collection(name: partsCollectionName)
        collection.includeColophon = true
        context.insert(collection)
        let entries: [(kind: CollectionEntryKind, documentId: String, text: String?)] = [
            (.heading, "", "The first weeks"),
            (.prose, "", "Read this before the document."),
            (.document, "d1", nil),
            (.generated, "", nil),
        ]
        for (position, item) in entries.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: item.documentId,
                                        volumeId: item.documentId.isEmpty ? "" : "frus1961-63v06", sortOrder: position)
            entry.entryKind = item.kind
            entry.text = item.text
            if item.kind == .generated { entry.generatedBlockType = CollectionGeneratedBlockType.chronology.rawValue }
            entry.collection = collection
            context.insert(entry)
        }
    }

    /// The launch-environment key that listens for the signals that change the parts collection (L212).
    static let collectionOnSignalKey = "FRUS_UI_TEST_COLLECTION_ON_SIGNAL"

    /// What ``UITestBrowseSeams/Signal/changeCollection`` makes of the parts collection's heading and its note, and the heading that
    /// it adds under the note.
    static let otherDeviceHeading = "The last weeks", otherDeviceNote = "Read this on the way home."
    static let otherDeviceRow = "After the summit"

    /// Changes the parts collection's heading and note, and adds a heading under them, when the test signals, as another device's
    /// changes arrive (L212): through a second context on the app's container, never through a screen.
    ///
    /// On the other signal it saves what the screens hold, as the app would within seconds, and writes the note over the heading
    /// as the store has it then, which is how the test reads what's stored. Each signal runs once.
    @MainActor
    static func changeCollectionOnSignalIfRequested(container: ModelContainer) {
        guard ProcessInfo.processInfo.environment[collectionOnSignalKey] == "1" else { return }
        /// Calls `change` with the collection's rows in order, of which the first is its heading and the second its note.
        func change(_ change: (_ collection: Collection, _ rows: [CollectionEntry]) -> Void) {
            let context = ModelContext(container), name = partsCollectionName
            guard let collection = try? context.fetch(FetchDescriptor<Collection>(predicate: #Predicate { $0.name == name })).first
            else { return }
            let rows = (collection.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
            guard rows.count > 1, rows[0].entryKind == .heading, rows[1].entryKind == .prose else { return }
            change(collection, rows)
            try? context.save()
            print("[UITestProjectSeeder] Changed the parts collection through a second context")
        }
        UITestBrowseSeams.onSignal(.changeCollection) {
            change { collection, rows in
                rows[0].text = otherDeviceHeading
                rows[1].text = otherDeviceNote
                rows[1].richText = nil
                for row in rows.dropFirst(2) { row.sortOrder += 1 }
                let added = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: 2)
                added.entryKind = .heading
                added.text = otherDeviceRow
                collection.modelContext?.insert(added)
                added.collection = collection
            }
        }
        UITestBrowseSeams.onSignal(.answerCollection) {
            try? container.mainContext.save()
            change { _, rows in rows[0].text = "Stored: " + (rows[1].text ?? "") }
        }
    }

    /// Writes the highlights collection (the type's doc says what it holds and why).
    @MainActor
    private static func seedHighlightsCollection(context: ModelContext) {
        let collection = Collection(name: highlightsCollectionName)
        context.insert(collection)
        let passages: [(volumeId: String, documentId: String, color: HighlightColor, text: String)] = [
            ("frus1961-63v05", "d83", .yellow, "The term “miscalculation” should be stored away, particularly since its use by the West does not affect the USSR at all."),
            ("frus1961-63v05", "d87", .blue, "We are in Berlin not by agreement of East Germans but by contractual rights."),
            ("frus1961-63v06", "d22", .yellow, "I like very much your analogy of Noah’s Ark, with both the “clean” and the “unclean” determined that it stay afloat."),
            ("frus1961-63v06", "d65", .yellow, "we and you ought not now to pull on the ends of the rope in which you have tied the knot of war, because the more the two of us pull, the tighter that knot will be tied."),
            ("frus1961-63v06", "d67", .green, "You would agree to remove these weapons systems from Cuba under appropriate United Nations observation and supervision"),
            ("frus1961-63v06", "d67", .green, "to give assurances against an invasion of Cuba"),
            ("frus1961-63v06", "d69", .blue, "I think that you and I, with our heavy responsibilities for the maintenance of peace, were aware that developments were approaching a point where events could have become unmanageable."),
            ("frus1961-63v06", "d69", .yellow, "So I welcome this message and consider it an important contribution to peace."),
        ]
        var documents: [(documentId: String, volumeId: String)] = []
        var held: [CollectionExcerptCapture] = []
        for (place, passage) in passages.enumerated() {
            if documents.last?.documentId != passage.documentId { documents.append((passage.documentId, passage.volumeId)) }
            let highlight = DocumentHighlight(
                volumeId: passage.volumeId, documentId: passage.documentId, startOffset: place * 1_000,
                endOffset: place * 1_000 + passage.text.utf16.count, colorTag: passage.color.rawValue,
                selectedText: passage.text, renderingVersion: "uitest")
            context.insert(highlight)
            if passage.documentId == "d22", let capture = CollectionExcerpts.capture(from: highlight) { held.append(capture) }
        }
        var outline: [CollectionEntry] = []
        CollectionDocumentDiscovery.appendEntries(documents, collection: collection, sortedEntries: &outline, modelContext: context)
        CollectionExcerpts.append(held, to: collection, sortedEntries: &outline, modelContext: context)
    }

    /// Writes the collections that end in each kind of row (the type's doc says what they hold and why).
    @MainActor
    private static func seedLastRows(context: ModelContext) {
        let volumeId = "frus1961-63v06"
        let lasts: [(name: String, kind: CollectionEntryKind, documentId: String, text: String?)] = [
            ("UI Test Ends in a Document", .document, "d3", nil),
            ("UI Test Ends in a Heading", .heading, "", "The last heading"),
            ("UI Test Ends in an Empty Note", .prose, "", nil),
            ("UI Test Ends in a Note", .prose, "", "Read this last."),
        ]
        for last in lasts {
            let collection = Collection(name: last.name)
            context.insert(collection)
            for (position, row) in [(.document, "d1", nil), (.document, "d2", nil), (last.kind, last.documentId, last.text)].enumerated() {
                let entry = CollectionEntry(collectionId: collection.id, documentId: row.1, volumeId: row.1.isEmpty ? "" : volumeId,
                                            sortOrder: position)
                entry.entryKind = row.0
                entry.text = row.2
                entry.collection = collection
                context.insert(entry)
            }
        }
        for documentId in ["d1", "d3"] {
            context.insert(ResearchNote(documentId: documentId, volumeId: volumeId, bodyText: "A note on \(documentId)."))
        }
    }

    /// Writes the coverage collection (the type's doc says what it holds and why).
    @MainActor
    private static func seedCoverageCollection(context: ModelContext) {
        let collection = Collection(name: coverageCollectionName)
        context.insert(collection)
        let telegrams = ["d470", "d473", "d474", "d475", "d476", "d477", "d480", "d486"]
        for (position, documentId) in telegrams.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId, volumeId: "frus1946v06",
                                        sortOrder: position)
            entry.collection = collection
            context.insert(entry)
        }
        for (offset, type) in [CollectionGeneratedBlockType.personsIndex, .archivalSources].enumerated() {
            let block = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "",
                                        sortOrder: telegrams.count + offset)
            block.entryKind = .generated
            block.generatedBlockType = type.rawValue
            block.collection = collection
            context.insert(block)
        }
        // L47: a saved template whose seven are no other's: the citation alone, with footnotes.
        context.insert(CollectionTemplate(name: savedTemplateName, documents: CollectionDocumentSettings(
            opening: .citation, bodyDepth: .index, footnotes: true, sourceNote: false, notes: false,
            highlights: false, headnotes: false)))
    }

    /// Writes the export collection (the type's doc says what it holds and why).
    @MainActor
    private static func seedExportCollection(context: ModelContext) {
        let volumeId = "frus1961-63v06"
        let prompt = SummarizationPrompt(name: "UI Test Prompt", promptText: "Summarize this document.")
        let promptId = prompt.id
        if ProcessInfo.processInfo.environment[missingPromptEnvironmentKey] != "1" { context.insert(prompt) }
        let collection = Collection(name: exportCollectionName)
        collection.authorLine = ProcessInfo.processInfo.environment[authorLineEnvironmentKey]
        collection.defaultIncludeHeadnote = true
        collection.includeNotes = true
        collection.applyHighlights = true
        collection.includeWordCloud = true
        collection.summaryPromptId = promptId
        context.insert(collection)
        let depths: [CollectionBodyDepth?] = [nil, nil, .summaryOnly, .summaryOnly, .index, .index]
        for (position, depth) in depths.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: "d\(position + 1)",
                                        volumeId: volumeId, sortOrder: position)
            entry.bodyDepthOverride = depth?.rawValue
            entry.collection = collection
            context.insert(entry)
        }
        // Under the collection's prompt: d1's, d5's and d6's print as their headnotes, d3's as its headnote and its
        // summary; d2 and d4 have none, so d4's summary is the one to write.
        for documentId in ["d1", "d3", "d5", "d6"] {
            context.insert(GeneratedSummary(documentId: documentId, volumeId: volumeId, promptId: promptId,
                                            responseText: "A stored summary of \(documentId)."))
        }
        context.insert(ResearchNote(documentId: "d1", volumeId: volumeId, bodyText: "A note that prints with d1."))
        context.insert(DocumentHighlight(volumeId: volumeId, documentId: "d1", startOffset: 0, endOffset: 12,
                                         renderingVersion: "uitest"))
    }
}

/// Seeds one saved search, so a UI test can link a collection to it in Collection settings (#1704); and, when asked,
/// a collection already linked to it that holds entries from before its link (#1619, decision 22).
///
/// ## Why a seed
/// Link to Saved Search… is disabled until a search has been saved, and the UI-test store starts empty. Saving one
/// through Search needs an index and a search that runs; the picker lists saved searches by name and needs neither.
///
/// ## The linked collection
/// With the value ``linkedValue`` the seed also writes ``collectionName``, linked to the search and holding a document,
/// a section heading, a note block and a passage, the four kinds a smart collection takes only from before its link,
/// so its editor lists them apart under their heading as soon as it opens. The document is `d1` of the fixture volume:
/// with `FRUS_UI_TEST_SEED_VOLUME` it has an indexed header and its row's caption names the document and the volume,
/// the longest caption the section draws. It is the state #1704's items 2 to 5 were seen in, one launch away.
///
/// ## Contract — the other seeders' own
/// `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_SAVED_SEARCH` is `1` or ``linkedValue``. Runs at the top of the boot
/// path, beside ``UITestScopeSeeder``, for the reason given at that call site. Launch with `FRUS_UI_TEST_MODE` too, so
/// what it writes lives in the in-memory store and goes with the process.
///
/// Version history:
///   1.0 — #1704: initial implementation
enum UITestSavedSearchSeeder {

    /// The launch-environment key a UI test sets to request the seed.
    static let environmentKey = "FRUS_UI_TEST_SEED_SAVED_SEARCH"

    /// The value that also asks for the linked collection.
    static let linkedValue = "linked"

    /// The seeded search's name, which its row in the Link to Saved Search picker shows.
    /// `CollectionEditorTitleTests` repeats it, because a UI-test target cannot import the app.
    static let searchName = "UI Test Saved Search"

    /// The seeded search's keywords, which its row shows under its name: a word no volume holds, so a collection linked to
    /// the search resolves to nothing whatever library the simulator has. With "missile", the iPad Pro 13-inch simulator's
    /// own volumes gave the linked collection 22 documents, the editor's live preview drew them, and XCUI queries on that
    /// screen took up to a minute each.
    static let keywords = "uitestnomatch"

    /// The linked collection's name.
    static let collectionName = "UI Test Smart Collection"

    /// Seeds the search, and the linked collection when asked, once per store.
    @MainActor
    static func seedIfRequested(context: ModelContext) {
        let value = ProcessInfo.processInfo.environment[environmentKey]
        guard value == "1" || value == linkedValue else { return }
        let name = searchName
        let existing = (try? context.fetchCount(FetchDescriptor<SavedSearch>(
            predicate: #Predicate { $0.name == name }))) ?? 0
        guard existing == 0 else { return }
        let search = SavedSearch(name: searchName, parameters: SearchParameters(keywords: keywords))
        context.insert(search)
        if value == linkedValue {
            seedLinkedCollection(linkedTo: search.id, context: context)
        }
        try? context.save()
        print("[UITestSavedSearchSeeder] Seeded saved search \"\(searchName)\""
              + (value == linkedValue ? " and \"\(collectionName)\", linked to it" : ""))
    }

    /// Writes the linked collection: the four entries it holds from before its link, in outline order.
    @MainActor
    private static func seedLinkedCollection(linkedTo searchId: UUID, context: ModelContext) {
        let collection = Collection(name: collectionName)
        context.insert(collection)
        let volumeId = ProcessInfo.processInfo.environment[UITestVolumeSeeder.environmentKey] ?? "frus1961-63v06"
        let entries: [(kind: CollectionEntryKind, documentId: String, text: String?)] = [
            (.document, "d1", nil),
            (.heading, "", "The first weeks"),
            (.prose, "", "Read these two together."),
            (.excerpt, "d1", "A passage taken from the first document."),
        ]
        for (position, item) in entries.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: item.documentId,
                                        volumeId: item.documentId.isEmpty ? "" : volumeId, sortOrder: position)
            entry.entryKind = item.kind
            entry.text = item.text
            entry.collection = collection
            context.insert(entry)
        }
        collection.savedSearchId = searchId
    }
}

/// Seeds one working corpus over the fixture volume's first three documents and one no device holds, for
/// `WorkingCorpusCloudUITests` (L65), and with `FRUS_UI_TEST_SEED_CORPUS=2` a second over three of the fixture's
/// documents, two of them the first's, for `WorkingCorpusCombineUITests` (L66).
///
/// ## Why the second overlaps the first
/// Combined, the two hold five documents, each once, where their counts add to seven, and the new corpus's sentence
/// reads *4 of 5 documents indexed on this device*, which neither corpus reads alone.
///
/// ## Why a document no device holds
/// A corpus's cloud says how much of the corpus this device has indexed, in the corpus's own sentence. With one key in a
/// volume that is in no manifest, the sentence reads *3 of 4 documents indexed on this device* once the fixture is
/// indexed, which no whole corpus reads, whatever real volumes the simulator holds besides.
///
/// ## Contract — the other seeders' own
/// `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_CORPUS` is `1`. Runs at the top of the boot path, beside
/// ``UITestScopeSeeder``, for the reason given at that call site. Launch with `FRUS_UI_TEST_MODE`, so the corpus lives in
/// the in-memory store and goes with the process, and with `FRUS_UI_TEST_SEED_VOLUME`, so its documents are indexed.
///
/// Version history:
///   1.0 — 2026-11-29 (L65): initial implementation
///   1.1 — 2026-11-29 (L66): the second corpus, with `2`
enum UITestCorpusSeeder {

    /// The launch-environment key a UI test sets to request the seed.
    static let environmentKey = "FRUS_UI_TEST_SEED_CORPUS"

    /// The seeded corpus's name, which its rows and its cloud's title show. `WorkingCorpusCloudUITests` repeats it,
    /// because a UI-test target cannot import the app.
    static let corpusName = "UI Test Working Corpus"

    /// The second corpus's name (L66), which `WorkingCorpusCombineUITests` repeats.
    static let secondCorpusName = "UI Test Second Corpus"

    /// The key of the document no device holds: its volume is in no manifest.
    static let absentKey = "frus-uitest-absent/d1"

    /// Seeds the corpus, and with `2` the second, once per store: the first is captured before the second.
    @MainActor
    static func seedIfRequested(context: ModelContext) {
        let environment = ProcessInfo.processInfo.environment
        let request = environment[environmentKey]
        guard request == "1" || request == "2" else { return }
        let volumeId = environment[UITestVolumeSeeder.environmentKey] ?? "frus1961-63v06"
        seed(corpusName, keys: ["d1", "d2", "d3"].map { "\(volumeId)/\($0)" } + [absentKey], in: context)
        if request == "2" {
            seed(secondCorpusName, keys: ["d2", "d3", "n1"].map { "\(volumeId)/\($0)" }, in: context)
        }
    }

    /// Seeds one corpus, unless the store holds one of its name.
    @MainActor
    private static func seed(_ name: String, keys: [String], in context: ModelContext) {
        let existing = (try? context.fetchCount(FetchDescriptor<WorkingCorpus>(
            predicate: #Predicate { $0.name == name }))) ?? 0
        guard existing == 0 else { return }
        let corpus = WorkingCorpus(name: name,
                                   documentKeys: keys,
                                   sourceDescription: "UI test seed",
                                   indexedVolumeCountAtCapture: 1,
                                   wasTruncatedAtCapture: false)
        context.insert(corpus)
        try? context.save()
        print("[UITestCorpusSeeder] Seeded working corpus \"\(name)\"")
    }
}

/// Seeds one tag for `SemanticMapReaderSetScopeTests` (L77): two of the fixture volume's documents, one document of a
/// volume no simulator is asked to hold, and one key the semantic map does not place.
///
/// ## Why these four
/// The map draws the whole series from its bundled artifact, whatever the device holds, so a tag's scope lights a
/// document of a volume that is not on the device (`frus1969-76v12` d5) as it lights the fixture's (`d1` and `d2` of
/// `FRUS_UI_TEST_SEED_VOLUME`); and a key whose volume is in no manifest (``absentKey``) has no point on the map, which
/// the scope's sentence must say rather than drop. With the fixture indexed and `frus1969-76v12` not, a word cloud of the
/// tag counts two documents where the map draws three, and the line says why (decision 355): *In scope: the tag's 3
/// documents on the map, in 2 volumes. One of them is in a volume not indexed on this device, so a word cloud does not
/// count it. One of its documents has no point on the map.*
///
/// ## Contract — the other seeders' own
/// `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_TAG` is `1`. Runs at the top of the boot path, beside
/// ``UITestScopeSeeder``, for the reason given at that call site. Launch with `FRUS_UI_TEST_MODE`, so the tag lives in
/// the in-memory store and goes with the process.
///
/// Version history:
///   1.0 — 2026-11-30 (L77): initial implementation
enum UITestTagSeeder {

    /// The launch-environment key a UI test sets to request the seed.
    static let environmentKey = "FRUS_UI_TEST_SEED_TAG"

    /// The seeded tag's name, which the map's menu lists. `SemanticMapReaderSetScopeTests` repeats it, because a UI-test
    /// target cannot import the app.
    static let tagName = "UI Test Tag"

    /// The document of a volume no simulator is asked to hold, which the map places.
    static let elsewhereKey = (volumeId: "frus1969-76v12", documentId: "d5")

    /// The key the map does not place: its volume is in no manifest.
    static let absentKey = (volumeId: "frus-uitest-absent", documentId: "d1")

    /// Seeds the tag and its four assignments, once per store.
    @MainActor
    static func seedIfRequested(context: ModelContext) {
        let environment = ProcessInfo.processInfo.environment
        guard environment[environmentKey] == "1" else { return }
        let name = tagName
        let existing = (try? context.fetchCount(FetchDescriptor<UserTag>(
            predicate: #Predicate { $0.name == name }))) ?? 0
        guard existing == 0 else { return }
        let volumeId = environment[UITestVolumeSeeder.environmentKey] ?? "frus1961-63v06"
        let tag = UserTag(name: tagName)
        context.insert(tag)
        let keys = [(volumeId, "d1"), (volumeId, "d2"), (elsewhereKey.volumeId, elsewhereKey.documentId),
                    (absentKey.volumeId, absentKey.documentId)]
        for (volume, document) in keys {
            context.insert(DocumentTagAssignment(volumeId: volume, documentId: document, tagId: tag.id))
        }
        try? context.save()
        print("[UITestTagSeeder] Seeded tag \"\(tagName)\" on \(keys.count) documents")
    }
}

/// Imports a colleague's collection file for UI tests (L69), through Import Collection…'s own path, so a suite can read
/// what a document's settings say of a headnote the reader did not write.
///
/// ## The file
/// ``collectionName``, as a colleague's device writes it: an author line of its own, ``fileAuthorLine``, and three
/// documents of the fixture volume, each with its headnote on and the headnote in the file as its text (L58). `d1`'s is
/// ``colleagueName``'s, `d2`'s is Apple Intelligence's draft edited by them, and `d3`'s names nobody (an empty name, as
/// a file whose sender had no author line writes it). The import stamps each draft with the file's name for it, so the
/// three are the shapes an import leaves, made by the import itself and not written into the store by hand.
///
/// ## Contract — the other seeders' own
/// `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_COLLEAGUE_FILE` is `1`. It runs once the search pipeline is built,
/// beside ``UITestResearchSeeder``, because an import indexes the notes it brings, through the pipeline, after it saves
/// (`ImportedNoteIndexTests.everyImportPathIndexes` holds every import path to that). The file brings none. Under
/// `FRUS_UI_TEST_MODE` the store is in memory, so every launch imports it once; the lookup by name only stops a second
/// import within one process.
///
/// Version history:
///   1.0 — L69: initial implementation
enum UITestColleagueCollectionSeeder {

    /// The launch-environment key a UI test sets to request the import.
    static let environmentKey = "FRUS_UI_TEST_SEED_COLLEAGUE_FILE"

    /// The imported collection's name, which its row in the Collections list shows.
    static let collectionName = "UI Test Colleague Collection"

    /// The colleague's name, which the file gives `d1`'s and `d2`'s headnotes.
    static let colleagueName = "Jane Doe"

    /// The file's author line, which the imported collection takes. It names someone other than the headnotes' writer,
    /// as a file does whose sender wrote their headnotes under one author line and later changed it.
    static let fileAuthorLine = "Prepared for HIST 310"

    /// The fixture volume the three documents are in (`UITestVolumeSeeder`'s).
    static let volumeId = "frus1961-63v06"

    /// The colleague's file, as their device writes it (L58's keys, format version 2, read by version 1).
    static func colleagueFile() -> FRUSCollectionFile {
        func document(_ documentId: String, _ text: String, authorship: SummaryAuthorship,
                      writerName: String?) -> FRUSCollectionFile.Entry {
            FRUSCollectionFile.Entry(
                kind: CollectionEntryKind.document.rawValue, documentId: documentId, volumeId: volumeId,
                includeHeadnote: true,
                headnote: FRUSCollectionFile.Headnote(text: text, format: FRUSCollectionFile.Headnote.generalFormat,
                                                      authorship: authorship.rawValue, writerName: writerName))
        }
        return FRUSCollectionFile(
            format: NativeCollectionSerializer.formatIdentifier, formatVersion: 2, minimumReaderVersion: 1,
            name: collectionName, authorLine: fileAuthorLine,
            composition: FRUSCollectionFile.Composition(
                defaultBodyDepth: CollectionBodyDepth.full.rawValue, footnoteStyle: "all", tocStyle: "citation",
                applyHighlights: false, includeNotes: false, includeWordCloud: false),
            entries: [
                document("d1", "The colleague's own headnote on the first document.", authorship: .userWritten,
                         writerName: colleagueName),
                document("d2", "Apple Intelligence's draft, as the colleague edited it.", authorship: .aiEdited,
                         writerName: colleagueName),
                document("d3", "A headnote whose file names no writer.", authorship: .userWritten,
                         writerName: CollectionHeadnoteWriter.unnamed),
            ])
    }

    /// Imports the colleague's file if requested, once per store: written to a temporary file and read back by
    /// `NativeCollectionSerializer.importCollection(from:into:)`, then saved and its notes indexed, as every import
    /// path does.
    @MainActor
    static func importIfRequested(context: ModelContext, pipeline: IndexingPipeline) async {
        guard ProcessInfo.processInfo.environment[environmentKey] == "1" else { return }
        let name = collectionName
        let existing = (try? context.fetchCount(FetchDescriptor<Collection>(
            predicate: #Predicate { $0.name == name }))) ?? 0
        guard existing == 0 else { return }
        do {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("UI Test Colleague.\(NativeCollectionSerializer.fileExtension)")
            try NativeCollectionSerializer.encode(colleagueFile()).write(to: url, options: .atomic)
            let imported = try NativeCollectionSerializer.importCollection(from: url, into: context)
            try context.save()
            await NativeCollectionSerializer.indexImportedNotes(of: imported, in: context, pipeline: pipeline)
            try? FileManager.default.removeItem(at: url)
            print("[UITestColleagueCollectionSeeder] Imported \"\(collectionName)\", "
                  + "\(imported.documentEntries?.count ?? 0) documents")
        } catch {
            print("[UITestColleagueCollectionSeeder] The import failed: \(error)")
        }
    }
}
#endif
