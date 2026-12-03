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

/// A collection is a list of documents, so it must be able to open one (#755).
///
/// ## The gap
/// Collections was the **only** document list in the app with no route into the reader. A
/// module-wide grep found no `openDocument`, `openBrowseDocument`, `DocumentView` or
/// `pendingBrowse*` reference anywhere in `FRUSExplorer/Collections/` — while search, history,
/// chronology, research, the graph, related documents and archival neighbours all open it.
///
/// So a researcher reviewing documents *they had deliberately curated* had to remember each one's
/// volume and re-find it through Browse or Search. On macOS the single "open" control on a row
/// launched **history.state.gov in a web browser** — the published text, without the notes,
/// highlights and cross-references the app exists to provide.
///
/// ## And a consumer with no producer
/// `CollectionListView.consumePendingCollectionSelection` has existed since #369 BUG-12, wired to
/// both `.task` and `.onChange`, documented as pushing "the imported collection's editor so the user
/// lands on it after an open-with import". The only writer of that slot in the entire codebase was
/// the **macOS** branch of `surfaceOpenedCollection`, so on iOS it could never fire: the collection
/// imported correctly and the user then had to find it by name (M-24).
///
/// Version history:
///   1.0 — Session 2026-08-08: #755 (audit M-18, M-19, M-24)
///   1.1 — L89: the openers' scan asks both to build the reader's entry through `CollectionEntryData.readerEntry`,
///          which `CollectionReaderEntryTests` drives
@Suite("Collections reader route")
struct CollectionsReaderRouteTests {

