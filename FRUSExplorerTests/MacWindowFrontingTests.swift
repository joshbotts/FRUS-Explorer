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

/// Opening a macOS singleton window must also raise it (#749).
///
/// ## The invariant
/// `openWindow(id:)` reliably *creates* a closed singleton window, but does not always re-raise one
/// that is already open behind another — a gap the codebase measured and documented on
/// `bringMacWindowToFront(id:)` long before this issue. Every launcher therefore had to call the two
/// in sequence, by hand, at every site.
///
/// That is a rule, and rules get forgotten: the 2026-08 navigation audit found **11 of 56 sites**
/// unpaired, including seven of the nine main-window toolbar launchers, while the menu-bar
/// equivalents of those same actions all paired correctly. Two Analytics-menu items fronted and the
/// three beside them did not.
///
/// The consequence was worse than a dead button, because several tool windows retarget their content
/// from shared state as soon as a producer writes it, visible or not:
///
/// - the Word Cloud toolbar item seeds `.corpus` scope and the window's `onChange` consumes it, so a
///   buried cloud configured on a volume or collection was silently reset — the researcher's scope
///   gone, the window never surfacing to say so;
/// - `CrossReferenceGraphWindowView` bound `AppState.currentGraphEntry` live, so a buried graph switched to a
///   different document and only revealed it whenever the user next brought that window forward. The window that
///   belongs to no document went on doing it until L125, which removed the slot.
///
/// ## Why the fix is a single call rather than a lint rule
/// `OpenWindowAction.fronting(id:)` does both. There is no longer a second step to omit — the defect
/// is unrepresentable rather than merely discouraged. This suite exists to keep it that way: a bare
/// `openWindow(id:)` anywhere in app code fails the build.
///
/// Version history:
///   1.0 — Session 2026-08-08: #749
///   1.1 — L125: the volume graph, the NARA look-up and the Window menu's two commands open the window that
///          belongs to no document by its value (#2211), where the three tests below held them to the group's
///          id; `WindowSceneNameTests` (#2214) and `MacSharedWindowTests` (#2211, #2234, #2232) added
@Suite("macOS window fronting")
struct MacWindowFrontingTests {

