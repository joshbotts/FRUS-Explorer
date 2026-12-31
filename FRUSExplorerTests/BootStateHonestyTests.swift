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
import SQLite3
import SwiftData
import SwiftUI
@testable import FRUSExplorer

/// "Not yet" and "nothing here" must not be the same sentence (#753).
///
/// ## The defect
/// The async boot runs *after* the first frame. Every surface reading a service it creates —
/// `searchService`, `crossReferenceStore`, `downloadManager` — had a nil branch, and all three
/// rendered a **definitive** statement rather than a wait:
///
/// - the Search tab: *"Search Unavailable — the search index is not available"*, over a fully built
///   index of 316,839 documents (M-23);
/// - a restored Cross-Reference Graph window: *"No Document Selected"*, while holding a perfectly
///   good restored request (M-22);
/// - `ContentView`: the **first-run Welcome screen**, to a researcher with hundreds of downloaded
///   volumes, because `hasDownloadedVolumes(in: nil)` is `false` (M-20).
///
/// The flash lengthens with store size, so it is worst for the users with the most to lose — and
/// each message reads as loss or breakage, not as a wait.
///
/// ## What these tests protect
/// The distinction, at each site, and the failure branch that must *survive* it: a store that
/// genuinely fails to open still has to say so. Deleting the honest error message would be a way to
/// make "never lie during boot" pass while making the app worse. Since L173 the launch records that
/// failure, and the pages say it by the record: `SearchIndexFailurePagesTests`, below, reads them.
///
/// Source-reading, because this is about which branch a view takes when a service is nil — absence
/// of a lie has no runtime signature without a UI harness driving a half-booted app. **The two
/// M-20 tests are the exception as of 2.0**: `ContentView`'s decision has been extracted to the
/// pure `AppRootRouter`, so they now drive the real function instead of reading the file.
///
/// Version history:
///   1.0 — Session 2026-08-08: #753 (audit M-20, M-22, M-23)
///   2.0 — the M-20 pair converted from source-reading to driving `AppRootRouter`
///   2.1 — 2026-12-22 (L173, answer 799): the Search tab tells the two apart by the failure the launch recorded, and
///          the placeholder is read by itself, since the message for that failure is in its file
///   2.2 — 2026-12-22 (L173): `SearchIndexResetTests`, and a volume removed while there is no index
@Suite("Boot-state honesty")
struct BootStateHonestyTests {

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

    /// Index of the first code line satisfying `predicate`, for adjacency/ordering assertions.
    ///
    /// Ordering is asserted on **code-line indices**, not character offsets: a character window is a
    /// proximity heuristic that happily reads a neighbouring branch — the mistake #752's mutation
    /// sweep caught in a guard of mine that was measuring a different sheet's correctness.
    private static func firstIndex(in lines: [(line: Int, text: String)],
                                   where predicate: (String) -> Bool) -> Int? {
        lines.firstIndex { predicate($0.text) }
    }

    // MARK: - The helper earns its trust

    @Test("codeLines keeps code and drops prose")
    func codeLinesFilters() {
        let sample = """
            // Search Unavailable was the old message
            /// Search Unavailable again, in prose
            BootPlaceholderView()
            """
        let kept = Self.codeLines(sample)
        #expect(kept.count == 1)
        #expect(kept.first?.text == "BootPlaceholderView()")
    }

    // MARK: - The shared vocabulary

