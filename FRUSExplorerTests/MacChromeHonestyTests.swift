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

/// Two macOS chrome defects from the UI review, both fixable and testable without a Mac
/// (UI review M-10 and M-8).
///
/// Version history:
///   1.0 — CW-10b
///   1.1 — 2026-10-21: #1761 — the Search window's filter chip ✕
///   1.2 — L21 (#1921): MAC-1, the main window's title and centre, beside M-8's tests; MAC-6, the
///          empty main window's two ways in
///   1.3 — L92: `MacCollectionPopoverScanTests`, the Mac sitting's C1–C4 and D3
///   1.4 — L109: `MacInspectorColumnDoneScanTests`, L84's finding: the inspector column's Done closed the window
///   1.5 — L133: the reader's states fill a document window, so its status bar stays at the foot (answer 621)
///   1.6 — L165: both document windows, and the reader's own lines and panels, name a document as it names itself once
///          it's read, and a section of a volume by its own heading (answer 732)
@Suite("Mac chrome honesty")
struct MacChromeHonestyTests {

    // MARK: - M-10 · the search-scope chip wired to nothing

    /// The repository root, found by walking up from this file.
    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// Reads a source file under the app target.
    private static func source(_ relativePath: String) throws -> String {
        try String(contentsOf: repoRoot.appending(path: relativePath), encoding: .utf8)
    }

    /// One property's declaration, ending where the next property at the same indent begins.
    ///
    /// **A fixed-length window does not work here, and mutation testing is what proved it.** The
    /// first version of this helper took 400 characters from the declaration; re-introducing the
    /// dead `scopeCollections` immediately above `scopeNotes` put *that* property's `didSet`
    /// inside the window, so the test passed with the defect restored. It looked like coverage
    /// and was measuring the wrong property.
    ///
    /// - Parameters:
    ///   - property: The property name.
    ///   - source: The view model's source.
    /// - Returns: The declaration text, or `""` when the property is absent.
    private static func declarationBody(of property: String, in source: String) -> String {
        guard let start = source.range(of: "var \(property): Bool") else { return "" }
        let rest = source[start.upperBound...]
        // The next stored property at type scope. Everything before it belongs to this one.
        guard let next = rest.range(of: "\n    var ") else { return String(rest) }
        return String(rest[..<next.lowerBound])
    }

