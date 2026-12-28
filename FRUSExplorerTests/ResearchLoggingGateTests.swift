// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - ResearchLoggingGateTests

/// Pins that the "Log Research Sessions" switch governs **every** writer of the research trail.
///
/// ## Why this suite exists
/// Before Wave R-1 the app recorded what you read twice, through two independent systems, and the
/// switch governed only one of them. Opening a document fired `AppState.logEvent(.documentOpen)`
/// — gated — and `DocumentViewModel.recordReadingHistory` — gated by nothing at all. The gated
/// recorder fed the session log and nothing else; the ungated one feeds the History surface,
/// Project Home's recents, the search checklist and the storage hubs' last-opened dates. Turning
/// the switch off therefore did not stop the app remembering what you read. The same shape held
/// for searches with the platforms swapped: the iOS `.searchSubmit` event was gated, the macOS
/// `SearchHistoryEntry` was not.
///
/// No test covered any of the three writers. These do.
///
/// ## What each writer gets
/// | Writer | Reachable from the iOS test bundle? | Covered by |
/// |---|---|---|
/// | `DocumentViewModel.recordReadingHistory` (iOS + macOS) | yes | behavioural test |
/// | `SearchViewModel.recordSearchHistory` (iOS, Wave R-4) | yes | behavioural test, over a real FTS5 index |
/// | `ExportHistoryRecorder.record` (iOS + macOS, Wave R-2a) | yes | behavioural test |
/// | `MacSearchViewModel.recordSearchHistory` (macOS only) | **no** — the type is `#if os(macOS)` and this bundle builds for iOS | source-shape test |
///
/// `AppState.logEvent` used to be the first two rows of that table. Wave R-2a retired it — nothing
/// writes a `SessionEvent` any more, so its gate is no longer a thing that can regress.
///
/// `FRUSExplorerTests` is an iOS-only target (`project.yml`) and the macOS scheme has no test
/// action, so a behavioural test of the macOS search writer would compile nowhere and run never.
/// It is guarded instead by ``macSearchWriterChecksTheGateBeforeInserting``, which reads the
/// source the same way `CodingStandardsAuditTests` does and fails if the gate is removed or moved
/// after the insert.
///
/// ## Test hygiene
/// Every test drives the gate through a throwaway `UserDefaults` suite rather than
/// `UserDefaults.standard`, so nothing here can leave the host app's real preference flipped for
/// a later suite — the reason the writers take a `defaults:` parameter at all.
///
/// Version history:
///   1.0 — Wave R-1: initial implementation
///   1.1 — Wave R-4: the iOS `SearchHistoryEntry` producer this suite's fourth-writer guard was
///          written to catch now exists, so it is listed there and covered behaviourally —
///          off / on / de-duplicated — plus a guard that every `SearchView` search entry point
///          still routes through the one recorder
///   1.2 — Wave R-2a: the `AppState.logEvent` tests go with the method. `ExportHistoryRecorder` is
///          the new third writer and is covered behaviourally; the producer guard now scans for
///          `ExportHistoryEntry(` too, which is what made it fail until the two files that
///          construct one were listed
///   1.3 — #1298: a typographic and a straight spelling of one query refresh one row, which keeps the later
///          spelling; a double prime or a single quotation mark still spells another query
///   1.4 — #1298 follow-up: the typographic re-run test asserts the typed spelling after the insert and after every
///          refresh, and ends on a typographic spelling, so storing the folded text fails it (the attack's A11–A13);
///          its comment no longer says a paste arrives straight. `macChecklistAnchorUsesTheWritersSameQueryRule` pins
///          that both macOS checklist gates decide "same query" through the writer's own rule, and
///          `sameQueryRuleFoldsOnlyQuotationMarks` pins that rule, `SearchHistoryWriter.isSameQuery(_:_:)`
///   1.5 — FRUSCoreKit, part 1: the preference key's one-declaration scan reads `FRUSCoreKit/` as
///          well as `FRUSExplorer/`, through `AppSourceTree`
///   1.6 — #1915 (L24): `ResearchDataImporter` is listed as the producer guard's deliberate
///          non-writer, Import from JSON restoring a file's trail ungated
///   1.7 — L174 (the owner's answers 812 and 815): Corpus Analytics' recent queries, which the switch covers, both ways;
///          the one-time emptying where it was off already; and what each of the two deletes takes
///   1.8 — 2026-12-28 (row L184, #2348): how a run ended, `SearchHistoryWriter.Ending`, and that only one that ran is kept
@MainActor
struct ResearchLoggingGateTests {

    // MARK: - Fixtures

    /// A throwaway defaults suite, plus a teardown handle. Callers must invoke `destroy()`.
    private struct ScratchDefaults {
        let store: UserDefaults
        private let suiteName: String

        init() {
            suiteName = "frus.tests.researchLoggingGate.\(UUID().uuidString)"
            // `UserDefaults(suiteName:)` only returns nil for reserved names (the bundle id and
            // the global domain); a UUID-suffixed name is neither.
            store = UserDefaults(suiteName: suiteName)!
        }

        /// Sets the research-logging preference in this scratch suite.
        func setLogging(_ enabled: Bool) {
            store.set(enabled, forKey: AppState.researchLoggingPreferenceKey)
        }

        /// Removes the whole suite so nothing survives the test.
        func destroy() {
            UserDefaults.standard.removePersistentDomain(forName: suiteName)
        }
    }

    /// A browser entry to open. Fields match `DocumentViewTests`' fixture shape.
    private func makeEntry(documentId: String = "d1",
                           volumeId: String = "frus1969-76v01") -> DocumentBrowserEntry {
        DocumentBrowserEntry(
            documentId: documentId,
            volumeId: volumeId,
            documentNumber: "1",
            header: "Memorandum of Conversation",
            dateline: "Washington, January 20, 1969.",
            sourceNote: nil
        )
    }

    /// A view model over `makeEntry()`. No load is performed — `recordReadingHistory` reads
    /// `entry`, which is set at init, and `documentTitle`, which only a load sets and which is
    /// therefore `nil` here (the recorded title falls back to the header, #1361).
    private func makeViewModel(documentId: String = "d1",
                               volumeId: String = "frus1969-76v01") -> DocumentViewModel {
        DocumentViewModel(
            entry: makeEntry(documentId: documentId, volumeId: volumeId),
            volumeEntry: nil,
            parser: FRUSDocumentParser()
        )
    }

    // MARK: - The gate itself

    /// An absent value means **on**, so the switch does not silently disable recording for every
    /// existing user the first time someone tidies the default. `SettingsSyncCoordinator`'s push
    /// relies on the same convention, which is why both now read through this one function.
    @Test("An absent preference means research logging is on")
    func absentPreferenceMeansOn() {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }

        #expect(AppState.isResearchLoggingEnabled(in: scratch.store))
    }

    /// And an explicit value is honoured in both directions.
    @Test("An explicit preference is honoured in both directions")
    func explicitPreferenceIsHonoured() {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }

        scratch.setLogging(false)
        #expect(AppState.isResearchLoggingEnabled(in: scratch.store) == false)

        scratch.setLogging(true)
        #expect(AppState.isResearchLoggingEnabled(in: scratch.store))
    }

    // MARK: - Document open — the headline case

    /// **The test Wave R-1 exists to make pass.** With the preference off, opening a document
    /// records no `ReadingHistoryEntry`. Before R-1 this failed outright: the reading-history
    /// writer had no gate at all.
    ///
    /// Until Wave R-2a this also asserted that no `SessionEvent` was written. That writer is
    /// retired; reading history is now the only record of a document open, which is precisely why
    /// the migration does not carry `.documentOpen` events across.
    @Test("With logging off, opening a document records no reading history")
    func documentOpenRecordsNothingWhenLoggingOff() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(false)

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        makeViewModel().recordReadingHistory(projectId: UUID(),
                                             in: context,
                                             defaults: scratch.store)

        #expect(try context.fetch(FetchDescriptor<ReadingHistoryEntry>()).isEmpty)
    }

    /// The control. Without it the test above would pass just as happily if the writer were broken
    /// outright, which is the failure mode a gate test is most likely to hide.
    @Test("With logging on, opening a document records reading history")
    func documentOpenRecordsWhenLoggingOn() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let projectId = UUID()

        makeViewModel(documentId: "d42").recordReadingHistory(projectId: projectId,
                                                              in: context,
                                                              defaults: scratch.store)

        let visits = try context.fetch(FetchDescriptor<ReadingHistoryEntry>())
        #expect(visits.count == 1)
        #expect(visits.first?.documentId == "d42")
        #expect(visits.first?.projectId == projectId)
    }

    /// Absent the preference entirely — a fresh install — recording still happens. Pins the
    /// default the same way the gate test does, but through the writer rather than the helper.
    @Test("With no preference set, opening a document still records")
    func documentOpenRecordsWhenPreferenceAbsent() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        makeViewModel().recordReadingHistory(projectId: nil, in: context, defaults: scratch.store)

        #expect(try context.fetch(FetchDescriptor<ReadingHistoryEntry>()).count == 1)
    }

    // MARK: - Collection export (the Wave R-2a producer)

    /// The third writer. Exports are the one event kind the contract keeps (D1), because nothing
    /// else records that a collection left the app — and the Zotero Web-API push really does put
    /// items in the user's library. An ungated writer here would have been a fourth recorder the
    /// switch does not govern, which is the defect this whole wave exists for.
    @Test("With logging off, a completed export records nothing")
    func exportRecordsNothingWhenLoggingOff() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(false)

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        let wrote = ExportHistoryRecorder.record(format: "pdf",
                                                 documentCount: 12,
                                                 collectionName: "Détente",
                                                 projectId: UUID(),
                                                 in: context,
                                                 defaults: scratch.store)

        #expect(wrote == false)
        #expect(try context.fetch(FetchDescriptor<ExportHistoryEntry>()).isEmpty)
    }

    /// The control, and the shape of the record: format, count, collection name, project.
    @Test("With logging on, a completed export records format, count, name and project")
    func exportRecordsEverythingWhenLoggingOn() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let projectId = UUID()

        let wrote = ExportHistoryRecorder.record(format: "zotero-api",
                                                 documentCount: 7,
                                                 collectionName: "  Détente  ",
                                                 projectId: projectId,
                                                 in: context,
                                                 defaults: scratch.store)

        #expect(wrote)
        let rows = try context.fetch(FetchDescriptor<ExportHistoryEntry>())
        #expect(rows.count == 1)
        #expect(rows.first?.format == "zotero-api")
        #expect(rows.first?.documentCount == 7)
        #expect(rows.first?.collectionName == "Détente", "the name is trimmed")
        #expect(rows.first?.projectId == projectId)
        #expect(rows.first?.exportedAt != nil)
    }

    /// An unnamed collection stores `nil` rather than an empty string, so the session log falls
    /// back to the format instead of drawing "Exported  — 3 documents".
    @Test("A blank collection name is stored as nil")
    func blankExportNameIsNil() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        ExportHistoryRecorder.record(format: "pdf", documentCount: 3, collectionName: "   ",
                                     projectId: nil, in: context, defaults: scratch.store)

        #expect(try context.fetch(FetchDescriptor<ExportHistoryEntry>())
            .first?.collectionName == nil)
    }

    // MARK: - Search history (iOS producer, Wave R-4)

    /// A real FTS5 index over a two-document fixture, plus the view model that searches it.
    ///
    /// `recordSearchHistory` reads state that only a completed `search()` sets — the frozen
    /// `submittedQuery`, `searchError`, `results` — so these tests drive the whole path rather
    /// than poking the view model's fields. The temporary directory is the caller's to remove.
    ///
    /// Explicitly `@MainActor`: a nested type does not inherit its enclosing type's isolation,
    /// and `SearchViewModel` is main-actor-isolated.
    @MainActor
    private struct SearchHarness {
        let directory: URL
        let viewModel: SearchViewModel

        /// Builds the index and returns a view model wired to it.
        static func make() async throws -> SearchHarness {
            let dir = FileManager.default.temporaryDirectory
                .appendingPathComponent("FRUSLoggingGate-\(UUID().uuidString)", isDirectory: true)
            let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)

            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>frus1969-76v01</title></titleStmt>
              <publicationStmt><date>2003</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body>
                <div type="compilation" xml:id="comp1">
                  <div type="document" xml:id="d1"><head>Memorandum of Conversation</head>\
            <dateline>Washington, January 20, 1969.</dateline>\
            <p>Discussed détente policy with the Soviet delegation.</p></div>
                  <div type="document" xml:id="d2"><head>Telegram</head>\
            <dateline>Moscow, February 5, 1969.</dateline>\
            <p>Routine administrative message about staff assignments.</p></div>
                </div>
              </body></text>
            </TEI>
            """
            try xml.write(to: volumes.appendingPathComponent("frus1969-76v01.xml"),
                          atomically: true,
                          encoding: .utf8)

            let dbURL = dir.appendingPathComponent("gate.sqlite")
            let store = try FTS5Store(databaseURL: dbURL)
            let pipeline = try IndexingPipeline(fts5Store: store,
                                                databaseURL: dbURL,
                                                volumesDirectory: volumes,
                                                concurrencyLimit: 1)
            try await pipeline.indexVolume("frus1969-76v01")

            return SearchHarness(
                directory: dir,
                viewModel: SearchViewModel(
                    searchService: SearchService(fts5Store: store, pipeline: pipeline)))
        }

        /// Removes the temporary index.
        func destroy() { try? FileManager.default.removeItem(at: directory) }
    }

    /// **The R-4 half of what R-1 protected.** With the preference off, running a search on iOS
    /// inserts no `SearchHistoryEntry`. Shipping this producer ungated would have started
    /// collecting the user's search text on a platform that was not collecting it — strictly more
    /// collection than before — which is why R-1 had to land first.
    @Test("With logging off, an iOS search records no search history")
    func iOSSearchRecordsNothingWhenLoggingOff() async throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(false)

        let harness = try await SearchHarness.make()
        defer { harness.destroy() }

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext

        harness.viewModel.keywords = "détente"
        await harness.viewModel.search()
        harness.viewModel.recordSearchHistory(projectId: UUID(),
                                              in: context,
                                              defaults: scratch.store)

        #expect(!harness.viewModel.results.isEmpty, "the search itself must still run")
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).isEmpty)
    }

    /// The control, and the feature: one row per distinct query, stamped with the active project.
    /// Before R-4 this count was structurally zero on iOS no matter how much the user searched,
    /// which is why Project Home's "Searches Run" tile never left 0 for anyone without a Mac.
    @Test("With logging on, an iOS search records exactly one row per distinct query")
    func iOSSearchRecordsOneRowPerDistinctQueryWhenLoggingOn() async throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let harness = try await SearchHarness.make()
        defer { harness.destroy() }

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let projectId = UUID()
        let vm = harness.viewModel

        vm.keywords = "détente"
        await vm.search()
        vm.recordSearchHistory(projectId: projectId, in: context, defaults: scratch.store)

        let afterFirst = try context.fetch(FetchDescriptor<SearchHistoryEntry>())
        #expect(afterFirst.count == 1)
        #expect(afterFirst.first?.queryText == "détente")
        #expect(afterFirst.first?.projectId == projectId)
        #expect(afterFirst.first?.resultCount == vm.results.count)

        // A different query is a different row.
        vm.keywords = "telegram"
        await vm.search()
        vm.recordSearchHistory(projectId: projectId, in: context, defaults: scratch.store)

        let afterSecond = try context.fetch(FetchDescriptor<SearchHistoryEntry>())
        #expect(afterSecond.count == 2)
        #expect(Set(afterSecond.map(\.queryText)) == ["détente", "telegram"])
    }

    /// The de-duplication, which is the whole reason `submittedQuery` is frozen and
    /// `SearchHistoryWriter.Anchor` exists. `SearchView` re-runs `search()` for the **same** query
    /// whenever a filter moves — clearing the volume scope, tapping a tag chip on a result row —
    /// and each of those must not read as another search the user ran.
    @Test("A scope-only re-run of the same iOS query does not duplicate the row")
    func iOSScopeOnlyRerunDoesNotDuplicate() async throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let harness = try await SearchHarness.make()
        defer { harness.destroy() }

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let vm = harness.viewModel

        vm.keywords = "détente"
        await vm.search()
        vm.recordSearchHistory(projectId: nil, in: context, defaults: scratch.store)
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).count == 1)

        // Narrow the volume scope and re-run — the query text has not changed.
        vm.selectedVolumeIds = ["frus1969-76v01"]
        await vm.search()
        vm.recordSearchHistory(projectId: nil, in: context, defaults: scratch.store)
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).count == 1)

        // And widening it again is still the same query.
        vm.selectedVolumeIds = []
        await vm.search()
        vm.recordSearchHistory(projectId: nil, in: context, defaults: scratch.store)
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).count == 1)
    }

    /// The other half of that rule, and the M-2 fix (commit 5).
    ///
    /// Staying at one row is only half right. Since #613 the row also carries the **scope** it ran
    /// under, and the old writer skipped a re-run outright — which froze the scope at whatever the
    /// first run used. A researcher who searched, then narrowed to twelve volumes, then read the
    /// method appendix would find a corpus-wide scope printed against a search that ran over
    /// twelve. The appendix would be stating a method that was not used, which is the precise
    /// defect M-2 exists to remove.
    @Test("A scope-only re-run refreshes the row rather than freezing its scope")
    func scopeOnlyRerunRefreshesTheRow() async throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let harness = try await SearchHarness.make()
        defer { harness.destroy() }

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let vm = harness.viewModel

        vm.keywords = "détente"
        await vm.search()
        vm.recordSearchHistory(projectId: nil, in: context, defaults: scratch.store)
        let wide = try #require(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).first)
        let wideSignature = try #require(wide.scopeSignature)
        let wideRunAt = try #require(wide.executedAt)

        vm.selectedVolumeIds = ["frus1969-76v01"]
        await vm.search()
        vm.recordSearchHistory(projectId: nil, in: context, defaults: scratch.store)

        let rows = try context.fetch(FetchDescriptor<SearchHistoryEntry>())
        #expect(rows.count == 1, "still one row — a filter tap is not a search the researcher ran")
        let narrowed = try #require(rows.first)
        #expect(narrowed.id == wide.id, "it must be the SAME row, brought up to date")
        #expect(narrowed.scopeSignature != wideSignature,
                "the row still claims the scope of a run it no longer describes")
        #expect(try #require(narrowed.executedAt) >= wideRunAt,
                "a refreshed row is dated by the run it describes")
    }

    /// A genuine later re-run — after other queries in between — is a new row. Only *consecutive*
    /// re-runs collapse, because only those are the same search being adjusted.
    @Test("The same query after another query is a new row")
    func returningToAQueryStartsANewRow() async throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let harness = try await SearchHarness.make()
        defer { harness.destroy() }

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let vm = harness.viewModel

        for query in ["détente", "telegram", "détente"] {
            vm.keywords = query
            await vm.search()
            vm.recordSearchHistory(projectId: nil, in: context, defaults: scratch.store)
        }
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).count == 3)
    }

    /// `“cold war”` is what Smart Punctuation types and what a phrase pasted from a FRUS volume carries (#1298 measured
    /// those pastes as curly), `"cold war"` is what typing without Smart Punctuation gives, and both run the same
    /// search, so re-running one in the other spelling is the same search being adjusted, not a second one.
    ///
    /// The spelling is asserted after the insert and after EVERY refresh, and the run of respellings ends on a
    /// typographic one: a writer that stored the FOLDED text instead of the typed text wrote `"cold war"` for every
    /// spelling, and a run ending on the straight spelling — whose folded and typed forms are one string — could not
    /// tell the two apart (the #1298 attack's A11–A13).
    @Test("A typographic and a straight run of the same query are one row, carrying the later spelling")
    func typographicRerunRefreshesTheRow() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        var anchor: SearchHistoryWriter.Anchor?
        func record(_ text: String) -> SearchHistoryWriter.Outcome {
            SearchHistoryWriter.record(
                SearchHistoryWriter.Reading(
                    queryText: text, engine: .keywords, resultCount: 1, loadedCount: 1, matchCount: 1, fetchLimit: 1_000,
                    indexedVolumeCount: 1, parameters: SearchParameters(keywords: text), appliedCorpusId: nil,
                    renderedExpression: nil, projectId: nil, ending: .ran),
                anchor: &anchor, in: context, defaults: scratch.store)
        }
        func rows() throws -> [SearchHistoryEntry] { try context.fetch(FetchDescriptor<SearchHistoryEntry>()) }

        let first = record("\u{201C}cold war\u{201D}")
        let id = try #require(try rows().first?.id)
        #expect(first == .inserted(id))
        // A new row keeps the spelling that was typed, not the folded one.
        #expect(try rows().first?.queryText == "\u{201C}cold war\u{201D}", "the first run's typed spelling")
        #expect(anchor?.queryText == "\u{201C}cold war\u{201D}")

        // Each folded mark, as a pair or mixed with U+0022, then the straight spelling, then back to typographic marks
        // so the run ends on a spelling whose folded form differs from what was typed.
        let respellings = ["\u{201E}cold war\u{201C}", "\u{201F}cold war\u{201D}", "\u{FF02}cold war\u{FF02}",
                           "\u{00AB}cold war\u{00BB}", "\u{201C}cold war\"", "\"cold war\"", "\u{00AB}cold war\u{00BB}"]
        for text in respellings {
            #expect(record(text) == .refreshed(id), "\(text) wrote a second row")
            #expect(try rows().first?.queryText == text, "the refreshed row keeps the spelling of \(text)")
            #expect(anchor?.queryText == text, "the anchor keeps the spelling of \(text)")
        }
        let row = try #require(try rows().first)
        #expect(try rows().count == 1)
        #expect(row.queryText == "\u{00AB}cold war\u{00BB}", "the row keeps the spelling of the run it now describes")
        #expect(anchor?.queryText == "\u{00AB}cold war\u{00BB}")

        // A double prime and single quotation marks are not folded, so each spells another query than the straight one
        // anchored just before it.
        for text in ["\u{2033}cold war\u{2033}", "\u{2018}cold war\u{2019}", "\u{2039}cold war\u{203A}"] {
            _ = record("\"cold war\"")
            #expect(anchor?.queryText == "\"cold war\"")
            if case .refreshed = record(text) {
                Issue.record("\(text) refreshed the row of \"cold war\"")
            }
        }
        // The first control refreshes the straight row and adds its own; each later one adds a straight row and its own.
        #expect(try rows().count == 6)
    }

    /// How a run ended, from what it leaves on either view model. Every combination, so that a change of the rule's order is a
    /// change here: an error is said on the screen whatever else is so, and a search with no outcome on screen never ran.
    @Test("A run that failed and one that never ran are told from one that found nothing (#2348)", arguments: [
        (hasSearched: true, hasError: false, needsModel: false, ending: SearchHistoryWriter.Ending.ran),
        (true, false, true, .neverRan), (false, false, false, .neverRan), (false, false, true, .neverRan),
        (true, true, false, .failed), (true, true, true, .failed), (false, true, false, .failed), (false, true, true, .failed),
    ])
    func howARunEnded(run: (hasSearched: Bool, hasError: Bool, needsModel: Bool, ending: SearchHistoryWriter.Ending)) {
        #expect(SearchHistoryWriter.Ending(hasSearched: run.hasSearched, hasError: run.hasError, needsModel: run.needsModel)
                == run.ending)
    }

    @Test("Only a search that ran writes a row or brings one up to date, and the others leave the anchor alone (#2348)")
    func onlyASearchThatRanIsKept() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        var anchor: SearchHistoryWriter.Anchor?
        func record(_ text: String, results: Int, _ ending: SearchHistoryWriter.Ending) -> SearchHistoryWriter.Outcome {
            SearchHistoryWriter.record(
                SearchHistoryWriter.Reading(
                    queryText: text, engine: .keywords, resultCount: results, loadedCount: results, matchCount: results, fetchLimit: 15_000,
                    indexedVolumeCount: 1, parameters: SearchParameters(keywords: text), appliedCorpusId: nil,
                    renderedExpression: nil, projectId: nil, ending: ending),
                anchor: &anchor, in: context, defaults: scratch.store)
        }
        for ending in [SearchHistoryWriter.Ending.failed, .neverRan] {
            #expect(record("suez crisis", results: 0, ending) == .skipped)
            #expect(anchor == nil)
        }
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).isEmpty)

        _ = record("suez crisis", results: 728, .ran)
        let anchored = anchor
        let row = try #require(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).first)
        let ranAt = row.executedAt
        for (text, ending) in [("suez crisis", SearchHistoryWriter.Ending.neverRan), ("suez crisis", .failed), ("berlin", .neverRan)] {
            #expect(record(text, results: 0, ending) == .skipped)
            #expect(row.resultCount == 728 && row.executedAt == ranAt, "\(ending) wrote over the row of a search that ran")
            #expect(anchor == anchored, "\(ending) moved the anchor")
        }
        // The control: the words run again, and their own row is brought up to date.
        #expect(record("suez crisis", results: 730, .ran) == .refreshed(row.id))
        #expect(row.resultCount == 730)
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).count == 1)
    }

    /// Each engine's row is brought up to date by that engine's runs alone, for as long as the words stay the same (the owner's
    /// answer 938). The Keywords | Meaning control sends the words on screen to the other engine.
    @Test("The same words asked of both engines keep a row each, and turning back writes no third")
    func eachEngineKeepsItsRow() throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        var anchor: SearchHistoryWriter.Anchor?
        func record(_ text: String, _ engine: SearchMode, results: Int) -> SearchHistoryWriter.Outcome {
            SearchHistoryWriter.record(
                SearchHistoryWriter.Reading(
                    queryText: text, engine: engine, resultCount: results, loadedCount: results, matchCount: results,
                    fetchLimit: 15_000, indexedVolumeCount: 1, parameters: SearchParameters(keywords: text), appliedCorpusId: nil,
                    renderedExpression: nil,
                    signatureOverride: engine == .meaning ? SearchScopeSignature.semanticRouteSignature : nil,
                    projectId: nil, ending: .ran),
                anchor: &anchor, in: context, defaults: scratch.store)
        }
        func rows() throws -> [String: Int] {
            Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<SearchHistoryEntry>()).map {
                ("\($0.queryText), \($0.scopeSignature?.hasPrefix("route=semantic") == true ? "a question" : "words")", $0.resultCount)
            })
        }
        guard case .inserted(let words) = record("berlin", .keywords, results: 292) else { Issue.record("no row"); return }
        guard case .inserted(let question) = record("berlin", .meaning, results: 100) else {
            Issue.record("the question took over the words' row")
            return
        }
        #expect(words != question)
        #expect(try rows() == ["berlin, words": 292, "berlin, a question": 100])
        // A filter changed under either, or the control turned back, brings that engine's row up to date.
        #expect(record("berlin", .meaning, results: 40) == .refreshed(question))
        #expect(record("berlin", .keywords, results: 17) == .refreshed(words))
        #expect(record("berlin", .meaning, results: 41) == .refreshed(question))
        #expect(try rows() == ["berlin, words": 17, "berlin, a question": 41])
        // A row deleted from History is written anew, and the other is left alone.
        let doomed = try #require(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).first { $0.id == words })
        context.delete(doomed)
        guard case .inserted = record("berlin", .keywords, results: 18) else { Issue.record("no new row"); return }
        #expect(record("berlin", .meaning, results: 42) == .refreshed(question))
        // Other words let both go, so the first ones asked again are a new search.
        _ = record("suez", .keywords, results: 728)
        guard case .inserted = record("berlin", .meaning, results: 43) else { Issue.record("an old anchor was kept"); return }
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).count == 4)
    }

    /// The same-query rule the history writer refreshes by and the macOS checklist re-anchors by, driven directly. The
    /// macOS gate hands it an optional anchor, which `record` never does, so `nil` is pinned here and nowhere else.
    @Test("Two query texts are one query when they differ only in typographic double quotation marks")
    func sameQueryRuleFoldsOnlyQuotationMarks() {
        // Each folded mark, paired or mixed with U+0022, in both argument positions.
        for spelling in ["\u{201C}cold war\u{201D}", "\u{201E}cold war\u{201C}", "\u{201F}cold war\u{201D}",
                         "\u{FF02}cold war\u{FF02}", "\u{00AB}cold war\u{00BB}", "\u{201C}cold war\""] {
            #expect(SearchHistoryWriter.isSameQuery(spelling, "\"cold war\""), "\(spelling)")
            #expect(SearchHistoryWriter.isSameQuery("\"cold war\"", spelling), "\(spelling)")
        }
        #expect(SearchHistoryWriter.isSameQuery("d\u{00E9}tente", "d\u{00E9}tente"))
        // Nothing anchored is no query, even an identical-looking one.
        #expect(!SearchHistoryWriter.isSameQuery(nil, "cold war"))
        #expect(!SearchHistoryWriter.isSameQuery(nil, ""))
        // Only quotation marks fold: case, spacing, a double prime and the single marks still spell another query.
        #expect(!SearchHistoryWriter.isSameQuery("Cold War", "cold war"))
        #expect(!SearchHistoryWriter.isSameQuery("cold  war", "cold war"))
        #expect(!SearchHistoryWriter.isSameQuery("\u{2033}cold war\u{2033}", "\"cold war\""))
        #expect(!SearchHistoryWriter.isSameQuery("\u{2018}cold war\u{2019}", "\"cold war\""))
        #expect(!SearchHistoryWriter.isSameQuery("\u{2039}cold war\u{203A}", "\"cold war\""))
        #expect(!SearchHistoryWriter.isSameQuery("\"cold war\"", "cold war"), "a phrase is not its words")
    }

    /// The skip conditions inherited from the macOS writer. An empty keyword box records nothing
    /// — `search()` refuses it outright — so a person-only "find all mentions" hand-off leaves no
    /// query row rather than a blank one.
    @Test("An iOS search with no keywords records no search history")
    func iOSEmptyQueryRecordsNothing() async throws {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)

        let harness = try await SearchHarness.make()
        defer { harness.destroy() }

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let vm = harness.viewModel

        vm.keywords = "   "
        await vm.search()
        vm.recordSearchHistory(projectId: nil, in: context, defaults: scratch.store)

        #expect(vm.searchError != nil, "an all-whitespace query is rejected by search()")
        #expect(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).isEmpty)
    }

    // MARK: - Corpus Analytics' recent queries (L174, answer 812)

    /// A query over one term, as Corpus Analytics records it.
    private func analyticsQuery(_ term: String) -> SavedAnalyticsQuery {
        SavedAnalyticsQuery(id: UUID(), terms: [term], axis: .byYear, yearStart: 1861, yearEnd: 1992,
                            scopeVolumeIds: nil, scopeLabel: nil, savedAt: Date(), valueUnit: .documents)
    }

    /// Until L174 the list was kept with the switch off, under a footer that said the switch covers everything the app can
    /// track. What it holds already stays: "Anything recorded before you turned it off stays until you delete it."
    @Test("With logging off, Corpus Analytics records no recent query, and keeps what it had")
    func recentQueryRecordsNothingWhenLoggingOff() {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        scratch.setLogging(true)
        #expect(AnalyticsQueryLists.recordRecent(analyticsQuery("détente"), in: scratch.store).map(\.terms) == [["détente"]])

        scratch.setLogging(false)
        let after = AnalyticsQueryLists.recordRecent(analyticsQuery("quarantine"), in: scratch.store)
        #expect(after.map(\.terms) == [["détente"]], "the window shows the list as it stands")
        #expect(AnalyticsQueryLists.queries(in: .recent, of: scratch.store).map(\.terms) == [["détente"]])
    }

    /// The control: with the switch on, and with it never set, a query is recorded, the newest first, once, ten at most.
    @Test("With logging on, Corpus Analytics records its recent queries", arguments: [true, nil] as [Bool?])
    func recentQueryRecordsWhenLoggingOn(logging: Bool?) {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        if let logging { scratch.setLogging(logging) }
        #expect(!AnalyticsQueryLists.hasRecent(in: scratch.store))
        for term in (1...12).map({ "term \($0)" }) + ["term 5"] {
            _ = AnalyticsQueryLists.recordRecent(analyticsQuery(term), in: scratch.store)
        }
        #expect(AnalyticsQueryLists.hasRecent(in: scratch.store))
        #expect(AnalyticsQueryLists.queries(in: .recent, of: scratch.store).flatMap(\.terms)
                == ["term 5", "term 12", "term 11", "term 10", "term 9", "term 8", "term 7", "term 6", "term 4", "term 3"])
        #expect(AnalyticsQueryLists.queries(in: .saved, of: scratch.store).isEmpty)
    }

    /// The app should not have kept the list where the switch was off, so the first launch that knows better empties it,
    /// and only that one: the reader may turn the switch off tomorrow, and what was recorded before that stays.
    @Test("A list kept with the switch off is emptied once, and never again")
    func recentQueriesAreEmptiedOnceWhereLoggingIsOff() {
        let off = ScratchDefaults(), on = ScratchDefaults()
        defer { off.destroy(); on.destroy() }
        AnalyticsQueryLists.store([analyticsQuery("détente")], in: .recent, of: off.store)
        AnalyticsQueryLists.store([analyticsQuery("détente")], in: .saved, of: off.store)
        off.setLogging(false)
        AnalyticsQueryLists.emptyRecentOnceWhereLoggingIsOff(in: off.store)
        #expect(!AnalyticsQueryLists.hasRecent(in: off.store))
        #expect(AnalyticsQueryLists.queries(in: .saved, of: off.store).count == 1, "the saved ones are the reader's work")

        AnalyticsQueryLists.store([analyticsQuery("détente")], in: .recent, of: on.store)
        AnalyticsQueryLists.emptyRecentOnceWhereLoggingIsOff(in: on.store)
        #expect(AnalyticsQueryLists.hasRecent(in: on.store), "the switch was on: the list was the reader's to keep")
        on.setLogging(false)
        AnalyticsQueryLists.emptyRecentOnceWhereLoggingIsOff(in: on.store)
        #expect(AnalyticsQueryLists.hasRecent(in: on.store), "turning the switch off later empties nothing")
    }

    /// Delete Recorded Sessions… takes the recent queries and leaves the saved; Erase Everything takes both. Either way
    /// the count moves, which is what an open Corpus Analytics reads its lists again on.
    @Test("Clearing the lists takes what it names, and tells the open windows")
    func clearingTheLists() {
        let scratch = ScratchDefaults()
        defer { scratch.destroy() }
        let appState = AppState()
        for list in AnalyticsQueryLists.List.allCases {
            AnalyticsQueryLists.store([analyticsQuery("détente")], in: list, of: scratch.store)
        }
        appState.clearAnalyticsQueries([.recent], in: scratch.store)
        #expect(!AnalyticsQueryLists.hasRecent(in: scratch.store))
        #expect(AnalyticsQueryLists.queries(in: .saved, of: scratch.store).count == 1)
        #expect(appState.analyticsQueryClears == 1)
        appState.clearAnalyticsQueries(AnalyticsQueryLists.List.allCases, in: scratch.store)
        #expect(AnalyticsQueryLists.queries(in: .saved, of: scratch.store).isEmpty)
        #expect(appState.analyticsQueryClears == 2)
    }

    /// The view's side, read from source: it records through the gated function alone, it reads the lists again when they
    /// are cleared, and each delete clears the lists it should. No other file names either key.
    @Test("Corpus Analytics records, and Settings clears, through the one gated type")
    func analyticsQueriesAreWired() throws {
        func code(_ path: String) throws -> String {
            String(decoding: CodingStandardsAuditTests.maskedCode(
                try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8)), as: UTF8.self)
        }
        let view = try code("Analytics/AnalyticsView.swift")
        #expect(view.contains("recentQueries = AnalyticsQueryLists.recordRecent(currentQuery())"))
        #expect(!view.contains("UserDefaults.standard"), "the view reads or writes a list itself again")
        #expect(view.contains(".onChange(of: appState.analyticsQueryClears) { loadQueries() }"))
        #expect(try code("Settings/ResearchSessionsView.swift").contains("appState.clearAnalyticsQueries([.recent])"))
        #expect(try code("App/FRUSExplorerApp.swift").contains("AnalyticsQueryLists.emptyRecentOnceWhereLoggingIsOff()"))

        var naming: Set<String> = []
        for url in AppSourceTree.swiftFiles(in: Self.projectRoot) {
            let source = try String(contentsOf: url, encoding: .utf8)
            if source.contains("frus.analytics.recentQueries") || source.contains("frus.analytics.savedQueries") {
                naming.insert(url.lastPathComponent)
            }
        }
        #expect(naming == ["AnalyticsQueryLists.swift"])
    }

    // MARK: - Source-shape guards

    /// The repository root, located the same way `CodingStandardsAuditTests` does.
    private static let projectRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    private static let sourceRoot: URL = projectRoot.appendingPathComponent("FRUSExplorer")

    /// The macOS search writer, checked by reading its source: the gate must appear **between**
    /// the function signature and the `context.insert`, which pins both its presence and its
    /// position. Placement matters — the function mutates the caller's anchor on the way
    /// through, and a gate placed after that mutation would silently swallow the first query the
    /// user runs after switching logging back on.
    ///
    /// Now one writer for both platforms (M-2). The audit moved with it, and gained a second
    /// assertion the two-copy version could not make: that neither view model can still reach the
    /// initialiser on its own, which is how the gate would come back apart.
    @Test("The shared history writer checks the gate before writing")
    func sharedWriterChecksTheGateBeforeWriting() throws {
        let url = Self.sourceRoot.appendingPathComponent("Search/SearchHistoryWriter.swift")
        let source = try String(contentsOf: url, encoding: .utf8)

        let signature = "static func record("
        let insert = "context.insert(record)"
        let signatureRange = try #require(source.range(of: signature),
                                          "SearchHistoryWriter.record has been renamed or removed")
        let insertRange = try #require(source.range(of: insert, range: signatureRange.upperBound..<source.endIndex),
                                       "SearchHistoryWriter.record no longer inserts a record")

        let body = source[signatureRange.upperBound..<insertRange.lowerBound]
        #expect(body.contains("AppState.isResearchLoggingEnabled(in: defaults)"),
                """
                SearchHistoryWriter.record must consult the research-logging gate before \
                writing a SearchHistoryEntry (Wave R-1)
                """)
        // The gate is checked before the ANCHOR moves, too: a gate placed after that mutation
        // would silently swallow the first query the user runs after switching logging back on.
        let anchorRange = try #require(source.range(of: "anchor = Anchor(",
                                                    range: signatureRange.upperBound..<source.endIndex))
        #expect(source[signatureRange.upperBound..<anchorRange.lowerBound]
            .contains("AppState.isResearchLoggingEnabled(in: defaults)"))

        // And a refresh is gated too — it is a write, and it moves `executedAt`.
        let refreshRange = try #require(source.range(of: "row.scopeSignature = signature",
                                                     range: signatureRange.upperBound..<source.endIndex))
        #expect(source[signatureRange.upperBound..<refreshRange.lowerBound]
            .contains("AppState.isResearchLoggingEnabled(in: defaults)"),
                "the refresh path must be behind the same gate as the insert")
    }

    /// The macOS checklist keeps its reviewed marks across a re-run of the same query, and its comment says the gate
    /// mirrors the history anchor. Since #1298 the writer calls `“cold war”` and `"cold war"` one query, while the
    /// checklist compared the raw text, so re-submitting one spelling as the other refreshed one history row and wiped
    /// every reviewed mark. Both now decide "same query" through `SearchHistoryWriter.isSameQuery(_:_:)`, whose
    /// behaviour `sameQueryRuleFoldsOnlyQuotationMarks` pins.
    ///
    /// Since #1576 lane 1 the checklist asks through `ChecklistAnchor`, which both search view models hold: it calls
    /// the writer's rule for the words, and adds the person and subject of a browse that has none. So this reads the
    /// anchor for the call, and the Mac view model for its use of the anchor on both search paths.
    /// `ChecklistAnchorTests.quotationMarksAreFolded` runs the rule itself.
    ///
    /// Read from source because `MacSearchViewModel` is `#if os(macOS)` and this bundle builds for iOS, so the macOS
    /// suite beside `SearchViewTests.checklistSurvivesFilterRerun` compiles nowhere and runs never. The calls are
    /// matched whole, and the forbidden raw comparison only on lines that are not comments, so this doc and the view
    /// model's own explanation cannot satisfy or trip it.
    @Test("The macOS checklist re-anchors on the history writer's same-query rule, on both search paths")
    func macChecklistAnchorUsesTheWritersSameQueryRule() throws {
        let mac = try String(contentsOf: Self.sourceRoot.appendingPathComponent("App/MacSearchViewModel.swift"),
                             encoding: .utf8)
        let anchor = try String(contentsOf: Self.sourceRoot.appendingPathComponent("Search/ReviewedMarks.swift"),
                                encoding: .utf8)
        let writer = try String(contentsOf: Self.sourceRoot.appendingPathComponent("Search/SearchHistoryWriter.swift"),
                                encoding: .utf8)
        let code = mac.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }

        // `performSearch` and `performMeaningSearch` each settle the checklist once, through the anchor.
        let settle = "settleChecklist(for: ChecklistAnchor(query: query, parameters:"
        #expect(code.filter { $0.contains(settle) }.count == 2,
                "both macOS search paths must re-anchor through ChecklistAnchor")
        // The anchor decides the same words by the writer's rule.
        #expect(anchor.contains("guard SearchHistoryWriter.isSameQuery(query, next.query),"),
                "ChecklistAnchor must decide the same words through the writer's same-query rule")
        // The one comparison of the anchor is the rule's. `ChecklistAnchor` is `Equatable`, so `==` would compile and
        // would compare the spelling: these are the shapes an exact comparison of it, or of its text, would take.
        #expect(code.filter { $0.contains("checklistAnchor?.isSameSearch(as: anchor) != true") }.count == 1,
                "the macOS checklist must settle through ChecklistAnchor.isSameSearch")
        let raw = code.filter {
            $0.contains("checklistAnchor == anchor") || $0.contains("checklistAnchor != anchor")
                || $0.contains("anchor == checklistAnchor") || $0.contains("anchor != checklistAnchor")
                || $0.contains("checklistAnchor?.query ==") || $0.contains("checklistAnchor?.query !=")
        }
        #expect(raw.isEmpty, "an exact comparison of the checklist anchor remains: \(raw)")
        // The string the Mac anchored to until #1576 is gone, and with it the comparison this test first forbade.
        #expect(!code.contains { $0.contains("lastChecklistAnchorQuery") },
                "the anchored string is back; the anchor is ChecklistAnchor")
        // The writer recognises a re-run through the same function, so the two cannot drift apart.
        #expect(writer.contains("isSameQuery(anchor?.queryText, reading.queryText)"),
                "SearchHistoryWriter.record must decide a re-run through isSameQuery")
    }

    /// No further writer has appeared without a gate.
    ///
    /// Scans every app source file for `ReadingHistoryEntry(` / `SearchHistoryEntry(` /
    /// `ExportHistoryEntry(` construction and asserts the producing files are exactly the known
    /// ones. R-4's iOS search-history writer — the candidate this guard was written for — was the
    /// third; R-2a's export recorder is the fourth, and both are gated. A fifth fails this test
    /// until it is listed here, which is the moment to check that it consults the gate.
    ///
    /// The list carries one deliberate non-writer: `ResearchDataImporter`, Import from JSON (#1915,
    /// L24), which constructs all three types from a file's trail and must **not** be gated. The
    /// switch stops the app recording what the reader does; an import records nothing the reader
    /// does, and writes rows the reader already made and exported. `ResearchTrailMigration` was the
    /// first such non-writer, until R-2b retired it. The comment beside each entry is the record of
    /// that decision, which is the point of asserting on an exact set rather than a lower bound.
    @Test("Every producer of a history entry is a known, gated writer")
    func noUngatedHistoryWriterExists() throws {
        let expected: Set<String> = [
            "DocumentViewModel.swift",   // ReadingHistoryEntry — gated
            // SearchHistoryEntry — one gated writer for BOTH platforms since M-2. It used to be
            // two (`MacSearchViewModel` and `SearchViewModel`), which is how #612 shipped a synced
            // trail whose platforms recorded different counts for the same query.
            "SearchHistoryWriter.swift",
            // ExportHistoryEntry — gated inside `ExportHistoryRecorder` (Wave R-2a). The four
            // `ExportSheetView` call sites route through that recorder precisely so the gate is
            // written once rather than copied four times into a view.
            "ExportHistoryEntry.swift",
            // All three — a deliberate NON-writer, not gated: Import from JSON (#1915, L24) restores
            // the trail a file carries, which the reader made and exported; it records nothing new.
            "ResearchDataImporter.swift",
        ]

        let enumerator = try #require(
            FileManager.default.enumerator(at: Self.sourceRoot,
                                           includingPropertiesForKeys: nil))
        var producers: Set<String> = []
        for case let url as URL in enumerator where url.pathExtension == "swift" {
            let content = try String(contentsOf: url, encoding: .utf8)
            for line in content.split(separator: "\n", omittingEmptySubsequences: false) {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                // Prose that names the initialiser is not a producer.
                if trimmed.hasPrefix("//") || trimmed.hasPrefix("*") { continue }
                if trimmed.contains("ReadingHistoryEntry(")
                    || trimmed.contains("SearchHistoryEntry(")
                    || trimmed.contains("ExportHistoryEntry(") {
                    producers.insert(url.lastPathComponent)
                }
            }
        }

        #expect(producers == expected,
                """
                A history-entry producer appeared or moved: \(producers.sorted()). Every writer \
                of the research trail must honour AppState.isResearchLoggingEnabled (Wave R-1). \
                Update this list once the new writer is gated.
                """)
    }

    /// Every iOS search entry point still routes through the one recorder (Wave R-4).
    ///
    /// `SearchView` runs a search from five places — the keyboard Return, the Saved Searches
    /// sheet, an incoming `pendingSearch` hand-off, clearing the volume scope, and tapping a tag
    /// chip on a result row. Each calls `runSearch()`, which awaits `vm.search()` and then
    /// records. A sixth site added later that calls `vm.search()` directly would run the search
    /// and leave no `SearchHistoryEntry` — invisible in review, and untestable behaviourally
    /// because the omission is in the view, not the view model. So the shape is pinned instead:
    /// `vm.search()` may appear exactly once in the file, inside `runSearch()`, immediately
    /// followed by the recorder.
    @Test("Every iOS search entry point routes through the one history recorder")
    func iOSSearchEntryPointsRouteThroughTheRecorder() throws {
        let url = Self.sourceRoot.appendingPathComponent("Search/SearchView.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        let lines = source.split(separator: "\n", omittingEmptySubsequences: false)

        // Prose that names the call is not a call site — the same exclusion the scans above use.
        let callSites = lines.indices.filter {
            let trimmed = lines[$0].trimmingCharacters(in: .whitespaces)
            guard !trimmed.hasPrefix("//"), !trimmed.hasPrefix("*") else { return false }
            return trimmed.contains("vm.search()")
        }
        #expect(callSites.count == 1,
                """
                SearchView must call vm.search() from exactly one place — runSearch() — so every \
                search entry point records a SearchHistoryEntry (Wave R-4). Found \
                \(callSites.count) call sites at lines \(callSites.map { $0 + 1 }).
                """)

        let callSite = try #require(callSites.first)
        let follows = lines[(callSite + 1)...].prefix(2).joined(separator: "\n")
        #expect(follows.contains("recordSearchHistory("),
                "the vm.search() call in SearchView must be followed by vm.recordSearchHistory(…)")

        // And the view model delegates to the shared writer, which is where the gate now lives
        // (see `sharedWriterChecksTheGateBeforeWriting`). Asserting delegation rather than a local
        // gate is the point: a second gate here would be a second thing to get wrong.
        let vmURL = Self.sourceRoot.appendingPathComponent("Search/SearchViewModel.swift")
        let vmSource = try String(contentsOf: vmURL, encoding: .utf8)
        let signatureRange = try #require(vmSource.range(of: "func recordSearchHistory("),
                                          "SearchViewModel.recordSearchHistory is missing")
        #expect(vmSource[signatureRange.upperBound...].prefix(2_000)
            .contains("SearchHistoryWriter.record("),
                """
                SearchViewModel.recordSearchHistory must delegate to SearchHistoryWriter \
                before inserting a SearchHistoryEntry (Wave R-1 / R-4)
                """)
    }

    /// The one other way a search runs on iPhone and iPad, and how it is recorded (#1577 lane 7).
    ///
    /// Swap, on the row that names a held list, runs two searches through the view model's `search()`:
    /// `SearchViewModel.swapLayer(meaningAvailable:recording:)` runs the layer's words or question as a search of
    /// their own, then the held list's own inside it. It never goes through `runSearch()`, which runs one search, so
    /// the recorder is handed in: the view model calls it after each of the two that was not replaced, and
    /// `SearchView` hands it the same recorder `runSearch()` calls. Without the second half, a swap would leave the
    /// trail without either of its searches, which `SearchLayerSwapModelTests` cannot see, since it hands in its own.
    @Test("A swap's two searches are each recorded, by the recorder runSearch() calls")
    func iOSSwapRoutesThroughTheRecorder() throws {
        func squeezed(_ text: String) -> String {
            text.split(separator: "\n", omittingEmptySubsequences: false)
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
                .joined().filter { !$0.isWhitespace }
        }
        let vmSource = try String(contentsOf: Self.sourceRoot.appendingPathComponent("Search/SearchViewModel.swift"),
                                  encoding: .utf8)
        let swapStart = try #require(vmSource.range(of: "func swapLayer(meaningAvailable: Bool, recording record: () -> Void) async -> Bool {"),
                                     "SearchViewModel.swapLayer(meaningAvailable:recording:) is gone")
        let swapEnd = try #require(vmSource.range(of: "\n    }\n", range: swapStart.upperBound..<vmSource.endIndex))
        let swap = squeezed(String(vmSource[swapStart.lowerBound..<swapEnd.upperBound]))
        #expect(swap.components(separatedBy: "guardawaitsearch()else{returnfalse}record()").count - 1 == 2,
                "each of the swap's two searches must be followed by the recorder, and only when not replaced")
        #expect(!swap.contains("record()record()"))

        let view = squeezed(try String(contentsOf: Self.sourceRoot.appendingPathComponent("Search/SearchView.swift"),
                                       encoding: .utf8))
        #expect(view.components(separatedBy: "vm.swapLayer(").count - 1 == 1, "SearchView swaps from one place")
        #expect(view.contains(squeezed("""
            await vm.swapLayer(meaningAvailable: appState.semanticQuerySearcher != nil) {
                vm.recordSearchHistory(projectId: appState.activeProjectId,
                                       indexedVolumeCount: appState.indexedVolumeIds.count,
                                       in: modelContext)
            }
            """)), "SearchView hands the swap a recorder other than the one runSearch() calls, or none")
        #expect(view.contains(squeezed("""
            guard await vm.search() else { return }
            vm.recordSearchHistory(projectId: appState.activeProjectId,
                                   indexedVolumeCount: appState.indexedVolumeIds.count,
                                   in: modelContext)
            """)), "runSearch() records with other arguments now: bring the swap's recorder to them")
    }

    /// The preference key is read in exactly one place. `SettingsSyncCoordinator`, the two
    /// `@AppStorage` bindings and the three writers all route through `AppState`, so a future
    /// call site that reaches for `UserDefaults` directly — and gets the absent-means-on
    /// convention wrong — is caught here rather than in a bug report.
    @Test("The research-logging key string is written down in exactly one place")
    func preferenceKeyHasOneDeclaration() throws {
        let literal = "\"researchSessionLoggingEnabled\""
        var files: Set<String> = []
        // `FRUSExplorer/` and `FRUSCoreKit/`: a second spelling of the key could sit in either.
        for url in AppSourceTree.swiftFiles(in: Self.projectRoot) {
            let content = try String(contentsOf: url, encoding: .utf8)
            for line in content.split(separator: "\n", omittingEmptySubsequences: false) {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("//") || trimmed.hasPrefix("*") { continue }
                if trimmed.contains(literal) { files.insert(url.lastPathComponent) }
            }
        }

        #expect(files == ["AppState.swift"],
                """
                The researchSessionLoggingEnabled literal must appear only in AppState \
                (as researchLoggingPreferenceKey); found in \(files.sorted())
                """)
    }
}

// MARK: - TrailCountParityTests

/// What the two platforms write into the one synced trail.
///
/// `SearchHistoryEntry.resultCount` is a number a researcher may later cite, and the trail syncs —
/// so a project's log holds whatever every device wrote. macOS has recorded
/// `totalMatchCount ?? results.count` since Q-M2, naming this iOS catch-up as M-2's; iOS recorded
/// the FETCHED count, capped at `searchHardLimit`. A query matching 195,519 documents was logged
/// as "1,000" on iPhone and 195,519 on Mac, in the same trail, for the same query.
///
/// Version history:
///   1.0 — M-2 commit 1: initial implementation
@Suite("Trail count parity")
struct TrailCountParityTests {

    /// The rule both platforms now apply, extracted so it can be checked without a search service.
    /// Mirrors `resultCountForDisplay` on macOS and the expression in `recordSearchHistory` on iOS.
    private func recorded(total: Int?, fetched: Int) -> Int { total ?? fetched }

    @Test("A known total is what gets recorded, not the capped fetch")
    func totalWins() {
        // The iPhone case that motivated this: 1,000 fetched of 195,519 matching.
        #expect(recorded(total: 195_519, fetched: 1_000) == 195_519)
    }

    @Test("Without a total, the honest fallback is what was actually seen")
    func fallbackIsTheFetch() {
        // NOT the fetch cap. Before Q-M2 macOS wrote exactly the cap here, which reads as a
        // measured figure rather than a floor.
        #expect(recorded(total: nil, fetched: 412) == 412)
        #expect(recorded(total: nil, fetched: 1_000) == 1_000)
    }

    @Test("A complete small search is unaffected")
    func smallSearchUnchanged() {
        #expect(recorded(total: 412, fetched: 412) == 412)
    }

    /// Source parity: both platforms must apply the same rule, or the trail disagrees with itself.
    ///
    /// The guarantee got stronger in M-2 commit 5. It used to be textual — two writers asserted to
    /// spell the same thing — and now there is one writer, so what is checked is that both view
    /// models still feed it and neither has grown a second path to the initialiser. That is what
    /// `noUngatedHistoryWriterExists` enforces from the other side.
    @Test("Both platforms record the total when they have one, through one writer")
    func bothWritersAgree() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let iOS = try String(contentsOf: root.appending(path: "FRUSExplorer/Search/SearchViewModel.swift"),
                             encoding: .utf8)
        let mac = try String(contentsOf: root.appending(path: "FRUSExplorer/App/MacSearchViewModel.swift"),
                             encoding: .utf8)
        // A layer's row (#1577 lane 4) and a Meaning list's (#1688) record the list shown as the whole
        // answer, the one difference.
        let whole = "let recordsTheListWhole = layer != nil || executedRoute == .meaning"
        #expect(iOS.contains(whole) && mac.contains(whole))
        #expect(iOS.contains("resultCount: recordsTheListWhole ? results.count : (totalMatchCount ?? results.count)"))
        // macOS reaches the same value through `resultCountForDisplay`, which is defined as
        // `totalMatchCount ?? results.count`, and records a layer's rows whole too since #1577 lane 5.
        #expect(mac.contains("resultCount: recordsTheListWhole ? results.count : resultCountForDisplay"))
        #expect(mac.contains("var resultCountForDisplay: Int { totalMatchCount ?? results.count }"))
        // Both go through the shared writer, and neither constructs an entry itself.
        for (name, source) in [("iOS", iOS), ("macOS", mac)] {
            #expect(source.contains("SearchHistoryWriter.record("), "\(name) stopped delegating")
            #expect(!source.contains("SearchHistoryEntry("),
                    "\(name) grew a second path to the initialiser, which is how the two drift")
        }
        // Neither may go back to logging the raw fetch as the hit count.
        #expect(!iOS.contains("resultCount: results.count"))
        #expect(!mac.contains("resultCount: results.count"))
    }
}