    @Test("There is one boot placeholder, and it is not an error state")
    func placeholderExists() throws {
        let file = try Self.source("App/BootPlaceholderView.swift")
        let declaration = try #require(file.range(of: "struct BootPlaceholderView: View"),
                                       "the three sites must share one 'still starting' surface, not three near-copies")
        // The placeholder's own code: what the app says of an index that would not open is in the same file (L173).
        let source = try #require(WindowTargetingTests.balancedBlock(in: file, from: declaration.upperBound))
        #expect(source.contains("ProgressView()"),
                "a boot placeholder must look like waiting, not like a dead end")
        // ContentUnavailableView is the vocabulary of "there is nothing here" — the exact thing this
        // surface exists to stop being said during boot.
        #expect(!source.contains("ContentUnavailableView"),
                "the placeholder must not be built from the empty-state control it replaces")
    }

    @Test("The boot signal is derived, not a flag someone has to remember to set")
    func bootSignalIsDerived() throws {
        let source = try Self.source("App/AppState.swift")
        #expect(source.contains("var isBootComplete: Bool { downloadManager != nil }"), """
            isBootComplete must be COMPUTED from downloadManager, which bootDownloadManager assigns \
            last. A stored flag can be forgotten at one of its set sites and then lies in the \
            opposite direction — claiming ready when nothing is (#753).
            """)
    }

    // MARK: - M-20: an onboarded user never sees Welcome again mid-boot

    // These two were source-reading, for the reason the suite header gives: the decision lived
    // inside `ContentView.body`, where it had no runtime signature to assert against. It has since
    // been extracted to `AppRootRouter` (a pure function) so the Skip dead-end could be tested at
    // all, and that extraction hands these tests the signature they wanted. They now assert the
    // OUTCOME rather than the shape of the source — which is stronger: the old versions passed on
    // the presence of a line of text and would have gone on passing if the branches were reordered
    // into the wrong answer, and failed (as they did) on a refactor that changed nothing.

    @Test("An onboarded user gets the placeholder, not Onboarding, while booting")
    func onboardedUserNeverFlashesWelcome() {
        // The M-20 defect exactly: a researcher with hundreds of volumes looks identical to one
        // with none until boot finishes, because `hasDownloadedVolumes(in: nil)` is false. Neither
        // of these may resolve to the first-run screen.
        #expect(AppRootRouter.destination(
            hasCompletedOnboarding: true, isBootComplete: false, hasVolumes: false,
            hasActiveDownloads: false, hasFinishedOnboardingWithoutVolumes: false,
            isUITestMode: false) == .bootPlaceholder)
        #expect(AppRootRouter.destination(
            hasCompletedOnboarding: true, isBootComplete: false, hasVolumes: true,
            hasActiveDownloads: false, hasFinishedOnboardingWithoutVolumes: false,
            isUITestMode: false) == .bootPlaceholder)

        // And the new-user answer must not wait for boot: it needs nothing boot provides, so a
        // first-run reader must never sit on a spinner before the wizard appears.
        #expect(AppRootRouter.destination(
            hasCompletedOnboarding: false, isBootComplete: false, hasVolumes: false,
            hasActiveDownloads: false, hasFinishedOnboardingWithoutVolumes: false,
            isUITestMode: false) == .onboarding)
    }

    @Test("Re-onboarding still happens when the library is genuinely empty")
    func emptyLibraryStillReOnboards() {
        // The fix must not become "never show Onboarding again". A reader who removed every volume
        // is still re-onboarded — once that is TRUE rather than merely unknown, i.e. after boot.
        #expect(AppRootRouter.destination(
            hasCompletedOnboarding: true, isBootComplete: true, hasVolumes: false,
            hasActiveDownloads: false, hasFinishedOnboardingWithoutVolumes: false,
            isUITestMode: false) == .onboarding)
    }

    // MARK: - M-23: the Search tab

    @Test("The Search tab says 'preparing' while booting, and says what is wrong when the index would not open")
    func searchTabDistinguishesBootFromFailure() throws {
        let source = try Self.source("App/MainTabView.swift")
        let lines = Self.codeLines(source)

        let placeholder = try #require(
            Self.firstIndex(in: lines) { $0.contains("BootPlaceholderView(") },
            "the Search tab needs the boot guard macOS Search already had (#753 / M-23)")

        // And the honest error must survive — deleting it would make this suite pass while making
        // a real store-open failure silent. Until L173 it was a branch of its own, "Search
        // Unavailable", taken once the boot was over; since then the launch records the failure, and
        // the placeholder gives way to what the app says of it on every page.
        let failure = try #require(
            Self.firstIndex(in: lines) { $0.contains(".givesWayToIndexFailure(in: appState)") },
            "a store that would not open must be said, and not waited for")
        #expect(failure > placeholder,
                "the failure takes the place of the boot's placeholder, not the other way round")
    }

    // MARK: - M-22: the restored graph window

    @Test("A restored graph window with a live request says 'preparing', not 'No Document Selected'")
    func graphWindowDistinguishesBootFromEmpty() throws {
        let source = try Self.source("App/FRUSExplorerApp.swift")
        let lines = Self.codeLines(source)

        let bootBranch = try #require(
            Self.firstIndex(in: lines) { $0.contains("} else if request != nil {") }, """
            The graph scene guarded `if let request, let store = ...` in ONE condition, so a \
            restored request waiting on a booting store rendered the same definitive empty state as \
            a genuinely empty window (#753 / M-22).
            """)
        let placeholder = try #require(
            Self.firstIndex(in: lines) { $0.contains("BootPlaceholderView(") && $0 > "" },
            "…and must render the placeholder there")
        #expect(placeholder > bootBranch)

        let empty = try #require(
            Self.firstIndex(in: lines) { $0.contains("graphWindow.empty.title") },
            "the genuine 'No Document Selected' state must remain for a window with no request")
        #expect(empty > bootBranch,
                "the empty state belongs after the boot branch")
    }

    // MARK: - The whole point, stated once

    @Test("All three sites speak the same boot vocabulary")
    func allThreeSitesUseThePlaceholder() throws {
        // Deliberately NOT "every site mentions isBootComplete" — that was my first draft and it
        // was wrong. `isBootComplete` is derived from `downloadManager`, which is the right signal
        // for ContentView and the Search tab; the graph scene is waiting on `crossReferenceStore`
        // specifically, and keying it to the download manager would be less accurate, not more
        // consistent. What the three genuinely share is the placeholder, which is what the issue
        // asked for: one vocabulary, not one variable.
        for relative in ["App/ContentView.swift", "App/MainTabView.swift", "App/FRUSExplorerApp.swift"] {
            let source = try Self.source(relative)
            let uses = Self.codeLines(source).filter { $0.text.contains("BootPlaceholderView") }
            #expect(!uses.isEmpty, """
                \(relative) renders a boot-sensitive surface but never shows BootPlaceholderView \
                (#753). "Not yet" and "nothing here" must not be the same sentence.
                """)
        }

        // And the one that DOES key on the derived signal must still do so. The Search tab did too
        // until L173: it told a launch from a failure by it, and goes by the recorded failure now.
        let content = try Self.source("App/ContentView.swift")
        #expect(Self.codeLines(content).contains { $0.text.contains("isBootComplete") },
                "ContentView must consult isBootComplete (#753 / M-20)")
    }
}

// MARK: - WindowBootTests

/// A window that comes back before the app has started fills once it has, whichever window it is (L125).
///
/// ## What went wrong
/// A window left open at a quit is drawn at the next launch before the app has an index, and perhaps with no main
/// window beside it. Seen on 1.1 (1865) in the Mac check copy on 2026-12-13:
///
/// - Cross-Reference Graph's volume list said *No Indexed Volumes*, and Chronology's Show button did nothing. Each
///   looked once for what the boot makes, and never again.
/// - Search came back with no choice of Keywords or Meaning. What follows the boot, the meaning vectors among it,
///   hung on the main window's own `.task`, and so did the observer that dates the reader's edits.
/// - Related Documents came back with 6 rows of 44. It ranked as soon as there was an index, before the vectors.
///
/// ## What holds it
/// The gate, the ranking's wait and the wait for the meaning vectors' load are driven here. Which windows wait, and
/// what starts the launch's work, are read from the source, as the scenes are the system's to build. What each window
/// shows after a relaunch was seen in the Mac check copy, each kind left open alone, and on an iPad simulator (plan of
/// record, L125).
///
/// Version history:
///   1.0 — L125
///   1.1 — 2026-12-22 (L166, #2320): the vectors' load runs again keeping what was loaded, where the test emptied the
///         loader under the suites beside it, so each caller now answers whether a load finished before it went on
///   1.2 — 2026-12-22 (L173, answer 799): the gate holds a window whose index would not open, until there is one
///   1.3 — 2026-12-23 (L176): Person and Cross-Reference Analytics watch for their stores
@Suite("Windows and the app's start", .serialized)
struct WindowBootTests {

    /// The windows whose view looks once for what the boot makes, and so waits for it.
    private static let waiting: [CompilationBranches.Platform: Set<String>] = [
        .iOS: ["frus.wordcloud", "frus.analytics", "frus.chronology"],
        .macOS: ["frus.crossReferenceGraph", "frus.wordcloud", "frus.analytics", "frus.chronology"]
    ]

    /// The windows that need no gate. Each came back whole when it was the only one left open, or reads nothing the
    /// boot makes: it watches for what it needs (the main window's router, the iPad's graph, Source Explorer, Related
    /// Documents, Archival Analytics, and Person and Cross-Reference Analytics, whose stores
    /// ``analyticsLoadOnceThereIsAStore()`` reads), or keeps no more than its own records.
    private static let fillingThemselves: [CompilationBranches.Platform: Set<String>] = [
        .iOS: ["frus.main", "frus.document", "frus.sourceExplorer", "frus.crossReferenceGraph",
               "frus.archivalNeighbors", "frus.relatedDocuments", "frus.semanticAnalytics",
               "frus.archivalAnalytics", "frus.personAnalytics", "frus.crossRefAnalytics"],
        .macOS: ["frus.main", "frus.document", "frus.search", "frus.citationLookup", "frus.corpusBrowser",
                 "frus.people", "frus.subjects", "frus.sourceExplorer", "frus.crossVolumeProvenance",
                 "frus.archivalNeighbors", "frus.relatedDocuments", "frus.semanticAnalytics",
                 "frus.personAnalytics", "frus.crossRefAnalytics", "frus.archivalAnalytics", "frus.research",
                 "frus.projectHome", "frus.newProject", "frus.collections", "frus.archiveVisits",
                 "frus.noteComposer", "frus.history", "about", "frus.guide"]
    ]

    /// Reads a file under `FRUSExplorer/`.
    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer").appendingPathComponent(relative), encoding: .utf8)
    }

    /// The code of the function `declaration` opens in `source`, to its closing brace, comments and literals blanked.
    private static func body(of declaration: String, in source: String) throws -> String {
        let code = String(decoding: CodingStandardsAuditTests.LexedSource(source).masked, as: UTF8.self)
        let start = try #require(code.range(of: declaration), "\(declaration) is not in the source")
        let end = try #require(code.range(of: "\n    }\n", range: start.upperBound..<code.endIndex))
        return String(code[start.upperBound..<end.lowerBound])
    }

    // MARK: Which windows start the app, and which wait

    @Test("Every window starts the app, whichever comes back first", arguments: WindowSceneNameTests.targets)
    func everyWindowStartsTheApp(_ target: WindowSceneNameTests.Target) throws {
        let scenes = DeclaredScenes(try Self.source("App/FRUSExplorerApp.swift"), for: target.platform).scenes
        #expect(scenes.count >= target.groups + target.windows)
        for scene in scenes {
            #expect(scene.content.contains(".task { await bootSearchInfrastructureOnce() }"), """
                \(target.platform): \(scene.id ?? "a scene") (line \(scene.line)) starts nothing, so a launch that \
                brings back this window alone has no index
                """)
        }
    }

    @Test("A window that looks once waits for the boot, and any other is known to fill",
          arguments: WindowSceneNameTests.targets)
    func eachWindowWaitsOrFills(_ target: WindowSceneNameTests.Target) throws {
        let waiting = try #require(Self.waiting[target.platform])
        let filling = try #require(Self.fillingThemselves[target.platform])
        #expect(waiting.isDisjoint(with: filling))
        let scenes = DeclaredScenes(try Self.source("App/FRUSExplorerApp.swift"), for: target.platform).scenes
        let ids = Set(scenes.compactMap(\.id))
        #expect(ids == waiting.union(filling), """
            \(target.platform): \(ids.symmetricDifference(waiting.union(filling)).sorted()) — leave the new window open \
            alone, quit, reopen the app, and compare. If it comes back with less, it needs `.waitsForBoot()`.
            """)
        for scene in scenes {
            let id = scene.id ?? ""
            guard let gate = scene.content.range(of: ".waitsForBoot()") else {
                #expect(!waiting.contains(id), "\(target.platform): \(id) looks once, before there is an index")
                continue
            }
            #expect(waiting.contains(id), "\(target.platform): \(id) waits and is not listed")
            // Inside the environment it reads, and inside the `.task` that starts the app. Outside that, a window that
            // came back alone would wait for a boot nothing had begun.
            let environment = try #require(scene.content.range(of: ".environment(appState)"))
            let start = try #require(scene.content.range(of: "bootSearchInfrastructureOnce()"))
            #expect(gate.upperBound <= environment.lowerBound && environment.upperBound <= start.lowerBound,
                    "\(target.platform): \(id)'s gate is outside what it needs")
        }
    }

    /// Row L176. The two loaded as they appeared, and gave up where there was no store yet. A launch reopens its stores
    /// once its work is over, which made them load again, so after a second or two they filled. But that work is the whole
    /// library's indexing after an update, and all that while a window that came back said that the app had found no
    /// references, or that no one is tagged in these years. Seen in a build of the Mac app over the whole library.
    @Test("Person and Cross-Reference Analytics load as soon as there is a store, not once the launch's work is over")
    func analyticsLoadOnceThereIsAStore() throws {
        for (file, store) in [("Analytics/CrossReferenceAnalyticsView.swift", "crossReferenceStore"),
                              ("Analytics/PersonAnalyticsView.swift", "personMentionStore")] {
            let code = String(decoding: CodingStandardsAuditTests.LexedSource(try Self.source(file)).masked, as: UTF8.self)
            #expect(code.contains(".task(id: appState.\(store) == nil) {"), "\(file) looks once, before there is a store")
            // The page's own load, and no other: the views it draws key theirs on what they draw.
            #expect(!code.contains(".task {"), "\(file) has a load that runs once, as it appears")
        }
    }

    // MARK: The launch's work

    @Test("The launch's work after the boot is no window's own, and begins with the reader's edits")
    func theLaunchsWorkIsNoWindowsOwn() throws {
        let app = try Self.source("App/FRUSExplorerApp.swift")
        let work = ["modificationStamper.start(observing:", "BundledCloudVectors.prepareCore()",
                    "BundledKeynessBaseline.prepare()", "BundledSemanticVectors.prepare()",
                    "appState.semanticShardStore =", "appState.semanticModelStore =",
                    "appState.semanticQuerySearcher ="]
        let finish = try Self.body(of: "private func finishLaunch() async {", in: app)
        var last = finish.startIndex
        for step in work {
            let range = try #require(finish.range(of: step), "finishLaunch() no longer has \(step)")
            #expect(range.lowerBound >= last, "\(step) moved: the observer of edits comes first, the searcher last")
            last = range.lowerBound
        }
        for platform in [CompilationBranches.Platform.iOS, .macOS] {
            for scene in DeclaredScenes(app, for: platform).scenes {
                for step in work {
                    #expect(!scene.content.contains(step),
                            "\(platform): \(step) hangs on \(scene.id ?? "a window"), and a launch may not bring it back")
                }
            }
        }

        // Every window's start begins it, once, and before the boot it waits for.
        let start = try Self.body(of: "private func bootSearchInfrastructureOnce() async {", in: app)
        let once = try #require(start.range(of: "if appState.launchWork == nil {"))
        let begun = try #require(start.range(of: "await finishLaunch()"))
        #expect(once.upperBound <= begun.lowerBound)
        #expect(start[begun.upperBound...].contains("await Self.bootSearchInfrastructureOnce("),
                "a window must still await the boot itself")
    }

    /// Without the wait this ranking returns at once, as it has no index, and the order is the other way round.
    @Test("A ranking asked for while the app is starting waits for the launch's work")
    @MainActor
    func aRankingWaitsForTheLaunchsWork() async {
        let appState = AppState()
        var order: [String] = []
        appState.launchWork = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            order.append("the launch's work")
        }
        _ = await RelatedDocumentsEngine.rank(
            anchor: DocumentKey(volumeId: "frus1961-63v05", documentId: "d10"), anchorYear: 1961,
            weights: .default, scopeVolumeIds: nil, limit: 5, appState: appState)
        order.append("the ranking")
        #expect(order == ["the launch's work", "the ranking"])
    }

    #if canImport(UIKit)
    // MARK: The gate

    /// Counts the times a gated view was put on screen.
    @MainActor
    private final class Appearances {
        var count = 0
    }

    @Test("A gated view is not made until the app has started with an index, and is made then", arguments: [false, true])
    @MainActor
    func theGateHoldsItsContentBack(indexWouldNotOpen: Bool) async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "The test host has no window scene to host the view in")
        let appState = AppState()
        let seen = Appearances()
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        window.rootViewController = UIHostingController(
            rootView: Color.clear.onAppear { seen.count += 1 }.waitsForBoot().environment(appState))
        window.isHidden = false
        window.layoutIfNeeded()
        try await Task.sleep(for: .milliseconds(400))
        #expect(seen.count == 0, "the view was made before the app had started")

        // What the boot sets last. It is given nothing to transfer, and settings of its own.
        let name = "WindowBootTests-\(UUID().uuidString)"
        let volumes = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        let settings = try #require(UserDefaults(suiteName: name))
        defer {
            try? FileManager.default.removeItem(at: volumes)
            settings.removePersistentDomain(forName: name)
        }
        if indexWouldNotOpen {
            appState.searchIndexFailure = SearchIndexFailure(
                file: SearchIndexFile(databaseURL: volumes.appendingPathComponent("frus.db"), volumesDirectory: volumes),
                start: { _ in })
        }
        appState.downloadManager = DownloadManager(volumesDirectory: volumes,
                                                   downloadTask: { _ in throw URLError(.notConnectedToInternet) },
                                                   onStateChanged: { _ in }, preferences: settings)
        #expect(appState.isBootComplete)
        if indexWouldNotOpen {
            // L173: this launch ended with no index, and the view would look for one, once, and find none.
            try await Task.sleep(for: .milliseconds(400))
            #expect(seen.count == 0, "the view was made with no index to find")
            appState.searchIndexFailure = nil
        }
        let deadline = ContinuousClock.now + .seconds(10)
        while seen.count == 0, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(50)) }
        #expect(seen.count == 1, "the view was not made, once, when the app had started")
    }
    #endif

    // MARK: The meaning vectors, asked for by two at once

    /// The load runs again keeping what was loaded, since other suites read the vectors meanwhile (#2320). So a caller
    /// that went on too soon would find vectors as well, the held ones, and each answers instead whether a load has
    /// finished since the test asked for one.
    @MainActor
    @Test("The launch and a map's window that ask for the meaning vectors at once both wait for them")
    func whoeverAsksDuringTheLoadWaitsForIt() async throws {
        await BundledSemanticVectors.prepare()
        try #require(BundledSemanticVectors.isAvailable, "the bundled vectors did not load")
        await BundledSemanticVectors.reloadForTesting()
        let before = BundledSemanticVectors.loadsFinishedForTesting
        // All four are queued on the main actor before this test first waits, so the last three ask while the first
        // one's load is under way.
        let callers = (0..<4).map { _ in
            Task { @MainActor in
                await BundledSemanticVectors.prepare()
                return BundledSemanticVectors.loadsFinishedForTesting > before
            }
        }
        var waited: [Bool] = []
        for caller in callers { waited.append(await caller.value) }
        #expect(waited == [true, true, true, true],
                "a caller that asked while the vectors loaded went on before the load finished: \(waited)")
    }
}

// MARK: - IndexFolder

/// A folder laid out as the app's own is, with a real index in it, of one volume or more, for a test to damage.
///
/// Beside the index stand files that are not its own, under names that a deletion by pattern would take.
private struct IndexFolder: Sendable {

    /// The volume always in the folder and in its index.
    static let volumeId = "frus1961-63v98"

    /// Where everything is.
    let url: URL
    /// The index's file, as the launch describes it, with settings of the test's own.
    let file: SearchIndexFile

    /// The volume's file, or another's.
    func volume(_ volumeId: String = volumeId) -> URL { file.volumesDirectory.appendingPathComponent("\(volumeId).xml") }
    /// The index's write-ahead log.
    var log: URL { SearchIndexFile.files(at: file.databaseURL)[1] }
    /// Whether an index that was set aside is still in the folder.
    var holdsOneSetAside: Bool {
        SearchIndexFile.files(at: file.setAsideURL).contains { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// Makes the folder, fills its index and closes it, so that every row is in the database's one file.
    ///
    /// - Parameters:
    ///   - others: The volumes to put there beside ``volumeId``.
    ///   - note: The words of the reader's note.
    init(with others: [String] = [], note: String = "A quixotic proposal.") async throws {
        let name = "frus-index-\(UUID().uuidString)"
        url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        file = SearchIndexFile(databaseURL: url.appendingPathComponent("frus.db"),
                               volumesDirectory: url.appendingPathComponent("volumes"),
                               defaults: try #require(UserDefaults(suiteName: name)))
        try FileManager.default.createDirectory(at: file.volumesDirectory, withIntermediateDirectories: true)
        for neighbour in Self.beside { try Data(neighbour.utf8).write(to: url.appendingPathComponent(neighbour)) }
        for volumeId in [Self.volumeId] + others { try write(volumeId) }
        try await Self.fill(file, with: [Self.volumeId] + others, note: note)
        // The last connection to close writes the log into the database, and the system's SQLite leaves it there, empty.
        let deadline = ContinuousClock.now + .seconds(10)
        while try logBytes() > 0, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        try #require(try logBytes() == 0, "a connection to the index is still open")
    }

    private static let beside = ["default.store", "default.store-wal", "frus.db.backup", "frus-other.db"]

    /// Writes a volume's file, as a download does.
    func write(_ volumeId: String) throws {
        try Data("""
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
              <publicationStmt><date>1990</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
                <div type="document" xml:id="d1" n="1"><head>1. Telegram</head><p>Ordinary prose.</p></div>
              </div></body></text>
            </TEI>
            """.utf8).write(to: volume(volumeId))
    }

    /// Opens the index, indexes the volumes, with a note of the reader's on the first and the name of a tag, and lets go of
    /// both connections.
    private static func fill(_ file: SearchIndexFile, with volumeIds: [String], note: String) async throws {
        let index = try await file.open()
        for id in volumeIds { try await index.pipeline.indexVolume(id) }
        try await index.pipeline.updateNoteText(volumeId: volumeId, documentId: "d1", bodyText: note)
        try await index.pipeline.replaceUserTagNames([(id: "t1", name: "Escalation")])
        try #require(try index.pipeline.allIndexedVolumeIds() == Set(volumeIds))
    }

    /// The size of the index's log, or 0 where there is none.
    private func logBytes() throws -> Int {
        guard FileManager.default.fileExists(atPath: log.path) else { return 0 }
        return try #require(try FileManager.default.attributesOfItem(atPath: log.path)[.size] as? Int)
    }

    /// The bytes of the files that are not the index's, by name: one that has gone is missing.
    func neighbours() -> [String: Data] {
        var found: [String: Data] = [:]
        for path in Self.beside + ["volumes/\(Self.volumeId).xml"] {
            found[path] = try? Data(contentsOf: url.appendingPathComponent(path))
        }
        return found
    }

    /// A copy of the index that is damaged inside, where it still opens: the first page of one of its tables.
    func damagedInside(at table: String) throws -> SearchIndexFile {
        let copy = SearchIndexFile(databaseURL: url.appendingPathComponent("damaged-inside.db"),
                                   volumesDirectory: file.volumesDirectory, defaults: file.defaults)
        try DamagedIndexFile.make(from: file.databaseURL, at: copy.databaseURL, ruining: table)
        return copy
    }

    /// Damages the index so that it will not open.
    func damage(_ damage: SearchIndexFileTests.Damage) throws {
        let handle = try FileHandle(forWritingTo: file.databaseURL)
        defer { try? handle.close() }
        switch damage {
        case .brokenHeader:
            try handle.write(contentsOf: Data(repeating: 0xA5, count: 4_096))
        case .cutShort:
            try handle.truncate(atOffset: try handle.seekToEnd() / 2)
        case .anotherKindOfFile:
            try handle.truncate(atOffset: 0)
            try handle.write(contentsOf: Data(String(repeating: "Not an index. ", count: 1_000).utf8))
        }
    }

    /// Lets files be made, renamed and deleted in the folder, or not.
    func letWriting(_ allowed: Bool) throws {
        try FileManager.default.setAttributes([.posixPermissions: allowed ? 0o755 : 0o555], ofItemAtPath: url.path)
    }

    /// Deletes the folder and the settings.
    func remove() {
        try? FileManager.default.removeItem(at: url)
        file.defaults.removePersistentDomain(forName: url.lastPathComponent)
    }
}

// MARK: - SearchIndexFileTests

/// The search index's file, opened again or replaced where the launch could not open it (L173; the owner's answer 799).
///
/// ## What went wrong
/// A launch whose index would not open went on without one, and nothing in the app could put it right. Browse told the
/// reader to reinstall the app, which on an iPhone or iPad deletes every volume they had downloaded.
///
/// ## What these drive
/// A real index of one volume, damaged on disk, and the file as the launch and Rebuild From Scratch open it. A full disk
/// is the one thing stood in for: filling a real one would fail every other test in the process.
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
@Suite("A search index that would not open: its file")
struct SearchIndexFileTests {

    /// Ways an index is damaged so that it will not open. A ruined page in its middle is not one: that index opens.
    enum Damage: String, CaseIterable, CustomTestStringConvertible {
        case brokenHeader = "its first page overwritten"
        case cutShort = "cut short"
        case anotherKindOfFile = "another kind of file in its place"

        var testDescription: String { rawValue }
    }

    @Test("A damaged index gives way to a new one, and no file beside it is touched", arguments: Damage.allCases)
    func aDamagedIndexIsReplaced(_ damage: Damage) async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        let beside = folder.neighbours()
        try folder.damage(damage)
        await #expect(throws: (any Error).self, "precondition: the launch can't open it") { try await folder.file.open() }

        let index = try await folder.file.openAgainOrReplace()
        #expect(index.isReplacement)
        #expect(try index.pipeline.allIndexedVolumeIds().isEmpty, "a new index has no volumes yet")
        try await index.pipeline.indexVolume(IndexFolder.volumeId)
        #expect(try index.pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId])
        #expect(folder.neighbours() == beside, "Rebuild From Scratch took a file that isn't the index's")
        #expect(!folder.holdsOneSetAside, "the damaged index is still on the device, with the room it takes")
    }

    /// iOS may start the app while the device is locked, when the file can't be read though nothing is wrong with it.
    @Test("An index that opens the second time is kept, with every volume in it")
    func anIndexThatOpensTheSecondTimeIsKept() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        let path = folder.file.databaseURL.path
        func number() throws -> Int {
            try #require(try FileManager.default.attributesOfItem(atPath: path)[.systemFileNumber] as? Int)
        }
        let before = try number()
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: path)
        await #expect(throws: (any Error).self, "precondition: the launch can't open it") { try await folder.file.open() }
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: path)

        let index = try await folder.file.openAgainOrReplace()
        #expect(!index.isReplacement)
        #expect(try index.pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId])
        #expect(try number() == before, "the index was replaced, though it opened")
    }

    @Test("An index that another connection is holding is left alone")
    func aHeldIndexIsLeftAlone() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        var holder: OpaquePointer?
        defer { sqlite3_close(holder) }
        let opened = sqlite3_open(folder.file.databaseURL.path, &holder)
        try #require(opened == SQLITE_OK)
        let held = sqlite3_exec(holder, "PRAGMA locking_mode=EXCLUSIVE; BEGIN IMMEDIATE; CREATE TABLE held (a)", nil, nil, nil)
        try #require(held == SQLITE_OK)

        let stopped = await #expect(throws: FTS5Error.self) { try await folder.file.openAgainOrReplace() }
        if case .sqliteError(let code, _)? = stopped {
            #expect(code & 0xFF == SQLITE_BUSY)
        } else {
            Issue.record("the index was stopped by something else: \(String(describing: stopped))")
        }
        #expect(!folder.holdsOneSetAside)
        sqlite3_exec(holder, "ROLLBACK", nil, nil, nil)
        sqlite3_close(holder)
        holder = nil
        #expect(try await folder.file.open().pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId])
    }

    /// What passes is not damage, and a file that may be whole is not replaced for it. SQLite's extended codes count as
    /// the plain ones they belong to.
    @Test("A lock, no memory and no room are not damage, and anything else may be", arguments: [
        (SQLITE_BUSY, false), (SQLITE_BUSY | (2 << 8), false), (SQLITE_LOCKED, false), (SQLITE_NOMEM, false),
        (SQLITE_FULL, false), (SQLITE_CORRUPT, true), (SQLITE_CORRUPT | (1 << 8), true), (SQLITE_NOTADB, true),
        (SQLITE_CANTOPEN, true), (SQLITE_IOERR, true),
    ])
    func whatPassesIsNotDamage(_ code: Int32, _ mayBeDamage: Bool) {
        #expect(SearchIndexFile.mayBeDamage(FTS5Error.sqliteError(code: code, message: "")) == mayBeDamage)
        #expect(SearchIndexFile.mayBeDamage(IndexingError.sqliteError(code: code, message: "")) == mayBeDamage)
    }

    @Test("Where no new index can be made, the old one is back as it was, and its log with it")
    func whereNoneCanBeMadeTheOldOneIsBack() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        try folder.damage(.cutShort)
        let old = try Data(contentsOf: folder.file.databaseURL), log = Data("What was in the log.".utf8)

        var openings = 0
        let stopped = await #expect(throws: FTS5Error.self) {
            try await folder.file.openAgainOrReplace { file in
                openings += 1
                if openings == 1 {
                    defer { try? log.write(to: folder.log) }
                    return try await file.open()
                }
                #expect(!FileManager.default.fileExists(atPath: file.databaseURL.path),
                        "the new index is made over the old one, which is then lost if it fails")
                // What a disk that fills leaves of a new file.
                try Data("Half of a new index".utf8).write(to: file.databaseURL)
                throw FTS5Error.sqliteError(code: SQLITE_FULL, message: "database or disk is full")
            }
        }
        #expect(openings == 2)
        if case .sqliteError(let code, _)? = stopped { #expect(code == SQLITE_FULL) }
        #expect(try Data(contentsOf: folder.file.databaseURL) == old, "the app says that nothing was deleted")
        #expect(try Data(contentsOf: folder.log) == log)
        #expect(!folder.holdsOneSetAside)
    }

    @Test("An index the app was stopped with set aside is deleted at the next launch")
    func oneLeftSetAsideIsDeleted() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        for file in SearchIndexFile.files(at: folder.file.setAsideURL) { try Data("Damaged.".utf8).write(to: file) }
        let index = try await folder.file.open()
        #expect(!folder.holdsOneSetAside)
        #expect(try index.pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId])
    }

    /// Row L199 (#2410): a search that asked the pipeline stood still for as long as it was grouping the index's people.
    @Test("The app's search service reads beside the pipeline, and the launch makes no other")
    func itsSearchesReadBesideThePipeline() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        let service = try await folder.file.open().searchService(people: nil)
        #expect(service.readsBesideThePipeline)
        #expect(try await service.search(parameters: SearchParameters(keywords: "quixotic"), limit: 5).map(\.documentId) == ["d1"])

        // Read from the source, since no test runs the launch: the app's files, and the kit's, which could make one too. The walk
        // is written out here, since this file is on the list (#1604) of those with a walk of the app's folder alone.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var makers: [String] = []
        var launchTakesTheIndexsOwn = false
        for tree in ["FRUSExplorer", "FRUSCoreKit"] {
            let files = try FileManager.default.subpathsOfDirectory(atPath: root.appendingPathComponent(tree).path)
            for file in files where file.hasSuffix(".swift") {
                let code = try String(contentsOf: root.appendingPathComponent("\(tree)/\(file)"), encoding: .utf8)
                    .components(separatedBy: "\n")
                    .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
                if code.contains(where: { $0.contains(/(^|[^A-Za-z])SearchService\(/) }) { makers.append("\(tree)/\(file)") }
                if file == "App/FRUSExplorerApp.swift" {
                    launchTakesTheIndexsOwn = code.contains { $0.contains("appState.searchService = index.searchService(people:") }
                }
            }
        }
        #expect(makers == ["FRUSExplorer/Search/IndexingPipeline+App.swift"],
                "a search service made elsewhere has no reader unless it's given one: \(makers)")
        #expect(launchTakesTheIndexsOwn, "the launch gives the app a search service that isn't the opened index's own")
    }

    /// What asks for it: a whole index on a full disk. The reader removes volumes to make room, and the index then opens,
    /// by Rebuild From Scratch in the same session or at the next launch, and is kept.
    @Test("A volume removed while there was no index is out of it as soon as it opens, and no other is",
          arguments: [false, true])
    func aRemovedVolumeIsOutOfTheIndex(afterARelaunch: Bool) async throws {
        let removed = "frus1961-63v96", cameBack = "frus1961-63v97"
        let folder = try await IndexFolder(with: [removed, cameBack])
        defer { folder.remove() }
        let before = try await folder.file.open().pipeline.indexedVolumeFiles()
        try #require(before.count == 3)
        for volumeId in [removed, cameBack] {
            try FileManager.default.removeItem(at: folder.volume(volumeId))
            await folder.file.noteRemoval(of: volumeId)
        }
        try folder.write(cameBack)

        let index = afterARelaunch ? try await folder.file.open() : try await folder.file.openAgainOrReplace()
        #expect(!index.isReplacement)
        #expect(try index.pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId, cameBack])
        #expect(try index.pipeline.indexedVolumeFiles() == before.filter { $0.volumeId != removed })
        #expect(try await index.store.searchCount(query: FTS5Query(keywords: ["prose"])) == 2,
                "Search goes on listing a removed volume's documents")

        // Once is enough: the list is empty, so a volume that is indexed again and whose file is only out of reach stays.
        try folder.write(removed)
        try await index.pipeline.indexVolume(removed)
        try FileManager.default.removeItem(at: folder.volume(removed))
        #expect(try await folder.file.open().pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId, removed, cameBack])
    }

    @Test("A removed volume whose rows can't be taken out yet is taken out when they can")
    func aRemovalThatFailsIsTriedAgain() async throws {
        let removed = "frus1961-63v96"
        let folder = try await IndexFolder(with: [removed])
        defer { folder.remove() }
        try FileManager.default.removeItem(at: folder.volume(removed))
        await folder.file.noteRemoval(of: removed)
        _ = try await folder.damagedInside(at: "document_cache").open()
        #expect(try await folder.file.open().pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId])
    }
}

// MARK: - SearchIndexRecoveryTests

/// Rebuild From Scratch where the launch could not open the search index (L173; the owner's answer 799).
///
/// ## What went wrong
/// The button was off on iPhone and iPad in the one state it is the way out of. On the Mac it asked its question and
/// then did nothing. The app had no way to tell that state from a launch that hadn't finished: each was a missing
/// pipeline.
///
/// ## What these drive
/// The app's state over a real folder, with the failure recorded as the launch records it. The launch's own steps are
/// stood in for, since they start the app's services: `SearchIndexFailurePagesTests` reads those from the source.
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
@Suite("A search index that would not open: Rebuild From Scratch")
@MainActor
struct SearchIndexRecoveryTests {

    /// What the launch's steps were given, and whether the app still said then that its index would not open.
    @MainActor
    private final class Starts {
        var replacements: [Bool] = []
        var failureStood: [Bool] = []
    }

    /// An app whose launch could not open the index in `folder`.
    private func appWithNoIndex(over folder: IndexFolder) -> (appState: AppState, starts: Starts) {
        let appState = AppState()
        let starts = Starts()
        appState.searchIndexFailure = SearchIndexFailure(file: folder.file) { [weak appState] index in
            starts.replacements.append(index.isReplacement)
            starts.failureStood.append(appState?.searchIndexFailure != nil)
            appState?.indexingPipeline = index.pipeline
        }
        return (appState, starts)
    }

    @Test("A damaged index gives way to a new one, which the rebuild fills from the volumes on the device, if any",
          arguments: [true, false])
    func aDamagedIndexIsRebuilt(withVolumes: Bool) async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        if !withVolumes { try FileManager.default.removeItem(at: folder.volume()) }
        try folder.damage(.cutShort)
        let (appState, starts) = appWithNoIndex(over: folder)
        #expect(appState.canRebuildSearchIndex, "the button is off in the one state it is the way out of")

        let index = await appState.searchIndexToRebuild()
        guard case .ready(let pipeline) = index else {
            Issue.record("Rebuild From Scratch had nothing to rebuild: \(index)")
            return
        }
        #expect(starts.replacements == [true], "the launch's steps ran \(starts.replacements.count) times")
        #expect(starts.failureStood == [true], "a window that looks once was let look before the index was there")
        #expect(appState.searchIndexFailure == nil, "the pages go on saying that the index would not open")
        // Cut short, a rebuild is finished at the next launch and not started over.
        #expect(!pipeline.needsDateReindex && !pipeline.needsFTSRebuildReindex)

        #expect(await appState.rebuildSearchIndex(pipeline: pipeline), "the wipe failed")
        #expect(appState.indexedVolumeIds == (withVolumes ? [IndexFolder.volumeId] : []))
    }

    @Test("An index that opens this time is kept and the app starts with it, and the next press rebuilds it")
    func anIndexThatOpensThisTimeIsKept() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        let (appState, starts) = appWithNoIndex(over: folder)

        let index = await appState.searchIndexToRebuild()
        guard case .kept = index else {
            Issue.record("the index opened, and Rebuild From Scratch came to \(index)")
            return
        }
        #expect(starts.replacements == [false])
        #expect(appState.searchIndexFailure == nil)
        let pipeline = try #require(appState.indexingPipeline)
        #expect(try pipeline.allIndexedVolumeIds() == [IndexFolder.volumeId])
        guard case .ready(let next) = await appState.searchIndexToRebuild() else {
            Issue.record("the button works no longer")
            return
        }
        #expect(next === pipeline && starts.replacements == [false])
    }

    @Test("Where no new index can be made nothing is deleted, the pages go on saying what is wrong, and a later press works")
    func whereNoneCanBeMadeNothingIsDeleted() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        try folder.damage(.brokenHeader)
        let old = try Data(contentsOf: folder.file.databaseURL)
        let (appState, starts) = appWithNoIndex(over: folder)
        try folder.letWriting(false)
        defer { try? folder.letWriting(true) }

        let index = await appState.searchIndexToRebuild()
        guard case .notMade = index else {
            Issue.record("no index could be made, and Rebuild From Scratch came to \(index)")
            return
        }
        #expect(try Data(contentsOf: folder.file.databaseURL) == old)
        #expect(starts.replacements.isEmpty && appState.indexingPipeline == nil)
        #expect(appState.searchIndexFailure != nil && appState.canRebuildSearchIndex)

        try folder.letWriting(true)
        guard case .ready = await appState.searchIndexToRebuild() else {
            Issue.record("the reader made room, and the button still made no index")
            return
        }
        #expect(starts.replacements == [true])
    }

    /// On a full disk the reader makes room first, and then presses the button.
    @Test("A volume is removed in Volumes & Storage though there is no index, and the index that opens next is without it")
    func aVolumeIsRemovedWithNoIndex() async throws {
        let removed = "frus1961-63v96"
        let folder = try await IndexFolder(with: [removed])
        defer { folder.remove() }
        let file = folder.file
        let (appState, _) = appWithNoIndex(over: folder)
        // As the launch makes it: `SearchIndexFailurePagesTests` reads the hook in the launch itself.
        appState.downloadManager = DownloadManager(
            volumesDirectory: file.volumesDirectory, concurrencyLimit: 1, downloadTask: { _ in throw CancellationError() },
            onStateChanged: { _ in }, onVolumeDeleted: { await file.noteRemoval(of: $0) }, preferences: file.defaults)

        let container = try ModelContainer.makeTestContainer()
        defer { withExtendedLifetime(container) {} }
        await appState.downloadedVolumes.removeVolumes([removed], in: appState, context: container.mainContext) {}
        #expect(!FileManager.default.fileExists(atPath: folder.volume(removed).path), "Remove does nothing with no index")
        #expect(FileManager.default.fileExists(atPath: folder.volume().path))
        // The download manager reports a deletion in a task of its own.
        let deadline = ContinuousClock.now + .seconds(10)
        while file.defaults.dictionaryRepresentation().values.allSatisfy({ $0 as? [String] != [removed] }),
              ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }

        guard case .kept = await appState.searchIndexToRebuild() else {
            Issue.record("the index is whole, and Rebuild From Scratch didn't keep it")
            return
        }
        #expect(try appState.indexingPipeline?.allIndexedVolumeIds() == [IndexFolder.volumeId])
    }

    /// The hubs then say how many volumes could not be indexed, and never that nothing was deleted.
    @Test("A rebuild over an index that can be neither emptied nor written over says that it failed, and a later one works")
    func aRebuildThatCantBeDoneSaysSo() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        let file = try folder.damagedInside(at: "document_cache")
        let pipeline = try await file.open().pipeline
        let appState = AppState()
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.databaseURL.path)
        #expect(!(await appState.rebuildSearchIndex(pipeline: pipeline)))
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.databaseURL.path)
        #expect(await appState.rebuildSearchIndex(pipeline: pipeline))
        #expect(appState.indexedVolumeIds == [IndexFolder.volumeId])
    }

    @Test("While the app is still starting there is nothing to rebuild, and the button is off")
    func aStartingAppHasNothingToRebuild() async {
        let appState = AppState()
        #expect(!appState.canRebuildSearchIndex)
        let index = await appState.searchIndexToRebuild()
        guard case .starting = index else {
            Issue.record("a launch that hasn't finished was taken for one that failed: \(index)")
            return
        }
    }

    /// The read-only stores open their file at their first read, so over a damaged one they would stand in the app as if
    /// there were an index, and a page would list nothing in place of saying what is wrong.
    @Test("No store is opened over an index that would not open")
    func noStoreStandsOverADamagedIndex() async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        try folder.damage(.brokenHeader)
        let (appState, _) = appWithNoIndex(over: folder)
        appState.databaseURL = folder.file.databaseURL
        appState.refreshReadOnlyStores()
        #expect(appState.crossReferenceStore == nil && appState.personMentionStore == nil)
        appState.searchIndexFailure = nil
        appState.refreshReadOnlyStores()
        #expect(appState.crossReferenceStore != nil, "control: a store does open over it")
    }
}

// MARK: - SearchIndexResetTests

/// Reset This Device and Erase Everything leave nothing of the reader's in the search index, whatever is wrong with it
/// (L173).
///
/// ## What went wrong
/// The index holds the words of the reader's notes and summaries. A reset could not empty one that was damaged inside, and
/// passed over one that would not open at the launch. It went on to the end either way, and the words stayed on the device.
/// So they did, with the room they took, in an index that it had emptied: what is deleted stays in the file until the file
/// is written again without it.
///
/// ## What these drive
/// `ResetService.resetSearchIndex(appState:erasing:)`, which both go through, over a real index. The rest of a reset writes
/// the settings of the app these tests run in, so its order is read from the source.
///
/// Version history:
///   1.0 — 2026-12-22 (L173): initial implementation
///   1.1 — 2026-12-22 (L173, the owner's answer 830): an index that nothing is wrong with, and its size
///   1.2 — 2026-12-29 (row L198, issue 2357): what a reset answers, and four ways an open index keeps what it held
@Suite("A reset over a search index, damaged or sound, open or not")
@MainActor
struct SearchIndexResetTests {

    /// How the index is when the reader resets the app.
    enum State: String, CaseIterable, CustomTestStringConvertible {
        case sound = "open, and nothing is wrong with it"
        case damagedInside = "open, and damaged inside"
        case damaged = "not open, and damaged"
        case whole = "not open, though nothing is wrong with its file"

        /// Whether the launch opened it.
        var isOpen: Bool { self == .sound || self == .damagedInside }

        var testDescription: String { rawValue }
    }

    /// Why an index that would not open can't be emptied now either.
    enum Obstacle: String, CaseIterable, CustomTestStringConvertible {
        case held = "it still can't be opened"
        case notEmptied = "it opens, and can't be emptied"

        var testDescription: String { rawValue }
    }

    /// What was done, in order.
    @MainActor
    private final class Steps {
        var taken: [String] = []
    }

    /// Erase Everything deletes the reader's records too, and Reset This Device leaves them. The app's work with an index
    /// that opens late copies the tags' names into it, so it may start only when those records have gone.
    @Test("The index is emptied and its file shrunk, and the app's work with it starts last",
          arguments: State.allCases, [true, false])
    func theIndexIsEmptied(_ state: State, everything: Bool) async throws {
        let folder = try await IndexFolder(note: String(repeating: "A quixotic proposal. ", count: 20_000))
        defer { folder.remove() }
        let container = try ModelContainer.makeTestContainer()
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        context.insert(UserTag(name: "Escalation"))
        try context.save()

        /// What is on the disk of the index at `file`, and of one set aside.
        func onDisk(_ file: SearchIndexFile) -> [Data] {
            (SearchIndexFile.files(at: file.databaseURL) + SearchIndexFile.files(at: file.setAsideURL))
                .compactMap { try? Data(contentsOf: $0) }
        }
        // As the text index has the word.
        let word = Data("quixot".utf8)
        let before = onDisk(folder.file), size = before.map(\.count).reduce(0, +)
        try #require(before.contains { $0.range(of: word) != nil })

        let appState = AppState(), steps = Steps()
        var file = folder.file
        switch state {
        case .sound, .damagedInside:
            if state == .damagedInside { file = try folder.damagedInside(at: "document_cache") }
            appState.databaseURL = file.databaseURL
            appState.indexingPipeline = try await file.open().pipeline
        case .damaged, .whole:
            if state == .damaged { try folder.damage(.brokenHeader) }
            appState.searchIndexFailure = SearchIndexFailure(file: file) { index in
                let isShrunk = onDisk(folder.file).allSatisfy { $0.range(of: word) == nil }
                steps.taken.append(isShrunk ? "started" : "started, with the note's words in the file")
                let tags = (try? ModelContext(container).fetch(FetchDescriptor<UserTag>())) ?? []
                try? await index.pipeline.replaceUserTagNames(tags.map { (id: $0.id.uuidString, name: $0.name) })
                appState.indexingPipeline = index.pipeline
            }
        }

        let isCleared = try await ResetService.resetSearchIndex(appState: appState) { index in
            steps.taken.append(index == nil ? "erased, with no index" : "erased")
            guard everything else { return }
            try await index?.clearDocumentRevisions()
            try context.delete(model: UserTag.self)
        }

        #expect(isCleared, "the reader is told that the index wasn't cleared, and it was")
        #expect(steps.taken == (state.isOpen ? ["erased"] : ["erased", "started"]))
        // An index that opens late has its stores made with it.
        #expect(appState.readOnlyStoresGeneration == (state.isOpen ? 1 : 0))
        #expect(appState.searchIndexFailure == nil && appState.indexedVolumeIds.isEmpty)
        #expect(try appState.indexingPipeline?.allIndexedVolumeIds() == [])
        #expect(try DamagedIndexFile.rows("SELECT document_id FROM document_cache", in: file.databaseURL) == [])
        // Reset This Device leaves the reader's tags in the app, and its work with the index writes their names again.
        #expect(try DamagedIndexFile.rows("SELECT name FROM user_tags", in: file.databaseURL)
                == (everything || state.isOpen ? [] : ["Escalation"]))
        // It keeps which documents an update changed, but where they were in a file that couldn't be opened.
        #expect(try DamagedIndexFile.rows("SELECT document_id FROM document_revisions", in: file.databaseURL)
                == (everything || state == .damaged ? [] : ["d1"]))
        let after = onDisk(file)
        #expect(after.allSatisfy { $0.range(of: word) == nil }, "the note's word is still on the device")
        let shrunk = after.map(\.count).reduce(0, +)
        #expect(shrunk < size - 200_000, "the index took up \(size) bytes, and takes up \(shrunk)")
    }

    @Test("Where that can't be done the index's files are deleted, and no other, and the next launch makes a new one",
          arguments: Obstacle.allCases)
    func theFilesAreDeleted(_ obstacle: Obstacle) async throws {
        let folder = try await IndexFolder()
        defer { folder.remove() }
        let beside = folder.neighbours()
        var holder: OpaquePointer?
        defer { sqlite3_close(holder) }
        switch obstacle {
        case .held:
            let opened = sqlite3_open(folder.file.databaseURL.path, &holder)
            try #require(opened == SQLITE_OK)
            let held = sqlite3_exec(holder, "PRAGMA locking_mode=EXCLUSIVE; BEGIN IMMEDIATE; CREATE TABLE held (a)", nil, nil, nil)
            try #require(held == SQLITE_OK)
        case .notEmptied:
            try DamagedIndexFile.rows("""
                CREATE TRIGGER stop BEFORE DELETE ON document_cache BEGIN SELECT RAISE(ABORT, 'Stopped.'); END
                """, in: folder.file.databaseURL)
        }

        let appState = AppState(), steps = Steps()
        appState.searchIndexFailure = SearchIndexFailure(file: folder.file) { _ in steps.taken.append("started") }
        let isCleared = await ResetService.resetSearchIndex(appState: appState) { index in
            steps.taken.append(index == nil ? "erased, with no index" : "erased")
        }
        #expect(isCleared, "the index has gone with its files, and the reader is told that it hasn't")
        #expect(steps.taken == ["erased, with no index"])
        for part in SearchIndexFile.files(at: folder.file.databaseURL) {
            #expect(!FileManager.default.fileExists(atPath: part.path), "\(part.lastPathComponent) is still on the device")
        }
        #expect(!folder.holdsOneSetAside && folder.neighbours() == beside)
        #expect(appState.searchIndexFailure != nil, "the pages say that there is an index, and there is none")
        sqlite3_close(holder)
        holder = nil
        #expect(try await folder.file.open().pipeline.allIndexedVolumeIds().isEmpty)
    }

    /// What keeps a reset from clearing an index that's open.
    enum Hindrance: String, CaseIterable, CustomTestStringConvertible {
        case notEmptied = "its rows can't be deleted"
        case held = "something else is writing in it from the start"
        case notShrunk = "it's emptied, and something else then writes in it, so its file can't be written again"
        case read = "it's emptied, and something else is reading it, so its file keeps what it held"

        /// Whether the index is empty all the same.
        var isEmptied: Bool { self == .notShrunk || self == .read }

        var testDescription: String { rawValue }
    }

    /// Issue 2357. The reset went to its end over each of these, and the app went back to its welcome as if newly installed. A
    /// line in the log said that the words were still on the device, and nothing on the screen did.
    ///
    /// Each failure is a real one: SQLite refuses the delete, or gives up after five seconds behind another connection.
    @Test("Where an open index keeps what it held, the reset goes on to its end and says so", arguments: Hindrance.allCases)
    func whatStaysIsSaid(_ hindrance: Hindrance) async throws {
        let folder = try await IndexFolder(note: String(repeating: "A quixotic proposal. ", count: 20_000))
        defer { folder.remove() }
        let word = Data("quixot".utf8)
        @MainActor func isOnTheDevice() -> Bool {
            SearchIndexFile.files(at: folder.file.databaseURL).contains { (try? Data(contentsOf: $0))?.range(of: word) != nil }
        }
        try #require(isOnTheDevice())
        if hindrance == .notEmptied {
            try DamagedIndexFile.rows("""
                CREATE TRIGGER stop BEFORE DELETE ON document_cache BEGIN SELECT RAISE(ABORT, 'Stopped.'); END
                """, in: folder.file.databaseURL)
        }
        let appState = AppState()
        appState.databaseURL = folder.file.databaseURL
        appState.indexingPipeline = try await folder.file.open().pipeline

        var other: OpaquePointer?
        defer { sqlite3_close(other) }
        let opened = sqlite3_open(folder.file.databaseURL.path, &other)
        try #require(opened == SQLITE_OK)
        /// Has the other connection begin what stands in the reset's way.
        @MainActor func begin(_ statement: String) { #expect(sqlite3_exec(other, statement, nil, nil, nil) == SQLITE_OK) }
        if hindrance == .held { begin("BEGIN IMMEDIATE") }
        // A read holds back the words that are in the file when it begins, so it begins before they're deleted.
        if hindrance == .read { begin("BEGIN; SELECT COUNT(*) FROM document_cache") }

        var isErased = false
        let isCleared = await ResetService.resetSearchIndex(appState: appState) { _ in
            isErased = true
            if hindrance == .notShrunk { begin("BEGIN IMMEDIATE") }
        }
        #expect(!isCleared, "the reader isn't told, and the note's words are still on the device")
        #expect(isErased, "the reader's records stayed because the index did")
        #expect(isOnTheDevice(), "precondition: the words stayed")
        sqlite3_exec(other, "ROLLBACK", nil, nil, nil)
        #expect(try DamagedIndexFile.rows("SELECT document_id FROM document_cache", in: folder.file.databaseURL)
                == (hindrance.isEmptied ? [] : ["d1"]))

        // What the message says to do works: the same reset again, with nothing in its way.
        if hindrance == .notEmptied { try DamagedIndexFile.rows("DROP TRIGGER stop", in: folder.file.databaseURL) }
        let isClearedNow = await ResetService.resetSearchIndex(appState: appState) { _ in }
        #expect(isClearedNow && !isOnTheDevice(), "a second reset leaves the words there too")
    }
}

// MARK: - SearchIndexFailurePagesTests

/// Every page that reads the search index says so when it would not open (L173; the owner's answer 799).
///
/// ## What went wrong
/// With no index, the Mac's Search, Citation Lookup, People, Related Documents and Archival Neighbors said
/// "Preparing your index…" for good. Search on iPhone and iPad said "Search Unavailable", and Browse said that only
/// reinstalling the app would rebuild it. The analytics screens and Chronology said "Index at least one volume to
/// enable…", to a reader who had.
///
/// ## What these read
/// The source, since a page's branch for a missing service has nothing to drive without a launch that failed. The first
/// test finds the pages that wait instead of listing them, so a new one that waits for good fails it. What each page
/// shows was seen in the app over a damaged index (the plan of record, L173).
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
@Suite("A search index that would not open: the pages")
struct SearchIndexFailurePagesTests {

    private static let app = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("FRUSExplorer")

    /// A file under `FRUSExplorer/` with its comments dropped and its white space collapsed.
    private static func code(_ relative: String) throws -> String {
        let source = try String(contentsOf: app.appendingPathComponent(relative), encoding: .utf8)
        let lexed = CodingStandardsAuditTests.LexedSource(source)
        let bytes = Array(source.utf8)
        // The mask blanks the string literals too, which these tests read.
        var code = lexed.masked
        for literal in lexed.literals { code.replaceSubrange(literal.range, with: bytes[literal.range]) }
        return String(decoding: code, as: UTF8.self).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// `fragments` in the order they stand in `code`, each looked for after the last.
    private static func expectInOrder(_ fragments: [String], in code: Substring, _ what: String) {
        var from = code.startIndex
        for fragment in fragments {
            guard let found = code.range(of: fragment, range: from..<code.endIndex) else {
                Issue.record("\(what): \(fragment)")
                return
            }
            from = found.upperBound
        }
    }

    /// What marks a view that stands in for the index: the app's placeholder, the words it says, and the words four pages
    /// say of their own. Quoted, a mark is a string literal.
    private static let marks = ["BootPlaceholderView(", "\"Preparing your index…\"", "\"people.loading\"",
                                "\"corpus.section.needsIndex\"", "\"archival.library.loading\"",
                                "\"packet.empty.noIndex.title\""]

    /// The views that wait and never give way, by file, with how many and why.
    private static let waitForSomethingElse: [String: (count: Int, why: String)] = [
        "App/BootPlaceholderView.swift": (2, "the placeholder's own words, and the gate, which gives way as a whole"),
        "App/ContentView.swift": (1, "the app's first page waits for the launch, which ends without an index too"),
        "DocumentView/DocumentView.swift": (1, "a document is read from its volume's file, and waits for the launch alone"),
        "TripPacket/TripPacketSheet.swift": (1, "the packet's build ends without an index, and what it ends in gives way"),
        "Browser/CompilationView.swift": (1, "the section's lines are chosen in one place, read below"),
    ]

    /// The pages that must be among those found, so that a page which stops waiting, and says something else, fails too.
    private static let pages: Set<String> = [
        "Analytics/AnalyticsView.swift", "Analytics/ArchivalAnalyticsView.swift",
        "Analytics/CrossReferenceAnalyticsView.swift", "Analytics/PersonAnalyticsView.swift",
        "Analytics/WordCloud/WordCloudView.swift", "App/FRUSExplorerApp.swift", "App/MacCorpusBrowserWindow.swift",
        "App/MainTabView.swift", "App/SearchSheet.swift", "Browser/PersonIndexView.swift", "Chronology/ChronologyView.swift",
        "Citation/CitationLookupView.swift", "DocumentView/DocumentView.swift", "RelatedDocuments/RelatedDocumentsView.swift",
        "Semantic/Map/SemanticMapSpikeView.swift", "SourceExplorer/ArchivalNeighborsSheet.swift",
        "TripPacket/ArchiveVisitEditorView.swift", "TripPacket/TripPacketSheet.swift",
    ]

    @Test("Every view that waits for the index gives way to what is wrong with it")
    func everyWaitingViewGivesWay() throws {
        var givingWay: Set<String> = []
        var waiting: [String: Int] = [:]
        let files = try #require(FileManager.default.enumerator(at: Self.app, includingPropertiesForKeys: nil))
        for case let url as URL in files where url.pathExtension == "swift" {
            let source = try String(contentsOf: url, encoding: .utf8)
            guard Self.marks.contains(where: source.contains) else { continue }
            let path = String(url.standardizedFileURL.path.dropFirst(Self.app.standardizedFileURL.path.count + 1))
            for view in Self.views(in: source) {
                if view.contains(".givesWayToIndexFailure(in:") { givingWay.insert(path) } else { waiting[path, default: 0] += 1 }
            }
        }
        #expect(waiting == Self.waitForSomethingElse.mapValues(\.count), """
            A view that waits for the search index goes on waiting when it would not open. Put \
            `.givesWayToIndexFailure(in: appState)` on it, or list it with what it waits for.
            """)
        #expect(Self.pages.subtracting(givingWay).isEmpty,
                "says nothing of an index that would not open: \(Self.pages.subtracting(givingWay).sorted())")
    }

    /// The text of each marked view in `source`, from its mark to the end of its branch. A mark in a comment is not one.
    private static func views(in source: String) -> [String] {
        let bytes = Data(source.utf8)
        let masked = CodingStandardsAuditTests.LexedSource(source).masked
        return marks.map { Data($0.utf8) }.flatMap { mark -> [String] in
            var views: [String] = []
            var from = bytes.startIndex
            while let found = bytes.range(of: mark, in: from..<bytes.endIndex) {
                from = found.upperBound
                // Comments are blank in the mask, and the quotes around a literal are not.
                guard masked[found.lowerBound] == mark[0] else { continue }
                views.append(String(decoding: bytes[found.lowerBound..<endOfBranch(from: found.lowerBound, in: masked)],
                                    as: UTF8.self))
            }
            return views
        }
    }

    /// Where the branch that holds `start` ends: at the brace that closes it, or at the next `case` of its `switch`. A brace
    /// that a modifier follows closes a stack around the view, and what is on the stack is on the view too.
    private static func endOfBranch(from start: Int, in masked: [UInt8]) -> Int {
        var depth = 0
        for index in start..<masked.count {
            switch masked[index] {
            case UInt8(ascii: "{"):
                depth += 1
            case UInt8(ascii: "}") where depth == 0:
                let next = masked[(index + 1)...].first { $0 != UInt8(ascii: " ") && $0 != UInt8(ascii: "\n") }
                guard next == UInt8(ascii: ".") else { return index }
            case UInt8(ascii: "}"):
                depth -= 1
            case UInt8(ascii: "\n") where depth == 0:
                let next = masked[(index + 1)...].drop { $0 == UInt8(ascii: " ") }
                if next.starts(with: Array("case ".utf8)) { return index }
            default:
                break
            }
        }
        return masked.count
    }

    @Test("The scan reads to the end of a view's branch and no further, and no comment")
    func theScanReadsABranch() {
        let sample = """
            // BootPlaceholderView() in a comment
            if a { BootPlaceholderView(detail: "}").frame(height: 1) } else { b.givesWayToIndexFailure(in: c) }
            switch d {
            case .one: BootPlaceholderView()
            case .two: e.givesWayToIndexFailure(in: c)
            }
            if f { VStack { BootPlaceholderView() }
                .padding(1).givesWayToIndexFailure(in: c) }
            Text(String(localized: "k", defaultValue: "Preparing your index…")).givesWayToIndexFailure(in: c)
            """
        let views = Self.views(in: sample)
        #expect(views.count == 4)
        #expect(views.map { $0.contains(".givesWayToIndexFailure(in:") } == [false, false, true, true], "\(views)")
    }

    @Test("Where a line of its own says how the index is, it tells a launch from an index that would not open")
    func theLinesOfTheirOwn() throws {
        let section = try Self.code("Browser/CompilationView.swift")
        #expect(section.contains("""
            } else if appState.searchIndexFailure != nil { (SearchIndexFailureCopy.title, "exclamationmark.triangle", \
            SearchIndexFailureCopy.detail) } else { (String(localized: "boot.preparingIndex", \
            defaultValue: "Preparing your index…"), "hourglass", nil) }
            """), "Browse's section page")
        let health = try Self.code("Settings/IndexHealthView.swift")
        #expect(health.contains("""
            private var status: HealthStatus { if appState.searchIndexFailure != nil { return .wouldNotOpen }
            """), "Index Health says that the index is up to date, on the page the message sends the reader to")
        let browser = try Self.code("App/MacCorpusBrowserWindow.swift")
        #expect(browser.contains("let failed = appState.searchIndexFailure != nil"))
        #expect(browser.contains("Text(failed ? SearchIndexFailureCopy.title : isInterrupted"), "the Corpus Browser's banner")
        #expect(browser.contains("Text(failed ? SearchIndexFailureCopy.detail : isInterrupted"), "the Corpus Browser's banner")
        // People waits for its store, and reads it once there is one.
        let people = try Self.code("Browser/PersonIndexView.swift")
        #expect(people.contains("guard let store = appState.personMentionStore else { return }"))
        #expect(people.contains(".task(id: appState.personMentionStore == nil) { await loadPeople() }"))
    }

    @Test("The message is the one the owner approved, as a title with a text under it and as one text")
    func theMessage() {
        #expect(SearchIndexFailureCopy.message == """
            The app couldn’t open its search index. Quit the app and open it again. If this message comes back, the index \
            is damaged. Choose Rebuild From Scratch in Settings → Volumes & Storage to build a new one from the volumes \
            on this device. Your notes, tags, and highlights aren’t affected.
            """)
        #expect(BrowserIndexingError.pipelineUnavailable.errorDescription == SearchIndexFailureCopy.message)
    }

    @Test("Rebuild From Scratch opens or replaces the index first, and says so where that leaves nothing to rebuild",
          arguments: ["Settings/VolumesStorageHubView.swift", "Settings/MacVolumesStorageHub.swift"])
    func theHubsAskForTheIndexFirst(_ hub: String) throws {
        let code = try Self.code(hub)
        #expect(code.contains(".disabled(actionsBusy || !appState.canRebuildSearchIndex || hasNothingToRebuild)"),
                "the button is off with no index")
        #expect(code.contains("notRebuilt = nil Task { await rebuildIndex() }"), "the last try's line stays during this one")
        #expect(code.contains(".onDisappear { notRebuilt = nil }"), "the line is there when the page is opened again")
        #expect(code.contains("notRebuilt?.statusRow"), "the reader confirmed Delete & Rebuild, and is told nothing")
        let function = try #require(code.range(of: "private func rebuildIndex() async {"))
        let body = try #require(WindowTargetingTests.balancedBlock(in: code, from: function.lowerBound))
        Self.expectInOrder([
            "let index = await appState.searchIndexToRebuild()",
            """
            guard case .ready(let pipeline) = index else { notRebuilt = index settingsBatch = nil await loadReport() return }
            """,
            "await appState.rebuildSearchIndex(pipeline: pipeline)",
        ], in: body, "\(hub) rebuilds without asking for the index first")
    }

    @Test("Each line under the button is the one for what asking came to")
    func theLinesUnderTheButton() throws {
        let code = try Self.code("Settings/SettingsComponents.swift")
        let rows = try #require(code.range(of: "extension SearchIndexToRebuild {"))
        let body = try #require(WindowTargetingTests.balancedBlock(in: code, from: rows.lowerBound))
        Self.expectInOrder([
            "case .notMade:", "\"settings.hub.rebuild.notMade\"", "\"settings.hub.rebuild.notMade.detail\"", "state: .error",
            "case .kept:", "\"settings.hub.rebuild.kept\"", "\"settings.hub.rebuild.kept.detail\"",
            "case .ready, .starting: EmptyView()",
        ], in: body, "a line under Rebuild From Scratch says what did not happen")
    }

    @Test("The launch records an index that would not open, and an index that opens later starts what the launch would have")
    func theLaunchRecordsTheFailure() throws {
        let code = try Self.code("App/FRUSExplorerApp.swift")
        let declaration = try #require(code.range(of: "private static func bootDownloadManager("), "bootDownloadManager moved")
        let boot = try #require(WindowTargetingTests.balancedBlock(in: code, from: declaration.upperBound))
        Self.expectInOrder([
            "do { let index = try await indexFile.open() await startWithIndex(index) } catch {",
            "appState.searchIndexFailure = SearchIndexFailure(file: indexFile) { index in",
        ], in: boot, "the launch goes on without an index and says nothing of it")
        let failure = try #require(boot.range(of: "appState.searchIndexFailure = SearchIndexFailure(file: indexFile)"))
        let late = try #require(WindowTargetingTests.balancedBlock(in: code, from: failure.upperBound))
        Self.expectInOrder([
            "await appState.summarizationService?.useIndex(index.pipeline)", "appState.keepingCurrent.indexesDownloads = true",
            "await startWithIndex(index)", "syncTagsIntoIndex() }",
        ], in: late, "an index that opens later starts less than the launch would have with it")
        // The tasks the launch's steps start open the stores again, which they may only once the failure is gone: it goes
        // as soon as this returns, so nothing here may wait after those steps.
        #expect(late.components(separatedBy: "await ").count == 3, "the late start waits after the launch's steps: \(late)")
        // A download's pass and a removal ask for the index as they happen, since the launch may have had none.
        #expect(boot.contains("guard let pipeline = await appState.indexingPipeline else { return }"))
        let deletion = try #require(boot.range(of: "onVolumeDeleted: {"))
        Self.expectInOrder([
            "let pipeline = await appState.indexingPipeline", "try? await pipeline?.removeVolume(volumeId)",
            "if pipeline == nil { indexFile.noteRemoval(of: volumeId) }",
        ], in: boot[deletion.upperBound...], "a volume removed with no index stays in the index that opens next")
    }

    /// What `SearchIndexResetTests` can't run: a reset writes the settings of the app that hosts it.
    @Test("Both resets empty the index after the volumes have gone, and Erase Everything deletes its records in between")
    func theResetsEmptyTheIndex() throws {
        let service = try Self.code("Settings/ResetService.swift")
        let declaration = try #require(service.range(of: "static func resetLocalData("))
        let reset = try #require(WindowTargetingTests.balancedBlock(in: service, from: declaration.upperBound))
        Self.expectInOrder([
            "await appState.downloadManager?.cancelAll()", "try? FileManager.default.removeItem(at: file)",
            "await appState.semanticShardStore?.removeAllShards()",
            "try await resetSearchIndex(appState: appState) { index in appState.hasCompletedOnboarding = false",
            "try await erase(index) }",
        ], in: reset, "a reset does its steps in another order")

        let settings = try Self.code("Settings/SettingsView.swift")
        let call = try #require(settings.range(of: "ResetService.resetLocalData(appState: appState)"))
        let everything = try #require(WindowTargetingTests.balancedBlock(in: settings, from: call.upperBound))
        Self.expectInOrder(["index?.clearDocumentRevisions()", "for modelType in ResetInventory.erased {",
                            "try modelContext.delete(model: modelType)"],
                           in: everything, "Erase Everything deletes its records when the index has started again")
        #expect(try Self.code("Settings/DataRecoveryView.swift")
            .contains("await ResetService.resetLocalData(appState: appState) { _ in }"))
    }
}

// MARK: - TabBadgeTests

/// #657, first step: the Settings tab's unindexed-volumes badge is absent at zero, not empty.
///
/// A source assertion because there is nothing else to assert against — `Tab` builds no inspectable
/// value, and the badge's effect is a `UILabel` inside UIKit's tab-item layout. What is checkable is
/// that the zero branch is `nil`, and that is the whole of the change.
///
/// Version history:
///   1.0 — Session 2026-08-09: #657 first step
@Suite("Tab badges")
struct TabBadgeTests {

    private static func source(_ relative: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/\(relative)")
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("The zero case is no badge, not an empty one")
    func zeroMeansNoBadge() throws {
        let source = try Self.source("App/MainTabView.swift")
        let badge = try #require(
            source.split(separator: "\n").first(where: { $0.contains(".badge(") }),
            "MainTabView no longer carries a badge at all")

        #expect(badge.contains(": nil)"), """
            The zero case must pass `nil`. An empty string is still a badge — it materialises a \
            label in the tab item's layout, which is the stack #657's crash log names. \
            Found: \(badge.trimmingCharacters(in: .whitespaces))
            """)
        #expect(!badge.contains(": \"\")"), """
            The empty-string badge is back (#657). It reads as harmless and is not: `""` and `nil` \
            are different badges to UIKit, which is the entire point of the change.
            """)
        #expect(badge.contains("Text("), """
            The badge must be spelled `Text?`. `Tab` conforms to `TabContent`, not `View`, and \
            `TabContent.badge` has no optional-String overload — a `String?` here does not compile, \
            which is how this gets reverted to `""` by someone fixing a build error.
            """)
    }
}
