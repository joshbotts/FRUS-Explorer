// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - KeptByWindowTests

/// What a window keeps for its return is a string that the system saves (`@SceneStorage`), so each kind has to come back from
/// that string as it was, and a string that isn't one of its kind has to read as nothing kept (row L196; the owner's answers 946
/// and 1036).
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
@Suite("What a window keeps comes back as it was (row L196)")
struct KeptByWindowTests {

    /// `value` as the string kept, read again.
    private func again<Value: Codable & Equatable>(_ value: Value) -> Value? {
        KeptByWindow<Value>(rawValue: KeptByWindow(value).rawValue)?.value
    }

    @Test("Chronology's days, their order and its chart come back, each as it was")
    func chronology() {
        for isAscending in [true, false] {
            for showsChart in [true, false] {
                let left = ChronologyAsLeft(startDay: "1962-10-22", endDay: "1962-10-31", isAscending: isAscending, showsChart: showsChart)
                #expect(again(left) == left)
            }
        }
    }

    /// The weights are the kit's own type, whose saved default stores only what departs from the defaults. What a window keeps is
    /// every weight, so a default that a later version changes leaves an open window as it was.
    @Test("Related Documents' scope and every weight come back, a zero and a weight at its default included", arguments: [
        NeighborScope.allIndexed, .volume("frus1961-63v06"), .subseries(key: "1961-63", anchorVolumeId: "frus1961-63v06"),
    ])
    func relatedDocuments(scope: NeighborScope) throws {
        var weights = AxisWeights.default
        let axes = SimilarityAxis.allCases
        weights[axes[0]] = 0
        weights[axes[1]] = 0.35
        let left = RelatedDocumentsAsLeft(weights: weights, scope: scope)
        let back = try #require(again(left))
        #expect(back == left)
        #expect(axes.map { back.weights[$0] } == axes.map { weights[$0] })
        #expect(back.weights.weights.count == axes.count, "a weight at its default is kept too")
    }

    @Test("Archival Neighbors' scope comes back, with its volume", arguments: [
        NeighborScope.allIndexed, .volume("frus1961-63v06"), .subseries(key: "1961-63", anchorVolumeId: "frus1961-63v06"),
    ])
    func archivalNeighbors(scope: NeighborScope) {
        #expect(again(scope) == scope)
    }

    /// An earlier version's string, another kind's, and one cut short. Each window then opens as it did the first time.
    @Test("A string that isn't of its kind reads as nothing kept", arguments: ["", "{}", "null", "1962-10-22", #"{"startDay":"1962-10-22"}"#])
    func anythingElseIsNothing(string: String) {
        #expect(KeptByWindow<ChronologyAsLeft>(rawValue: string) == nil)
        #expect(KeptByWindow<RelatedDocumentsAsLeft>(rawValue: string) == nil)
        #expect(KeptByWindow<NeighborScope>(rawValue: string) == nil)
    }

    /// JSON has no form for one, and an encoder that failed must not leave half a string.
    @Test("A value that can't be written is kept as nothing")
    func whatCannotBeWritten() {
        let kept = KeptByWindow(["weight": Double.nan])
        #expect(kept.rawValue.isEmpty)
        #expect(KeptByWindow<[String: Double]>(rawValue: kept.rawValue) == nil)
    }
}

// MARK: - KeptByWindowWiringTests

/// Which windows keep what, read from their sources: a test has no scene for `@SceneStorage` to save, and the Mac's windows
/// aren't in this target.
@Suite("Chronology, Related Documents and Archival Neighbors keep what the reader changed, in a window of their own (row L196)")
struct KeptByWindowWiringTests {

    /// A source file of the app, without the lines that are comments, each run of spaces one space.
    private static func code(_ file: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: "FRUSExplorer/\(file)"), encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
            .replacing(/\s+/, with: " ")
    }

    /// The Mac's one window and an iPad's many. An iPhone's Chronology is a sheet, which opens afresh.
    @Test("Both of Chronology's windows keep it, and the sheet doesn't")
    func chronologysWindows() throws {
        let app = try Self.code("App/FRUSExplorerApp.swift")
        #expect(app.contains("id: \"frus.chronology\") { ChronologyWindowContent() .waitsForBoot()"), "the Mac's window")
        #expect(app.contains("id: \"frus.chronology\", for: ChronologyParameters.self) { $params in ChronologyWindowContent(initialParameters: params) .waitsForBoot()"),
                "an iPad's")
        #expect(app.components(separatedBy: "ChronologyWindowContent(").count == 3 && !app.contains(" ChronologyView("))
        let sheet = try Self.code("Browser/BrowserView.swift")
        #expect(sheet.contains("ChronologyView(") && !sheet.contains("ChronologyWindowContent("))
        let content = try Self.code("Chronology/ChronologyView.swift")
        #expect(content.contains("@SceneStorage(\"frus.chronology.asLeft\") private var asLeft: KeptByWindow<ChronologyAsLeft>?"))
        #expect(content.contains("ChronologyView(initialParameters: initialParameters, asLeft: $asLeft)"))
    }

