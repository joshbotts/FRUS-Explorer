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

import Testing
import Foundation
@testable import FRUSExplorer

/// The notice of what a new version brings, and the reader's sentence for a document the copy doesn't hold (L133,
/// decisions 848 and 849).
///
/// ## What these pin
/// - **The bundled file** the release runbook writes: it decodes, its identifiers are unique, and each note names a
///   volume the catalogue lists, with chapters where it announces chapters, or a feature; 1.1.1's names the longer
///   lists (the owner's answers 899 and 900).
/// - **The rules:** one note at a time, the newest version's first and then in the file's order; a note the device is
///   done with never comes back there, launch after launch (the owner's answer 612); *Update* only where the copy
///   differs from the catalogue's file; within a version, the Office's notes before a feature's (answer 613).
/// - **The reader's check:** a placeholder the Office left in an older copy, or a document missing from it, offers
///   *Update* where the app's index of the catalogue's files lists the document, and nowhere else.
/// - **Who never sees a note:** a new reader, whose first run marks every note done, and a UI test or a capture, which
///   the switch hides it from.
/// - **The words,** joined as the row and the reader show them, with real values. A change to them is a reason to bring
///   these to the new text (plan of record decision 9), not a reason to keep the old.
///
/// Version history:
///   1.0 — L133: initial implementation
///   1.1 — 2026-12-25 (R14, the owner's answers 899 and 900): 1.1.1's own note is on the longer lists, in place of the
///         Person filter's, and its figure is held to the two limits it speaks of
@Suite("What's new, and a document the copy doesn't hold")
struct WhatsNewTests {

    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: repoRoot.appendingPathComponent(relative), encoding: .utf8)
    }

    /// The catalogue that ships with the app.
    private static func catalogue() throws -> [String: VolumeManifestEntry] {
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        return Dictionary(entries.map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private static func note(_ id: String, _ version: String, kind: WhatsNewNote.Kind = .documentsAdded,
                             volume: String? = "frus1981-88v16", chapters: [String]? = ["Venezuela"],
                             feature: WhatsNewFeature? = nil) -> WhatsNewNote {
        WhatsNewNote(id: id, version: version, kind: kind, volumeId: volume, chapters: chapters, feature: feature)
    }

    /// A note of a feature, as the bundled file writes one: no volume, no chapters.
    private static func featureNote(_ id: String, _ version: String,
                                    _ feature: WhatsNewFeature = .longerLists) -> WhatsNewNote {
        note(id, version, kind: .feature, volume: nil, chapters: nil, feature: feature)
    }

    /// A `UserDefaults` of its own, removed when the test ends.
    private static func withDefaults(_ body: (UserDefaults) throws -> Void) rethrows {
        let suite = "WhatsNewTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(defaults)
    }

    // MARK: - The bundled file

    @Test("The bundled file is in the app, and decodes")
    func theBundledFileDecodes() throws {
        let url = try #require(Bundle.main.url(forResource: WhatsNewFile.resourceName, withExtension: "json"),
                               "whats-new.json is not in the app's bundle: run xcodegen after adding it")
        let file = try WhatsNewFile.decode(Data(contentsOf: url))
        #expect(file.formatVersion == 1)
        #expect(WhatsNewFile.bundledNotes() == file.notes)
    }

    @Test("A debug build shows the notes a launch passes in place of the bundled ones")
    func theNotesSeam() {
        let passed = #"{"formatVersion": 1, "notes": [{"id": "look", "version": "1.1.1", "kind": "documentsAdded", "volumeId": "frus1981-88v16", "chapters": ["Venezuela"]}]}"#
        #expect(WhatsNewFile.notesToShow(environment: [WhatsNewFile.notesSeamKey: passed]).map(\.id) == ["look"])
        #expect(WhatsNewFile.notesToShow(environment: [WhatsNewFile.notesSeamKey: "not a file"]).isEmpty)
        #expect(WhatsNewFile.notesToShow(environment: [:]) == WhatsNewFile.bundledNotes())
    }

    @Test("Each bundled note has its own identifier, a version, and a volume the catalogue lists or a feature")
    func everyBundledNoteIsShowable() throws {
        let notes = WhatsNewFile.bundledNotes()
        let catalogue = try Self.catalogue()
        #expect(Set(notes.map(\.id)).count == notes.count, "two notes share an identifier")
        for note in notes {
            #expect(!note.id.trimmingCharacters(in: .whitespaces).isEmpty, "a note has no identifier")
            let parts = note.version.split(separator: ".", omittingEmptySubsequences: false)
            #expect((2...3).contains(parts.count) && parts.allSatisfy { Int($0) != nil },
                    "\(note.id): \(note.version) is not a version the app writes")
            switch note.kind {
            case .documentsAdded, .volumeAdded:
                let volume = note.volumeId ?? ""
                #expect(catalogue[volume] != nil,
                        "\(note.id): the catalogue doesn't list \(volume), so the note would never show")
                #expect(note.feature == nil, "\(note.id): a note of the Office's names a feature")
            case .feature:
                #expect(note.feature != nil, "\(note.id): a feature's note names no feature, so it would never show")
                #expect(note.volumeId == nil && note.chapters == nil, "\(note.id): a feature's note names a volume")
            }
            switch note.kind {
            case .documentsAdded:
                let chapters = note.chapters ?? []
                #expect(!chapters.isEmpty, "\(note.id): a note of documents added names no chapter")
                #expect(chapters.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
                        "\(note.id): a chapter has no title")
            case .volumeAdded:
                #expect(note.chapters == nil, "\(note.id): a new volume's note names chapters")
            case .feature:
                break
            }
        }
    }

    @Test("1.1.1 brings one note of the app's own, on the longer lists, which offers Search (the owner's answers 899 and 900)")
    func theLongerListsNote() throws {
        let notes = WhatsNewFile.bundledNotes().filter { $0.version == "1.1.1" && $0.kind == .feature }
        let note = try #require(notes.first, "the bundled file no longer has 1.1.1's note of the longer lists")
        #expect(notes.count == 1, "1.1.1 has \(notes.count) notes of its own, where the owner chose one for the whole update")
        #expect(note.feature == .longerLists)
        // A name of its own, so that a device done with the Person filter's note, which build 1866 carried, shows this one.
        #expect(note.id == "1.1.1-longer-lists")
        #expect(WhatsNewOffer.of(.longerLists) == .openSearch)
        // What it says is so: a search lists as many as its sentence says, and a corpus holds as many. A later version that
        // changes a limit leaves this note as it is, since it tells what 1.1.1 brought, and takes these two lines out.
        #expect(WhatsNewCopy.sentence(for: .longerLists).contains("up to \(SearchViewModel.searchHardLimit.formatted()) results"))
        #expect(SemanticMapPicking.corpusCaptureLimit == SearchViewModel.searchHardLimit)
        // It shows after the Office's notes of 1.1.1, wherever the release runbook writes those in the file.
        let office = Self.note("look-1.1.1-office", "1.1.1", chapters: ["Argentina"])
        #expect(WhatsNewRules.showingOrder([note, office]).map(\.id) == [office.id, note.id])
    }

    // MARK: - The rules

    @Test("Versions compare number by number")
    func versionsCompareByNumber() {
        #expect(WhatsNewRules.isLater("1.1.1", than: "1.1"))
        #expect(WhatsNewRules.isLater("1.1.10", than: "1.1.9"))
        #expect(WhatsNewRules.isLater("1.2", than: "1.1.9"))
        #expect(!WhatsNewRules.isLater("1.1", than: "1.1.0"))
        #expect(!WhatsNewRules.isLater("1.1.0", than: "1.1"))
        #expect(!WhatsNewRules.isLater("1.1", than: "1.1.1"))
    }

    @Test("The newest version's notes show first, and a version's own in the file's order")
    func showingOrder() {
        let notes = [Self.note("a", "1.1.1"), Self.note("b", "1.1.2"), Self.note("c", "1.1.1"),
                     Self.note("d", "1.1.10"), Self.note("e", "1.1.2")]
        #expect(WhatsNewRules.showingOrder(notes).map(\.id) == ["d", "b", "e", "a", "c"])
    }

    @Test("Within a version, the Office's notes show before a feature's, whatever the file's order (answer 613)")
    func theOfficesNotesComeFirst() {
        let notes = [Self.featureNote("filter", "1.1.1"), Self.note("argentina", "1.1.1"),
                     Self.featureNote("later", "1.1.2"),
                     Self.note("v13", "1.1.1", kind: .volumeAdded, volume: "frus1981-88v13", chapters: nil)]
        #expect(WhatsNewRules.showingOrder(notes).map(\.id) == ["later", "argentina", "v13", "filter"])
        // Dismissing the Office's notes brings the feature's.
        let all: (WhatsNewNote) -> Bool = { _ in true }
        #expect(WhatsNewRules.current(in: notes, done: ["later", "argentina", "v13"], isShowable: all)?.id == "filter")
    }

    @Test("The Office's note shows where the catalogue lists its volume, and a feature's where it names a feature")
    func whichNotesCanShow() {
        let listed: (String) -> Bool = { $0 == "frus1981-88v16" }
        #expect(WhatsNewRules.isShowable(Self.note("a", "1.1.1"), isListed: listed))
        #expect(!WhatsNewRules.isShowable(Self.note("b", "1.1.1", volume: "frus9999v99"), isListed: listed))
        #expect(!WhatsNewRules.isShowable(Self.note("c", "1.1.1", volume: nil), isListed: listed))
        #expect(WhatsNewRules.isShowable(Self.featureNote("d", "1.1.1"), isListed: listed))
        #expect(!WhatsNewRules.isShowable(Self.note("e", "1.1.1", kind: .feature, volume: nil, chapters: nil),
                                          isListed: listed))
    }

    @Test("A note the device is done with never comes back, and the next one shows")
    func doneNotesStayGone() {
        let notes = [Self.note("old", "1.1.1"), Self.note("new", "1.1.2")]
        let all: (WhatsNewNote) -> Bool = { _ in true }
        #expect(WhatsNewRules.current(in: notes, done: [], isShowable: all)?.id == "new")
        #expect(WhatsNewRules.current(in: notes, done: ["new"], isShowable: all)?.id == "old")
        #expect(WhatsNewRules.current(in: notes, done: ["new", "old"], isShowable: all) == nil)
        #expect(WhatsNewRules.current(in: [], done: [], isShowable: all) == nil)
    }

    @Test("A note the device can't show is passed over")
    func unshowableNotesArePassedOver() {
        let notes = [Self.note("unlisted", "1.1.2", volume: "frus9999v99"), Self.note("listed", "1.1.1")]
        let note = WhatsNewRules.current(in: notes, done: [], isShowable: { $0.volumeId != "frus9999v99" })
        #expect(note?.id == "listed")
    }

    @Test("The copy's state comes from its size against the catalogue's")
    func copyStateFromSizes() throws {
        #expect(VolumeCopyState.of(fileSize: nil, catalogueSize: 1_295_502) == .notOnDevice)
        #expect(VolumeCopyState.of(fileSize: 1_013_328, catalogueSize: 1_295_502) == .differsFromCatalogue)
        #expect(VolumeCopyState.of(fileSize: 1_295_502, catalogueSize: 1_295_502) == .matchesCatalogue)
        // A catalogue that gives no size can't tell, so it never offers an update.
        #expect(VolumeCopyState.of(fileSize: 1_013_328, catalogueSize: 0) == .matchesCatalogue)

        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("WhatsNewTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let copy = folder.appendingPathComponent("frus1981-88v16.xml")
        #expect(VolumeCopyState.of(fileAt: copy, catalogueSize: 12) == .notOnDevice)
        try Data(repeating: 0x20, count: 10).write(to: copy)
        #expect(VolumeCopyState.of(fileAt: copy, catalogueSize: 12) == .differsFromCatalogue)
        #expect(VolumeCopyState.of(fileAt: copy, catalogueSize: 10) == .matchesCatalogue)
    }

    @Test("Update is offered only for chapters a differing copy lacks; otherwise the volume's page, or Search")
    func offers() {
        #expect(WhatsNewOffer.of(.documentsAdded, copy: .differsFromCatalogue) == .update)
        #expect(WhatsNewOffer.of(.documentsAdded, copy: .notOnDevice) == .showVolume)
        #expect(WhatsNewOffer.of(.documentsAdded, copy: .matchesCatalogue) == .showVolume)
        #expect(WhatsNewOffer.of(.volumeAdded, copy: .notOnDevice) == .showVolume)
        #expect(WhatsNewOffer.of(.volumeAdded, copy: .differsFromCatalogue) == .showVolume)
        #expect(WhatsNewOffer.of(.volumeAdded, copy: .matchesCatalogue) == .showVolume)
        // A feature's note offers the way to it.
        #expect(WhatsNewOffer.of(.longerLists) == .openSearch)
    }

    // MARK: - The record, and who never sees a note

    @Test("The record keeps each identifier once, in a stable order")
    func theLedger() {
        #expect(WhatsNewLedger.ids(in: "") == [])
        #expect(WhatsNewLedger.adding(["b", "a"], to: "") == "a\nb")
        #expect(WhatsNewLedger.adding(["a"], to: "a\nb") == "a\nb")
        #expect(WhatsNewLedger.ids(in: WhatsNewLedger.adding(["c"], to: "a\nb")) == ["a", "b", "c"])
        Self.withDefaults { defaults in
            WhatsNewLedger.markDone(["x"], in: defaults)
            WhatsNewLedger.markDone(["y", "x"], in: defaults)
            #expect(WhatsNewLedger.ids(in: defaults.string(forKey: WhatsNewLedger.key) ?? "") == ["x", "y"])
        }
    }

    @Test("A dismissal stays dismissed on its device, launch after launch (the owner's answer 612)")
    func aDismissalOutlastsTheLaunch() throws {
        let notes = [Self.note("new", "1.1.2"), Self.note("old", "1.1.1")]
        let suite = "WhatsNewTests-\(UUID().uuidString)"
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        // A launch opens the device's settings afresh, here as a new `UserDefaults` for the same domain, and asks which
        // note to show, as the row does.
        func launch() throws -> String? {
            let defaults = try #require(UserDefaults(suiteName: suite))
            let done = WhatsNewLedger.ids(in: defaults.string(forKey: WhatsNewLedger.key) ?? "")
            return WhatsNewRules.current(in: notes, done: done, isShowable: { _ in true })?.id
        }
        // The close button, the swipe and the offer each add the note to the record, as the row's `@AppStorage` does.
        func dismiss(_ id: String) throws {
            let defaults = try #require(UserDefaults(suiteName: suite))
            defaults.set(WhatsNewLedger.adding([id], to: defaults.string(forKey: WhatsNewLedger.key) ?? ""),
                         forKey: WhatsNewLedger.key)
        }
        #expect(try launch() == "new")
        try dismiss("new")
        #expect(try launch() == "old")
        #expect(try launch() == "old", "a later launch brought back a note the reader dismissed")
        try dismiss("old")
        #expect(try launch() == nil)
        #expect(try launch() == nil, "a later launch brought back a note the reader dismissed")
        // The row writes the record that way, in the device's own settings, which outlast the app's process. Each
        // device keeps its own, and nothing carries it to the reader's others (the owner's answer 612).
        let row = try Self.source("FRUSExplorer/Browser/WhatsNewRow.swift")
        #expect(row.contains("@AppStorage(WhatsNewLedger.key) private var doneStored"),
                "the row no longer keeps its record in the device's settings, so a dismissal may not outlast a launch")
        #expect(row.contains("doneStored = WhatsNewLedger.adding([shown.id], to: doneStored)"),
                "the row records a dismissal some other way than this test does")
    }

    @Test("A new reader's first run marks every note done, so none shows as news")
    func theFirstRunMarksEveryNoteDone() throws {
        let notes = [Self.note("a", "1.1.1"), Self.note("b", "1.1.2", kind: .volumeAdded, chapters: nil)]
        Self.withDefaults { defaults in
            WhatsNewLedger.markAllDone(notes, in: defaults)
            let done = WhatsNewLedger.ids(in: defaults.string(forKey: WhatsNewLedger.key) ?? "")
            #expect(WhatsNewRules.current(in: notes, done: done, isShowable: { _ in true }) == nil)
        }
        // The first run's last step records them, on both platforms (one view draws it).
        let onboarding = try Self.source("FRUSExplorer/Onboarding/OnboardingView.swift")
        let completion = try #require(onboarding.range(of: "private func completeOnboarding()"))
        let body = onboarding[completion.upperBound...].prefix(2_000)
        #expect(body.contains("WhatsNewLedger.markAllDone()"),
                "completeOnboarding() no longer marks the bundled notes done, so a new reader would see them as news")
    }

    @Test("Only a UI test that asks for it forgets what the device is done with")
    func forgettingForAUITest() {
        Self.withDefaults { defaults in
            WhatsNewLedger.markDone(["x"], in: defaults)
            for environment in [[:], ["FRUS_UI_TEST_MODE": "1"], ["FRUS_UI_TEST_FORGET_WHATS_NEW": "1"],
                                ["FRUS_UI_TEST_MODE": "1", "FRUS_UI_TEST_FORGET_WHATS_NEW": "0"]] {
                WhatsNewLedger.forgetForUITest(environment: environment, defaults: defaults)
                #expect(defaults.string(forKey: WhatsNewLedger.key) == "x", "\(environment)")
            }
            WhatsNewLedger.forgetForUITest(environment: ["FRUS_UI_TEST_MODE": "1", "FRUS_UI_TEST_FORGET_WHATS_NEW": "1"],
                                           defaults: defaults)
            #expect(defaults.string(forKey: WhatsNewLedger.key) == nil)
        }
    }

    @Test("A UI test and a capture don't show the notice, unless a test asks for it")
    func theSwitch() {
        Self.withDefaults { defaults in
            #expect(!WhatsNewSwitch.isHidden(environment: [:], defaults: defaults))
            #expect(WhatsNewSwitch.isHidden(environment: ["FRUS_UI_TEST_MODE": "1"], defaults: defaults))
            #expect(!WhatsNewSwitch.isHidden(environment: ["FRUS_UI_TEST_MODE": "1",
                                                           "FRUS_UI_TEST_SHOW_WHATS_NEW": "1"], defaults: defaults))
            defaults.set(true, forKey: WhatsNewSwitch.hideKey)
            #expect(WhatsNewSwitch.isHidden(environment: [:], defaults: defaults))
        }
    }

    // MARK: - Where it is drawn

    @Test("Both platforms draw the notice beside Continue reading")
    func bothPlatformsDrawIt() throws {
        for (relative, place) in [("FRUSExplorer/Browser/CorpusView.swift", "Browse on iPhone and iPad"),
                                  ("FRUSExplorer/App/MainWindowView.swift", "the Mac's main window")] {
            let text = try Self.source(relative)
            #expect(text.contains("WhatsNewRow"), "\(place) doesn't draw the notice")
            #expect(text.contains("ResumeReadingRow"), "\(place) no longer draws Continue reading")
            #expect(text.contains("onOpenSearch:"), "\(place) gives the notice no way to Search")
        }
    }

    @Test("Both readers show the sentence for a document the copy doesn't hold")
    func bothReadersSayIt() throws {
        for relative in ["FRUSExplorer/DocumentView/DocumentView.swift", "FRUSExplorer/App/MacDocumentView.swift"] {
            let text = try Self.source(relative)
            #expect(text.contains("DocumentNotInCopyView("), "\(relative) doesn't show DocumentNotInCopyView")
        }
        #expect(DocumentLoadError.documentNotFound("d460").isDocumentNotFound)
        let description = try #require(DocumentLoadError.documentNotFound("d460").errorDescription)
        #expect(!description.contains("'d460'"), "the error still names the document by its identifier in quotes")
    }

    // MARK: - A document the copy doesn't hold as published

    /// A copy of v16 in the Office's encoding, a few hundred bytes long: a published document; Venezuela's d460 as the
    /// Office's files have held each document of a chapter not yet released since September 2026, with its number, its
    /// heading and the Office's notice (as they hold Argentina's d1 to d78 today); and a placeholder of the same form for
    /// a number no file the app ships lists. Venezuela's other documents are not in it at all, as in a copy from before
    /// September 2026, whose files held a pending chapter's heading alone.
    private static let copyWithPlaceholders = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test Volume</title></titleStmt></fileDesc></teiHeader>
          <text><body>
            <div type="chapter" xml:id="ch10"><head>Uruguay</head>
              <div n="459" subtype="historical-document" type="document" xml:id="d459">
                <head>459. Telegram From the Embassy in Uruguay to the Department of State</head>
                <p>The document body.</p>
              </div>
            </div>
            <div n="11" type="chapter-pending" xml:id="ch11"><head>Venezuela</head>
              <div n="460" subtype="historical-document" type="document-pending" xml:id="d460">
                <head>Document 460</head>
                <note rend="inline" type="source">[This document will be published once its chapter has been cleared for publication.]</note>
              </div>
            </div>
            <div n="12" type="chapter-pending" xml:id="ch12"><head>Not yet released</head>
              <div n="9001" subtype="historical-document" type="document-pending" xml:id="d9001">
                <head>Document 9001</head>
                <note rend="inline" type="source">[This document will be published once its chapter has been cleared for publication.]</note>
              </div>
            </div>
          </body></text>
        </TEI>
        """

    @Test("The probe tells a placeholder from a document, and both from an absence")
    func theProbe() {
        let data = Data(Self.copyWithPlaceholders.utf8)
        #expect(DocumentInCopy.probe(documentId: "d459", in: data) == .published)
        #expect(DocumentInCopy.probe(documentId: "d460", in: data) == .pending, "its type after its number")
        let empty = Data(#"<body><div type="document-pending" xml:id="d460"/></body>"#.utf8)
        #expect(DocumentInCopy.probe(documentId: "d460", in: empty) == .pending, "an empty placeholder")
        #expect(DocumentInCopy.probe(documentId: "d999", in: data) == .absent)
        #expect(DocumentInCopy.probe(documentId: "d46", in: data) == .absent, "an identifier that begins another")
        #expect(DocumentInCopy.probe(documentId: "ch11", in: data) == .published, "a chapter is no placeholder")
        #expect(DocumentInCopy.probe(documentId: "d460", fileAt: URL(fileURLWithPath: "/nonexistent/v.xml")) == .absent)
    }

    @Test("Update is offered only where the copy lacks the document, differs, and the catalogue's file has it")
    func theRule() {
        typealias Outcome = DocumentCopyOutcome
        #expect(Outcome.of(.absent, copy: .differsFromCatalogue, catalogueListsDocument: true) == .notInYourCopy)
        #expect(Outcome.of(.pending, copy: .differsFromCatalogue, catalogueListsDocument: true) == .notInYourCopy)
        // A placeholder the catalogue's file keeps as one is the Office's word, whatever else in the copy differs.
        #expect(Outcome.of(.pending, copy: .differsFromCatalogue, catalogueListsDocument: false) == .readAsUsual)
        #expect(Outcome.of(.pending, copy: .matchesCatalogue, catalogueListsDocument: false) == .readAsUsual)
        #expect(Outcome.of(.absent, copy: .differsFromCatalogue, catalogueListsDocument: false) == .notFound)
        #expect(Outcome.of(.absent, copy: .matchesCatalogue, catalogueListsDocument: false) == .notFound)
        for copy in [VolumeCopyState.notOnDevice, .differsFromCatalogue, .matchesCatalogue] {
            #expect(Outcome.of(.published, copy: copy, catalogueListsDocument: true) == .readAsUsual)
        }
        #expect(Outcome.of(.absent, copy: .notOnDevice, catalogueListsDocument: true) == .readAsUsual)
    }

    @Test("The app's index of the catalogue's files lists Venezuela's documents in v16")
    @MainActor
    func theCatalogueListsVenezuela() async {
        #expect(await DocumentCopyCheck.catalogueLists("d460", inVolume: "frus1981-88v16"))
        #expect(await DocumentCopyCheck.catalogueLists("d485", inVolume: "frus1981-88v16"))
        #expect(!(await DocumentCopyCheck.catalogueLists("d999", inVolume: "frus1981-88v16")))
        #expect(!(await DocumentCopyCheck.catalogueLists("d460", inVolume: "frus1981-88v99")))
    }

    @Test("The reader offers the update for a placeholder and an absence, and opens a document as it did")
    @MainActor
    func theReaderOffersTheUpdate() async throws {
        let entry = try #require(try Self.catalogue()["frus1981-88v16"])
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("WhatsNewTests-\(UUID().uuidString).xml")
        try Self.copyWithPlaceholders.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(VolumeCopyState.of(fileAt: url, catalogueSize: entry.sizeBytes) == .differsFromCatalogue)

        func opened(_ documentId: String) async -> DocumentViewModel {
            let vm = DocumentViewModel(
                entry: DocumentBrowserEntry(documentId: documentId, volumeId: entry.volumeId, header: documentId),
                volumeEntry: entry, parser: FRUSDocumentParser())
            await vm.load(volumeURL: url)
            return vm
        }
        // Venezuela's d460: the Office's placeholder in this copy, a document in the catalogue's file.
        let placeholder = await opened("d460")
        #expect(placeholder.copyOutcome == .notInYourCopy)
        #expect(placeholder.renderModel == nil && placeholder.loadError == nil && !placeholder.isLoading)
        // d461: a document of the catalogue's file this copy has no trace of.
        let absent = await opened("d461")
        #expect(absent.copyOutcome == .notInYourCopy)
        #expect((absent.loadError as? DocumentLoadError)?.isDocumentNotFound == true)
        // A placeholder the catalogue's file keeps too: the reader draws the Office's notice, as it did.
        let stillPending = await opened("d9001")
        #expect(stillPending.copyOutcome == .readAsUsual && stillPending.renderModel != nil)
        // An identifier neither file has.
        let nowhere = await opened("d999")
        #expect(nowhere.copyOutcome == .notFound)
        // A published document opens as it did.
        let published = await opened("d459")
        #expect(published.copyOutcome == .readAsUsual && published.renderModel != nil && published.loadError == nil)
    }

    // MARK: - The words, with real values

    @Test("The notice's words, joined, for v16's Venezuela chapter")
    func theNoticesWords() throws {
        let entry = try #require(try Self.catalogue()["frus1981-88v16"])
        let volume = ReaderCopy.volumeName(entry.volumeId, entry: entry)
        #expect(volume == "FRUS, 1981–1988, vol. XVI")
        // The title names the note's version, which a reader who skipped it sees under a later one.
        #expect(WhatsNewCopy.title(version: "1.1.1") == "New in FRUS Explorer 1.1.1")
        let one = Self.note("1.1.1-v16", "1.1.1")
        #expect(WhatsNewCopy.sentence(for: one, volume: volume, copy: .differsFromCatalogue) ==
                "The Office of the Historian has published the Venezuela chapter of FRUS, 1981–1988, vol. XVI. Update the volume to read the chapter.")
        #expect(WhatsNewCopy.sentence(for: one, volume: volume, copy: .notOnDevice) ==
                "The Office of the Historian has published the Venezuela chapter of FRUS, 1981–1988, vol. XVI. Download the volume to read the chapter.")
        #expect(WhatsNewCopy.sentence(for: one, volume: volume, copy: .matchesCatalogue) ==
                "The Office of the Historian has published the Venezuela chapter of FRUS, 1981–1988, vol. XVI. Your copy already has the chapter.")
        let two = Self.note("1.1.1-v16-two", "1.1.1", chapters: ["Argentina", "Venezuela"])
        #expect(WhatsNewCopy.sentence(for: two, volume: volume, copy: .differsFromCatalogue) ==
                "The Office of the Historian has published the Argentina and Venezuela chapters of FRUS, 1981–1988, vol. XVI. Update the volume to read the chapters.")
        let added = Self.note("1.1.1-v16-volume", "1.1.1", kind: .volumeAdded, chapters: nil)
        #expect(WhatsNewCopy.sentence(for: added, volume: volume, copy: .notOnDevice) ==
                "The Office of the Historian has published FRUS, 1981–1988, vol. XVI. Download the volume to read it.")
        #expect(WhatsNewCopy.sentence(for: added, volume: volume, copy: .matchesCatalogue) ==
                "The Office of the Historian has published FRUS, 1981–1988, vol. XVI.")
        // 1.1.1's own note, under the same title (the owner's answers 899 and 900).
        #expect(WhatsNewCopy.sentence(for: .longerLists) ==
                "A search now lists up to 15,000 results, and a working corpus can hold them all.")
        #expect(WhatsNewCopy.sentence(for: Self.featureNote("1.1.1-longer-lists", "1.1.1"), volume: "",
                                      copy: .notOnDevice) == WhatsNewCopy.sentence(for: .longerLists))
        // The buttons.
        #expect(WhatsNewCopy.button(for: .update) == "Update")
        #expect(WhatsNewCopy.button(for: .showVolume) == "View Volume")
        #expect(WhatsNewCopy.button(for: .openSearch) == "Open Search")
        #expect(WhatsNewCopy.dismiss == "Dismiss")
    }

    @Test("The reader's words for a document the copy doesn't hold")
    func theReadersWords() throws {
        let entry = try #require(try Self.catalogue()["frus1981-88v16"])
        let volume = ReaderCopy.volumeName(entry.volumeId, entry: entry)
        #expect(DocumentNotInCopyCopy.olderDetail(volume: volume) ==
                "The Office of the Historian published this document after you downloaded FRUS, 1981–1988, vol. XVI. Update the volume to read the document.")
        #expect(DocumentNotInCopyCopy.notFoundDetail(volume: volume, documentId: "d460") ==
                "The copy of FRUS, 1981–1988, vol. XVI on this device has no document 460. You can look for a newer copy of the volume with Check for Corrections, in Settings → Volumes & Storage.")
        #expect(DocumentNotInCopyCopy.notFoundDetail(volume: volume, documentId: "ch11") ==
                "The copy of FRUS, 1981–1988, vol. XVI on this device doesn’t have this document. You can look for a newer copy of the volume with Check for Corrections, in Settings → Volumes & Storage.")
    }
}