    private static var appSourceRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
    }

    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: appSourceRoot.appendingPathComponent(relative), encoding: .utf8)
    }

    /// Every `.swift` file under `FRUSExplorer/`, with its repo-relative path.
    private static func allSources() throws -> [(path: String, source: String)] {
        let root = appSourceRoot
        guard let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else {
            Issue.record("could not enumerate \(root.path)")
            return []
        }
        var result: [(String, String)] = []
        for case let url as URL in walker where url.pathExtension == "swift" {
            let relative = url.path.replacingOccurrences(of: root.path + "/", with: "")
            result.append((relative, try String(contentsOf: url, encoding: .utf8)))
        }
        return result.sorted { $0.0 < $1.0 }
    }

    /// Code lines only — comments describe the old API constantly and must not trip the guard.
    private static func codeLines(_ source: String) -> [(line: Int, text: String)] {
        source.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .map { (line: $0.offset + 1, text: $0.element.trimmingCharacters(in: .whitespaces)) }
            .filter { !$0.text.hasPrefix("//") && !$0.text.hasPrefix("///") && !$0.text.hasPrefix("*") }
    }

    // MARK: - The invariant

    /// Code lines that open a window without raising it.
    ///
    /// Extracted so it can be exercised against a literal fixture below. Inlined in the assertion,
    /// a mutation of the needle made the whole invariant pass vacuously — measured, not imagined:
    /// changing the match string to one that occurs nowhere left this suite green while every
    /// launcher was free to skip the raise again.
    ///
    /// `self(id: id)` inside `fronting(id:)` is the one legitimate raw invocation, and it is not
    /// spelled `openWindow(id:` — so it needs no exemption.
    static func bareOpenWindowSites(in source: String) -> [(line: Int, text: String)] {
        codeLines(source).filter { $0.text.contains("openWindow(id:") }
    }

    @Test("The bare-call matcher detects one, and does not flag the fronting helper")
    func matcherIsNotVacuous() {
        let offending = """
            Button {
                openWindow(id: "frus.search")
            } label: { Text("Search") }
            """
        #expect(Self.bareOpenWindowSites(in: offending).count == 1,
                "the matcher must detect a bare openWindow(id:), or the invariant passes vacuously")

        let correct = """
            Button {
                openWindow.fronting(id: "frus.search")
            } label: { Text("Search") }
            """
        #expect(Self.bareOpenWindowSites(in: correct).isEmpty,
                "openWindow.fronting(id:) is the correct call and must not be flagged")

        let commented = """
            // Producers open the window directly (openWindow(id: "frus.search")) alongside…
            /// Set immediately before openWindow(id: "frus.corpusBrowser") on macOS —
            """
        #expect(Self.bareOpenWindowSites(in: commented).isEmpty,
                "prose about the old API is everywhere in this codebase and must not fail the build")
    }

    @Test("Every launcher in the app uses the fronting helper")
    func everySiteConverted() throws {
        // The companion half of the vacuity guard: the matcher finding nothing is only meaningful
        // if there is a substantial population of converted sites to have found. 56 were converted
        // in #749; asserting a floor rather than the exact number keeps this from failing every
        // time a legitimate new window is added.
        var frontingSites = 0
        for (_, source) in try Self.allSources() {
            frontingSites += Self.codeLines(source).filter { $0.text.contains("openWindow.fronting(id:") }.count
        }
        #expect(frontingSites >= 50, """
            Only \(frontingSites) call sites use openWindow.fronting(id:). #749 converted 56. \
            A sharp drop means the launchers were removed or the helper was renamed — either way \
            the "no bare calls" invariant above is no longer proving anything.
            """)
    }

    @Test("No app code calls openWindow(id:) without fronting")
    func noBareOpenWindowByID() throws {
        var offenders: [String] = []
        for (path, source) in try Self.allSources() {
            for entry in Self.bareOpenWindowSites(in: source) {
                offenders.append("\(path):\(entry.line)  \(entry.text)")
            }
        }
        #expect(offenders.isEmpty, """
            These call openWindow(id:) directly, which leaves an already-open window buried (#749):
            \(offenders.joined(separator: "\n"))
            Use openWindow.fronting(id:) — it opens AND raises. The audit found 11 sites that had \
            split the pair; several silently retargeted a buried window's content (a Word Cloud's \
            scope, a Cross-Reference Graph's document) without ever surfacing it.
            """)
    }

    @Test("The helper actually opens and fronts — it is not a rename of one of them")
    func helperDoesBoth() throws {
        // Without this, `fronting(id:)` could be a thin alias for `openWindow(id:)` and the
        // invariant above would pass while every window stayed buried — a rename that reads as a fix.
        let source = try Self.source("App/MainWindowView.swift")
        let start = try #require(source.range(of: "func fronting(id: String)"))
        let body = String(source[start.lowerBound...].prefix(220))
        #expect(body.contains("self(id: id)"), "fronting(id:) must actually open the window")
        #expect(body.contains("bringMacWindowToFront(id: id)"), "fronting(id:) must actually raise it")
    }

    @Test("Fronting is applied to the same id that was opened")
    func helperUsesOneID() throws {
        // A pair that opened one window and raised another would be invisible in review and is
        // exactly the kind of copy-paste slip that hand-pairing invited.
        let source = try Self.source("App/MainWindowView.swift")
        let start = try #require(source.range(of: "func fronting(id: String)"))
        let body = String(source[start.lowerBound...].prefix(220))
        #expect(!body.contains("bringMacWindowToFront(id: \""),
                "fronting(id:) must raise the id it was given, never a literal")
    }

    // MARK: - The sites the audit named

    @Test("The ten main-window toolbar launchers all front")
    func toolbarLaunchersFront() throws {
        // Named individually because the invariant above also passes if a launcher is deleted.
        // `frus.archivalAnalytics` (#795) and `frus.history` (#652) were both added in 2026-08;
        // each had existed as a window with no toolbar door for months, which is the failure this
        // roster exists to make loud. `frus.archiveVisits` joined with Archive Visits Phase 3.
        let source = try Self.source("App/MainWindowView.swift")
        for windowId in ["frus.search", "frus.corpusBrowser", "frus.analytics",
                         "frus.archivalAnalytics", "frus.chronology", "frus.wordcloud",
                         "frus.research", "frus.collections", "frus.history",
                         "frus.archiveVisits"] {
            #expect(source.contains("openWindow.fronting(id: \"\(windowId)\")"),
                    "the main-window toolbar launcher for \(windowId) must front it (#749 / M-12)")
        }
    }

    @Test("Document graph openings are keyed by document, and no graph window follows a shared slot")
    func graphContextMenusOpenByValue() throws {
        // **M-13's concern is dissolved, not relaxed, and the difference matters.** That finding
        // was: these menus retarget `AppState.currentGraphEntry`, which the window bound LIVE, so a
        // buried graph silently became a different document's graph. #749's remedy was to make the
        // retarget VISIBLE (open-and-raise) — the best available fix while one window read one
        // global.
        //
        // M-2 took the global off a document's path: a document opening is `openWindow(value:)`
        // with a `GraphWindowRequest`, so a second document opens a SECOND WINDOW. Asserting
        // `fronting(id:)` here would now be asserting the absence of the fix. This test then said
        // that nothing retargets, and one window still did: the one that belongs to no document went
        // on falling back to the global, which every Graph button wrote, so a volume's graph left
        // open turned into a document's (L125). The last check holds that window to its own state.
        for relative in ["App/MacCorpusBrowserWindow.swift", "Research/ResearchView.swift"] {
            let source = try Self.source(relative)
            #expect(source.contains("openWindow(value: GraphWindowRequest(entry:"),
                    "\(relative) must open a document's graph BY VALUE — an id-based open would reuse one window and retarget it, which is #749 / M-13 all over again")
        }

        // A volume graph has no document to key on, so it opens the one window that belongs to none,
        // by that window's value. This expected `fronting(id:)` until L125, for want of a value to
        // open by: each press then made another window, behind the first (#2211).
        let browser = try Self.source("App/MacCorpusBrowserWindow.swift")
        #expect(browser.contains("openWindow(value: GraphWindowRequest.noDocument)"),
                "the VOLUME graph hand-off must open the window that belongs to no document, by its value")

        // What a graph window reads from the app: its services, and the volume handed to it. One that
        // showed whatever another window's button last wrote would need one more name here.
        let window = try Self.source("CrossReference/CrossReferenceGraphWindowView.swift")
        let code = String(decoding: CodingStandardsAuditTests.LexedSource(window).masked, as: UTF8.self)
        let read = Set(code.matches(of: /\bappState\.(\w+)/).map { String($0.output.1) })
        #expect(read == ["manifestStore", "downloadManager", "crossReferenceStore", "indexingPipeline",
                         "readOnlyStoresGeneration", "pendingVolumeGraph"],
                "a graph window must draw its own request, or the document picked in it, and no shared slot")
    }

    @Test("Source Explorer openings are keyed by document, and the NARA route opens the shared window")
    func sourceExplorerOpensByValue() throws {
        // M-2's second half (W-2b), the graph's rule verbatim: a document's Sources opens BY
        // VALUE, so a second document's note is a second WINDOW rather than a retarget of the
        // first. The rail used to bump `sourceNoteFocusID` and front the singleton — the global
        // signal IS the cross-wiring M-2 names, so its absence here is the fix.
        let rail = try Self.source("DocumentView/ResearchRailView.swift")
        #expect(rail.contains("openWindow(value: SourceExplorerRequest("),
                "the rail must open a document's Sources BY VALUE — an id-based open would reuse one window and retarget it")

        // The NARA hand-off's payload rides `pendingNARALookup`, not a document request, and the
        // tri-mode window that belongs to no document is the one that consumes it. It is opened by
        // its value, the graph's volume hand-off rule: this expected `fronting(id:)` until L125,
        // which left a second look-up's window behind the first (#2211).
        let reader = try Self.source("App/MacDocumentView.swift")
        #expect(reader.contains("openWindow(value: SourceExplorerRequest.noDocument)"),
                "the NARA lookup must open the window that belongs to no document, by its value")
    }

    @Test("Both value-based conversions keep a cold Window-menu door")
    func coldDoorsExist() throws {
        // A `WindowGroup(id:for:)` is not auto-listed on the Window menu the way a singleton
        // `Window` is. #920 promised "the explicit command below" for the graph and never wrote
        // it, so the cold door was silently gone from the menu — this pins the command group
        // that finally provides both doors, and fails on the commit that removes either. Each opens
        // one window by its value since L125 (#2211), where `fronting(id:)` made another each time.
        let app = try Self.source("App/FRUSExplorerApp.swift")
        let menu = try #require(app.range(of: "CommandGroup(before: .windowArrangement)"))
        let commands = String(app[menu.lowerBound...].prefix(700))
        for request in ["GraphWindowRequest", "SourceExplorerRequest"] {
            #expect(commands.contains("openWindow(value: \(request).noDocument)"),
                    "the Window menu must offer a cold door to \(request)'s window — a value-based group is not auto-listed")
        }
    }

    /// The one fronting call the literal tests cannot see (2026-08-27 audit, blind spot 1):
    /// `ProjectHomeView.openSurface` fronts a RUNTIME id. A future caller passing an
    /// unregistered id would fail silently — `bringMacWindowToFront` no-ops on no match and
    /// an unknown id opens nothing a test can observe.
    @Test("Every id ProjectHomeView's openSurface can front names a declared scene")
    func projectHomeMappedIdsAreDeclared() throws {
        let home = try Self.source("ProjectContext/ProjectHomeView.swift")
        // The ids are whatever the call sites pass: extract every openSurface("…") literal.
        var ids: [String] = []
        for line in home.components(separatedBy: .newlines) {
            guard let call = line.range(of: "openSurface(\"") else { continue }
            let tail = line[call.upperBound...]
            guard let close = tail.firstIndex(of: "\"") else { continue }
            ids.append(String(tail[..<close]))
        }
        #expect(ids.count >= 3, "the surface tiles pass at least collections/research/search")

        let app = try Self.source("App/FRUSExplorerApp.swift")
        for id in ids {
            #expect(app.contains("id: \"\(id)\""),
                    "ProjectHomeView fronts \"\(id)\", which no scene declares — the tap would silently do nothing on macOS. Register the scene or fix the id.")
        }
    }

    @Test("Complete History… and About front their windows")
    func lowSeveritySitesFront() throws {
        #expect(try Self.source("App/HistoryWindowView.swift")
            .contains("openWindow.fronting(id: \"frus.history\")"),
                "Complete History… must front the History window (#749 / L-34)")
        // Matches the CALL, not a closing paren. The About window still fronts; #824 gave it a
        // `value:` (`fronting(id:value:)`, MainWindowView.swift:569, a real fronting overload) and
        // this literal stopped matching a working call. That is the failure mode of asserting a
        // spelling instead of a behaviour, and it left v2 red rather than catching anything.
        #expect(try Self.source("App/FRUSExplorerApp.swift")
            .contains("openWindow.fronting(id: \"about\""),
                "About FRUS Explorer must front the About window (#749 / L-34)")
    }

    // MARK: - L-37: the shortcut has to run code

    @Test("⌘⇧B is a menu command, not a bare scene shortcut")
    func corpusBrowserShortcutRunsCode() throws {
        let source = try Self.source("App/FRUSExplorerApp.swift")

        // A shortcut declared on a Window scene runs no app code, so it can never front a buried
        // window. Assert it is gone from the scene by checking the scene declaration's own region.
        let sceneStart = try #require(source.range(of: #"Window("Corpus Browser", id: "frus.corpusBrowser")"#))
        let sceneRegion = String(source[sceneStart.lowerBound...].prefix(700))
        #expect(!sceneRegion.contains(#".keyboardShortcut("b", modifiers: [.command, .shift])"#), """
            ⌘⇧B is declared on the Corpus Browser Window scene again. A scene-level shortcut runs no \
            code (AppState.bindTool's doc comment relies on exactly that), so it cannot front an \
            open-but-buried browser — and it appears on no menu item (#749 / L-37).
            """)

        // And it must exist as a real command that fronts.
        // It lives in FIND, beside Search and Citation Lookup — all three answer "find me
        // something in the corpus". Not Window: macOS auto-generates an entry there for every
        // `Window` scene, so an item of ours beside it was a visible duplicate (#822).
        #expect(!source.contains("menu.research.corpusBrowser"),
                "stale key: the item no longer sits in the Research menu")
        #expect(!source.contains("menu.window.corpusBrowser"), """
            stale key: an item in the Window menu duplicates the entry macOS generates there for \
            the Corpus Browser `Window` scene.
            """)
        let menuStart = try #require(source.range(of: "menu.find.corpusBrowser"))
        let menuRegion = String(source[menuStart.lowerBound...].prefix(400))
        #expect(menuRegion.contains("openWindow.fronting(id: \"frus.corpusBrowser\")"),
                "the Corpus Browser menu command must front the window")
        #expect(menuRegion.contains(#".keyboardShortcut("b", modifiers: [.command, .shift])"#),
                "the Corpus Browser menu command must carry ⌘⇧B")
    }

    // MARK: - L-35: the Search window takes keyboard focus

    @Test("The Search window focuses its query field on open and on every re-summon")
    func searchWindowTakesFocus() throws {
        let source = try Self.source("App/SearchSheet.swift")
        #expect(source.contains("@FocusState private var queryFieldFocused"),
                "MacSearchWindowView needs focus state — it had none at all (#749 / L-35)")
        #expect(source.contains(".focused($queryFieldFocused)"),
                "the query field must be bound to that focus state")
        #expect(source.contains("appState.searchQueryFocusToken"), """
            the Search window must observe searchQueryFocusToken. Re-fronting a singleton window \
            runs no code inside it and never resets first responder, so without this ⌘S left the \
            caret whereever it was — typing a query drove the result-list selection.
            """)
    }

    @Test("Only the two type-a-query producers bump the focus token")
    func onlyDeliberateProducersStealFocus() throws {
        // Parameter hand-offs (Corpus Analytics → Search, a saved search, a facet drill-in) arrive
        // pre-filled and the user's next action is reading results. Stealing focus there would be
        // its own bug, so the token must NOT be bumped by every producer.
        var bumpSites: [String] = []
        for (path, source) in try Self.allSources() {
            for entry in Self.codeLines(source) where entry.text.contains("searchQueryFocusToken &+=") {
                bumpSites.append(path)
            }
        }
        #expect(Set(bumpSites) == ["App/FRUSExplorerApp.swift", "App/MainWindowView.swift"], """
            searchQueryFocusToken should be bumped only by ⌘S (Find menu) and the main-window \
            toolbar Search button — the two places the user is asking to type. Found: \
            \(bumpSites.sorted().joined(separator: ", ")).
            """)
    }

    // MARK: - L-36: the label matches what the action does

    @Test("The Research context item no longer promises the main window")
    func researchLabelIsHonest() throws {
        let source = try Self.source("Research/ResearchView.swift")
        // Code lines only: the replacement's own comment quotes the old label to explain why it
        // changed, and that explanation is worth keeping.
        let stillPromises = Self.codeLines(source).filter { $0.text.contains("Open in Main Window") }
        #expect(stillPromises.isEmpty, """
            The Research context item claims "Open in Main Window", but the macOS action routes \
            through the provenance chain — the window Research was launched from, else the \
            most-recently-key host, else a freshly minted standalone window. None is necessarily a \
            main window (#749 / L-36).
            """)
        #expect(source.contains("research.action.openDocument.v2"),
                "the replacement label must use a NEW key — defaultValue is the shipped string")
    }
}

// MARK: - DeclaredScenes

/// The `WindowGroup`s and `Window`s one platform declares, read from `FRUSExplorerApp.swift` (#2214).
///
/// A scene is a platform's when that platform's `body` reaches it: written there, or in a `some Scene` property named
/// there. The second half matters. The iPad's map and analytics groups are in properties declared outside every `#if`,
/// so the Mac compiles them too, but its `body` never names them, and its own `Window`s take the same ids.
struct DeclaredScenes {

    /// One scene declaration.
    struct Scene: Equatable, Sendable {
        /// `WindowGroup` or `Window`.
        let kind: String
        /// Its `id:`, as the source spells it, or `nil` when it has none.
        let id: String?
        /// The 1-based line it is declared on.
        let line: Int
        /// What its content closure says on this platform, comments and string literals blanked (L125).
        let content: String
    }

    /// The scenes, in the order `body` reaches them.
    let scenes: [Scene]

    /// The `WindowGroup`s.
    var groups: [Scene] { scenes.filter { $0.kind == "WindowGroup" } }
    /// The singleton `Window`s.
    var windows: [Scene] { scenes.filter { $0.kind == "Window" } }
    /// Every id declared, in order.
    var ids: [String] { scenes.compactMap(\.id) }

    /// Reads the scenes `platform` declares in `source`.
    init(_ source: String, for platform: CompilationBranches.Platform) {
        let lexed = CodingStandardsAuditTests.LexedSource(source)
        let branches = CompilationBranches(masked: lexed.masked, platform: platform)
        var code = lexed.masked
        for (line, range) in zip(branches.lines, branches.lineRanges)
        where line.isDirective || line.compiled == false {
            for offset in range { code[offset] = UInt8(ascii: " ") }
        }

        /// The identifiers in `range`, each with where it starts and ends.
        func words(in range: Range<Int>) -> [(text: String, range: Range<Int>)] {
            var found: [(String, Range<Int>)] = []
            var index = range.lowerBound
            while index < range.upperBound {
                guard Self.isName(code[index]) else { index += 1; continue }
                var end = index
                while end < range.upperBound, Self.isName(code[end]) { end += 1 }
                found.append((String(decoding: code[index..<end], as: UTF8.self), index..<end))
                index = end
            }
            return found
        }
        /// The first offset at or after `offset` that holds code.
        func next(from offset: Int) -> Int {
            var index = offset
            while index < code.count, Self.isBlank(code[index]) { index += 1 }
            return index
        }
        /// The offset of the bracket that closes the one at `open`.
        func closing(_ open: Int) -> Int? {
            var depth = 0
            for index in open..<code.count {
                if Self.opens.contains(code[index]) { depth += 1 }
                if Self.closes.contains(code[index]) {
                    depth -= 1
                    if depth == 0 { return index }
                }
            }
            return nil
        }
        /// The literal a top-level `id:` is given in the call whose `(` is at `open`.
        func id(ofCallAt open: Int) -> String? {
            guard let close = closing(open) else { return nil }
            var depth = 0
            for index in (open + 1)..<close {
                if Self.opens.contains(code[index]) { depth += 1 }
                if Self.closes.contains(code[index]) { depth -= 1 }
                guard depth == 0, code[index] == UInt8(ascii: ":"), index >= open + 3,
                      code[index - 2] == UInt8(ascii: "i"), code[index - 1] == UInt8(ascii: "d"),
                      !Self.isName(code[index - 3]) else { continue }
                return lexed.literals.first { $0.range.lowerBound > index && $0.range.lowerBound < close }?.sourceText
            }
            return nil
        }

        // Every `name: some Scene { … }`, by name: `body` and the properties it draws on.
        let all = words(in: 0..<code.count)
        var properties: [String: Range<Int>] = [:]
        for (index, word) in all.enumerated()
        where word.text == "Scene" && index >= 2 && all[index - 1].text == "some" {
            let open = next(from: word.range.upperBound)
            guard open < code.count, code[open] == UInt8(ascii: "{"), let close = closing(open) else { continue }
            properties[all[index - 2].text] = open..<close
        }

        var found: [Scene] = []
        var visited: Set<String> = ["body"]
        func read(_ region: Range<Int>) {
            for word in words(in: region) {
                let after = next(from: word.range.upperBound)
                if word.text == "WindowGroup" || word.text == "Window" {
                    guard after < code.count,
                          [UInt8(ascii: "("), UInt8(ascii: "{")].contains(code[after]) else { continue }
                    let line = 1 + code[..<word.range.lowerBound].count(where: { $0 == UInt8(ascii: "\n") })
                    let isCall = code[after] == UInt8(ascii: "(")
                    let open = isCall ? closing(after).map { next(from: $0 + 1) } ?? code.count : after
                    let end = open < code.count && code[open] == UInt8(ascii: "{") ? closing(open) : nil
                    found.append(Scene(kind: word.text,
                                       id: isCall ? id(ofCallAt: after) : nil,
                                       line: line,
                                       content: end.map { String(decoding: code[open...$0], as: UTF8.self) } ?? ""))
                } else if let property = properties[word.text], visited.insert(word.text).inserted {
                    read(property)
                }
            }
        }
        if let body = properties["body"] { read(body) }
        scenes = found
    }

    private static let opens: Set<UInt8> = [UInt8(ascii: "("), UInt8(ascii: "["), UInt8(ascii: "{")]
    private static let closes: Set<UInt8> = [UInt8(ascii: ")"), UInt8(ascii: "]"), UInt8(ascii: "}")]
    private static func isName(_ byte: UInt8) -> Bool {
        (0x30...0x39).contains(byte) || (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte) || byte == 0x5F
    }
    private static func isBlank(_ byte: UInt8) -> Bool { [0x20, 0x09, 0x0A, 0x0D].contains(byte) }
}

// MARK: - WindowSceneNameTests

/// Every window the app declares has a name of its own that lasts, and answers to it alone (#2214).
///
/// ## What went wrong
/// SwiftUI saves a window, and its size and place, under its scene's name, and gives it back to the scene of that name.
/// A `WindowGroup` with no `id:` is named by the full type of its content, where Swift prints a `private` type with
/// its address in memory. The main group's content held one of the app's own, so its name was new at every launch, and
/// the Mac's main window never came back where it was left. Every other unnamed group held one of SwiftUI's
/// (`.modelContainer`'s), which moves at a restart of the device: an iPad's Chronology window then came back as the
/// main window, on Browse.
///
/// ## What holds it
/// Both apps read one file, so one scan reads each platform's scenes from it (``DeclaredScenes``). The windows
/// themselves are the system's: what a relaunch brings back was seen in the Mac check copy and on an iPad simulator
/// (plan of record, L125).
///
/// Version history:
///   1.0 — L125 (#2214)
@Suite("Window scene names")
struct WindowSceneNameTests {

    /// The app's scene file.
    private static func app() throws -> String { try source("App/FRUSExplorerApp.swift") }

    /// Reads a file under `FRUSExplorer/`.
    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer").appendingPathComponent(relative), encoding: .utf8)
    }

    /// A platform, and the fewest scenes of each kind the scan must find on it to have read anything.
    struct Target: Sendable, CustomTestStringConvertible {
        let platform: CompilationBranches.Platform
        let groups: Int
        let windows: Int
        var testDescription: String { "\(platform)" }
    }

    /// The iPad declares its main window and twelve tool windows; the Mac its main window, eleven other groups and
    /// sixteen singletons.
    static let targets = [Target(platform: .iOS, groups: 13, windows: 0),
                          Target(platform: .macOS, groups: 12, windows: 16)]

    @Test("Every window group has an id, so a saved window comes back to it (#2214)", arguments: targets)
    func everyGroupHasAnID(_ target: Target) throws {
        let platform = target.platform
        let declared = DeclaredScenes(try Self.app(), for: platform)
        #expect(declared.groups.count >= target.groups && declared.windows.count >= target.windows,
                "\(platform): read \(declared.groups.count) groups and \(declared.windows.count) windows")
        let unnamed = declared.scenes.filter { $0.id == nil }.map { "FRUSExplorerApp.swift:\($0.line) \($0.kind)" }
        #expect(unnamed.isEmpty, """
            \(platform): these scenes have no `id:`, so SwiftUI names them by their content's type and a window saved \
            under one is lost when that name changes, at a relaunch or a restart (#2214): \(unnamed)
            """)
    }

    @Test("No two scenes of one platform share an id", arguments: targets)
    func idsAreDistinct(_ target: Target) throws {
        let ids = DeclaredScenes(try Self.app(), for: target.platform).ids
        let repeated = Dictionary(grouping: ids) { $0 }.filter { $0.value.count > 1 }.keys.sorted()
        #expect(repeated.isEmpty,
                "\(target.platform): \(repeated) — windows of two scenes would be saved under one name")
    }

    @Test("A window answers to its own scene's id and to no other", arguments: targets)
    func aWindowAnswersToItsOwnScene(_ target: Target) throws {
        let ids = DeclaredScenes(try Self.app(), for: target.platform).ids
        for mine in ids {
            for asked in ids {
                // A `Window`'s one window has the id for its name; a group's first has the suffix too.
                for name in [mine, mine + "-AppWindow-1"] {
                    #expect(SceneWindowName.isWindow(named: name, ofScene: asked) == (mine == asked),
                            "\(target.platform): a window named \(name) answers for \(asked)")
                }
            }
            #expect(!mine.contains("-"), "\(mine): a hyphen ends the id in a window's name, so none may hold one")
        }
    }

    /// The pair the old rule got wrong. Until L125 any name that began with the id answered, which was safe only while
    /// no id began another: the Research Guide's, had it been named `frus.researchGuide`, would have come forward for
    /// `frus.research`.
    @Test("An id that begins another does not answer for it")
    func anIdThatBeginsAnother() {
        #expect(!SceneWindowName.isWindow(named: "frus.researchGuide-AppWindow-1", ofScene: "frus.research"))
        #expect(!SceneWindowName.isWindow(named: "frus.researchGuide", ofScene: "frus.research"))
        #expect(SceneWindowName.isWindow(named: "frus.research", ofScene: "frus.research"))
        #expect(SceneWindowName.isWindow(named: "frus.sourceExplorer-AppWindow-3", ofScene: "frus.sourceExplorer"))
        #expect(!SceneWindowName.isWindow(named: "com_apple_SwiftUI_Settings_window", ofScene: "frus.search"))
    }

    @Test("The Mac raises a window by that rule")
    func theRaiseAsksTheRule() throws {
        let main = try Self.source("App/MainWindowView.swift")
        let start = try #require(main.range(of: "func bringMacWindowToFront(id: String) {"))
        let end = try #require(main.range(of: "\n}", range: start.upperBound..<main.endIndex))
        let body = main[start.upperBound..<end.lowerBound]
        #expect(body.contains("SceneWindowName.isWindow(named: name, ofScene: id)"),
                "bringMacWindowToFront(id:) must find its window by SceneWindowName")
        #expect(!body.contains("hasPrefix("), "a name that begins with the id is not that scene's window")
    }

    /// The rule went from "begins with" to the id itself, so an abbreviated id that used to find its window would find
    /// nothing now, and say nothing.
    @Test("Every id a Mac launcher names is a scene the Mac declares")
    func everyFrontedIdIsDeclared() throws {
        let declared = Set(DeclaredScenes(try Self.app(), for: .macOS).ids)
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("FRUSExplorer")
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        var calls = 0
        for case let url as URL in files where url.pathExtension == "swift" {
            let lexed = CodingStandardsAuditTests.LexedSource(try String(contentsOf: url, encoding: .utf8))
            for literal in lexed.literals
            where literal.callee?.hasSuffix("openWindow.fronting") == true
                || literal.callee == "bringMacWindowToFront" {
                calls += 1
                #expect(declared.contains(literal.sourceText),
                        "\(url.lastPathComponent):\(literal.line) raises \(literal.sourceText), which no scene is named")
            }
        }
        #expect(calls >= 50, "read only \(calls) launchers — the scan has stopped finding them")
    }

    // MARK: The scan, over a fixture

    /// Each shape the app file has used, and the two it must not be fooled by.
    private static let fixture = """
        struct Fixture: App {
            var body: some Scene {
                // WindowGroup(for: Prose.self) { } in a comment is not a scene.
                mainScene
                #if os(iOS)
                WindowGroup(for: One.self) { $one in Text(verbatim: "Window(id: \\"prose\\")") }
                mapScene
                #endif
                #if os(macOS)
                WindowGroup(String(localized: "key", defaultValue: "Two"),
                            id: "two", for: Two.self) { _ in EmptyView() }
                Window("Map", id: "map") { EmptyView() }
                Settings { EmptyView() }
                #endif
            }
            private var mainScene: some Scene { WindowGroup { EmptyView() } }
            private var mapScene: some Scene { WindowGroup(id: "map", for: Three.self) { _ in EmptyView() } }
        }
        """

    @Test("The scan finds an unnamed group, reads an id past a title, and follows each platform's body")
    func theScanReadsTheShapes() {
        let iOS = DeclaredScenes(Self.fixture, for: .iOS)
        #expect(iOS.scenes.map(\.kind) == ["WindowGroup", "WindowGroup", "WindowGroup"])
        #expect(iOS.scenes.map(\.id) == [nil, nil, "map"], "the main scene, One's, and the map's, in body's order")
        #expect(iOS.scenes.map(\.line) == [16, 6, 17])

        let mac = DeclaredScenes(Self.fixture, for: .macOS)
        #expect(mac.scenes.map(\.kind) == ["WindowGroup", "WindowGroup", "Window"])
        #expect(mac.scenes.map(\.id) == [nil, "two", "map"],
                "the Mac compiles the iPad's map scene and does not declare it")

        // Each scene's content is its own closure, past a title and an id, with the literals blanked.
        #expect(mac.scenes.map { $0.content.filter { !$0.isWhitespace } }
                == ["{EmptyView()}", "{_inEmptyView()}", "{EmptyView()}"])
        #expect(iOS.scenes[1].content.contains("Text(verbatim:") && !iOS.scenes[1].content.contains("prose"))
    }
}

// MARK: - MacSharedWindowTests

/// The Mac windows that belong to no document: one of each, told apart by its title, and the one a hand-off reaches.
///
/// ## What went wrong
/// - **#2211.** A second Look Up in NARA, or a second volume's graph, opened one more window, behind the first: the
///   group's id, given alone, makes a window with no value at each call, and the raise that follows takes the group's
///   first. The window is now one value, ``SourceExplorerRequest/noDocument`` or ``GraphWindowRequest/noDocument``, so
///   SwiftUI finds it.
/// - **#2234.** Source Explorer's windows set no title, so the Window menu listed each as *FRUS Explorer*.
/// - **#2232.** Opening a collection file made another main window, empty, in front of the collection.
/// - **#2267 (L135).** Every document's graph window was titled *Cross-References* alone, so the Window menu listed
///   two graphs alike; and File ▸ New listed *New New Project Window* and *New About FRUS Explorer Window*, since
///   macOS puts *New* and *Window* around each titled group's title.
/// - **#2268 (L135).** A collection file that couldn't be opened showed two alerts, one with no reason in front of
///   the one that gives it.
///
/// Mac code has no runtime tests (the unit target is iOS's), so the values are tested here and the views read as
/// source; what the windows do was seen in the Mac check copy (plan of record, L125 and L135).
///
/// Version history:
///   1.0 — L125 (#2211, #2234, #2232)
///   1.1 — L135 (#2267, #2268)
@Suite("Mac shared windows")
struct MacSharedWindowTests {

    /// Reads a file under `FRUSExplorer/`.
    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer").appendingPathComponent(relative), encoding: .utf8)
    }

    /// The code of `source` with comments and literals masked and every run of blanks one space, so a test reads a
    /// statement however it is wrapped.
    private static func code(_ source: String) -> String {
        String(decoding: CodingStandardsAuditTests.LexedSource(source).masked, as: UTF8.self)
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// A value as SwiftUI gives it back to a restored window.
    private func restored<V: Codable>(_ value: V) throws -> V {
        try JSONDecoder().decode(V.self, from: JSONEncoder().encode(value))
    }

    private static let note = SourceExplorerRequest(
        rawSourceNote: "Source: Department of State, Central Files, 861.00/2–2246: Telegram", documentYear: 1946,
        documentHeader: "The Chargé in the Soviet Union (Kennan) to the Secretary of State",
        documentDateline: "Moscow, February 22, 1946—9 p.m.", documentVolumeId: "frus1946v06", documentId: "d475")

    // MARK: #2211

    @Test("The window that belongs to no document is one value, before and after a relaunch")
    func noDocumentIsOneValue() throws {
        #expect(SourceExplorerRequest.noDocument == SourceExplorerRequest.noDocument)
        #expect(try restored(SourceExplorerRequest.noDocument) == .noDocument)
        #expect(SourceExplorerRequest.noDocument.document == nil)

        #expect(try restored(GraphWindowRequest.noDocument) == .noDocument)
        #expect(GraphWindowRequest.noDocument.document == nil)
    }

    @Test("A document's own window is another value, and names its document")
    func aDocumentsWindowNamesIt() throws {
        #expect(Self.note != .noDocument)
        let document = try #require(try restored(Self.note).document)
        #expect(document.volumeId == "frus1946v06" && document.documentId == "d475")

        let graph = GraphWindowRequest(entry: document)
        #expect(graph != .noDocument)
        #expect(graph.document == graph.entry)
    }

    @Test("Only the window that belongs to no document takes a look-up or a volume")
    func onlyTheSharedWindowTakesHandOffs() throws {
        let rule = "private var takesHandOffs: Bool { request == .noDocument }"
        let explorer = try Self.code(Self.source("App/SupportingViews.swift"))
        #expect(explorer.contains(rule))
        #expect(explorer.contains("guard takesHandOffs, pending != nil else { return }"),
                "a look-up that reaches an open window must be for the shared one")
        let task = try #require(explorer.range(of: ".task(id: request) { if let request, request.document != nil {"))
        let consume = try #require(explorer.range(of: "let consumedNARA = consumePendingNARALookup()"))
        #expect(explorer[task.upperBound..<consume.lowerBound].contains("guard takesHandOffs else { return }"),
                "and one waiting for a new window must be too")

        let graph = try Self.code(Self.source("CrossReference/CrossReferenceGraphWindowView.swift"))
        #expect(graph.contains(rule))
        #expect(graph.contains("guard takesHandOffs, let volumeId = appState.pendingVolumeGraph else { return }"))
        #expect(graph.contains("if let entry = request?.document ?? pickedDocument,"),
                "the shared window's value names no document, so `.entry` would draw a graph of nothing")
        #expect(graph.contains(
            "appState.pendingVolumeGraph = nil pickedDocument = nil stage = volumeGraphStage(volumeId)"),
                "a volume handed over must replace the document picked in the window, or its graph never shows")
    }

    // MARK: #2234

    @Test("A document's Source Explorer window names the document as its own window is titled")
    @MainActor
    func theSubtitleIsTheDocumentsTitle() throws {
        let volume = try #require(ManifestStore().entry(forVolumeId: "frus1946v06"),
                                  "the bundled manifest has no frus1946v06")
        let document = try #require(Self.note.document)
        #expect(MacDocumentTitle.windowTitle(for: document, volume: volume) == "1946 v6 · Doc 475")
        // The request carries no printed number, so one whose id spells none is named by its id, as its window is.
        var unnumbered = Self.note
        unnumbered.documentId = "persons"
        #expect(MacDocumentTitle.windowTitle(for: try #require(unnumbered.document), volume: volume)
                == "1946 v6 · persons")
    }

    @Test("Source Explorer titles its window, on the Collections segment too")
    func sourceExplorerIsTitled() throws {
        let view = try Self.source("App/SupportingViews.swift")
        let start = try #require(view.range(of: "struct SourceExplorerWindowView: View {"))
        let code = Self.code(String(view[start.lowerBound...]))
        #expect(code.contains(".navigationTitle(windowTitle) .navigationSubtitle(windowSubtitle)"))
        #expect(code.contains("CollectionBrowserView(host: .sourceExplorer, title: windowTitle,"),
                "a title set inside the list's stack wins over the window's, so the list must be given it")
        #expect(view[start.lowerBound...].contains(
            "String(localized: \"source.explorer.title\", defaultValue: \"Source Explorer\")"))
        #expect(code.contains("""
            MacDocumentTitle.windowTitle( for: document, volume: \
            appState.manifestStore.entry(forVolumeId: document.volumeId))
            """))
        let list = try Self.code(Self.source("SourceExplorer/CollectionBrowserView.swift"))
        #expect(list.contains(".navigationTitle(hostTitle ?? String(localized:"))
    }

    // MARK: #2232

    @Test("On the Mac a collection file goes to the main window already open, and Collections ends in front")
    func aFileGoesToTheOpenWindow() throws {
        let app = try Self.source("App/FRUSExplorerApp.swift")
        let modifier = ".handlesExternalEvents(preferring: [\"file:\"], allowing: [\"file:\"])"
        let line = try #require(app.components(separatedBy: "\n").firstIndex {
            $0.trimmingCharacters(in: .whitespaces) == modifier
        }, "without it macOS makes another main window for each file (#2232)")
        let masked = CodingStandardsAuditTests.LexedSource(app).masked
        #expect(CompilationBranches(masked: masked, platform: .macOS).lines[line].compiled == true)
        #expect(CompilationBranches(masked: masked, platform: .iOS).lines[line].compiled == false)

        let code = Self.code(app)
        let surface = try #require(code.range(of: "func surfaceOpenedCollection("))
        let end = try #require(code.range(of: "private func collectionExists(", range: surface.upperBound..<code.endIndex))
        let raises = code[surface.upperBound..<end.lowerBound]
        #expect(raises.contains("DispatchQueue.main.async { bringMacWindowToFront(id:"),
                "macOS puts the main window back in front after the file is handed over, so Collections is raised again")
    }

    // MARK: #2267

    /// The app's scene file as the Mac compiles it, comments and literals blanked, for reading a call's modifiers.
    private static func macScenes() throws -> MaskedSwift {
        MaskedSwift(try Self.source("App/FRUSExplorerApp.swift")).compiled(for: .macOS).code
    }

    @Test("A document's graph window names the document as its own window is titled")
    func theGraphWindowNamesItsDocument() throws {
        let code = try Self.code(Self.source("CrossReference/CrossReferenceGraphWindowView.swift"))
        #expect(code.contains("""
            MacDocumentTitle.windowTitle( for: entry, volume: appState.manifestStore.entry(forVolumeId: entry.volumeId))
            """), "the graph's subtitle is not the title its document's own window has")
        #expect(code.contains(
            "guard let entry = request?.document ?? pickedDocument, appState.crossReferenceStore != nil else { return"),
                "the subtitle must name the document the graph shows, and nothing while it shows none")
        // On the window's root, so the picker's stages and the graph alike are under it.
        #expect(code.contains("} .navigationSubtitle(windowSubtitle) .task(id: request) { consumePendingVolumeGraph() }"),
                "the subtitle is not set on the window's root")
    }

    /// `.commandsRemoved()` on each of the two groups takes its entry out of File ▸ New; the group still opens by
    /// `openWindow`, which ``WindowTargetingTests`` pins (`bothStillFront`).
    @Test("About and New Project add nothing to File ▸ New", arguments: ["AboutWindowID", "NewProjectWindowID"])
    func aboutAndNewProjectLeaveFileNew(_ marker: String) throws {
        let code = try Self.macScenes()
        let groups = code.wordOffsets("WindowGroup").compactMap { code.call(named: "WindowGroup", at: $0) }
            .filter { group in group.arguments.map { code.text($0).contains("\(marker).self") } == true }
        try #require(groups.count == 1, "the Mac declares \(groups.count) window groups for \(marker), expected one")
        let modifiers = code.modifierChain(after: groups[0].end).map(\.name)
        #expect(modifiers.contains("commandsRemoved"),
                "the \(marker) group's modifiers are \(modifiers): without .commandsRemoved(), File ▸ New lists it")
    }

    @Test("File ▸ New Project… opens the New Project window, as Research ▸ New Project… does")
    func fileNewProjectOpensTheWindow() throws {
        let app = try Self.source("App/FRUSExplorerApp.swift")
        let code = try Self.macScenes()
        let groups = code.wordOffsets("CommandGroup").compactMap { code.call(named: "CommandGroup", at: $0) }
            .filter { $0.arguments.map { code.text($0).split(whereSeparator: \.isWhitespace).joined() } == "(after:.newItem)" }
        try #require(groups.count == 1, "the Mac's commands hold \(groups.count) CommandGroup(after: .newItem), expected one")
        let content = try #require(groups[0].trailingClosure, "CommandGroup(after: .newItem) holds nothing")
        let items = String(decoding: Array(app.utf8)[content], as: UTF8.self)
        #expect(items.contains("""
            Button(String(localized: "menu.research.newProject", defaultValue: "New Project…")) {
            """), "File ▸ New has no New Project…, in the Research menu's words")
        #expect(items.contains("openWindow.fronting(id: \"frus.newProject\", value: NewProjectWindowID())"),
                "File ▸ New Project… does not open the New Project window through the fronting call")
    }

    // MARK: #2268

    /// The main window declares one alert for a collection file it couldn't open, with the reason as its message; a
    /// second, with no message and bound to the same error, stood in front of it, and one OK closed both.
    @Test("A collection file that can't be opened shows one alert, with its reason",
          arguments: SegmentedPickerAccessibilityAuditTests.Platform.allCases)
    func oneAlertForACollectionFile(_ platform: SegmentedPickerAccessibilityAuditTests.Platform) throws {
        let app = try Self.source("App/FRUSExplorerApp.swift")
        let raw = Array(app.utf8)
        let code = MaskedSwift(app).compiled(for: platform).code
        let alerts = code.wordOffsets("alert").compactMap { code.call(named: "alert", at: $0) }
            .filter { alert in
                alert.arguments.map { String(decoding: raw[$0], as: UTF8.self).contains("\"collections.open.error.title\"") } == true
            }
        try #require(alerts.count == 1, "\(platform) compiles \(alerts.count) alerts titled Couldn’t Open Collection, expected one")
        #expect(alerts[0].labelledClosures.map(\.label) == ["message"], "the alert gives no reason")
        let message = try #require(alerts[0].labelledClosures.first?.range)
        #expect(ArchiveVisitMacToolbarFitTests.collapse(String(decoding: raw[message], as: UTF8.self))
                    == "{ Text(collectionOpenError ?? \"\") }",
                "the alert's message is not the error that stopped the file")
    }
}