    /// The window's value stays the one it was opened with. `openWindow(value:)` finds the window by it (#357), and on the Mac so
    /// does a row that opens a document in the window the list was asked for from.
    @Test("Related Documents' window opens with what was kept over what it was opened with, and is told of each change")
    func relatedDocumentsWindow() throws {
        let views = try Self.code("RelatedDocuments/RelatedDocumentsView.swift")
        #expect(views.contains("@SceneStorage(\"frus.relatedDocuments.asLeft\") private var asLeft: KeptByWindow<RelatedDocumentsAsLeft>?"))
        #expect(views.contains("request: request, asLeft: asLeft?.value, onNavigate: nil, onTuned: { asLeft = KeptByWindow($0) })"),
                "the content is given another request than the window's, so a row can't find the window it was opened from")
        #expect(views.contains("_weights = State(initialValue: asLeft?.weights ?? request.weights)"))
        #expect(views.contains("_scope = State(initialValue: asLeft?.scope ?? request.scope)"))
        #expect(views.contains("appState.openDocument(entry, from: .tool(.relatedDocuments(request)), using: openWindow)"))
        #expect(views.contains(".onChange(of: scope) { onTuned?(RelatedDocumentsAsLeft(weights: weights, scope: scope)) }"))
        #expect(views.contains(".onChange(of: weightReloadToken) { onTuned?(RelatedDocumentsAsLeft(weights: weights, scope: scope)) }"))
        #expect(views.components(separatedBy: "onTuned: {").count == 2, "a sheet opens afresh, so it keeps nothing")
    }

    @Test("Archival Neighbors' window opens at the scope kept, and is told of each one chosen")
    func archivalNeighborsWindow() throws {
        let views = try Self.code("SourceExplorer/ArchivalNeighborsSheet.swift")
        #expect(views.contains("@SceneStorage(\"frus.archivalNeighbors.scope\") private var scope: KeptByWindow<NeighborScope>?"))
        #expect(views.contains("keptScope: scope?.value,") && views.contains("originRequest: request,"))
        #expect(views.contains("onScopeChosen: { scope = KeptByWindow($0) }"))
        #expect(views.contains("_scope = State(initialValue: keptScope ?? defaultScope)"))
        #expect(views.contains(".onChange(of: scope) { onScopeChosen?(scope) }"))
        #expect(views.components(separatedBy: "onScopeChosen: {").count == 2, "a sheet opens afresh, so it keeps nothing")
    }
}

#if canImport(UIKit)
// MARK: - ChronologyComesBackTests

/// Chronology itself, in a window of the test host's, over an index with nothing in it, given what a window kept (row L196; the
/// owner's answers 946 and 1036).
///
/// The screen writes what it lists once a load has ended, so the first thing it writes names the days that it loaded, in their
/// order and with the chart as it drew it.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
@Suite("Chronology comes back on the days, in the order and with the chart that the reader left (row L196)", .serialized)
@MainActor
struct ChronologyComesBackTests {