    /// Every scope the Mac search chrome offers must reach the query.
    ///
    /// **This is the invariant, not "the Collections chip is gone".** The defect was a control
    /// whose stored property nothing read: `scopeCollections` had no `didSet`, no projection into
    /// `parameters`, and exactly one reader in the codebase — the chip's own binding. So the test
    /// asserts the *rule* — that each `ScopeChip` in the scope row binds to a property the view
    /// model actually forwards — which a re-added Collections chip would also have to satisfy.
    @Test("every scope chip binds to a scope the view model forwards")
    func everyScopeChipIsWired() throws {
        let sheet = try Self.source("FRUSExplorer/App/SearchSheet.swift")
        let viewModel = try Self.source("FRUSExplorer/App/MacSearchViewModel.swift")

        // The properties each `ScopeChip(...)` in the scope row binds to.
        var bound: [String] = []
        for line in sheet.components(separatedBy: .newlines) where line.contains("ScopeChip(") {
            guard let range = line.range(of: "isOn: $searchVM.") else { continue }
            let tail = line[range.upperBound...]
            let name = tail.prefix { $0.isLetter || $0.isNumber }
            if !name.isEmpty { bound.append(String(name)) }
        }

        // Guard against a vacuous pass: if the parse finds nothing, every assertion below is
        // trivially true and the suite would go green having measured nothing.
        #expect(bound.count >= 3, "expected the scope chips, parsed \(bound)")

        for property in bound {
            // A forwarded scope declares a `didSet`. The dead one was `var x: Bool = false` with
            // a trailing comment and nothing else.
            #expect(viewModel.contains("var \(property): Bool") ,
                    "\(property) is bound by a ScopeChip but is not declared on MacSearchViewModel")
            let declaration = Self.declarationBody(of: property, in: viewModel)
            #expect(declaration.contains("didSet"),
                    "The '\(property)' scope chip is a live control bound to a property that nothing reads — toggling it cannot change the results. Wire it through `parameters`, disable it with a visible reason, or remove the chip (M-10).")
        }
    }

    // MARK: - M-8 · the toolbar centre

    @Test("a resolved volume and document number name the location")
    func principalNamesLocation() {
        #expect(MacDocumentTitle.principalLabel(volumeLabel: "Soviet Union · 1969-76 v20",
                                                documentNumber: "475",
                                                documentId: "frus1969-76v20/d475")
                == "Soviet Union · 1969-76 v20 · Doc 475")
    }

    @Test("a document with no number still names its volume")
    func noDocumentNumber() {
        // Editorial notes and front-matter sections carry no document number; the volume is
        // still the orientation this strip exists to give.
        #expect(MacDocumentTitle.principalLabel(volumeLabel: "1969-76 v20",
                                                documentNumber: nil,
                                                documentId: "frus1969-76v20/comp1")
                == "1969-76 v20")
        #expect(MacDocumentTitle.principalLabel(volumeLabel: "1969-76 v20",
                                                documentNumber: "",
                                                documentId: "frus1969-76v20/comp1")
                == "1969-76 v20")
    }

    @Test("an unknown volume falls back to the id rather than inventing one")
    func unknownVolumeFallsBack() {
        // A window restored for a volume no longer in the manifest. The id is what this strip
        // showed before M-8, so the degraded state keeps the old behaviour.
        #expect(MacDocumentTitle.principalLabel(volumeLabel: nil,
                                                documentNumber: "475",
                                                documentId: "frus1946v06/d475")
                == "frus1946v06/d475")
        #expect(MacDocumentTitle.principalLabel(volumeLabel: "",
                                                documentNumber: "475",
                                                documentId: "frus1946v06/d475")
                == "frus1946v06/d475")
    }

    @Test("the fallback is what keeps the monospaced face")
    func fallbackDrivesTypeface() {
        // The view branches on this: an id stays monospaced, prose does not. A monospaced head
        // reads as machine output, which is half of what M-8 objects to in the first place. Since
        // L38 (F2) the centre is the head, so the fallback is a head that is empty.
        #expect(MacDocumentTitle.isFallback(header: ""))
        #expect(!MacDocumentTitle.isFallback(header: "The Chargé in the Soviet Union (Kennan) to the Secretary of State"))
    }

    @Test("the strip never carries the volume-title boilerplate")
    func noBoilerplate() {
        // The regression guarded: passing `entry.title` instead of the distilled form would fill
        // the window's most valuable strip with "Foreign Relations of the United States, …" —
        // the exact problem #237 built the iOS two-line title to see past.
        let distilled = ChronologyViewModel.distilledVolumeLabel(
            volumeId: "frus1946v06",
            subseries: "1946",
            title: "Foreign Relations of the United States, 1946, Volume VI, Eastern Europe")
        let label = MacDocumentTitle.principalLabel(volumeLabel: distilled,
                                                   documentNumber: "475",
                                                   documentId: "frus1946v06/d475")
        #expect(!label.contains("Foreign Relations"))
        #expect(label.contains("Doc 475"))
    }

    // MARK: - MAC-1 · the main window's title and centre (L21, #1921)

    /// F2 (L38, decision 219): the title is where the document is, the centre what it is. L21's
    /// test here held the title to the head; the owner chose this layout over it after R6 found the
    /// head cut in almost every window (at 1,200 pt, "The Chargé in the Soviet Union (Kenn…").
    @Test("a document window is titled with its volume's tag and its number, and its centre is the head (F2)")
    func windowTitleIsTheVolumeAndNumber() {
        #expect(MacDocumentTitle.windowTitle(volumeTag: "1946 v6", documentNumber: "475", documentId: "d475")
                == "1946 v6 · Doc 475")
        // A document the volume prints without a number, as the centre named it until L38.
        #expect(MacDocumentTitle.windowTitle(volumeTag: "1945 Berlin v02",
                                             documentNumber: "[Unnumbered document following Document 710 (#1)]",
                                             documentId: "d710a-1")
                == "1945 Berlin v02 · Unnumbered (d710a-1)")
        // One with no number of its own adds its id, so two on one volume read apart.
        #expect(MacDocumentTitle.windowTitle(volumeTag: "1946 v6", documentNumber: nil, documentId: "persons")
                == "1946 v6 · persons")
        #expect(MacDocumentTitle.windowTitle(volumeTag: "1946 v6", documentNumber: "", documentId: "terms")
                == "1946 v6 · terms")
        // A volume the manifest does not hold leaves the id alone.
        #expect(MacDocumentTitle.windowTitle(volumeTag: nil, documentNumber: "475", documentId: "d475") == "d475")
        // The centre: the head, or the id when there is none.
        #expect(MacDocumentTitle.headTitle(header: "The Chargé in the Soviet Union (Kennan) to the Secretary of State",
                                           documentId: "d475")
                == "The Chargé in the Soviet Union (Kennan) to the Secretary of State")
        #expect(MacDocumentTitle.headTitle(header: "", documentId: "d475") == "d475")
    }

    /// The entry's form, as both windows call it: the tag from the bundled manifest, and the number
    /// from the id when the entry carries none, as Research's rows open documents.
    @Test("an entry opened from Research is titled with its volume's tag and the number its id spells (F2)")
    @MainActor
    func windowTitleForAnEntry() throws {
        let volume = try #require(ManifestStore().entry(forVolumeId: "frus1946v06"),
                                  "the bundled manifest has no frus1946v06")
        let entry = DocumentBrowserEntry(documentId: "d475", volumeId: "frus1946v06",
                                         header: "The Chargé in the Soviet Union (Kennan) to the Secretary of State")
        #expect(MacDocumentTitle.windowTitle(for: entry, volume: volume) == "1946 v6 · Doc 475")
        #expect(MacDocumentTitle.windowTitle(for: entry, volume: nil) == "d475")
    }

    @Test("the centre names the number the entry carries, or the one its id spells")
    func principalNumberFallsBackToTheId() {
        // A stored number wins, the editors' bracketed description included, which the label
        // turns into "Unnumbered (d710a-1)".
        #expect(MacDocumentTitle.principalNumber(stored: "475", documentId: "d475") == "475")
        let bracketed = "[Unnumbered document following Document 710 (#1)]"
        #expect(MacDocumentTitle.principalNumber(stored: bracketed, documentId: "d710a-1") == bracketed)
        // Research's rows and the Corpus Browser open documents with no number: the id stands in
        // where it is the number, and nowhere else.
        #expect(MacDocumentTitle.principalNumber(stored: nil, documentId: "d475") == "475")
        #expect(MacDocumentTitle.principalNumber(stored: "", documentId: "d373a") == "373a")
        #expect(MacDocumentTitle.principalNumber(stored: nil, documentId: "ch1") == nil)
        #expect(MacDocumentTitle.principalNumber(stored: nil, documentId: "d710a-1") == nil)
        // So three same-headed telegrams opened from Research no longer read alike in the centre.
        let labels = ["d474", "d475", "d476"].map {
            MacDocumentTitle.principalLabel(volumeLabel: "1946 v6",
                                            documentNumber: MacDocumentTitle.principalNumber(stored: nil, documentId: $0),
                                            documentId: $0)
        }
        #expect(labels == ["1946 v6 · Doc 474", "1946 v6 · Doc 475", "1946 v6 · Doc 476"])
    }

    /// The source gate for MAC-1 (#1921): the main window titles itself by the open document and
    /// draws the standalone window's centre, by the same rule and the same view as the standalone
    /// window. Since L38 (F2) the rule's title is the volume and number, and the centre the head.
    ///
    /// Before L21 the main window set no `.navigationTitle`, so every main window read "FRUS
    /// Explorer" in the Window menu, and its centre was `Text(entry.id)`, the raw
    /// `frus1946v06/d475`. The unit target runs no Mac code, so this reads the source, comments
    /// blanked; the check copy shows the windows themselves.
    ///
    /// Since L165 (the owner's answer 732) both name the document as it names itself once it's read, by way of
    /// `shownEntry`: the entry in the stack is the one the route in passed, and a cross-reference passes `d34`.
    @Test("both document windows take their title and their centre from one rule and one view (MAC-1)")
    func bothWindowsShareTheTitleAndTheCentre() throws {
        let main = NaturalLanguageReadinessScanTests.code(try Self.source("FRUSExplorer/App/MainWindowView.swift"))
        let standalone = NaturalLanguageReadinessScanTests.code(try Self.source("FRUSExplorer/App/MacDocumentView.swift"))
        let flat = { (text: String) in text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }

        // The main window: a title from the open document, the app's name only while none is open.
        #expect(main.contains(".navigationTitle(windowTitle)"), "the main window sets no title of its own")
        let title = try #require(main.range(of: "private var windowTitle: String"),
                                 "MainWindowView has no windowTitle")
        let titleBody = try #require(NaturalLanguageReadinessScanTests.braceBody(in: main, after: title.upperBound))
        #expect(flat(String(main[titleBody])).contains(
            "return MacDocumentTitle.windowTitle(for: entry, volume: appState.manifestStore.entry(forVolumeId: entry.volumeId))"),
                "the main window's title does not follow the standalone window's rule: \(main[titleBody])")
        #expect(flat(String(main[titleBody])).contains("guard let entry = shownEntry else"),
                "the main window's title is not the document as read: \(main[titleBody])")

        // Its centre: the shared view, capped by the width budget; never the raw id again.
        let centre = try #require(main.range(of: "private var documentTitle: some View"),
                                  "MainWindowView has no documentTitle")
        let centreBody = flat(String(main[try #require(
            NaturalLanguageReadinessScanTests.braceBody(in: main, after: centre.upperBound))]))
        #expect(centreBody.contains("MacDocumentPrincipalTitle(entry: entry) .frame(maxWidth: pillBudget)"),
                "the main window's centre is not the shared view under its width budget: \(centreBody)")
        #expect(!centreBody.contains("Text(entry.id)"), "the main window's centre prints the raw id again")
        #expect(centreBody.contains("if let entry = shownEntry, pillBudget >= 60"),
                "the main window's centre is not the document as read: \(centreBody)")
        #expect(flat(main).contains("currentEntry.map { documentsRead[$0.id] ?? $0 }"),
                "the main window's shownEntry is not what the reader read")

        // The standalone window takes the same two.
        #expect(flat(standalone).contains(
            ".navigationTitle(MacDocumentTitle.windowTitle(for: shownEntry, volume: appState.manifestStore.entry(forVolumeId: shownEntry.volumeId)))"),
                "the standalone window's title no longer goes through MacDocumentTitle.windowTitle")
        #expect(flat(standalone).contains(
            "ToolbarItem(placement: .principal) { MacDocumentPrincipalTitle(entry: shownEntry) }"),
                "the standalone window's centre is not the shared view")
        #expect(flat(standalone).contains("documentsRead[currentEntry.id] ?? currentEntry"),
                "the standalone window's shownEntry is not what the reader read")

        // Every reader a window mounts, the main window's one and the standalone window's two, writes what it read into
        // that window's own record.
        for (window, readers) in [(main, 1), (standalone, 2)] {
            #expect(flat(window).components(separatedBy: "MacDocumentView( entry:").count - 1 == readers)
            #expect(flat(window).components(separatedBy: "documentsRead: $documentsRead").count - 1 == readers,
                    "a reader is mounted without its window's record of what it read")
        }
    }

    /// The reader's own lines and panels: the number over the document and between the two buttons, the Research rail
    /// with its Cite and Share panels, the sheet for a changed document, Handoff's title, Source Explorer's heading and
    /// **Open Document in New Window** (L165, the owner's answer 732). Until L165 each drew the heading and the number
    /// the route in passed. The unit target runs no Mac code, so this reads the source, comments blanked:
    /// `DocumentViewTests` holds the rule, `DocumentViewModel.entryAsRead`, over a real parse.
    @Test("the Mac's reader draws a document as it names itself, never the heading or number it was opened under (L165)")
    func theReaderDrawsTheDocumentAsRead() throws {
        let file = NaturalLanguageReadinessScanTests.code(try Self.source("FRUSExplorer/App/MacDocumentView.swift"))
        let start = try #require(file.range(of: "struct MacDocumentView: View"))
        let reader = String(file[try #require(NaturalLanguageReadinessScanTests.braceBody(in: file, after: start.upperBound))])
        #expect(reader.contains("private var shown: DocumentBrowserEntry { vm.entryAsRead }"),
                "the reader's `shown` is not the document as read")
        for passed in ["entry.header", "entry.documentNumber", "vm.documentTitle"] {
            #expect(!reader.contains(passed), "the reader draws \(passed) again, which is not what the volume prints")
        }
        let flat = reader.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(flat.contains("ResearchRailView( entry: shown,"), "the rail, and its Cite and Share panels, take the entry as passed")
        // Between the load and the word to the window, the page notes that the volume isn't here, if it isn't (L173).
        #expect(flat.contains("await vm.load(volumeURL: volumeURL, "
                              + "chaptersMissing: appState.chapterState(of: entry.volumeId).missingIds) if vm.renderModel == nil, "
                              + "!dm.isVolumeDownloaded(entry.volumeId) { loadGate = .volumeMissing } } "
                              + "if vm.renderModel != nil { documentsRead[entry.id] = shown }"),
                "the window isn't told what was read, or is told after a load that read nothing")
    }

    /// What the bar at a document's foot calls a page of its volume (L165, the owner's answer 732): a document by its
    /// number, and a section, which has none, by its own heading. Until L165 the button to a volume's *List of Names*
    /// read *Doc persons*, and so did 8,891 sections in all 553 volumes. The ids and headings here are the index's own.
    @Test("a document goes by its number, and a section of the volume by its own heading (L165)")
    func aSectionIsNamedByItsHeading() {
        func label(_ id: String, _ number: String?, _ header: String) -> String {
            MacDocumentTitle.pageLabel(for: DocumentBrowserEntry(documentId: id, volumeId: "frus1961-63v06",
                                                                 documentNumber: number, header: header))
        }
        let letter = "34. Letter From President Kennedy to Chairman Khrushchev"
        #expect(label("d34", "34", letter) == "Doc 34")
        #expect(label("d34", nil, letter) == "Doc 34", "the number the id spells, for a route that passed none")
        #expect(label("d710a-1", "[Unnumbered document following Document 710 (#1)]", "Joint Chiefs of Staff Minutes")
                == "Unnumbered (d710a-1)")
        // Documents whose ids aren't "d" and a number keep the number the volume prints.
        #expect(label("pm_d2", "PM–2", "PM–2. Telegram from the Secretary of State to the Embassy in Panama") == "Doc PM–2")
        #expect(label("appA", "A", "A. Notes of a Meeting") == "Doc A")
        // Sections: front matter, a chapter, and a chapter whose heading opens with a number, which the index stores.
        #expect(label("persons", nil, "List of Names") == "List of Names")
        for (id, number, heading) in [
            ("ch91", nil, "Arbitration convention between the United States and Japan"),
            ("ch25", "1", "1. Protocol to the Treaty of Peace, signed at Versailles, June 28, 1919"),
            ("ch34subch1", "2", "2. “Wilson - Lloyd George agreement” concerning German tonnage, signed at Paris, May 8, 1919"),
        ] as [(String, String?, String)] {
            #expect(label(id, number, heading) == heading)
        }
        // A section with no heading falls back to its id, as the toolbar's center does.
        #expect(label("persons", nil, "") == "persons")
    }

    /// The Cite panel and the Mac's Search rows print a page's heading on the line under its number, so a section gives
    /// them none to print. And a chapter's own number isn't a document's in the window's title either, which names the
    /// chapter by its id as it does every section (F2).
    @Test("a section of the volume has no number to caption, a chapter whose heading opens with one included (L165)")
    func aSectionHasNoNumberCaption() {
        #expect(MacDocumentTitle.numberCaption(stored: "475", documentId: "d475") == "Doc 475")
        #expect(MacDocumentTitle.numberCaption(stored: nil, documentId: "d475") == "Doc 475")
        #expect(MacDocumentTitle.numberCaption(stored: "[Unnumbered document following Document 710 (#1)]",
                                               documentId: "d710a-1") == "Unnumbered (d710a-1)")
        #expect(MacDocumentTitle.numberCaption(stored: nil, documentId: "preface") == nil)
        #expect(MacDocumentTitle.numberCaption(stored: "1", documentId: "ch25") == nil)
        #expect(MacDocumentTitle.principalNumber(stored: "1", documentId: "ch25") == nil)
        for (id, chapter) in [("ch25", true), ("ch34subch1", true), ("ch1sub4sub2", true),
                              ("d25", false), ("pm_d2", false), ("appA", false), ("chronology", false), ("ch", false)] {
            #expect(MacDocumentTitle.isChapter(documentId: id) == chapter, "\(id)")
        }
    }

    // MARK: - MAC-6 · the empty first window (L21, #1921)

    /// The source gate for MAC-6 (#1921): the empty main window offers **Search** and **Browse the
    /// Corpus** as buttons that run the toolbar's own actions, and its hint is `.secondary`.
    ///
    /// Before L21 the window said "Select a document to begin" with nothing to select, and its one
    /// instruction was `.tertiary`, the grey the HIG reserves for what is unavailable (1.88:1 on
    /// the `macos/research` capture). Each action is one function both doors call, so a click in
    /// the window and a click in the toolbar cannot come to differ: the provenance bind, the
    /// Search field's focus and the fronting of an open window go with both.
    @Test("the empty main window offers Search and Browse the Corpus, the toolbar's own actions, under a secondary hint (MAC-6)")
    func emptyWindowOffersTheTwoWaysIn() throws {
        let main = NaturalLanguageReadinessScanTests.code(try Self.source("FRUSExplorer/App/MainWindowView.swift"))
        let flat = { (text: String) in text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        let body = { (anchor: String) throws -> String in
            let start = try #require(main.range(of: anchor), "MainWindowView has no \(anchor)")
            return flat(String(main[try #require(NaturalLanguageReadinessScanTests.braceBody(in: main, after: start.upperBound))]))
        }

        let placeholder = try body("private struct DocumentPlaceholderView: View")
        #expect(placeholder.contains(
            #"defaultValue: "Use Search (⌥⌘F) or open the Corpus Browser (⇧⌘B)")) .font(.callout) .foregroundStyle(.secondary)"#),
                "the hint is not drawn in .secondary: \(placeholder)")
        #expect(!placeholder.contains(".font(.callout) .foregroundStyle(.tertiary)"),
                "the hint is back in .tertiary, the grey for what is unavailable")
        #expect(placeholder.contains("Button(action: onSearch)"), "the empty window offers no Search button")
        #expect(placeholder.contains("Button(action: onBrowse)"), "the empty window offers no Browse the Corpus button")

        // The window hands the placeholder the toolbar's own two actions. L133 hands it a third after them, the
        // notice's View Volume, which brings the Corpus Browser forward at a volume.
        #expect(flat(main).contains(
            "DocumentPlaceholderView(onResume: { navigationPath.append($0) }, onSearch: openSearch, onBrowse: openCorpusBrowser, onShowVolume: { openVolumeInCorpusBrowser($0) })"),
                "the placeholder is not handed the toolbar's actions")
        let tools = try body("private var trailingTools: some View")
        #expect(tools.contains("Button { openSearch() } label:"), "the toolbar's Search button runs another action")
        #expect(tools.contains("Button { openCorpusBrowser() } label:"), "the toolbar's Browse button runs another action")
        let search = try body("private func openSearch()")
        #expect(search == "appState.bindTool(.search, to: hostID) appState.searchQueryFocusToken &+= 1 openWindow.fronting(id: \"frus.search\")",
                "openSearch() no longer binds, focuses and fronts: \(search)")
        let browse = try body("private func openCorpusBrowser()")
        #expect(browse == "appState.bindTool(.corpusBrowser, to: hostID) openWindow.fronting(id: \"frus.corpusBrowser\")",
                "openCorpusBrowser() no longer binds and fronts: \(browse)")
    }

    // MARK: - L133 · the reader's states fill a document window

    /// Each of the Mac reader's states fills its window as the page does, so the window's status bar stays at its foot
    /// (L133; the owner's answer 621). Seen in a check copy: *Not in Your Copy*, *Volume Not Downloaded*, *Could not
    /// load document* and the spinner while a document loads each sat in the middle of a document window with the
    /// status bar under it, until each took the window's height. Every branch of the body's `Group` is read, so a
    /// state added later must fill the window too. Read from source, since the unit target runs no Mac code.
    @Test("each of the Mac reader's states fills its window, so the status bar stays at its foot (answer 621)")
    func everyReaderStateFillsTheWindow() throws {
        let code = NaturalLanguageReadinessScanTests.code(try Self.source("FRUSExplorer/App/MacDocumentView.swift"))
        let flat = { (text: String) in text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        let body = try #require(code.range(of: "var body: some View"), "MacDocumentView has no body")
        let group = try #require(code.range(of: "Group", range: body.upperBound..<code.endIndex),
                                 "MacDocumentView's body draws no Group")
        let range = try #require(NaturalLanguageReadinessScanTests.braceBody(in: code, after: group.upperBound))
        // The Group's states, each from one `} else` to the next.
        let states = flat(String(code[range])).components(separatedBy: "} else ")
        for drawn in ["webKitDocumentView(renderModel:", "vm.isLoading", "DocumentNotInCopyView(",
                      "\"document.notDownloaded.title\"", "\"Could not load document\""] {
            #expect(states.contains { $0.contains(drawn) }, "MacDocumentView no longer draws \(drawn)")
        }
        #expect(states.count >= 6, "MacDocumentView draws \(states.count) states, not the six read here")
        // Row L218: the page for a volume that isn't here shows its download, and why one failed, and not its button alone.
        #expect(states.contains { $0.contains("\"document.notDownloaded.title\"") && $0.contains("ReaderVolumeDownload(") },
                "Volume Not Downloaded no longer shows its download, or why one failed")
        for state in states {
            #expect(state.contains(".frame(maxWidth: .infinity, maxHeight: .infinity)"),
                    "a state doesn't fill the window, so the status bar would sit halfway up it: \(state)")
        }
    }

    // MARK: - #1761 · the Search window's filter chip ✕

    /// S4 of the build-51 screenshot sweep measured the Date chip's *Clear Date filter* at 8 by 8 points by
    /// accessibility, a click 2 points off it doing nothing, and read the chip's own help on it. The chip's padding now
    /// belongs to its two parts, and its help to its editor alone; the click and the help themselves are checked in the
    /// Mac check copy, since the unit target runs no Mac code.
    @Test("the filter chip's ✕ takes the chip's trailing end at its full height, and the editor's help is the editor's")
    func filterChipClearTargetAndHelp() throws {
        let source = try Self.source("FRUSExplorer/App/SearchSheet.swift")
        let start = try #require(source.range(of: "private func filterTokenView(_ token: SearchFilterToken) -> some View"),
                                 "filterTokenView is no longer in SearchSheet.swift")
        let range = try #require(NaturalLanguageReadinessScanTests.braceBody(in: source, after: start.upperBound))
        let body = NaturalLanguageReadinessScanTests.code(String(source[range]))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(body.contains("filterTokenEditor(token) .padding(.leading, 9) .padding(.vertical, 3) "
                              + ".help(editorHelpText(for: token.field))"),
                "the editor carries the leading and vertical padding and its own help: \(body)")
        #expect(body.contains("Image(systemName: \"xmark\") .font(.caption2.weight(.bold)) "
                              + ".foregroundStyle(Color.accentColor) .padding(.leading, 4) .padding(.trailing, 9) "
                              + ".frame(maxHeight: .infinity) .contentShape(Rectangle())"),
                "the ✕'s label is its glyph alone again: \(body)")
        #expect(body.components(separatedBy: ".help(editorHelpText(").count - 1 == 1,
                "the editor's help is set more than once, so it reaches the ✕ again")
        #expect(!body.contains(".padding(.horizontal, 9)"), "the chip's own padding is back outside the ✕")
    }
}

