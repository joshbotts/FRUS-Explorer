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

import Foundation
import SQLite3
import SwiftUI
import Testing
import Vision
@testable import FRUSExplorer

// MARK: - ArchivalLibraryQueryTests

/// The two whole-library queries behind Your Library (#765 rider E), driven through the real
/// indexer rather than hand-inserted rows — the column values they group on are written by
/// `baseDocumentSourceRow` from a parsed source note, and a fixture that inserts its own rows
/// would pass while the parser wrote something else entirely.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — Build-43 content pass: the guide↔tool pointer test re-pinned to the contracts
///         convention (the per-feature "Find it … window (Mac)" line is retired; the guide
///         names the capability and points at the User Manual instead)
@Suite("Archival analytics — whole-library queries")
struct ArchivalLibraryQueryTests {

    // MARK: - Fixtures

    private func writeVolume(_ volumeId: String, sourceNotes: [(id: String, note: String)],
                             to directory: URL) throws {
        let divs = sourceNotes.map { document in
            """
            <div type="document" xml:id="\(document.id)"><head>\(document.id)</head>
            <note type="source">\(document.note)</note>
            <p>Body text.</p></div>
            """
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>2003</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
        \(divs)
          </div></body></text>
        </TEI>
        """
        try Data(xml.utf8).write(to: directory.appendingPathComponent("\(volumeId).xml"))
    }

    private func withIndex(
        _ volumes: [(id: String, notes: [(id: String, note: String)])],
        _ body: (IndexingPipeline) async throws -> Void
    ) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("archival-library-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let volumesDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumesDir, withIntermediateDirectories: true)
        for volume in volumes {
            try writeVolume(volume.id, sourceNotes: volume.notes, to: volumesDir)
        }
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: volumesDir, concurrencyLimit: 2)
        for volume in volumes { try await pipeline.indexVolume(volume.id) }
        try await body(pipeline)
    }

    // MARK: - Tests

    @Test("Groups carry one row per source note, keyed by volume, citation form, and repository")
    func groupsCoverEveryNote() async throws {
        try await withIndex([
            (id: "frus1958-60v01", notes: [
                (id: "d1", note: "Source: Department of State, Central Files, 611.51/1-1558."),
                (id: "d2", note: "Source: Department of State, Central Files, 611.51/2-1758."),
                (id: "d3", note: "Source: Department of State, Conference Files: Lot 60 D 627, CF 1."),
                (id: "d4", note: "Source: Eisenhower Library, Whitman File, Dulles-Herter Series."),
            ]),
            (id: "frus1969-76v01", notes: [
                (id: "d1", note: "Source: National Archives, RG 59, Central Files 1970–73, POL 27."),
                // Deliberately the SAME citation form and repository as the early volume's first
                // two notes. Without a form shared across volumes, a query that dropped
                // `volume_id` from its GROUP BY would still return the right per-volume answers
                // by accident — the first version of this fixture did exactly that, and the
                // mutation sweep caught it rather than the test.
                (id: "d2", note: "Source: Department of State, Central Files, 611.51/3-1071."),
            ]),
        ]) { pipeline in
            let groups = try await pipeline.archivalLibraryGroups()
            let total = groups.reduce(0) { $0 + $1.documentCount }
            #expect(total == 6, "the six source notes produced \(total) counted documents")
            #expect(Set(groups.map(\.volumeId)) == ["frus1958-60v01", "frus1969-76v01"])

            // The grain is per volume: the shared decimal form must stay split 2 / 1, not
            // collapse into one row of 3 attributed to whichever volume the database picked.
            let decimalByVolume = Dictionary(
                grouping: groups.filter { $0.citationEra == "decimal" },
                by: \.volumeId).mapValues { $0.reduce(0) { $0 + $1.documentCount } }
            #expect(decimalByVolume == ["frus1958-60v01": 2, "frus1969-76v01": 1], """
                Decimal notes came back as \(decimalByVolume). Both volumes cite the central files \
                through the same form, so a query grouping only by form would attribute one \
                volume's documents to the other — and every era chart is built on that split.
                """)

            // The two decimal notes are one group; the lot and library notes are their own.
            let early = groups.filter { $0.volumeId == "frus1958-60v01" }
            let byCategory = Dictionary(
                grouping: early,
                by: { SourceProvenanceCategory.from(citationEra: $0.citationEra,
                                                    repository: $0.repository) })
                .mapValues { $0.reduce(0) { $0 + $1.documentCount } }
            #expect(byCategory[.centralDecimalFile] == 2)
            #expect(byCategory[.lotFile] == 1)
            #expect(byCategory[.presidentialLibrary] == 1, """
                The Eisenhower Library note landed in \(byCategory). It is written with \
                citation_era "structured", which it shares with NARA and CIA citations — the \
                repository is what separates them.
                """)
        }
    }

    @Test("The collection query excludes the central-file forms and keeps the rest")
    func collectionGroupsExcludeCentralFiles() async throws {
        try await withIndex([
            (id: "frus1958-60v01", notes: [
                // A decimal citation: its series_name is a file identifier, not a collection.
                (id: "d1", note: "Source: Department of State, Central Files, 611.51/1-1558."),
                (id: "d2", note: "Source: Department of State, Conference Files: Lot 60 D 627, CF 1."),
                (id: "d3", note: "Source: Eisenhower Library, Whitman File, Dulles-Herter Series."),
            ]),
        ]) { pipeline in
            let all = try await pipeline.archivalLibraryGroups()
            let collections = try await pipeline.archivalLibraryCollectionGroups()
            #expect(all.reduce(0) { $0 + $1.documentCount } == 3)
            #expect(collections.reduce(0) { $0 + $1.documentCount } == 2, """
                The collection query returned \
                \(collections.reduce(0) { $0 + $1.documentCount }) documents. The decimal \
                citation must be excluded: grouping on a file identifier such as 611.51/1-1558 \
                produces one-document groups that resolve to nothing.
                """)
            #expect(collections.contains { $0.lotFileNorm == "60D627" }, """
                The lot group is missing its canonical key: \
                \(collections.map { $0.lotFileNorm ?? "nil" }). Without it nothing resolves by \
                lot, which is the first step of the authority lookup.
                """)
            #expect(collections.contains { $0.repository == "Eisenhower Library" })
        }
    }

    /// #1543: a Subject-Numeric citation worded through the National Archives used to be stored
    /// `structured`, so Your Library listed its block of years as a collection ("Central Files
    /// 1970–73"). It is a central-file form now, and the collections query takes only
    /// `structured`, `lot_file` and `named_series` rows. The office file printed under the same
    /// heading is not the file, stays `structured`, and is still listed.
    @Test("A National-Archives-led Subject-Numeric citation is not a collection group (#1543)")
    func subjectNumericBlocksAreNotCollections() async throws {
        try await withIndex([
            (id: "frus1969-76v01", notes: [
                // frus1969-76ve07/d110
                (id: "d1", note: "Source: National Archives, RG 59, Central Files 1970–73, AID (US) INDIA. Secret. Drafted on January 26 by Quainton."),
                // frus1964-68v14/d93
                (id: "d2", note: "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis."),
                // frus1961-63v25/d494 — a decimal number worded the same way.
                (id: "d3", note: "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential."),
                // frus1969-76ve08/d15 — Kissinger's office records under the heading.
                (id: "d4", note: "Source: National Archives, RG 59, Central Files 1970–73, Entry 5463, Records of Henry Kissinger, Box 5, Nodis Memoranda of Conversations, November 1974 (2). Secret; Nodis."),
            ]),
        ]) { pipeline in
            let groups = try await pipeline.archivalLibraryGroups()
            let byForm = Dictionary(grouping: groups, by: \.citationEra)
                .mapValues { $0.reduce(0) { $0 + $1.documentCount } }
            #expect(byForm == ["subject_numeric": 2, "decimal": 1, "structured": 1],
                    "the four notes were stored as \(byForm)")
            #expect(groups.filter { $0.citationEra != "structured" }
                .allSatisfy { $0.repository == "National Archives" },
                    "a central-file row keeps the repository its wording gave it")

            let collections = try await pipeline.archivalLibraryCollectionGroups()
            #expect(collections.reduce(0) { $0 + $1.documentCount } == 1, """
                The collection query returned \(collections.map { $0.seriesName ?? "nil" }). Only \
                the office file is a collection; the two Subject-Numeric notes and the decimal \
                number are central files.
                """)
            #expect(collections.first?.seriesName?.hasPrefix("Central Files 1970–73") == true)

            let profile = ArchivalLibraryProfile.make(
                groups: groups, collectionGroups: collections,
                coverage: ["frus1969-76v01": ArchivalVolumeCoverage(firstYear: 1969, lastYear: 1972)],
                authority: nil)
            #expect(profile.centralFileNoteCount == 3)
            #expect(profile.composition.first?.category == .subjectNumericFile)
        }
    }

    @Test("The library total is source notes, never documents")
    func documentsWithoutNotesAreNotCounted() async throws {
        // The distinction the intro line and the footer both rest on: an indexed document with
        // no source note contributes no row, so this total is always smaller than the document
        // count, and calling it a document total would overstate the library.
        try await withIndex([
            (id: "frus1958-60v01", notes: [
                (id: "d1", note: "Source: Department of State, Central Files, 611.51/1-1558."),
            ]),
        ]) { pipeline in
            let groups = try await pipeline.archivalLibraryGroups()
            #expect(groups.reduce(0) { $0 + $1.documentCount } == 1)

            let profile = ArchivalLibraryProfile.make(
                groups: groups,
                collectionGroups: try await pipeline.archivalLibraryCollectionGroups(),
                coverage: ["frus1958-60v01": ArchivalVolumeCoverage(firstYear: 1958,
                                                                    lastYear: 1960)],
                authority: CollectionAuthorityStore.shared)
            #expect(profile.noteCount == 1)
            #expect(profile.volumeCount == 1)
            #expect(profile.centralFileNoteCount == 1)
            #expect(profile.bands.map(\.band.index) == [1],
                    "a 1958–1960 volume belongs to the 1948–1960 band")
        }
    }
}

// MARK: - ArchivalAnalyticsEntryPointTests

/// The surface is reachable on both platforms (#765).
///
/// A view nobody can open is the failure mode this project has shipped before — #363's
/// unreachable pane, #338's dropped sheets. These read the source rather than driving the UI,
/// which is weaker than a UI test but strong enough to catch a deleted menu row or a window
/// scene that was never registered.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — L93: the Analysis Tools help's key is `.v4`, which names Series Maps
@Suite("Archival analytics — entry points")
struct ArchivalAnalyticsEntryPointTests {

    private static func source(_ relative: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // FRUSExplorerTests
            .deletingLastPathComponent()   // repo root
            .appendingPathComponent("FRUSExplorer/\(relative)")
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("The iOS Analysis Tools menu offers it, presents it, and names it in its help")
    func iOSEntryPoint() throws {
        let source = try Self.source("Browser/BrowserView.swift")
        // #833 moved the presentation to the tab shell. The row and the presenter are now in
        // different files, so this test spans both — the property it protects is unchanged and is
        // the #363 unreachable-pane shape: a row that sets state nothing presents.
        #expect(source.contains("appState.openArchivalScope(.unscoped, from: sceneID)"),
                "the Analysis Tools menu has no row that opens Archival Analytics")
        let shell = try Self.source("App/MainTabView.swift")
        #expect(shell.contains(".sheet(item: $presentedArchivalScope)"),
                "the row produces a hand-off nothing presents — the #363 unreachable-pane shape")
        #expect(shell.contains("ArchivalAnalyticsView(initialScope:"))
        // R-8: the iPadOS toolbar-overflow row re-derives its name from the label closure, so a
        // bare Image would ship an unnamed item.
        #expect(source.contains("browse.archivalAnalytics.a11y"),
                "the menu row needs a named Label, not a bare icon")
        // `.v4` since L93, which named Semantic Analytics *Series Maps*; Archival Analytics is listed as before.
        #expect(source.contains("browse.analysisTools.help.v4"),
                "the Analysis Tools help string enumerates the tools by name and must list this one")
    }

    @Test("The macOS window scene exists and the Analytics menu fronts it")
    func macOSEntryPoint() throws {
        let source = try Self.source("App/FRUSExplorerApp.swift")
        #expect(source.contains("id: \"frus.archivalAnalytics\""),
                "no Window scene is registered for the archival analytics window")
        #expect(source.contains("openWindow.fronting(id: \"frus.archivalAnalytics\")"), """
            The Analytics menu item must use the fronting helper (#749): plain openWindow(id:) \
            re-opens a buried window without raising it, so the menu item appears to do nothing.
            """)
        #expect(source.contains("appState.bindTool(.archivalAnalytics, to: nil)"), """
            An explicit launch must clear stale provenance, like its four siblings — otherwise a \
            closed host keeps capturing this window's document opens.
            """)
    }

    @Test("The main window's toolbar Analytics menu offers it too")
    func macOSToolbarEntryPoint() throws {
        // A SECOND file, deliberately. `macOSEntryPoint` reads FRUSExplorerApp.swift, where the
        // menu-bar item has always lived — which is exactly why it passed for the whole of #795
        // while the toolbar menu, the door a reader actually finds, had no row at all.
        let source = try Self.source("App/MainWindowView.swift")
        #expect(source.contains("openWindow.fronting(id: \"frus.archivalAnalytics\")"), """
            The toolbar Analytics menu lists every other analytics window and must list this one \
            (#795). The menu-bar assertion above cannot see this file.
            """)
        #expect(source.contains("appState.bindTool(.archivalAnalytics, to: hostID)"), """
            A toolbar launch binds THIS window as provenance (hostID), unlike the menu-bar item, \
            which clears it — a menu-bar launch has no spawning window to inherit.
            """)
    }

    @Test("The SA-3 dashboard points at it, on both platforms, and not mid-onboarding")
    func seriesDashboardCrossLink() throws {
        // The #765 D-1 rider: the provenance dashboard's eleven categories are the coarse view of
        // what Archival Analytics names collection by collection.
        let source = try Self.source("SeriesAnalytics/SourceProvenanceDashboard.swift")
        #expect(source.contains("openWindow.fronting(id: \"frus.archivalAnalytics\")"),
                "the SA-3 dashboard has no cross-link into Archival Analytics (#795)")
        #expect(source.contains("series.provenance.archivalLink"),
                "the cross-link needs a named, localized label")

        // #798 option (a): the iOS arm exists, and it is WITHHELD during onboarding. The old
        // version of this test read the whole file as one string and could not tell that the
        // link sat inside `#if os(macOS)` — it passed whether or not an iOS arm existed.
        #expect(source.contains("$showsArchivalAnalytics"), """
            The iOS arm must present the surface itself. On iOS this page is a sheet inside the \
            tab shell, so the shell cannot be asked to present another one over it.
            """)
        #expect(source.contains("if presentationContext == .standalone"), """
            Mid-onboarding the door would open a sheet over a sheet while the first index is \
            still building. Owner decision (a) is that it is withheld there.
            """)
        #expect(source.contains("onNavigateAway: {"), """
            Without the hook, a Browse hand-off from a collection record closes the analytics \
            sheet and leaves the GUIDE sitting over the surface that just navigated.
            """)
        // And the scope travels with the reader — opening the instrument unscoped would discard
        // the narrowing the card above the link describes.
        #expect(source.contains("initialScope: ArchivalScopeRequest("), """
            The escape must carry the page's scope; #833 added `initialScope:` for exactly this.
            """)
    }

    @Test("The threading that suppresses the onboarding door actually reaches the page (#798)")
    func presentationContextIsThreaded() throws {
        // Three hops, and a break at any one of them silently defaults the page to `.standalone`
        // — which would show the door in exactly the context it exists to be hidden from.
        let education = try Self.source("Onboarding/IndexingEducationView.swift")
        #expect(education.contains("iOSPageView(page: page, presentationContext: presentationContext)"))
        #expect(education.components(
            separatedBy: "EducationDashboardView(dashboard: dashboard,").count - 1 == 2, """
            Both page renderers — macOS and iOS — must forward the context; the one that does not \
            is the one that shows the door mid-onboarding.
            """)
        let dashboardHost = try Self.source("Onboarding/EducationDashboardView.swift")
        #expect(dashboardHost.contains("SourceProvenanceDashboard(presentationContext: presentationContext)"))
    }

    @Test("The guide names Archival Analytics at all, and points back from it")
    func theGuideAndTheToolPointAtEachOther() throws {
        // Before this, "Archival Analytics" appeared NOWHERE in the 1,200-line walkthrough —
        // not a missing sentence, a missing section. The #363 unreachable-surface shape, in the
        // one place that exists to tell a reader what the app can do.
        //
        // Build-43 content pass: the owner rewrote the walkthrough's feature pages as CONTRACTS —
        // what a reader will be able to do, never where the buttons live; the how moved to the
        // User Manual, which each page points at. So this test no longer pins the per-feature
        // "Find it … window (Mac)" line (that convention is retired, and reintroducing it is the
        // regression), and the section that names the archival signal is `archival-signal` on the
        // bigger-picture page rather than a per-tool `archival-analytics` blurb.
        let education = try Self.source("Onboarding/IndexingEducationView.swift")
        #expect(education.contains("id: \"archival-signal\""),
                "the walkthrough no longer names the archival signal at all")
        #expect(education.lowercased().contains("archival analytics"),
                "the capability must still be named, or a reader cannot find the tool's manual entry")
        #expect(education.contains("the User Manual"),
                "the contract pages must point at the manual that carries the how")
        #expect(!education.contains("or the Archival Analytics window (Mac)"), """
            The per-feature where-to-find-it line is the retired convention this rewrite removed — \
            the how lives in the User Manual now, and the guide points there instead.
            """)
        #expect(!education.contains("link on the Archival Sourcing page of this guide."), """
            That link is WITHHELD mid-onboarding, which is when most readers meet this section — \
            telling them to use it would be an instruction they cannot follow.
            """)
        // And the return pointer.
        let view = try Self.source("Analytics/ArchivalAnalyticsView.swift")
        #expect(view.contains("ResearchGuideLinkButton("), "the tool does not point back at the guide")
        #expect(view.contains("pageId: \"series-sourcing\""), """
            It must open the Archival Sourcing page — the one whose card this pairs with — not \
            the general corpus-analysis page.
            """)
        #expect(view.contains("if appState != nil, onNavigateAway == nil {"), """
            Two conditions, both load-bearing. `ResearchGuideLinkButton` declares a NON-optional \
            AppState, which traps on DECLARATION while this surface holds it optionally; and the \
            link is withheld when the GUIDE is what presented this surface, or the guide becomes \
            reachable from inside itself, one sheet deeper each time.
            """)
    }

    @Test("The guide card is one derivation with the instrument, and says what it ranks (#835)")
    func guideCardWiring() throws {
        let card = try Self.source("SeriesAnalytics/TopCollectionsCard.swift")
        // Shared code, never a copy — the drift guard #835 makes non-negotiable.
        #expect(card.contains("ArchivalVolumeCoverage.map(from: entries, limitedTo: scope.volumeIds)"))
        #expect(card.contains("data.ranking(bands: bands, lens: .namedCollections"))
        #expect(!card.contains("collectionDocuments"), "the card must not reach into the tables itself")

        // The 2.5 MB decode is off-main, and the year range does NOT rebuild it.
        #expect(card.contains("Task.detached(priority: priority)"))
        #expect(card.contains("CollectionAuthorityStore.shared"), "the touch belongs in the task")
        let taskLine = try #require(card.range(of: ".task(id: scopeSignature)"))
        _ = taskLine
        #expect(!card.contains(".task(id: \"\\(yearStart)"), """
            Keying the load on the year range would rebuild ~2.5 MB every time the reader nudges \
            a year; the range only picks bands out of a table that is already built.
            """)

        // What the card owes its reader, which `SeriesAnalyticsCopyTests` reads: how many of how many, and whose; the Central
        // Files it leaves out, with their count, since the page has no control that shows them; and how it counts.
        #expect(card.contains("TopCollectionsCopy.howMany(ranking, share: ranking.shownShare(weight: weight), of: volumes(in: ranking))"))
        #expect(card.contains("hidingUmbrella: true"))
        #expect(card.contains("TopCollectionsCopy.centralFiles(ranking, weight: weight)"))
        #expect(card.contains("Text(TopCollectionsCopy.method)"))
        #expect(card.contains("isScoped: scope.isNarrowed"), "a scope's volumes were called the whole series (row L176)")

        // Rows open records only when there IS one, and only behind an AppState guard.
        let host = try Self.source("SeriesAnalytics/SourceProvenanceDashboard.swift")
        #expect(host.contains("onOpenCollection: appState == nil ? nil :"), """
            `CollectionDetailView` declares a non-optional AppState and traps on declaration; \
            this page holds it optionally by design (#844).
            """)
        #expect(card.contains("data?.record(forId: row.id) != nil"), """
            The documents table is keyed by the usage index, which can name an id the authority \
            does not carry — such a row must not render as a control that does nothing.
            """)
    }
}

#if canImport(UIKit)
// MARK: - ArchivalLibraryFailureTests

/// Your Library over an index whose source notes can't be read (row L188, #2431). It said *No Source Notes Yet*, and asked a
/// reader who had volumes indexed to download and index one; and it didn't look again until Archival Analytics was opened anew.
///
/// The page is drawn and read, since what matters is what it says. The notes are made unreadable as a fault would make them:
/// their table is there for the app to ask, and the asking fails.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): initial implementation
@Suite("L188 — Your Library says when it can't be read, and reads again (#2431)", .serialized)
@MainActor
struct ArchivalLibraryFailureTests {

    @Test("A reading that fails is not an empty library, and the page reads again when the index has changed")
    func aFailedReading() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("archival-failure-\(UUID().uuidString)", isDirectory: true)
        let volumes = folder.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("""
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><div type="compilation" xml:id="comp1">
            <div type="document" xml:id="d1"><head>1. Telegram</head>
            <note type="source">Source: Department of State, Central Files, 611.51/1-1558.</note><p>Text.</p></div>
            </div></body></text></TEI>
            """.utf8).write(to: volumes.appendingPathComponent("frus1958-60v01.xml"))
        let database = folder.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: database)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("frus1958-60v01")
        let state = AppState()
        state.indexingPipeline = pipeline

        try rename("document_sources", to: "document_sources_away", in: database)
        let host = try HostedView(ArchivalAnalyticsView(mode: .yourLibrary).environment(state),
                                  in: WarningColorContrastTests.Setting.all[0])
        defer { host.close() }
        let failed = try await words(in: host.window) { $0.contains("Load") || $0.contains("Yet") }
        #expect(failed.contains("Your Library Didn’t Load") || failed.contains("Your Library Didn't Load"), "\(failed)")
        #expect(failed.contains("Retry"), "\(failed)")
        #expect(!failed.contains("No Source Notes Yet"), "\(failed)")

        // The table is back, and the index says it has changed: the page reads again with nothing pressed.
        try rename("document_sources_away", to: "document_sources", in: database)
        state.readOnlyStoresGeneration += 1
        let read = try await words(in: host.window) { $0.contains("documents come from") }
        #expect(read.contains("Where your documents come from"), "\(read)")
        #expect(!read.contains("Retry"), "\(read)")
    }

    /// Renames a table by a connection of its own, as nothing in the app does.
    private func rename(_ table: String, to name: String, in database: URL) throws {
        var handle: OpaquePointer?
        defer { sqlite3_close(handle) }
        try #require(sqlite3_open(database.path, &handle) == SQLITE_OK)
        try #require(sqlite3_exec(handle, "ALTER TABLE \(table) RENAME TO \(name)", nil, nil, nil) == SQLITE_OK,
                     "\(String(cString: sqlite3_errmsg(handle)))")
    }

    /// The words the window draws, once they are what `isReady` waits for, or as they stand after ten seconds.
    private func words(in window: UIWindow, until isReady: (String) -> Bool) async throws -> String {
        var text = ""
        for _ in 0..<20 {
            try await Task.sleep(for: .milliseconds(500))
            let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
                window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            try VNImageRequestHandler(cgImage: try #require(image.cgImage)).perform([request])
            text = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
            if isReady(text) { break }
        }
        return text
    }
}
#endif