    /// What a window keeps, and each thing the screen wrote there.
    @MainActor
    private final class Store {
        var kept: KeptByWindow<ChronologyAsLeft>?
        private(set) var written: [ChronologyAsLeft] = []

        init(_ kept: ChronologyAsLeft?) { self.kept = kept.map { KeptByWindow($0) } }

        var binding: Binding<KeptByWindow<ChronologyAsLeft>?> {
            Binding(get: { self.kept }, set: { value in
                self.kept = value
                if let value { self.written.append(value.value) }
            })
        }
    }

    /// The first thing Chronology writes for its window, or `nil` when it has written nothing in ten seconds.
    ///
    /// - Parameters:
    ///   - opened: The days the window was opened with.
    ///   - kept: What it kept.
    ///   - asked: Days that the reader has just asked the Mac's window for.
    private func firstWritten(opened: ChronologyParameters?, kept: ChronologyAsLeft?, asked: ChronologyParameters? = nil) async throws -> ChronologyAsLeft? {
        let folder = FileManager.default.temporaryDirectory.appending(path: "FRUSChronologyKept-\(UUID().uuidString)")
        let volumes = folder.appending(path: "volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let database = folder.appending(path: "chronology.sqlite")
        let appState = AppState()
        appState.indexingPipeline = try IndexingPipeline(fts5Store: FTS5Store(databaseURL: database), databaseURL: database,
                                                         volumesDirectory: volumes, concurrencyLimit: 1)
        if let asked { appState.pendingChronology = Handoff(target: .macChronology, payload: asked) }
        let store = Store(kept)
        let page = ChronologyView(initialParameters: opened, asLeft: store.binding)
            .environment(appState).modelContainer(try ModelContainer.makeTestContainer())
        let host = try HostedView(page, in: WarningColorContrastTests.Setting(style: .light, contrast: .normal))
        defer { host.close() }
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(10))
        while store.written.isEmpty, clock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        return store.written.first
    }

    /// The four kinds of thing that are kept, each unlike what the window would open with.
    private static let left = ChronologyAsLeft(startDay: "1950-06-25", endDay: "1950-07-05", isAscending: false, showsChart: false)
    /// The days an iPad's window was opened with, from the word cloud's *View in Chronology*.
    private static let opened = ChronologyParameters(startDay: "1962-10-22", endDay: "1962-10-31")

    @Test("What was kept wins over the days the window was opened with")
    func keptWins() async throws {
        #expect(try await firstWritten(opened: Self.opened, kept: Self.left) == Self.left)
    }

    @Test("A window opened from Analysis Tools, which names no day, comes back on what was kept too")
    func keptWithoutDays() async throws {
        #expect(try await firstWritten(opened: ChronologyParameters(), kept: Self.left) == Self.left)
    }

    @Test("With nothing kept a window opens on the days it was opened with, and keeps them")
    func openedWithoutKept() async throws {
        #expect(try await firstWritten(opened: Self.opened, kept: nil)
                == ChronologyAsLeft(startDay: "1962-10-22", endDay: "1962-10-31", isAscending: true, showsChart: true))
    }

    /// The word cloud's *View in Chronology* opens the Mac's one window, which may be coming back at the same moment.
    @Test("Days that the reader has just asked for come before what was kept")
    func askedWins() async throws {
        let asked = ChronologyParameters(startDay: "1945-02-04", endDay: "1945-02-11")
        let first = try #require(try await firstWritten(opened: nil, kept: Self.left, asked: asked))
        #expect([first.startDay, first.endDay] == ["1945-02-04", "1945-02-11"])
    }

    @Test("What was kept but names no day is passed over")
    func keptWithoutADay() async throws {
        let unreadable = ChronologyAsLeft(startDay: "1962-02-30", endDay: "", isAscending: false, showsChart: false)
        #expect(try await firstWritten(opened: Self.opened, kept: unreadable)?.startDay == "1962-10-22")
    }
}
#endif