    private static var appSourceRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
    }

    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: appSourceRoot.appendingPathComponent(relative), encoding: .utf8)
    }

    private static func codeLines(_ source: String) -> [(line: Int, text: String)] {
        source.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .map { (line: $0.offset + 1, text: $0.element.trimmingCharacters(in: .whitespaces)) }
            .filter { !$0.text.hasPrefix("//") && !$0.text.hasPrefix("///") && !$0.text.hasPrefix("*") }
    }

    private static func functionBody(_ name: String, in source: String, limit: Int = 1_200) throws -> String {
        let start = try #require(source.range(of: name), "\(name) not found — moved or renamed?")
        return String(source[start.lowerBound...].prefix(limit))
    }

    // MARK: - The helper earns its trust

    @Test("codeLines keeps code and drops prose")
    func codeLinesFilters() {
        // Directly relevant here: these files now discuss `openDocument` in comments at length, and
        // a raw `contains` would be satisfied by the prose rather than the call — the failure mode
        // #754's mutation M4 exposed in a guard of mine.
        let sample = """
            // openDocument was missing from this module entirely
            /// openDocument again, in a doc comment
            appState.openDocument(entry, from: .global, using: openWindow)
            """
        let kept = Self.codeLines(sample)
        #expect(kept.count == 1)
        #expect(kept.first?.text.hasPrefix("appState.openDocument") == true)
    }

    // MARK: - M-18 / M-19: the module can reach the reader

    @Test("The Collections module has a real route into the reader on both platforms")
    func moduleReachesTheReader() throws {
        // iOS: the document reads INSIDE the collection's own stack (2026-09-11). It was a hand-off
        // to the Browse tab from #755 until then, and Back from that document unwound Browse's history
        // instead of returning to the collection.
        let editor = Self.codeLines(try Self.source("Collections/CollectionEditorView.swift"))
        #expect(editor.contains { $0.text.contains("readingChain = [browseEntry]") }, """
            CollectionEditorView must open the document in its own stack on iOS (#755 / M-18, and the \
            2026-09-11 tab-scoped rule). The whole Collections module once contained no route at all.
            """)
        #expect(editor.contains { $0.text.contains(".inPlaceReader($readingChain)") },
                "…through the in-place reader the editor declares, or the chain is set and nothing is pushed")
        #expect(!editor.contains { $0.text.contains("appState.openBrowseDocument(") }, """
            CollectionEditorView hands a document to the Browse tab again. A reader working in \
            Collections would leave the tab, and Back would unwind Browse's history.
            """)
        #expect(!editor.contains { $0.text.contains("openTab(.browse") }, """
            CollectionEditorView switches to the Browse tab again. Even beside an in-place read, that \
            takes a reader working in Collections out of the tab.
            """)

        // macOS: the provenance chain, which mints a window when no host is live.
        let mac = Self.codeLines(try Self.source("Collections/MacCollectionManagerView.swift"))
        #expect(mac.contains { $0.text.contains("appState.openDocument(") }, """
            MacCollectionManagerView must route through appState.openDocument (#755 / M-19). Its \
            only per-entry open launched history.state.gov in a web browser.
            """)
        #expect(mac.contains { $0.text.contains("using: openWindow") },
                "…with the mint tail, so an open never silently does nothing")
    }

    @Test("The external history.state.gov link survives — it is a different destination")
    func externalLinkIsNotReplaced() throws {
        // The fix ADDS the in-app reader; it must not remove the published-text link. Deleting it
        // would be a way to satisfy "Collections can open a document" while taking something away.
        // Assert the CONTROL, not just the URL string: the first version of this checked only that
        // the host name still appeared, which a mutant that stripped the button's label satisfied
        // (M4 survived). A URL constant with nothing to click is not an affordance.
        let mac = Self.codeLines(try Self.source("Collections/MacCollectionManagerView.swift"))
        #expect(mac.contains { $0.text.contains("history.state.gov/historicaldocuments") },
                "the published-text URL must remain (#755)")
        #expect(mac.contains { $0.text.contains("openURL(url)") },
                "…and must still be opened by a control, not merely constructed")
    }

    @Test("The row's existing tap behaviour is unchanged")
    func rowTapStillOpensTheInspector() throws {
        // Researchers have configured entries by tapping the row since Composer v2 §D. The reader
        // route is an ADDITION (long-press / VoiceOver action / macOS button), not a re-binding of
        // a gesture people rely on.
        let rows = try Self.source("Collections/CollectionEntryRows.swift")
        #expect(rows.contains(".onTapGesture { onInspect() }"),
                "the whole-row tap must still open the configure inspector (#755)")
        #expect(rows.contains("var onOpenDocument: (() -> Void)? = nil"),
                "and the reader route must be a separate, optional action")
    }

    @Test("The iOS row exposes the open action to VoiceOver, not only to long-press")
    func openIsAccessible() throws {
        // A context menu alone is not reachable by VoiceOver, which would make the app's only route
        // from a collection to the reader inaccessible — worse than the gap it replaces.
        // Named specifically. `CollectionEntryRows` has three accessibilityAction(named:) calls —
        // move-up, move-down, and this one — so a bare `contains("accessibilityAction(named:")`
        // passed with the OPEN action deleted, satisfied by the reorder actions (measured: M6
        // survived). Same shape as #754's M4: an assertion answered by an unrelated occurrence.
        let rows = try Self.source("Collections/CollectionEntryRows.swift")
        let lines = Self.codeLines(rows)
        let openActionIndex = try #require(
            lines.firstIndex { $0.text.contains("accessibilityAction(named:")
                            && $0.text.contains("collection.entry.openDocument") },
            """
            The reader route must be exposed as a VoiceOver action naming the open command (#755). \
            A context menu alone is not reachable by VoiceOver, so without this the app's only \
            route from a collection to the reader is inaccessible — worse than the gap it replaces.
            """)
        // And it must actually invoke the opener, not be an empty gesture.
        let actionBody = lines[openActionIndex...].prefix(3).map(\.text).joined(separator: " ")
        #expect(actionBody.contains("onOpenDocument"),
                "the VoiceOver action must call onOpenDocument")
    }

    @Test("Both openers build the entry from the collection row, not a placeholder")
    func openersCarryTheRealDocument() throws {
        // L89: both build the reader's entry through one rule, `CollectionEntryData.readerEntry(for:headers:numbers:)`,
        // which `CollectionReaderEntryTests` drives; the iOS editor's opener and its iPhone drill-in reach it through the
        // view's own `readerEntry(for:)`.
        for (relative, function) in [
            ("Collections/CollectionEditorView.swift", "private func readerEntry(for entry: CollectionEntry)"),
            ("Collections/MacCollectionManagerView.swift", "private func openInReader(_ entry: CollectionEntry)")
        ] {
            let body = try Self.functionBody(function, in: try Self.source(relative), limit: 400)
            #expect(body.contains("CollectionEntryData.readerEntry(for: entry,"), """
                \(relative)'s opener must build the reader's entry through the one rule both collection views \
                share (L89), so neither can drift back to a title of its own.
                """)
        }
        let rule = try Self.functionBody("static func readerEntry(for entry: CollectionEntry",
                                         in: try Self.source("Collections/CollectionEntryData.swift"), limit: 900)
        #expect(rule.contains("entry.documentId") && rule.contains("entry.volumeId"), """
            The rule must use the entry's own ids (#755): a hard-coded or empty target would open the wrong \
            document, or none.
            """)
    }

    // MARK: - M-24: the import hand-off has a producer on iOS

    @Test("An imported collection is selected on iOS, not just switched to")
    func importSelectsOnIOS() throws {
        let source = try Self.source("App/FRUSExplorerApp.swift")
        let body = try Self.functionBody(
            "private func surfaceOpenedCollection(_ id: UUID, from sceneID: SceneID?)",
            in: source, limit: 1_800)

        // The iOS branch is everything before the #else.
        let iosBranch = String(body.prefix(body.range(of: "#else")?.lowerBound.utf16Offset(in: body)
                                           ?? body.count))
        #expect(iosBranch.contains("appState.pendingCollectionSelectionScene = Handoff("), """
            The iOS branch must write the selection hand-off (#755 / M-24). \
            CollectionListView has consumed it since #369 BUG-12 — .task and .onChange, \
            documented as pushing the imported collection's editor — but the ONLY writer in the \
            codebase was the macOS branch, so the iOS consumer could never fire. Since #752 / M-25 \
            the slot is scene-addressed (`pendingCollectionSelectionScene`), so the selection and \
            the tab switch cannot be awarded to two different windows.
            """)
        #expect(iosBranch.contains("target: sceneID ?? .anyWindow"), """
            …and it must be addressed to the window the open-with was delivered to, with the \
            wildcard only as the fallback for a producer that has no scene (#752 / M-25).
            """)
    }

    @Test("The hand-off is set before the tab switch, matching the macOS ordering")
    func handoffPrecedesTheTabSwitch() throws {
        // Same reason macOS sets it before openWindow: a freshly created consumer's `.task` has to
        // see it. Set it after and the drain races the value.
        let source = try Self.source("App/FRUSExplorerApp.swift")
        let body = try Self.functionBody(
            "private func surfaceOpenedCollection(_ id: UUID, from sceneID: SceneID?)",
            in: source, limit: 1_800)
        let set = try #require(body.range(of: "appState.pendingCollectionSelectionScene = Handoff("))
        let switchTab = try #require(body.range(of: "appState.openTab(.collections"))
        #expect(set.lowerBound < switchTab.lowerBound,
                "set the selection hand-off before switching tabs (#755 / M-24)")
    }

    @Test("The iOS consumer that was dead is still wired, to the slot the producer writes")
    func consumerStillWired() throws {
        // Guards the other half: a producer with no consumer is the same bug facing the other way.
        // Naming the slot as well as the function is what makes this a real guard — the producer
        // moved to `pendingCollectionSelectionScene` in #752 / M-25, and a consumer left on the old
        // untargeted slot would compile, run, and never fire.
        let source = try Self.source("Collections/CollectionListView.swift")
        #expect(source.contains("consumePendingCollectionSelection"),
                "CollectionListView must still consume the hand-off (#369 BUG-12 / #755)")
        #expect(source.contains("\\.pendingCollectionSelectionScene"), """
            …and from the scene-addressed slot the producer writes (#752 / M-25). Reading the \\
            macOS `pendingCollectionSelection` here is how the iOS consumer was dead for two \\
            releases the first time.
            """)
    }
}

// MARK: - CollectionReaderEntryTests (L89)

/// A document opened from a collection carries the volume's heading, as one opened from Browse or Search does, so the
/// Mac window's centre (`MacDocumentPrincipalTitle`) names the document, and not the collection's title for it or its
/// id (L89; #2136). R9b found it on the Mac: `frus1946v06` d475, opened from a collection that titles it *The Long
/// Telegram*, read *The Long Telegram* in the centre, where Browse and Search put *The Chargé in the Soviet Union
/// (Kennan) to the Secretary of State*. iOS's reader takes the same entry, for its title until the document loads,
/// Handoff, and Source Explorer's header.
///
/// Both collection views already hold each document's heading, which their rows show (`CollectionEntryData.load`), so
/// the rule reads it from there: no other read, and nothing stored on `CollectionEntry`.
///
/// Version history:
///   1.0 — L89: initial implementation
@Suite("A document opened from a collection carries its heading, not the collection's title for it (L89)")
@MainActor
struct CollectionReaderEntryTests {

    /// d475's heading as the index stores it, from #2136.
    private static let heading = "The Chargé in the Soviet Union (Kennan) to the Secretary of State"

    /// A collection entry for `documentId` of `frus1946v06`, titled `titleOverride` where one is given.
    private static func entry(_ documentId: String, titleOverride: String? = nil) -> CollectionEntry {
        let entry = CollectionEntry(collectionId: UUID(), documentId: documentId, volumeId: "frus1946v06", sortOrder: 0)
        entry.titleOverride = titleOverride
        return entry
    }

    @Test("A document the collection titles opens under its heading, as its row shows it, not under the title")
    func aTitledDocumentOpensUnderItsHeading() {
        let reader = CollectionEntryData.readerEntry(for: Self.entry("d475", titleOverride: "The Long Telegram"),
                                                     headers: ["frus1946v06/d475": Self.heading])
        #expect(reader.documentId == "d475" && reader.volumeId == "frus1946v06")
        #expect(reader.header == Self.heading, "the centre reads \"\(reader.header)\"")
        #expect(MacDocumentTitle.headTitle(header: reader.header, documentId: reader.documentId) == Self.heading)
    }

    @Test("A document with no title opens under its heading, not its id")
    func anUntitledDocumentOpensUnderItsHeading() {
        let heading = "The heading the index stores for d474"
        let reader = CollectionEntryData.readerEntry(for: Self.entry("d474"), headers: ["frus1946v06/d474": heading])
        #expect(reader.header == heading, "the centre reads \"\(reader.header)\"")
        #expect(!MacDocumentTitle.isFallback(header: reader.header))
    }

    @Test("A document the index does not hold opens under its id, as the reader names any document with no heading")
    func anUnindexedDocumentOpensUnderItsId() {
        let reader = CollectionEntryData.readerEntry(for: Self.entry("d473", titleOverride: "The Long Telegram"),
                                                     headers: ["frus1946v06/d475": Self.heading])
        #expect(reader.header.isEmpty, "the collection's title is not the document's heading: \"\(reader.header)\"")
        #expect(MacDocumentTitle.headTitle(header: reader.header, documentId: reader.documentId) == "d473")
        #expect(MacDocumentTitle.isFallback(header: reader.header), "drawn as the id it is")
    }

    @Test("The Mac's opener carries the printed number its row shows, and a heading of spaces is no heading")
    func theMacsOpenerCarriesItsNumber() {
        let reader = CollectionEntryData.readerEntry(for: Self.entry("d475"),
                                                     headers: ["frus1946v06/d475": "  \(Self.heading)\n"],
                                                     numbers: ["frus1946v06/d475": "475"])
        #expect(reader.header == Self.heading && reader.documentNumber == "475")
        let iOS = CollectionEntryData.readerEntry(for: Self.entry("d475"), headers: ["frus1946v06/d475": " "])
        #expect(iOS.header.isEmpty && iOS.documentNumber == nil, "the iOS editor loads no numbers")
    }
}