// MARK: - Mac W-11 · text scaling holds its ground

/// The macOS text-scaling conversion's regrowth guard (Mac W-11 / M-5, shipped in W-2c).
///
/// ## What was converted, and why a guard rather than a memory
/// M-5 deferred "262 fixed-point text sites" in six macOS chrome files. Re-measured at W-2c,
/// 150 of them had already evaporated in the Settings/History consolidations — and SearchSheet
/// had GROWN by 13, because the convention existed and nothing enforced it. The remaining 112
/// were converted to semantic styles by the macOS column of `FRUSTheme`'s table (macOS resolves
/// the same styles smaller than iOS, so the iOS column would have shrunk the chrome). This
/// suite is what stops the file list re-growing after the pass.
///
/// ## The survivor is pinned as EXACTLY present, not merely tolerated
/// A ceiling alone goes vacuous when a refactor deletes the carve-out sites; asserting them
/// present keeps the allowlist honest. There were two until L21 (MAC-1), when the main window's
/// monospaced identity pill became prose and its file joined the zero-literal list.
@Suite("Mac text scaling (W-11)")
struct MacTextScalingAuditTests {

    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// Lines carrying a fixed-point text size — a numeric literal inside `system(size:`.
    /// A scaled metric (`system(size: FRUSTheme.cappedGlyphSize(…)`) is not a literal and
    /// does not count.
    private static func fixedSizeLines(_ relativePath: String) throws -> [String] {
        let source = try String(contentsOf: repoRoot.appending(path: "FRUSExplorer/\(relativePath)"),
                                encoding: .utf8)
        return source.components(separatedBy: .newlines).filter {
            $0.range(of: #"system\(size:\s*[0-9]"#, options: .regularExpression) != nil
        }
    }

    @Test("The converted files carry no fixed-point text sites beyond the carve-out")
    func convertedFilesStayConverted() throws {
        // Zero-literal files: a new `.font(.system(size: N))` here is the debt returning —
        // use the macOS column of FRUSTheme's size→style table instead. MainWindowView joined the
        // list at L21 (MAC-1): its monospaced 12 pt pill, the carve-out it held, became the
        // standalone window's `MacDocumentPrincipalTitle`, prose in `.body`.
        for file in ["App/SupportingViews.swift", "App/SearchSheet.swift",
                     "Settings/FRUSSettingsView.swift", "App/HistoryWindowView.swift",
                     "App/MainWindowView.swift"] {
            let lines = try Self.fixedSizeLines(file)
            #expect(lines.isEmpty, """
                \(file) gained a fixed-point text site after the W-11 conversion: \
                \(lines.first ?? ""). Fixed sizes ignore the user's text-size setting — convert \
                by the macOS column of FRUSTheme's table (11 → .subheadline, 12 → .callout, \
                13 → .body, ≤10 → .caption2), chaining .weight() where the site had one.
                """)
        }

        // The documented carve-out, pinned as present so the allowlist cannot go vacuous: the
        // chevron centred in a fixed 34×34 hit circle, LEAVE-FIXED with its reason at the site.
        // (The width-budgeted monospaced identity pill was the other until L21; see above.)
        let reader = try Self.fixedSizeLines("App/MacDocumentView.swift")
        #expect(reader.count == 1, "MacDocumentView allows exactly the 34×34 chevron: \(reader)")
        #expect(reader.first?.contains("weight: .semibold") == true)
    }
}

// MARK: - SelectGlyphTests

/// The glyph beside a "Select a bar" hint is the platform's own (#1380).
///
/// #1380 moved the Mac off `hand.tap` to a clicking pointer, behind `#if os(macOS)` in
/// `FRUSTheme.selectGlyph`. This target runs on iOS only, so it cannot see the Mac branch — the
/// source scan `CodingStandardsAuditTests.macTextNeverSaysTap` holds that side, refusing any
/// `hand.tap` literal the Mac compiles. What this holds is the other side: iPhone and iPad keep the
/// tapping hand they had. It passes on `v2`'s behaviour by design, so it is a control, not a
/// regression guard for the Mac, and it fails on any iOS destination if the iOS branch changes.
///
/// Version history:
///   1.0 — 2026-09-25: #1380
struct SelectGlyphTests {

    /// iOS draws the tapping hand, as it did before #1380.
    @Test("iOS keeps the tapping hand beside a select hint (#1380)")
    func iOSKeepsTheTappingHand() {
        #expect(FRUSTheme.selectGlyph == "hand.tap")
    }
}

// MARK: - MacShortcutCopyTests

/// The shortcuts the Mac's on-screen text names are the ones its Find menu registers (lane HYG).
///
/// ## The defect it stops
/// Full-text Search has had three key equivalents: ⌘F, then ⌘S when ⌘F became Find in Document
/// (#363 #5), then ⌥⌘F when UI review M-14 gave ⌘S back to Save. Each move changed the
/// `.keyboardShortcut` and left text behind. Until lane HYG the main window's toolbar tooltip
/// still read "Open the full-text search window (⌘F)" — the key that opens the find bar — and its
/// empty-state hint read "Use Search (⌘S)", a key the app binds to nothing. A reader who pressed
/// what the screen told them got a find bar, or nothing.
///
/// ## The rule
/// The shortcut is read from `FindMenuContent`, where it is registered — the `.keyboardShortcut(`
/// that follows the menu item's own key, parsed by its balanced parentheses — and each string that
/// names it is read from its `defaultValue:`. Their parenthesised glyph groups are compared as
/// SETS, because the app writes ⌘⇧B in one string and ⇧⌘B in another and both are the same keys.
///
/// This target runs on iOS and these strings are the Mac's, so the test reads source and gives the
/// same result on every destination. What a Mac window shows is the owner's check.
///
/// Version history:
///   1.0 — lane HYG (2026-10-01): initial implementation
///   1.1 — FRUSCoreKit, part 1: the stale-shortcut scan reads `FRUSCoreKit/` as well as
///          `FRUSExplorer/`, through `AppSourceTree`, and names each file from the repository root
@Suite("Mac shortcut copy")
struct MacShortcutCopyTests {

    /// The repository root, found by walking up from this file.
    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// Reads a source file under the app target.
    private static func source(_ relativePath: String) throws -> String {
        try String(contentsOf: repoRoot.appending(path: relativePath), encoding: .utf8)
    }

    /// Why a reader below could not read what it was asked for. Thrown, not recorded with
    /// `#require`, so the fixture test can expect it without the expectation itself failing.
    struct ReadError: Error, CustomStringConvertible {
        let description: String
    }

    /// The keys a registered shortcut presses: its modifier glyphs and its key, upper-cased.
    ///
    /// Reads the first `.keyboardShortcut(` after the menu item keyed `menuKey` in `source`, and
    /// requires that no other `Button(` comes between them, so the shortcut is that item's own.
    static func registeredKeys(of menuKey: String, in source: String) throws -> Set<Character> {
        guard let anchor = source.range(of: "localized: \"\(menuKey)\"") else {
            throw ReadError(description: "no menu item is keyed \(menuKey)")
        }
        guard let call = source.range(of: ".keyboardShortcut(", range: anchor.upperBound..<source.endIndex) else {
            throw ReadError(description: "no .keyboardShortcut( follows \(menuKey)")
        }
        guard !source[anchor.upperBound..<call.lowerBound].contains("Button(") else {
            throw ReadError(description: "another Button( sits between \(menuKey) and the next shortcut, "
                                + "so that shortcut is not this item's")
        }
        let open = source.index(before: call.upperBound)
        var depth = 0
        var close = open
        for index in source[open...].indices {
            if source[index] == "(" { depth += 1 }
            if source[index] == ")" { depth -= 1 }
            if depth == 0 { close = index; break }
        }
        guard close > open else {
            throw ReadError(description: "\(menuKey)'s .keyboardShortcut( never closes")
        }
        let arguments = String(source[source.index(after: open)..<close])
        // `"f", modifiers: [.command, .option]` — the key is the one quoted character.
        let quoted = arguments.split(separator: "\"", omittingEmptySubsequences: false)
        guard quoted.count == 3, quoted[1].count == 1 else {
            throw ReadError(description: "\(menuKey)'s shortcut is not a one-character key: \(arguments)")
        }
        var keys: Set<Character> = [Character(quoted[1].uppercased())]
        let glyphs: [(modifier: String, glyph: Character)] = [
            (".command", "⌘"), (".option", "⌥"), (".shift", "⇧"), (".control", "⌃"),
        ]
        for (modifier, glyph) in glyphs where arguments.contains(modifier) { keys.insert(glyph) }
        return keys
    }

    /// The parenthesised groups of `text` that name a shortcut — each holds ⌘ — as key sets, in order.
    static func namedShortcuts(in text: String) -> [Set<Character>] {
        var groups: [Set<Character>] = []
        var rest = text[...]
        while let open = rest.firstIndex(of: "("), let close = rest[open...].firstIndex(of: ")") {
            let inside = rest[rest.index(after: open)..<close]
            if inside.contains("⌘") { groups.append(Set(inside)) }
            rest = rest[rest.index(after: close)...]
        }
        return groups
    }

    /// Whether `text` names ⌘S itself: not ⇧⌘S or ⌥⌘S, which are other shortcuts, and not the
    /// start of a word such as ⌘Space.
    static func namesBareCommandS(_ text: String) -> Bool {
        var rest = text[...]
        while let hit = rest.range(of: "⌘S") {
            let before = hit.lowerBound > text.startIndex ? text[text.index(before: hit.lowerBound)] : " "
            let after = hit.upperBound < text.endIndex ? text[hit.upperBound] : " "
            if !"⌥⇧⌃".contains(before), !after.isLetter { return true }
            rest = rest[hit.upperBound...]
        }
        return false
    }

    /// The `defaultValue:` of the string keyed `key` in `source`.
    static func defaultValue(of key: String, in source: String) throws -> String {
        guard let anchor = source.range(of: "localized: \"\(key)\"") else {
            throw ReadError(description: "no string is keyed \(key)")
        }
        guard let label = source.range(of: "defaultValue: \"", range: anchor.upperBound..<source.endIndex) else {
            throw ReadError(description: "\(key) has no defaultValue")
        }
        let rest = source[label.upperBound...]
        guard let close = rest.firstIndex(of: "\"") else {
            throw ReadError(description: "\(key)'s defaultValue never closes")
        }
        return String(rest[..<close])
    }

    /// The premise: what the Find menu registers. If Search moves again, this fails first and the
    /// strings below fail with it until they are moved too.
    @Test("The Mac Find menu registers ⌥⌘F for Search and ⇧⌘B for the Corpus Browser")
    func findMenuRegistersTheShortcuts() throws {
        let app = try Self.source("FRUSExplorer/App/FRUSExplorerApp.swift")
        #expect(try Self.registeredKeys(of: "menu.find.search.mac", in: app) == ["⌥", "⌘", "F"])
        #expect(try Self.registeredKeys(of: "menu.find.corpusBrowser", in: app) == ["⇧", "⌘", "B"])
        // ⌘F is Find in Document's, which is why a Search string naming it is wrong.
        #expect(try Self.registeredKeys(of: "menu.find.inDocument", in: app) == ["⌘", "F"])
    }

    /// Each main-window string that names a Search or Corpus Browser shortcut names the one the
    /// Find menu registers for it.
    @Test("The main window's tooltips and hint name the shortcuts the Find menu registers")
    func mainWindowNamesTheRegisteredShortcuts() throws {
        let app = try Self.source("FRUSExplorer/App/FRUSExplorerApp.swift")
        let window = try Self.source("FRUSExplorer/App/MainWindowView.swift")
        let search = try Self.registeredKeys(of: "menu.find.search.mac", in: app)
        let browser = try Self.registeredKeys(of: "menu.find.corpusBrowser", in: app)
        let expected: [(key: String, shortcuts: [Set<Character>])] = [
            ("mainwindow.tools.search.help", [search]),
            ("mainwindow.tools.browse.help", [browser]),
            ("mainwindow.placeholder.hint", [search, browser]),
        ]
        for (key, shortcuts) in expected {
            let text = try Self.defaultValue(of: key, in: window)
            #expect(Self.namedShortcuts(in: text) == shortcuts,
                    "\(key) reads “\(text)”, which does not name the registered shortcut(s)")
        }
    }

    /// Tree-wide, for the two stale spellings: no string the app shows names ⌘S, which the app
    /// binds to nothing, and none that speaks of Search names a bare ⌘F, which is Find in
    /// Document. Read line by line with comment lines dropped; a string literal is what sits
    /// between two unescaped quotes on one line.
    @Test("No string in the app names ⌘S, or a bare ⌘F for Search")
    func noStringNamesAStaleSearchShortcut() throws {
        // `FRUSExplorer/` and `FRUSCoreKit/`, each file named from the repository root.
        let paths = AppSourceTree.swiftFiles(in: Self.repoRoot)
            .map { String($0.path.dropFirst(Self.repoRoot.path.count + 1)) }
        let literal = try NSRegularExpression(pattern: #""((?:[^"\\]|\\.)*)""#)
        var shortcutLiterals = 0
        var stale: [String] = []
        var bound = 0
        for path in paths {
            let text = try String(contentsOf: Self.repoRoot.appending(path: path), encoding: .utf8)
            for (number, line) in text.components(separatedBy: "\n").enumerated() {
                let code = line.trimmingCharacters(in: .whitespaces)
                guard !code.hasPrefix("//") else { continue }
                if code.contains(#".keyboardShortcut("s""#) { bound += 1 }
                for match in literal.matches(in: line, range: NSRange(line.startIndex..., in: line)) {
                    guard let range = Range(match.range(at: 1), in: line) else { continue }
                    let value = String(line[range])
                    guard value.contains("⌘") else { continue }
                    shortcutLiterals += 1
                    let groups = Self.namedShortcuts(in: value)
                    if Self.namesBareCommandS(value) || (value.contains("earch") && groups.contains(["⌘", "F"])) {
                        stale.append("\(path):\(number + 1) — \(value)")
                    }
                }
            }
        }
        // A scan that reads no literal finds none stale, so both counts are asserted.
        print("[MacShortcutCopy] \(paths.count) files, \(shortcutLiterals) string literals naming a ⌘ shortcut")
        #expect(paths.count > 400, "Read only \(paths.count) Swift files under FRUSExplorer/ and FRUSCoreKit/")
        #expect(shortcutLiterals >= 5, "Found only \(shortcutLiterals) string literal(s) naming a ⌘ shortcut")
        #expect(bound == 0, """
            The app binds ⌘S now (\(bound) `.keyboardShortcut("s"` call(s)), so a string naming it \
            may be right — re-derive this test's ⌘S rule from what the key is bound to.
            """)
        #expect(stale.isEmpty, """
            A string names a shortcut full-text Search does not have. It is ⌥⌘F; ⌘F is Find in \
            Document and ⌘S is unbound:
            \(stale.joined(separator: "\n"))
            """)
    }

    /// The readers, driven: a registered shortcut is its own item's, and a group of glyphs is a
    /// shortcut only when it holds ⌘.
    @Test("The shortcut readers read one item's shortcut and only glyph groups")
    func readersReadWhatTheySay() throws {
        let menu = """
            Button(String(localized: "a.search", defaultValue: "Search…")) { open() }
            // ⌥⌘F, not ⌘S
            .keyboardShortcut("f", modifiers: [.command, .option])
            Button(String(localized: "a.plain", defaultValue: "Plain")) { open() }
            Button(String(localized: "a.find", defaultValue: "Find")) { find() }
            .keyboardShortcut("g", modifiers: .command)
            """
        #expect(try Self.registeredKeys(of: "a.search", in: menu) == ["⌥", "⌘", "F"])
        #expect(try Self.registeredKeys(of: "a.find", in: menu) == ["⌘", "G"])
        // `a.plain` has no shortcut of its own: the next one belongs to the button after it.
        #expect(throws: ReadError.self) { try Self.registeredKeys(of: "a.plain", in: menu) }
        #expect(throws: ReadError.self) { try Self.registeredKeys(of: "a.absent", in: menu) }
        #expect(throws: ReadError.self) { try Self.defaultValue(of: "a.absent", in: menu) }
        #expect(Self.namedShortcuts(in: "Use Search (⌥⌘F) or open the Corpus Browser (⇧⌘B)")
                == [["⌥", "⌘", "F"], ["⇧", "⌘", "B"]])
        #expect(Self.namedShortcuts(in: "Open it (see below) with ⌘F") == [])
        #expect(Self.namedShortcuts(in: "Browse (⌘⇧B)") == Self.namedShortcuts(in: "Browse (⇧⌘B)"))
        #expect(Self.namesBareCommandS("Use Search (⌘S) or open the Corpus Browser (⇧⌘B)"))
        #expect(!Self.namesBareCommandS("Save As (⇧⌘S)"))
        #expect(!Self.namesBareCommandS("Save As (⌥⌘S)"))
        #expect(!Self.namesBareCommandS("Spotlight (⌘Space)"))
        #expect(!Self.namesBareCommandS("Use Search (⌥⌘F)"))
        #expect(try Self.defaultValue(
            of: "a.find", in: #"String(localized: "a.find", defaultValue: "Find (⌘G)")"#) == "Find (⌘G)")
    }
}

// MARK: - MacDatePickerScanTests (L73)

/// L73. On the Mac a compact `DatePicker` whose bound is its partner's day draws a day clamped to the partner's OLD day
/// when code moves both days in one update: AppKit applies the new day before the new bound, and nothing writes the
/// clamped day back, so the model keeps the range the screen loads while the field shows another. Read in the Mac
/// check copy at `5a38ae40` and in a scratch app (the plan of record's L73).
///
/// Version history:
///   1.0 — L73: every date picker bounded by its partner's day is keyed by `.id` on a count that code's sets of the
///          range raise, and no two in a file under one key; with the scan's own fixture test
@Suite("A date picker bounded by its partner's day is rebuilt when code sets the range (L73)")
struct MacDatePickerScanTests {

    /// The repository root, found by walking up from this file.
    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// One `DatePicker(` call as the scan reads it: where it starts, the text of its `in:` argument, and the names
    /// of the modifiers chained after it.
    struct DatePickerCall: Equatable {
        /// The file the call is in, from the repository's root.
        let file: String
        /// The line of the call's first character.
        let line: Int
        /// The text of the call's `in:` argument, or `nil` for a picker with no bound.
        let bound: String?
        /// The modifiers chained after the call, in order (`datePickerStyle`, `labelsHidden`, `id`, …).
        let modifiers: [String]
        /// The text inside the call's `.id(…)`, or `nil` for a picker with none.
        let key: String?
        /// `file:line` of the call's first character.
        var location: String { "\(file):\(line)" }
    }

    /// The index of the bracket that closes the one at `open`, counting `(`, `[` and `{` alike, and skipping string
    /// literals and line comments, so a label's or a closure's brackets do not end the call early.
    static func closingBracket(of open: Int, in chars: [Character]) -> Int? {
        var depth = 0
        var i = open
        while i < chars.count {
            let c = chars[i]
            if c == "\"" {
                i += 1
                while i < chars.count, chars[i] != "\"" { i += chars[i] == "\\" ? 2 : 1 }
            } else if c == "/", i + 1 < chars.count, chars[i + 1] == "/" {
                while i < chars.count, chars[i] != "\n" { i += 1 }
            } else if "([{".contains(c) {
                depth += 1
            } else if ")]}".contains(c) {
                depth -= 1
                if depth == 0 { return i }
            }
            i += 1
        }
        return nil
    }

    /// The text of the argument labelled `in:` among a call's top-level arguments, trimmed, or `nil`.
    static func boundArgument(in arguments: String) -> String? {
        let chars = Array(arguments)
        var start = 0
        var i = 0
        var pieces: [String] = []
        while i < chars.count {
            if "([{".contains(chars[i]) || chars[i] == "\"" {
                if chars[i] == "\"" {
                    i += 1
                    while i < chars.count, chars[i] != "\"" { i += chars[i] == "\\" ? 2 : 1 }
                } else if let close = closingBracket(of: i, in: chars) {
                    i = close
                }
            } else if chars[i] == "," {
                pieces.append(String(chars[start..<i]))
                start = i + 1
            }
            i += 1
        }
        pieces.append(String(chars[min(start, chars.count)...]))
        return pieces.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { $0.hasPrefix("in:") }
            .map { String($0.dropFirst(3)).trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    /// Every `DatePicker(` call in `source`, each read whole by its brackets, with the modifiers chained after it.
    static func datePickerCalls(in source: String, file: String) -> [DatePickerCall] {
        let chars = Array(source)
        let marker = Array("DatePicker(")
        var calls: [DatePickerCall] = []
        var i = 0
        while i + marker.count <= chars.count {
            let precededByName = i > 0 && (chars[i - 1].isLetter || chars[i - 1].isNumber || chars[i - 1] == "_")
            guard !precededByName, Array(chars[i..<(i + marker.count)]) == marker else { i += 1; continue }
            let open = i + marker.count - 1
            guard let close = closingBracket(of: open, in: chars) else { break }
            var modifiers: [String] = []
            var key: String?
            var j = close + 1
            while true {
                while j < chars.count, chars[j].isWhitespace { j += 1 }
                guard j < chars.count, chars[j] == "." else { break }
                var k = j + 1
                var name = ""
                while k < chars.count, chars[k].isLetter || chars[k].isNumber || chars[k] == "_" {
                    name.append(chars[k])
                    k += 1
                }
                guard !name.isEmpty else { break }
                modifiers.append(name)
                if k < chars.count, chars[k] == "(" {
                    guard let end = closingBracket(of: k, in: chars) else { break }
                    if name == "id" { key = String(chars[(k + 1)..<end]).trimmingCharacters(in: .whitespacesAndNewlines) }
                    k = end + 1
                }
                j = k
            }
            let line = chars[..<i].reduce(1) { $1 == "\n" ? $0 + 1 : $0 }
            calls.append(DatePickerCall(file: file, line: line,
                                        bound: boundArgument(in: String(chars[(open + 1)..<close])),
                                        modifiers: modifiers, key: key))
            i = close + 1
        }
        return calls
    }

    /// Whether a bound names a range's start or end (`...vm.rangeEnd`, `vm.dateRangeStart...`,
    /// `day(fromISO: endISO)`): a word of an identifier in it, split at its capitals, is *start* or *end*. A bound
    /// that names neither, such as the corpus's range, does not move with the partner.
    static func boundNamesAStartOrAnEnd(_ bound: String) -> Bool {
        var words: [String] = []
        var word = ""
        var previous: Character?
        for c in bound {
            if c.isLetter || c.isNumber {
                if c.isUppercase, let p = previous, p.isLowercase || p.isNumber {
                    words.append(word)
                    word = ""
                }
                word.append(c)
            } else if !word.isEmpty {
                words.append(word)
                word = ""
            }
            previous = c
        }
        words.append(word)
        return words.contains { ["start", "end"].contains($0.lowercased()) }
    }

    /// L73. On the Mac a compact `DatePicker` whose bound is its partner's day draws a day clamped to the partner's
    /// OLD day when code moves both days in one update: AppKit applies the new day before the new bound, and nothing
    /// writes the clamped day back, so the model keeps the range the screen loads while the field shows another.
    /// Chronology drew *12/31/1969* on every fresh open from 1.0 on; the Mac word cloud's range and Search's Filters
    /// drew a day of the range before after a hand-off. A picker rebuilt when code sets the range is made with its day
    /// and its bound together, so each such picker is keyed by `.id` on a count that code's sets raise.
    @Test("Every date picker bounded by its partner's day is rebuilt when code sets the range (L73)")
    func boundedDatePickersAreRebuiltWhenCodeSetsTheRange() throws {
        var bounded: [DatePickerCall] = []
        for url in AppSourceTree.swiftFiles(in: Self.repoRoot) {
            let text = try String(contentsOf: url, encoding: .utf8)
            guard text.contains("DatePicker(") else { continue }
            let file = url.path.replacingOccurrences(of: Self.repoRoot.path + "/", with: "")
            bounded += Self.datePickerCalls(in: text, file: file).filter {
                $0.bound.map(Self.boundNamesAStartOrAnEnd) ?? false
            }
        }
        // The six of L73's walk: Chronology's, Search's Filters' and the Mac word cloud's From and To.
        #expect(bounded.count >= 6, "the scan read \(bounded.count) pickers bounded by a partner's day, not L73's six")
        let unkeyed = bounded.filter { !$0.modifiers.contains("id") }.map(\.location)
        #expect(unkeyed.isEmpty, """
            A date picker bounded by its partner's day draws a clamped day on the Mac when code moves both days at \
            once. Key it with `.id(…)` on a count that code's sets of the range raise: \(unkeyed)
            """)
        // Two pickers of a pair under one key collide in a container that tells its rows apart by key: in the Mac's
        // Form, Search's Filters drew To as a second From under L73's first fix, which keyed both by the count alone.
        let shared = Dictionary(grouping: bounded.filter { $0.key != nil }, by: { "\($0.file) \($0.key ?? "")" })
            .values.filter { $0.count > 1 }.flatMap { $0.map(\.location) }.sorted()
        #expect(shared.isEmpty, "two date pickers of one file are under one key; give each field its own: \(shared)")
    }

    @Test("The date picker scan reads a call whole, its bound, and the modifiers chained after it")
    func datePickerScanReadsACallWhole() {
        let fixture = """
            DatePicker(String(localized: "a", defaultValue: "From (day)"), selection: Binding(
                get: { day(fromISO: startISO) ?? .distantPast }, set: { scope = f($0, "x)") }
            ), in: ...(day(fromISO: endISO) ?? .now), displayedComponents: .date)
            .datePickerStyle(.compact)
            .id(revision) // a comment with a ) in it
            DatePicker("To", selection: $to, in: corpusRange)
                .labelsHidden()
            MyDatePicker("Not one", selection: $other)
            """
        let calls = Self.datePickerCalls(in: fixture, file: "f")
        #expect(calls.map(\.location) == ["f:1", "f:6"])
        #expect(calls.first?.bound == "...(day(fromISO: endISO) ?? .now)")
        #expect(calls.first?.modifiers == ["datePickerStyle", "id"])
        #expect(calls.first?.key == "revision")
        #expect(calls.last?.key == nil)
        #expect(calls.last?.bound == "corpusRange")
        #expect(calls.last?.modifiers == ["labelsHidden"])
        #expect(Self.boundNamesAStartOrAnEnd("...(day(fromISO: endISO) ?? .now)"))
        #expect(Self.boundNamesAStartOrAnEnd("...vm.rangeEnd"))
        #expect(Self.boundNamesAStartOrAnEnd("vm.dateRangeStart..."))
        #expect(!Self.boundNamesAStartOrAnEnd("corpusRange"))
        #expect(!Self.boundNamesAStartOrAnEnd("calendarWeekend...pending"))
        #expect(Self.boundArgument(in: #"selection: $x, displayedComponents: .date"#) == nil)
    }
}

// MARK: - MacFocusFollowingScanTests

/// L87 (#2134): on the Mac, the ⚙ Collection popover's *Wording* and a document's Research rail keep the control
/// keyboard focus moves to in view.
///
/// - **Wording.** The popover's `Form` brings a focused control's ROW into view, and a `DisclosureGroup` is one row:
///   with the group open, Tab walked its fields below the popover's edge. In place, the fields are now rows of the
///   section under a row that opens them, as the two steps open theirs.
/// - **The rail** is a `ScrollView`, which follows no focus by itself. Its controls are stops of a `@FocusState`, and a
///   `ScrollViewReader` scrolls the one focus lands on into view.
///
/// ## Where it can fail
/// Source scans: no test target runs on macOS. The Form's row-by-row scrolling and both fixes were measured in a
/// scratch app hosting the popover's form, Tab sent as real key events to text fields (the row's record in the plan
/// of record). SwiftUI's own focus, which the rail's buttons take only with Keyboard navigation on, moves in no
/// background app, so the rail is walked on a Mac with Keyboard navigation on, by R9c and the PR's steps.
///
/// Version history:
///   1.0 — L87 (#2134): initial implementation
@Suite("On the Mac, Wording and the Research rail keep the focused control in view (L87)")
struct MacFocusFollowingScanTests {

    /// The repository root, found by walking up from this file.
    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// The file at `path` from the repository's root, with each line's `//` comment cut.
    static func code(_ path: String) throws -> String {
        try String(contentsOf: repoRoot.appending(path: path), encoding: .utf8)
            .components(separatedBy: "\n")
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
            .joined(separator: "\n")
    }

    /// The braces-inclusive body opened by the first `{` after `header`, which must occur once in `code`.
    static func body(after header: String, in code: String) throws -> String {
        let occurrences = code.components(separatedBy: header).count - 1
        try #require(occurrences == 1, "\"\(header)\" occurs \(occurrences) times, not once")
        let start = try #require(code.range(of: header))
        let open = try #require(code[start.upperBound...].firstIndex(of: "{"), "\"\(header)\" opens no body")
        var depth = 0
        var cursor = open
        while cursor < code.endIndex {
            if code[cursor] == "{" { depth += 1 }
            if code[cursor] == "}" {
                depth -= 1
                if depth == 0 { return String(code[open...cursor]) }
            }
            cursor = code.index(after: cursor)
        }
        Issue.record("\"\(header)\"'s body never closes")
        return ""
    }

    /// `text` with every run of whitespace removed, so a scan matches a call however it is wrapped.
    static func squeezed(_ text: String) -> String {
        text.filter { !$0.isWhitespace }
    }

    /// In place, *Wording*'s fields are rows of the section, under a row that opens them: no `DisclosureGroup`.
    @Test("In the Mac popover, Wording's fields are rows of the section, not one disclosure group's row")
    func wordingOpensAsRows() throws {
        let code = try Self.code("FRUSExplorer/Collections/CollectionCompositionRows.swift")
        let rows = try Self.body(after: "struct CollectionCitationsRows: View", in: code)
        let inPlace = try #require(rows.range(of: "case .inPlace:"), "CollectionCitationsRows has no in-place case")
        let after = String(rows[inPlace.upperBound...])
        #expect(!after.contains("DisclosureGroup("), """
            In place, Wording still opens in a DisclosureGroup: the Mac's Form lays it out as one row and brings that \
            row into view, not the focused field, so Tab walks the fields out of sight (#2134)
            """)
        let opened = Self.squeezed("if wordingOpen { CollectionWordingFields(collection: collection) }")
        #expect(Self.squeezed(after).contains(opened),
                "In place, Wording's fields are not rows of the section under their row")
        #expect(Self.squeezed(after).contains(Self.squeezed("withAnimation { wordingOpen.toggle() }")),
                "In place, nothing opens Wording's fields")
    }

    /// The rail scrolls to the control focus lands on, and its controls are stops.
    @Test("The Research rail scrolls the control keyboard focus lands on into view")
    func theRailFollowsFocus() throws {
        let code = try Self.code("FRUSExplorer/DocumentView/ResearchRailView.swift")
        let rail = try Self.body(after: "struct ResearchRailView: View", in: code)
        let body = Self.squeezed(try Self.body(after: "var body: some View", in: rail))
        let reader = try #require(body.range(of: "ScrollViewReader{proxyin"), """
            The rail's scroll view is in no ScrollViewReader: nothing scrolls it to the control focus moves to (#2134)
            """)
        let scroll = try #require(body.range(of: "ScrollView{"), "the rail has no ScrollView")
        #expect(reader.upperBound <= scroll.lowerBound, "the reader does not enclose the rail's scroll view")
        #expect(body.contains(Self.squeezed("""
            .onChange(of: focusedStop) { _, stop in
                guard let stop else { return }
            """)) && body.contains("proxy.scrollTo(stop)"), "the rail does not scroll to the stop focus lands on")
        // Every stop the rail names is marked on a control.
        let stops = ["toolsInfo", "tile(", "header(", "topic(", "moreTopics", "note(", "addNoteToHighlight", "addNote,",
                     "tag(", "addTag", "addToCollection"]
        let marked = Self.squeezed(rail)
        for stop in stops {
            #expect(marked.contains(".railStop(.\(stop)"), "no control of the rail is the stop .\(stop)")
        }
    }
}

// MARK: - MacCollectionPopoverScanTests

/// L92: the Mac sitting of 2026-12-03 (the plan of record's row L92; the owner's "All of them", answer 145) found five
/// faults in the Collections window, the ⚙ Collection popover's four and a document row's one.
///
/// - **C1.** The popover's author line was `TextField(authorPlaceholder, …)`, and a Mac `Form` draws a text field's
///   title as the row's label: the row read "A3c walk | Jane Doe", the active project's name beside the line, and
///   VoiceOver named the field the same. The part's own name, *Author line*, labels it now, and the project's name is
///   its prompt.
/// - **C2.** Each open *Wording* row read its word three times, *Contents  Contents … Contents*: since L87 the fields
///   are rows of the Form, which draws their labels. The label is hidden.
/// - **C3.** With Keyboard navigation on, the popover left the control Tab moved to out of sight. Walked in a check
///   copy of `v2` at `19b1a665` with an AX reader logging each stop, 5 of 24 were: *Wording*'s row, *Persons Index*,
///   *Documents Cited, Not Included*, *Archival Files Cited* and *Page numbers in Word*. The Form scrolls to a text
///   field a stop late, and to a button or a switch not at all. Every control is a stop now, and the popover scrolls the
///   one a key moves focus to into view, as L87's rail does.
/// - **C4.** A click on a single-line part in the preview focused its field with all its text selected, so typing
///   replaced it. The caret goes after the text (the owner's "Caret at the end", answer 147).
/// - **D3.** A document's row had a page and an arrow out of a square, told apart only by their help, which VoiceOver
///   read as "Book With Visible Pages" and "Up-Right Arrow In A Square". A book and a globe now, named for what they
///   open (the owner's "Distinct icons", answer 149).
///
/// ## Where it can fail
/// Source scans: no test target runs on macOS ([[env_mac_only_code_has_no_runtime_tests]]). Each fault was measured on
/// `v2`'s code in a check copy, and each fix walked in one, with Keyboard navigation on and real Tab presses (the row's
/// record in the plan of record). These scans keep the shape that walk passed.
///
/// Version history:
///   1.0 — L92: initial implementation
///   1.1 — L191: step 2's switches are stops by what each prints, and a click in the preview opens step 2 at one
@Suite("On the Mac, the Collection popover's labels, its Tab stops in view, the caret a click places, a row's two opens (L92)")
struct MacCollectionPopoverScanTests {

    /// The Mac Collections window's source, comments cut.
    private static func managerCode() throws -> String {
        try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/MacCollectionManagerView.swift")
    }

    /// The collection's settings' shared rows, comments cut.
    private static func rowsCode() throws -> String {
        try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/CollectionCompositionRows.swift")
    }

    /// The popover's form, squeezed.
    private static func popoverForm() throws -> String {
        MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "private var macCollectionSettingsForm: some View", in: try managerCode()))
    }

    /// C1: the author line is labelled by its part, and the project's name is only its prompt.
    @Test("C1: the popover's author line is labelled Author line, with the project's name as its prompt")
    func theAuthorLineIsLabelledByItsPart() throws {
        let code = try Self.managerCode()
        #expect(!MacFocusFollowingScanTests.squeezed(code).contains("TextField(authorPlaceholder,"), """
            The author line's title is still the active project's name: a Mac Form draws it as the row's label, and \
            VoiceOver names the field by it ("A3c walk | Jane Doe", the sitting's C1)
            """)
        let form = try Self.popoverForm()
        #expect(form.contains("prompt:Text(authorPlaceholder)"), "the project's name is not the author line's prompt")
        #expect(form.contains("Text(CollectionFrontMatterPart.authorLine.partName)"),
                "the author line is not labelled by its part's name, Author line")
    }

    /// C2: *Wording*'s fields draw no label of their own, and keep VoiceOver's name.
    @Test("C2: Wording's fields draw no label of their own beside the app's word")
    func wordingFieldsDrawNoLabel() throws {
        let fields = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "struct CollectionWordingFields: View", in: try Self.rowsCode()))
        let field = try #require(fields.range(of: "TextField(text:wording(label)"), "Wording's field is not found")
        let chain = String(fields[field.lowerBound...])
        #expect(chain.contains(".labelsHidden()"), """
            Wording's field draws its own label: as rows of the Mac popover's Form each read its word three times, \
            "Contents  Contents … Contents" (the sitting's C2)
            """)
        #expect(chain.contains(".accessibilityLabel("), "Wording's field lost the name VoiceOver reads")
    }

    /// C3: the popover follows keyboard focus, only a key's, and scrolls the least distance.
    @Test("C3: the popover brings the control a key moves focus to into view")
    func thePopoverFollowsKeyboardFocus() throws {
        let popover = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "private var macCollectionSettingsPopover: some View", in: try Self.managerCode()))
        let reader = try #require(popover.range(of: "ScrollViewReader{proxyin"), "the popover has no scroll reader")
        let follow = try #require(popover.range(of: ".modifier(CollectionSettingsFocusFollow(proxy:proxy))"), """
            The popover's form follows no keyboard focus: with Keyboard navigation on, Tab leaves the control it moves \
            to below the popover's edge (the sitting's C3)
            """)
        #expect(reader.upperBound <= follow.lowerBound, "the follower is not given the popover's scroll reader")

        let rows = try Self.rowsCode()
        let follower = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "@MainActor func bringIntoView(_ id: AnyHashable)", in: rows))
        #expect(follower.contains("guardletevent=NSApp.currentEvent?.type,[.keyDown,.keyUp,.flagsChanged].contains(event)else{return}"), """
            The popover would follow focus a click gave too, and scroll away from the field a click in the preview \
            centred (L84)
            """)
        #expect(follower.contains("proxy.scrollTo(id)}") && !follower.contains("anchor:"),
                "the popover does not scroll the least distance to the stop")
        let stop = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "struct CollectionSettingsStop: ViewModifier", in: rows))
        #expect(stop.contains(".focused($focused).id(id).onChange(of:focused){_,nowinifnow{follower.bringIntoView(id)}}"),
                "a stop does not bring its control into view as focus lands on it")
    }

    /// C3: every control the popover's Tab walk reaches is a stop, under an id no other stop has.
    @Test("C3: every control of the popover is a stop, each under its own id")
    func everyControlIsAStop() throws {
        let rows = MacFocusFollowingScanTests.squeezed(try Self.rowsCode())
        // The popover's sections, top to bottom: the steps' rows and their offer, step 1's and step 2's controls, the
        // citations, Wording's fields, the page.
        let stops = [
            ".collectionSettingsStop(identifier)",
            ".collectionSettingsStop(\"collection.settings.offer\")",
            ".collectionSettingsStop(\"\\(identifier).undo\")",
            ".collectionSettingsStop(\"collection.template.\\(preset.rawValue)\")",
            ".collectionSettingsStop(\"collection.savedTemplate.card.\\(template.id.uuidString)\")",
            ".collectionSettingsStop(\"collection.savedTemplate.save\")",
            ".collectionSettingsStop(\"collection.savedTemplate.name.field\",focused:nameFieldFocused)",
            ".collectionSettingsStop(\"collection.savedTemplate.name.cancel\")",
            ".collectionSettingsStop(\"collection.savedTemplate.name.commit\")",
            ".collectionSettingsStop(\"composition.opening.picker\")",
            ".collectionSettingsStop(\"composition.bodyDepth.picker\")",
            ".collectionSettingsStop(\"composition.summaryPrompt.picker\")",
            ".collectionSettingsStop(\"composition.footnotes.toggle\")",
            ".collectionSettingsStop(\"composition.sourceNote.toggle\")",
            ".collectionSettingsStop(\"composition.seeAlso.toggle\")",
            ".collectionSettingsStop(\"composition.notes.toggle\")",
            ".collectionSettingsStop(\"composition.highlights.toggle\")",
            ".collectionSettingsStop(\"composition.headnotes.toggle\")",
            ".collectionSettingsStop(\"collection.setting.\\(setting.rawValue).own\")",
            ".collectionSettingsStop(\"collection.setting.own.\\(setting.rawValue).\\(entry.id.uuidString)\")",
            ".collectionSettingsStop(\"collection.setting.own.\\(setting.rawValue).chooseAll\")",
            ".collectionSettingsStop(\"collection.setting.own.\\(setting.rawValue).clear\")",
            ".collectionSettingsStop(\"collection.documents.next\")",
            ".collectionSettingsStop(\"collection.apparatus.suggested\")",
            ".collectionSettingsStop(\"collection.apparatus.all\")",
            ".collectionSettingsStop(\"collection.apparatus.none\")",
            ".collectionSettingsStop(\"composition.tocStyle.picker\")",
            ".collectionSettingsStop(\"composition.includeWordCloud.toggle\")",
            // Step 2's switches, each a stop under the id of what it prints (L191; `CollectionApparatusStep.controlID(for:)`).
            ".collectionApparatusControl(.block(type))",
            ".collectionApparatusControl(.colophon)",
            ".collectionApparatusControl(.project)",
            ".collectionApparatusControl(.queryLog)",
            ".collectionSettingsStop(\"composition.citationStyle.picker\")",
            // One id for the stop and for a click on a document's number, on every device (L193).
            ".collectionSettingsStop(Self.numberingControlID,keepsID:true)",
            ".collectionSettingsStop(\"composition.wording.group\")",
            ".collectionSettingsStop(\"composition.wording.field.\\(label.rawValue)\")",
            ".collectionSettingsStop(\"composition.page.documentBreak\")",
            ".collectionSettingsStop(\"composition.page.numbersInWord.toggle\")",
        ]
        for stop in stops {
            #expect(rows.components(separatedBy: stop).count - 1 == 1,
                    "the popover's control \(stop) is not marked once as a stop (the sitting's C3)")
        }
        let smart = MacFocusFollowingScanTests.squeezed(
            try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/CollectionEditorView.swift"))
        for stop in [".collectionSettingsStop(\"collection.editor.smart.link.button\")",
                     ".collectionSettingsStop(\"collection.editor.smart.unlink.button\")"] {
            #expect(smart.components(separatedBy: stop).count - 1 == 1,
                    "Smart Collection's \(stop) is not marked once as a stop (the sitting saw Link to Saved Search… out of sight)")
        }
        #expect(rows.contains("letid=CollectionApparatusStep.controlID(for:part)returnaccessibilityIdentifier(id)"
                              + ".modifier(CollectionSettingsStop(id:id,keepsID:true))"),
                "a switch of step 2 is no stop, or its identifier is not its id")
        // A Mac Form draws the second of two rows with one id as the first (L73): every literal id is its own.
        let literal = try Regex(#"\.collectionSettingsStop\("([^"\\]+)""#)
        let ids = (rows + smart).matches(of: literal).compactMap { $0.output[1].substring.map(String.init) }
        #expect(ids.count == Set(ids).count, "two stops share an id: \(ids.sorted())")
    }

    /// C3: the three name fields, the two editors and the introduction's formatting bar follow focus too.
    @Test("C3: the name fields, the note, the introduction and its formatting bar are stops")
    func theFrontMatterIsAStop() throws {
        let reveal = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "struct CollectionSettingsRevealFocus: ViewModifier",
            in: try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/CollectionPreviewView.swift")))
        #expect(reveal.contains(".onChange(of:focused){_,nowinifnow{follower?.bringIntoView(part)}}"),
                "the name, the subtitle and the author line are not brought into view as Tab reaches them")
        let form = try Self.popoverForm()
        for part in ["note", "introduction"] {
            #expect(form.contains(".id(CollectionFrontMatterPart.\(part)).modifier(CollectionSettingsEditorStop(part:.\(part)))"),
                    "the popover's \(part) is not a stop")
        }
        let editor = MacFocusFollowingScanTests.squeezed(
            try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/CollectionRichTextEditor.swift"))
        #expect(editor.contains("if!takingRequestedFocus{onFocusLanded?()}"),
                "the text view does not say focus landed, or says it for the focus a request gave")
        #expect(editor.contains("textView.takeRequestedFocus(in:window)"),
                "a request's focus is taken as a landing, which would move the field a click in the preview centred")
        #expect(editor.contains("context.coordinator.focusLanding=context.environment.richTextFocusLanding"),
                "the editor reads no landing from its environment")
        #expect(editor.contains(".accessibilityLabel(help).modifier(RichTextBarFocusReport())"),
                "the formatting bar's buttons do not say focus landed on them")
    }

    /// C4: a reveal's focus puts the caret after the field's text.
    @Test("C4: a click on a single-line part puts the caret after its text")
    func theCaretGoesAfterTheText() throws {
        let preview = try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/CollectionPreviewView.swift")
        let reveal = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "struct CollectionSettingsRevealFocus: ViewModifier", in: preview))
        #expect(reveal.contains("focused=true#ifos(macOS)awaitCollectionSettingsCaret.placeAtEnd(ofFieldAt:anchor)#endif"),
                "a click on the subtitle or the author line leaves its text selected, so typing replaces it (C4)")
        // The field is found by where it is: SwiftUI keeps its accessibility identifier off AppKit's text field, which
        // the check copy's first build of this fix read empty, leaving the text selected.
        #expect(reveal.contains("#ifos(macOS).background(CollectionSettingsFieldProbe(anchor:anchor))#endif"),
                "the caret cannot find the field it is for")
        let caret = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "@MainActor static func placeAtEnd(ofFieldAt anchor: CollectionSettingsFieldAnchor) async", in: preview))
        #expect(caret.contains("ifleteditor=editorOfField(at:anchor){editor.setSelectedRange(endOfText(editor.string))return}"),
                "the caret is not put after the text of the field the reveal named")
        let lookup = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "@MainActor private static func editorOfField(at anchor: CollectionSettingsFieldAnchor) -> NSTextView?",
            in: preview))
        #expect(lookup.contains("contains(CGPoint(x:frame.midX,y:frame.midY))?editor:nil"),
                "the caret may land in another field than the one the reveal named")
    }

    /// L191 (#2426): a click on what Apparatus prints opens the popover on step 2, at its switch, and leaves no field out of
    /// view to be typed in; and a click on a heading or a note opens its row in Contents. Both walked in a check copy.
    @Test("L191: a click on a list, the colophon, the project or the query log opens Apparatus at its switch, and one on a heading or a note its row")
    func whatStandsAroundTheDocumentsIsPointedAt() throws {
        let rows = try Self.rowsCode()
        let steps = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "struct CollectionSettingsSteps: View", in: rows))
        #expect(steps.contains(".onChange(of:reveal.wrappedValue,initial:true){_,revealinifpresentation==.inPlace,reveal?.apparatus!=nil{openStep=.apparatus}}"),
                "step 2 does not open in place when a click reveals something it prints")
        let scroll = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "struct CollectionApparatusRevealScroll: ViewModifier", in: rows))
        #expect(scroll.contains("follower.proxy.scrollTo(id,anchor:.center)"), "the switch is not brought into view")
        #expect(scroll.contains("awaitCollectionSettingsCaret.endEditing(inWindowOf:anchor)"), """
            The popover's first field, the name, keeps keyboard focus under a switch that was scrolled to, so that the \
            next key pressed changes the name unseen (L84's walk, decision 413)
            """)
        #expect(try Self.popoverForm().contains("CollectionSettingsSteps(collection:collection,host:settingsHost,presentation:.inPlace,reveal:$settingsReveal)"),
                "the popover's steps are told of no click")

        let pane = MacFocusFollowingScanTests.squeezed(try Self.managerCode())
        #expect(pane.contains("onPointAtRow:{point(atRow:$0,part:$1)},onPointAtApparatus:{point(atApparatus:$0)}"),
                "the Mac's preview hands on no click on a heading, a note or what Apparatus prints")
        #expect(pane.contains(".modifier(CollectionRowRevealScroll(reveal:rowPointing.reveal))"),
                "Contents does not bring the row pointed at into view")
        #expect(pane.components(separatedBy: "focusRequest:rowPointing.reveal?.focusRequest(for:row.id)").count - 1 == 2,
                "a heading's row and a note's do not both take the request for focus")
        // A note's words stay black on a chosen row, which is drawn in the accent color. L192 gave them a field's ground there.
        #expect(pane.contains("ifpart.choosesItsRow{selectedEntryId=entryId}"), "pointing at a note chooses its row")
    }

    /// D3: the row's two opens are a book and a globe, named for what they open.
    @Test("D3: a document's row opens the reader from a book and history.state.gov from a globe")
    func aRowsTwoOpensAreDistinct() throws {
        let row = MacFocusFollowingScanTests.squeezed(try MacFocusFollowingScanTests.body(
            after: "private struct MacEntryRow: View", in: try Self.managerCode()))
        #expect(!row.contains("\"book.pages\"") && !row.contains("\"arrow.up.right.square\""), """
            The row still opens the reader from a page and the web from an arrow out of a square, told apart only by \
            their help (the sitting's D3)
            """)
        #expect(row.contains("""
            Image(systemName:"book").foregroundStyle(.secondary)}.buttonStyle(.plain)\
            .accessibilityLabel(String(localized:"collection.entry.openInApp.accessibility",defaultValue:"OpeninReader"))
            """), "the reader's button is not a book named Open in Reader")
        #expect(row.contains("""
            Image(systemName:"globe").foregroundStyle(.secondary)}.buttonStyle(.plain)\
            .accessibilityLabel(String(localized:"collection.entry.openExternal.accessibility",\
            defaultValue:"Openonhistory.state.gov"))
            """), "the web's button is not a globe named Open on history.state.gov")
    }
}

// MARK: - CollectionSettingsCaretTests

/// L92 (C4; answer 147): where the caret goes after a click on a single-line part focuses its field, the rule over the
/// text alone, which every platform compiles. A field editor counts in UTF-16, so the end of a text with a character
/// outside the Basic Multilingual Plane is past its `count`.
///
/// Version history:
///   1.0 — L92: initial implementation
@Suite("The caret a click on a part of the collection places goes after the field's text (L92)")
struct CollectionSettingsCaretTests {

    /// The caret after all of the text, selecting nothing.
    @Test("the caret goes after the text and selects nothing")
    func theCaretGoesAfterTheText() {
        #expect(CollectionSettingsCaret.endOfText("Jane Doe") == NSRange(location: 8, length: 0))
        #expect(CollectionSettingsCaret.endOfText("") == NSRange(location: 0, length: 0))
    }

    /// The end is counted as a text view counts it, in UTF-16.
    @Test("the end is counted in UTF-16, as a field editor counts it")
    func theEndIsCountedInUTF16() {
        let text = "Kennan 🏛 and the Soviet outlook"
        #expect(text.count == 31)
        #expect(CollectionSettingsCaret.endOfText(text) == NSRange(location: 32, length: 0))
        #expect(CollectionSettingsCaret.endOfText("Café") == NSRange(location: 4, length: 0))
    }
}

// MARK: - MacInspectorColumnDoneScanTests

/// L109 (L84's finding): on the Mac, **Done** at the head of the Collections window's inspector column closed the whole
/// window. The column is the manager's `.inspector(isPresented:)`, not a presentation of its own, and the Done its list
/// draws called the `dismiss()` a sheet's Done calls, which there reached the window. The manager now hands the column
/// its own close (`onCloseColumn`, which clears `inspectedEntryId`), and the list's Done calls it before `dismiss()`.
///
/// ## Where it can fail
/// Source scans: no test target runs on macOS ([[env_mac_only_code_has_no_runtime_tests]]), so no test sees the window
/// stay open. These scans keep the shape of the fix; the walk in a check copy (Done in the column, the window still
/// open, the column closed) is owed to R12 by the owner's answer 231, as the row's record says.
///
/// Version history:
///   1.0 — L109: initial implementation
///   1.1 — L170: it reads the inspector's own body, since the file holds another view's
@Suite("On the Mac, the inspector column's Done closes the column, not the Collections window (L109)")
struct MacInspectorColumnDoneScanTests {

    /// The Mac manager hands its inspector column a close that clears the entry the column is presented for.
    @Test("The Mac's inspector column is given a close that clears its entry")
    func theColumnIsGivenItsOwnClose() throws {
        let code = MacFocusFollowingScanTests.squeezed(
            try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/MacCollectionManagerView.swift"))
        #expect(code.contains(".inspector(isPresented:Binding(get:{inspectedEntryId!=nil}"),
                "the column is no longer presented for inspectedEntryId, so clearing it may not close the column")
        let column = try #require(code.range(of: "isInspectorColumn:true"), "the manager draws no inspector column")
        let call = String(code[column.upperBound...].prefix(400))
        #expect(call.contains("onCloseColumn:{inspectedEntryId=nil}"), """
            The Mac's inspector column is given no close of its own: its Done calls dismiss(), which closes the whole \
            Collections window (L84's walk, L109)
            """)
    }

    /// The list's Done calls the column's close where there is one, and dismisses a sheet only where there is none.
    @Test("The inspector's Done closes the column it stands in before it dismisses anything")
    func doneClosesTheColumnFirst() throws {
        let code = try MacFocusFollowingScanTests.code("FRUSExplorer/Collections/CollectionEntryInspector.swift")
        let list = MacFocusFollowingScanTests.squeezed(
            try MacFocusFollowingScanTests.body(after: "private var inspectorList: some View", in: code))
        #expect(list.contains("ifletonCloseColumn{onCloseColumn()}else{dismiss()}"), """
            The inspector's Done calls dismiss() in the Mac's column too, which closes the whole Collections window \
            (L84's walk, L109)
            """)
        // The inspector's own, since its file holds another view too.
        let inspector = try MacFocusFollowingScanTests.body(after: "struct CollectionEntryInspector: View", in: code)
        let body = MacFocusFollowingScanTests.squeezed(
            try MacFocusFollowingScanTests.body(after: "var body: some View", in: inspector))
        #expect(body.hasPrefix("{ifisInspectorColumn{inspectorBody"),
                "the Mac's column no longer draws the list whose Done this suite reads")
    }
}
