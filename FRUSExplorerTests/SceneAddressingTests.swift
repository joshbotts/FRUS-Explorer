// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import CoreSpotlight   // CSSearchableItemActionType (MacContinuationTests, L96)
@testable import FRUSExplorer

// MARK: - SceneAddressingTests

/// The #752 tail (F-2): an action reaches the window it belongs to, and only that window.
///
/// ## The family, and what it is not
/// PR #769 closed the high-severity half — a standalone iPad document window shipping its reading
/// actions to the window that launched it. This is the low-severity remainder, and it shares one
/// shape: **a producer that cannot name a window addresses `.anyWindow`, which is
/// first-observer-wins.** That is a correct *rescue* for something with no window (a Spotlight
/// continuation once had none) and wrong as a *destination* for something a user did in a live one.
///
/// Three of the four items are here. The fourth, L-48, does not reproduce and was closed with a
/// documentation correction rather than code — see `AppState.pendingAuxWindowOriginRaw`.
///
/// ## What these tests can and cannot prove
/// They are source-text audits, following the five precedents in this bundle. Multi-window iPad
/// behaviour is unreachable from XCTest: both test bundles are `platform: iOS`, a simulator hosts
/// one scene, and the failures here are about *which of several live windows* observes a value.
/// So these pin the wiring — the producer names a scene, the pair travels together, the shared flag
/// is gone — and the PR carries a device checklist for the behaviour itself.
///
/// Version history:
///   1.0 — Session 2026-08-10: #752 F-2 (audit M-25, L-40, L-43)
///   1.1 — #1351: borrowed identities — an aux window's republished launcher scene is marked, still
///         addresses the launcher, and withholds the Topic-index doors
///   1.2 — #1368 review round 1: the published identity also names the aux window standing there
///         (`auxWindowSceneID(forOrigin:standingIn:)`), so the pinned line gained its argument
@Suite("Scene addressing (#752 F-2)")
struct SceneAddressingTests {

    // MARK: - Helpers

    private static var appSourceRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
    }

    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: appSourceRoot.appendingPathComponent(relative), encoding: .utf8)
    }

    /// Every `.swift` under `FRUSExplorer/`, as (path, contents).
    private static func allSources() throws -> [(path: String, text: String)] {
        let root = appSourceRoot
        guard let walker = FileManager.default.enumerator(at: root,
                                                          includingPropertiesForKeys: nil) else {
            return []
        }
        var result: [(String, String)] = []
        for case let url as URL in walker where url.pathExtension == "swift" {
            let relative = url.path.replacingOccurrences(of: root.path + "/", with: "")
            result.append((relative, try String(contentsOf: url, encoding: .utf8)))
        }
        return result.sorted { $0.0 < $1.0 }
    }

    /// Source lines with comment-only lines removed, keeping 1-based numbers.
    ///
    /// Without this every assertion below can be satisfied — or broken — by prose. The suites this
    /// one follows learned that the hard way.
    static func codeLines(_ source: String) -> [(line: Int, text: String)] {
        source.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .map { (line: $0.offset + 1, text: $0.element.trimmingCharacters(in: .whitespaces)) }
            .filter { !$0.text.hasPrefix("//") && !$0.text.hasPrefix("///") && !$0.text.hasPrefix("*") }
    }

    @Test("codeLines keeps code and drops prose")
    func codeLinesFilters() {
        let sample = """
            // appState.openBrowseDocument(entry, from: .anyWindow)
            /// and again in a doc comment
            appState.openBrowseDocument(entry, from: sceneID)
            """
        let kept = Self.codeLines(sample)
        #expect(kept.count == 1)
        #expect(kept.first?.text == "appState.openBrowseDocument(entry, from: sceneID)")
    }

    /// The target expression of an `openTab`/`openBrowseDocument` call — the text after `from:`.
    static func target(in line: String) -> String? {
        guard let from = line.range(of: "from: ") else { return nil }
        let rest = line[from.upperBound...]
        guard let close = rest.firstIndex(of: ")") else { return nil }
        return String(rest[..<close]).trimmingCharacters(in: .whitespaces)
    }

    @Test("target reads the argument, not the whole call")
    func targetParses() {
        #expect(Self.target(in: "appState.openTab(.browse, from: sceneID)") == "sceneID")
        #expect(Self.target(in: "appState.openBrowseDocument(entry, from: .anyWindow)") == ".anyWindow")
        #expect(Self.target(in: "somethingElse()") == nil)
    }

    // MARK: - M-25 + L-40: the pair travels together, to one window

    /// How far apart the two halves of the pair may sit, in code lines.
    ///
    /// Three, not a character window: `DocumentView` legitimately separates them with an
    /// `#if os(iOS)` / `#endif`. A generous *character* window is what let an earlier suite's
    /// assertion spill into a neighbouring block and pass with the thing it tested deleted.
    private static let pairSpan = 3

    @Test("Every openBrowseDocument producer pairs an openTab, addressed to the same window")
    func everyProducerPairsItsTab() throws {
        // The invariant `AppState.openTab`'s own doc comment claims: the tab switch and its content
        // "land in the SAME window — the two can no longer split across windows (BUG-7)". That is
        // only true when both name the same target. With two `.anyWindow` wildcards it was false,
        // because the two channels are consumed by different views with different eligibility:
        // `MainTabView` exists in every window, `BrowserView` only once its view model has
        // bootstrapped. A window that never visited Browse could take the tab and another the
        // document.
        //
        // Anchored on `appState.openBrowseDocument(` rather than the bare name so the declaration
        // in `AppState.swift` — a code line this filter does not strip — cannot fail the test.
        var unpaired: [String] = []
        var mismatched: [String] = []
        var checked = 0
        for (path, text) in try Self.allSources() {
            let lines = Self.codeLines(text)
            for (index, line) in lines.enumerated()
            where line.text.contains("appState.openBrowseDocument(") {
                checked += 1
                let lower = max(0, index - Self.pairSpan)
                let upper = min(lines.count - 1, index + Self.pairSpan)
                let neighbours = lines[lower...upper].filter { $0.text.contains("appState.openTab(") }
                guard let tab = neighbours.first else {
                    unpaired.append("\(path):\(line.line)")
                    continue
                }
                if Self.target(in: tab.text) != Self.target(in: line.text) {
                    mismatched.append("""
                        \(path):\(line.line) — document → \(Self.target(in: line.text) ?? "?"), \
                        tab → \(Self.target(in: tab.text) ?? "?")
                        """)
                }
            }
        }
        // The floor was 10 against 12 producers. On 2026-09-11 three of them stopped handing off at
        // all — Research's document lists, a collection, and the Archives Visit editor now read inside
        // the tab or sheet they were opened from (`InPlaceDocumentReader`) — which leaves 9. The floor
        // moved with them so the vacuity guard still means "the anchor was renamed", not "a decision
        // was taken".
        #expect(checked >= 8, """
            Only \(checked) producers found — the anchor `appState.openBrowseDocument(` has \
            probably been renamed, and this test is passing vacuously.
            """)
        #expect(unpaired.isEmpty, """
            These producers open a document without switching the window to Browse (#752 / L-40). \
            The document lands in a Browse stack the user is not looking at and surfaces whenever \
            they next visit that tab: \(unpaired.joined(separator: ", "))
            """)
        #expect(mismatched.isEmpty, """
            These producers send the tab switch and the document to DIFFERENT windows (#752 / \
            M-25): \(mismatched.joined(separator: " | "))
            """)
    }

    @Test("The Source Explorer window's related-doc tap reads a scene rather than the wildcard")
    func sourceExplorerWindowNamesItsScene() throws {
        // L-40. It was the one unpaired producer of eleven, and it addressed `.anyWindow` because
        // the tap lived in a plain closure inside the scene builder — closures cannot read
        // `\.sceneID`. The fix is a View that can.
        let source = try Self.source("App/FRUSExplorerApp.swift")
        #expect(source.contains("struct SourceExplorerWindowContent"), """
            The Source Explorer window's content must be a View, not an inline closure, or its \
            related-documents tap has no window to name (#752 / L-40).
            """)
        let body = try #require(source.range(of: "private struct SourceExplorerWindowContent"))
            .upperBound
        let extracted = String(source[body...].prefix(2_000))
        #expect(extracted.contains("@Environment(\\.sceneID) private var sceneID"),
                "and it must read the scene `.auxWindowOrigin` publishes above it")
        #expect(!extracted.contains(".anyWindow"), """
            The tap must address the window that opened this one, not the first-wins wildcard. \
            `.anyWindow` is reached through `resolveOriginScene` when that window has closed — \
            which is the correct degradation, and is not spelled here.
            """)
    }

    @Test("The continuation handlers can name the window they fired in")
    func continuationsAddressTheirScene() throws {
        // M-25. The three continuation modifiers hang on the WindowGroup's content, but the scene
        // identity was minted two levels below them in MainTabView, so they had no window to name.
        let source = try Self.source("App/FRUSExplorerApp.swift")
        #expect(source.contains("private struct ContinuationHost: ViewModifier"), """
            The Spotlight / Handoff / open-with handlers must sit inside a per-window host that \
            publishes a scene identity above the tab view (#752 / M-25).
            """)
        for handler in ["continueDocumentActivity(activity, from: sceneID)",
                        "continueSpotlightActivity(activity, from: sceneID)",
                        "importOpenedCollection(url, from: sceneID)"] {
            #expect(source.contains(handler), "\(handler) must receive the receiving window's scene")
        }

        let navigate = try #require(source.range(of:
            "private func navigateToDocument(volumeId: String, documentId: String, title: String?,"))
        let body = String(source[navigate.upperBound...].prefix(1_600))
        // Comment-stripped: the region's prose explains what `.anyWindow` used to do, and a raw
        // `contains` reads its own explanation as the defect it describes.
        let ios = Self.codeLines(String(body[(body.range(of: "#else")?.upperBound ?? body.startIndex)...]))
            .map(\.text).joined(separator: "\n")
        #expect(!ios.contains(".anyWindow"), """
            The iOS branch must address the continuation's own scene, not the wildcard (#752 / \
            M-25). `openTab`/`openBrowseDocument` fall back to `.anyWindow` themselves when the \
            scene is nil, so spelling it here would defeat the fix.
            """)
    }

    @Test("ContinuationHost publishes a per-window identity, not just mints one")
    func continuationHostPublishesItsScene() throws {
        // Both of these survived the first mutation sweep, and each is the worst regression this
        // change could cause:
        //
        // - Delete the `.environment(\.sceneID, …)` line and the host still compiles, the handlers
        //   still receive a scene, and MainTabView — finding nothing published — falls back to its
        //   own mint. Every continuation is then addressed to a token no consumer holds, so
        //   Spotlight, Handoff and open-with all black-hole. Strictly worse than the `.anyWindow`
        //   this replaces, which at least always landed somewhere.
        // - Make the token a constant and every window publishes the same identity, so addressing
        //   is meaningless and the fan-out this fixes returns silently.
        let source = try Self.source("App/FRUSExplorerApp.swift")
        let start = try #require(source.range(of: "private struct ContinuationHost: ViewModifier"))
        let body = Self.codeLines(String(source[start.upperBound...].prefix(2_000)))
            .map(\.text).joined(separator: "\n")

        #expect(body.contains("@State private var sceneIDToken = UUID().uuidString"), """
            The token must be per-window `@State` minted from a UUID. A `let` constant, or one \
            shared across windows, publishes the same identity everywhere and addressing a \
            hand-off to it targets all of them (#752 / M-25).
            """)
        #expect(body.contains(".environment(\\.sceneID, sceneID)"), """
            The host must PUBLISH the identity it mints, or `MainTabView` inherits nothing, falls \
            back to its own mint, and every continuation is addressed to a scene no consumer \
            holds — a black hole where `.anyWindow` at least always landed somewhere.
            """)
        // Adjacency, not "appears somewhere": the publish has to be on the same chain as the
        // handlers, which is what puts the three modifiers inside this window's identity.
        let publishIndex = try #require(body.range(of: ".environment(\\.sceneID, sceneID)"))
        let firstHandler = try #require(body.range(of: ".onContinueUserActivity("))
        #expect(publishIndex.lowerBound < firstHandler.lowerBound,
                "the scene must be published on the chain the handlers are attached to")
    }

    @Test("MainTabView adopts a scene published above it, and still mints one when there is none")
    func mainTabViewAdoptsTheHoistedScene() throws {
        // Both halves matter. Without adoption the continuation targets a token no consumer holds
        // and the hand-off black-holes; without the fallback mint, a host not wrapped in
        // `ContinuationHost` publishes nothing and every per-window hand-off breaks.
        let source = try Self.source("App/MainTabView.swift")
        #expect(source.contains("@Environment(\\.sceneID) private var inheritedSceneID"),
                "MainTabView must read a scene identity published above it (#752 / M-25)")
        #expect(source.contains("private var sceneIDToken: String { inheritedSceneID?.raw ?? mintedSceneIDToken }"),
                "…and fall back to its own mint when there is none")
    }

    // MARK: - M-25: the claim that makes the fix safe on an unmeasured platform

    @Test("A continuation is claimed once, and released for the next turn")
    @MainActor
    func continuationIsClaimedOnce() {
        // UIKit delivers a user activity to ONE scene and SwiftUI bridges that per scene, so this
        // guard should never fire in production. It exists because that is not verified on a
        // device and the cost of being wrong is asymmetric: now that each handler addresses its own
        // window, a fan-out would open the document in EVERY window rather than one.
        let state = AppState()
        #expect(state.claimContinuation("spotlight|frus1952-54v01/d1"))
        #expect(!state.claimContinuation("spotlight|frus1952-54v01/d1"), """
            A second window handling the same continuation must not act on it. Without this the \
            fan-out reading opens the document once per open window.
            """)
        #expect(state.claimContinuation("spotlight|frus1952-54v01/d2"),
                "a different continuation is a different claim")

        state.releaseContinuationClaim("spotlight|frus1952-54v01/d2")
        #expect(state.claimContinuation("spotlight|frus1952-54v01/d2"), """
            After the release the same continuation must be claimable again — a user tapping the \
            same Spotlight result twice is two events, not one.
            """)
    }

    @Test("Releasing a stale key does not free the current claim")
    @MainActor
    func releaseIsKeyed() {
        let state = AppState()
        #expect(state.claimContinuation("a"))
        state.releaseContinuationClaim("b")
        #expect(!state.claimContinuation("a"),
                "releasing some other continuation must not unlock this one")
    }

    @Test("Every continuation entry point takes a claim")
    func everyContinuationClaims() throws {
        // Handoff, Spotlight, and the URL entry point — which since W-19 L-5 carries both the
        // `.fruscollection` open-with AND the `frusexplorer://` deep link, routed ahead of it.
        // The scheme's links INSIDE rendered documents still never reach the OS; the web view
        // intercepts them.
        let source = try Self.source("App/FRUSExplorerApp.swift")
        for claim in ["appState.claimContinuation(\"handoff|",
                      "appState.claimContinuation(\"spotlight|",
                      "appState.claimContinuation(\"openURL|"] {
            #expect(source.contains(claim), """
                \(claim)…) is missing. An unclaimed entry point is the one that fans out if the \
                platform delivers to every scene (#752 / M-25).
                """)
        }
    }

    // MARK: - L-43: no presentation flag is shared across windows

    /// The spelling this scan catches.
    private static let sharedFlagNeedle = "isPresented: $appState."

    @Test("The scan finds a shared presentation flag when there is one")
    func sharedFlagScanIsNotVacuous() {
        let sample = "        .sheet(isPresented: $appState.showFoo) {"
        #expect(Self.codeLines(sample).contains { $0.text.contains(Self.sharedFlagNeedle) })
    }

    @Test("No sheet or alert is presented from a Bool on the shared AppState")
    func noSharedPresentationFlags() throws {
        // L-43: `showResearchGuide` was a Bool on the app-wide AppState driving a
        // `.sheet(isPresented:)` in SettingsView, so on an iPad every open window's Settings tab
        // was bound to the same flag. The audit prescribed converting it to a scene-addressed
        // hand-off; the right answer was to delete it, because the row that sets it and the sheet
        // that shows it are one view in one window.
        var hits: [String] = []
        for (path, text) in try Self.allSources() {
            for line in Self.codeLines(text) where line.text.contains(Self.sharedFlagNeedle) {
                hits.append("\(path):\(line.line)")
            }
        }
        #expect(hits.isEmpty, """
            A presentation flag on the shared AppState fans out to every open iPad window \
            (#752 / L-43): \(hits.joined(separator: ", ")).

            KNOWN LIMIT — this catches one spelling. `ProjectPickerMenu`'s `nudgePresented` and \
            `StoreSchemaMismatchAlert` reach the same shared state through hand-rolled `Binding`s \
            and are invisible here; both are documented as accepted. Green does NOT mean "no \
            shared presentation state remains".
            """)
    }

    @Test("The Research Guide presents from the view that owns its row")
    func researchGuideIsSceneLocal() throws {
        #expect(!(try Self.source("App/AppState.swift")).contains("var showResearchGuide"), """
            The flag must be gone, not merely unused — a live property invites a second producer \
            (#752 / L-43).
            """)
        let about = try Self.source("Settings/AboutView.swift")
        #expect(about.contains("@State private var showsResearchGuide"),
                "AboutView owns the state now")
        #expect(about.contains(".sheet(isPresented: $showsResearchGuide)"),
                "and presents the sheet itself, in its own window")
        #expect(!(try Self.source("Settings/SettingsView.swift")).contains("ResearchGuideView()"), """
            SettingsView must no longer present the guide, or both presenters fire and the second \
            one's sheet is the one that shows.
            """)
    }

    // MARK: - #1351: borrowed identities

    /// The mark must not change what a borrowed identity ADDRESSES. The word cloud and the analytics
    /// sheets in an aux window present into the launcher by naming it; if marking changed equality,
    /// every one of them would stop being consumed.
    @Test("A borrowed identity still equals, hashes and addresses as the launcher's")
    @MainActor
    func borrowedIdentityStillAddressesTheLauncher() throws {
        let launcher = SceneID("launcher-token")
        let borrowed = launcher.borrowed()
        #expect(borrowed.isBorrowed)
        #expect(!launcher.isBorrowed)
        #expect(borrowed == launcher)
        #expect(Set([launcher]).contains(borrowed))
        #expect(borrowed.hashValue == launcher.hashValue)

        // Through the real producer and the real strict consumer: a request sent from inside an aux
        // window reaches the launcher's Browse, exactly as it did before the mark existed.
        let state = AppState()
        state.openSubjectExplorer(.all, from: borrowed)
        #expect(state.consumeHandoff(\.pendingSubjectExplorer, for: launcher) == .all,
                "a hand-off addressed from a borrowed identity must still be consumed by the launcher")
    }

    @Test("An aux window publishes its origin marked as borrowed, live or not")
    @MainActor
    func auxWindowSceneIsBorrowed() {
        let state = AppState()
        state.registerScene(SceneID("live-launcher"))

        let live = state.auxWindowSceneID(forOrigin: "live-launcher")
        #expect(live == SceneID("live-launcher"), "a live origin is still the delivery target")
        #expect(live.isBorrowed, "and it is marked, so a view inside the aux window can tell")

        let none = state.auxWindowSceneID(forOrigin: nil)
        #expect(none == .anyWindow)
        #expect(none.isBorrowed)

        let gone = state.auxWindowSceneID(forOrigin: "closed-launcher")
        #expect(gone == .anyWindow, "a launcher that has closed degrades to the wildcard, as before")
        #expect(gone.isBorrowed)
    }

    @Test("A tab hand-off lands in front only for a main window's own identity")
    func tabHandoffOpensOnlyInFront() {
        #expect(SceneID.tabHandoffOpensInFront(from: SceneID("main-window")))
        #expect(!SceneID.tabHandoffOpensInFront(from: nil),
                "a window that publishes no scene sends the request to nobody, or to some other window")
        #expect(!SceneID.tabHandoffOpensInFront(from: .anyWindow),
                "the wildcard lands in whichever window looks first — or, for the Topic index, nowhere")
        #expect(!SceneID.tabHandoffOpensInFront(from: SceneID("main-window").borrowed()),
                "a borrowed scene delivers both halves to a window the reader is not in")
        #expect(!SceneID.tabHandoffOpensInFront(from: SceneID.anyWindow.borrowed()))
    }

    /// The two halves nothing above reaches: the modifier must publish the MARKED identity, and the
    /// rail must gate its chips on the predicate. Both are view code a unit test cannot render.
    @Test("The aux-window modifier publishes the marked identity, and the rail's chips obey it")
    func borrowedIdentityIsPublishedAndObeyed() throws {
        let appState = Self.codeLines(try Self.source("App/AppState.swift")).map(\.text)
        #expect(appState.contains(".environment(\\.sceneID, appState.auxWindowSceneID(forOrigin: originRaw, standingIn: windowToken))"), """
            AuxWindowOriginModifier must publish `auxWindowSceneID(forOrigin:standingIn:)`. Publishing the bare \
            `resolveOriginScene(_:)` drops the mark, and every Topic-index door in a popped-out \
            window reopens onto the launcher behind it.
            """)
        #expect(!appState.contains { $0.contains(".environment(\\.sceneID, appState.resolveOriginScene(") })

        let rail = Self.codeLines(try Self.source("DocumentView/ResearchRailView.swift")).map(\.text)
        let chips = try #require(rail.firstIndex(of: "private func subjectChips(_ topics: [VolumeSubjectProfiles.ResolvedSubject]) -> some View {"),
                                 "subjectChips moved or was renamed")
        let predicate = try #require(rail.firstIndex(of: "private var topicChipsOpenTheIndex: Bool {"),
                                     "topicChipsOpenTheIndex moved or was renamed")
        let gate = try #require(rail[chips...].firstIndex(of: "if topicChipsOpenTheIndex {"),
                                "the rail's topic chips are no longer gated")
        let otherwise = try #require(rail[gate...].firstIndex(of: "} else {"))
        let tap = try #require(rail[gate..<otherwise].firstIndex(of: "openTopic(topic)"),
                               "the chip's tap must sit inside the gated branch")
        #expect(tap > gate)

        // The withheld branch: the topic, and nothing that can be tapped.
        let elseEnd = try #require(rail[(otherwise + 1)...].firstIndex(of: "}"),
                                   "the withheld branch lost its closing brace")
        let withheld = rail[(otherwise + 1)..<elseEnd]
        #expect(withheld.contains("FRUSTagChip(label: topic.name, style: .system)"),
                "the withheld branch must still show the topic")
        #expect(!withheld.contains { line in
            ["openTopic(", "onOpenTool(", "Button", "onTapGesture", "TapGesture", "NavigationLink"]
                .contains { line.contains($0) }
        }, "the withheld chip must carry no tap — in a borrowed scene it would reach the launcher (#1351)")

        // The gate is the only route from a chip to the Topic index.
        let routes = rail[chips..<predicate].filter { $0.contains("openTopic(") || $0.contains("onOpenTool(") }
        #expect(routes == ["openTopic(topic)"], "found another route from a chip: \(routes)")

        // Each arm of the predicate, by name: macOS always opens (the index is its own window);
        // iOS asks the shared predicate.
        let body = Array(rail[predicate...].prefix(8))
        let ifMac = try #require(body.firstIndex(of: "#if os(macOS)"), "topicChipsOpenTheIndex lost its platform split")
        let elseAt = try #require(body[ifMac...].firstIndex(of: "#else"), "a macOS arm and no iOS arm")
        let endAt = try #require(body[elseAt...].firstIndex(of: "#endif"))
        #expect(Array(body[(ifMac + 1)..<elseAt]) == ["true"],
                "on macOS the Topic index is a window of its own, so every rail chip opens it")
        #expect(Array(body[(elseAt + 1)..<endAt]) == ["SceneID.tabHandoffOpensInFront(from: sceneID)"],
                "the iOS arm must ask the shared predicate the scope bars and the person sheet use")
    }

    /// Find all mentions opens in a Search TAB, so it has the topic chip's defect exactly: from a
    /// popped-out window it switched the launcher's tab out of sight. The sheet must be handed no
    /// action there, and must render the button only when it has one.
    @Test("The person sheet offers Find all mentions only where the Search tab opens in front")
    func findAllMentionsIsGated() throws {
        let view = Self.codeLines(try Self.source("DocumentView/DocumentView.swift")).map(\.text)
        #expect(view.contains("onFindAllMentions: !SceneID.tabHandoffOpensInFront(from: sceneID) ? nil : {"), """
            DocumentView must hand PersonDetailSheet no search action where a tab hand-off cannot \
            land in front of the reader — in a popped-out window it switched the launcher's tab.
            """)
        #expect(view.contains("let onFindAllMentions: (() -> Void)?"),
                "the sheet's action must be optional, so there can be none")
        let guardAt = try #require(view.firstIndex(of: "if let onFindAllMentions {"),
                                   "PersonDetailSheet must render the button only when it has an action")
        let buttonAt = try #require(view[guardAt...].firstIndex(of: "Button {"))
        #expect(buttonAt == guardAt + 1, "the Find all mentions button must be the guarded branch itself")
        #expect(view.filter { $0 == "onFindAllMentions()" }.count == 1,
                "the action must have one call site, inside the guard")
    }
}

// MARK: - Deep links (W-19 row L-5)

/// The `frusexplorer://` route: what it accepts, what it refuses, and that the OS knows about it.
///
/// Version history:
///   1.0 — W-19 L-5: initial implementation
///   1.1 — Session 2026-10-06 (FRUS Explorer Light, S9b): the renderer's switch is read where it
///          moved, the kit's `FRUSURLScheme.readerLink(from:)`, and each in-app host is also
///          checked to name a link there
@Suite("Deep link route")
struct DeepLinkRouteTests {

    private static func repoFile(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test("A document link parses into its two ids")
    func documentLinkParses() throws {
        let url = try #require(URL(string: "frusexplorer://document/frus1961-63v11/d1"))
        #expect(DeepLinkRoute.from(url: url)
                == .document(volumeID: "frus1961-63v11", documentID: "d1"))
        // Scheme match is case-insensitive; the OS does not promise a case.
        let upper = try #require(URL(string: "FRUSEXPLORER://DOCUMENT/frus1861/d373a"))
        #expect(DeepLinkRoute.from(url: upper)
                == .document(volumeID: "frus1861", documentID: "d373a"))
    }

    @Test("The renderer's own hosts are recognised and refused by name")
    func inDocumentHostsAreNamed() throws {
        // These four have been serialized into exported collection HTML since long before the
        // scheme was registered. Recognising them is what stops those files launching the app to
        // do nothing.
        for host in ["person", "gloss", "doc", "brokenref"] {
            let url = try #require(URL(string: "frusexplorer://\(host)/whatever/else"))
            #expect(DeepLinkRoute.from(url: url) == .inAppOnly(host: host))
        }
    }

    @Test("Traversal and malformed shapes are refused before anything reaches the filesystem")
    func unsafeInputIsRefused() throws {
        // `DownloadManager.volumeURL(for:)` interpolates the volume id into a path with
        // `appendingPathComponent`, which does NOT resolve `..`. The parser is what makes that
        // safe, so these are the assertions standing between a web page and the container.
        //
        // Foundation does NOT normalise these away — measured: `document/../../etc/d1` yields
        // pathComponents ["/", "..", "..", "etc", "d1"] and the encoded form yields
        // ["/", "../../etc", "d1"]. So each of these is refused by a DIFFERENT rule, and the
        // bare-`..` case is the one that isolates the character set: it arrives as exactly two
        // components, so nothing but `isSafeIdentifier` stands between it and the container.
        let refusals = [
            "frusexplorer://document/../d1",             // ISOLATES the dot rule: two components
            "frusexplorer://document/../../etc/d1",      // refused on component count
            "frusexplorer://document/..%2F..%2Fetc/d1",  // refused on the embedded separator
            "frusexplorer://document/frus1861",          // one component
            "frusexplorer://document/a/b/c",             // three
            "frusexplorer://document//d1",               // empty volume
            "frusexplorer://elsewhere/a/b",              // unknown host
            "https://example.com/document/a/b",          // not our scheme
        ]
        for raw in refusals {
            guard let url = URL(string: raw) else { continue }
            #expect(DeepLinkRoute.from(url: url) == nil, "must refuse \(raw)")
        }
        // And the rule underneath, directly: a dot is not admissible, which is what makes ".."
        // unspellable rather than merely unlikely.
        #expect(!DeepLinkRoute.isSafeIdentifier(".."))
        #expect(!DeepLinkRoute.isSafeIdentifier("a/b"))
        #expect(!DeepLinkRoute.isSafeIdentifier(""))
        #expect(DeepLinkRoute.isSafeIdentifier("frus1969-76ve11p1"))
    }

    @Test("The in-app host list matches the renderer's own switch")
    func inAppHostsMatchTheRenderer() throws {
        // Two lists of the same four strings in different files is a drift waiting to happen: add
        // a host to the renderer and exported HTML gains a link this router silently ignores.
        // The switch is the kit's `FRUSURLScheme.readerLink(from:)`, which the handler's dispatch
        // reads every link with.
        let parse = try Self.repoFile("FRUSCoreKit/TEI/FRUSURLScheme.swift")
        for host in DeepLinkRoute.inAppHosts {
            #expect(parse.contains("case \"\(host)\""),
                    "\(host) is routed here but absent from FRUSURLScheme.readerLink's switch")
            let link = try #require(URL(string: "frusexplorer://\(host)/x"))
            #expect(FRUSURLScheme.readerLink(from: link) != nil,
                    "\(host) is routed here but the reader reads no link from it")
        }
    }

    @Test("The scheme is registered with the OS on both platforms")
    func schemeIsRegisteredInBothPlists() throws {
        // The wiring can be perfect and the feature inert because a plist key is missing — the
        // failure Handoff shipped with once. Both plists are GENERATED from project.yml, so a
        // future xcodegen run against an edited-back spec would silently unregister it.
        for plist in ["FRUSExplorer/Info.plist", "FRUSExplorer/Info-macOS.plist"] {
            let source = try Self.repoFile(plist)
            #expect(source.contains("CFBundleURLTypes"), "\(plist) lost the URL types block")
            #expect(source.contains("frusexplorer"), "\(plist) lost the scheme")
        }
        // And the source of truth, so the spec and the generated files cannot disagree.
        let spec = try Self.repoFile("project.yml")
        #expect(spec.components(separatedBy: "CFBundleURLTypes:").count == 3,
                "project.yml must declare the URL types on exactly the two app targets")
    }

    @Test("The URL entry point routes deep links ahead of the collection import")
    func deepLinksRouteBeforeTheCollectionImport() throws {
        let source = try Self.repoFile("FRUSExplorer/App/FRUSExplorerApp.swift")
        // Order matters: the import's only filter is a path-extension test, which
        // `frusexplorer://x/y.fruscollection` satisfies.
        #expect(source.contains("if let route = DeepLinkRoute.from(url: url)"))
        // And the import now refuses anything that is not a file, which is the guard that makes
        // the ordering a defence in depth rather than the only defence.
        #expect(source.contains("guard url.isFileURL else { return }"))
    }
}

// MARK: - Mac continuations (#2156, L96)

/// Handoff and Spotlight on the Mac (#2156): what the app delegate takes, how it holds it, and the wiring that acts on it.
///
/// SwiftUI on macOS hands a continued activity to a window's `.onContinueUserActivity` only when the activity names a
/// `targetContentIdentifier`, which none of this app's does, so a document or a map handed off from the iPad was
/// dropped on the Mac (R9c, measured in a scratch app on macOS 27.2). `FRUSMacAppDelegate` takes them instead.
///
/// The kinds and the inbox are rules over values, driven here. The delegate and the App are Mac-only, and the unit
/// target is iOS-only, so their wiring is read from source; the behaviour was checked on the Mac's check copy by
/// replaying each activity type to it (the PR has the record).
///
/// Version history:
///   1.0 — L96 (#2156): initial implementation
@Suite("Mac continuations (#2156)")
@MainActor
struct MacContinuationTests {

    private static func repoFile(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// The text of the brace-balanced block that `header` opens in `source`.
    private static func block(_ header: String, in source: String) throws -> String {
        let start = try #require(source.range(of: header), "no «\(header)» — re-derive this test")
        let block = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
        return String(block)
    }

    /// Whether `needle` sits inside an `#if os(macOS)` block of `source`: the nearest directive above it opens one.
    private static func isMacOnly(_ needle: String, in source: String) throws -> Bool {
        let at = try #require(source.range(of: needle), "no «\(needle)» — re-derive this test")
        let above = source[..<at.lowerBound].split(separator: "\n", omittingEmptySubsequences: false)
        let directive = above.last { $0.trimmingCharacters(in: .whitespaces).hasPrefix("#") }
        return directive?.trimmingCharacters(in: .whitespaces) == "#if os(macOS)"
    }

    @Test("The three continued activity types are taken, and any other is declined")
    func kindsAreTheThreeTypes() {
        #expect(ContinuedActivityKind(activityType: AppActivityTypes.document) == .document)
        #expect(ContinuedActivityKind(activityType: AppActivityTypes.semanticMap) == .semanticMap)
        #expect(ContinuedActivityKind(activityType: CSSearchableItemActionType) == .spotlight)
        // Another app's type, and the system's web one, which a delegate that took them would claim to have continued.
        #expect(ContinuedActivityKind(activityType: "com.joshbotts.frus-explorer.search") == nil)
        #expect(ContinuedActivityKind(activityType: NSUserActivityTypeBrowsingWeb) == nil)
        #expect(ContinuedActivityKind(activityType: "") == nil)
    }

    @Test("What arrives before a handler waits, and is handed over in order when one is installed")
    func inboxHoldsUntilAHandlerThenHandsOverInOrder() {
        let inbox = ContinuedActivityInbox<String>()
        inbox.receive("map")
        inbox.receive("document")
        #expect(inbox.waitingCount == 2, "an activity that arrives before a window is up must wait for one")
        var taken: [String] = []
        inbox.setHandler { taken.append($0) }
        #expect(taken == ["map", "document"], "the waiting activities must be handed over oldest first")
        #expect(inbox.waitingCount == 0, "a handed-over activity must not wait on")
        inbox.receive("spotlight")
        #expect(taken == ["map", "document", "spotlight"], "with a handler installed, an activity is handed over at once")
        #expect(inbox.waitingCount == 0)
    }

    @Test("A handler installed again replaces the first, and nothing is handed over twice")
    func inboxReplacesItsHandler() {
        let inbox = ContinuedActivityInbox<String>()
        var first: [String] = []
        var second: [String] = []
        inbox.setHandler { first.append($0) }
        inbox.receive("a")
        // Each window that opens installs the handler again.
        inbox.setHandler { second.append($0) }
        inbox.receive("b")
        #expect(first == ["a"])
        #expect(second == ["b"], "the first handler must not see what came after it was replaced, nor the second what came before")
    }

    @Test("The Mac's app delegate takes the three types and hands them to its inbox")
    func delegateTakesTheThreeTypes() throws {
        let app = try Self.repoFile("FRUSExplorer/App/FRUSExplorerApp.swift")
        let header = "final class FRUSMacAppDelegate: NSObject, NSApplicationDelegate"
        #expect(try Self.isMacOnly(header, in: app), "the delegate is AppKit's, and must be Mac-only")
        #expect(try Self.isMacOnly("@NSApplicationDelegateAdaptor(FRUSMacAppDelegate.self) private var macAppDelegate",
                                   in: app),
                "the App must adopt the delegate, or SwiftUI forwards nothing to it")
        let delegate = try Self.block(header, in: app)
        let method = try Self.block("continue userActivity: NSUserActivity,", in: delegate)
        let guardLine = try #require(method.range(of:
            "guard ContinuedActivityKind(activityType: userActivity.activityType) != nil else { return false }"),
            "the delegate must decline a type the app does not act on")
        let receive = try #require(method.range(of: "continuations.receive(userActivity)"),
                                   "the delegate must hand what it takes to its inbox")
        #expect(guardLine.upperBound <= receive.lowerBound, "the type must be checked before the activity is taken")
        #expect(delegate.contains("let continuations = ContinuedActivityInbox<NSUserActivity>()"))
    }

    /// The main window installed it until row L196 (#2376), so with a tool's window open alone, a document sent to the Mac
    /// waited until a main window was opened. `bootSearchInfrastructureOnce()` runs in every window that waits for the boot
    /// (`waitsForBoot()`), so the first to open installs it, whichever it is.
    @Test("Whichever window opens first installs the handler, which continues each kind as the window handlers do")
    func theFirstWindowInstallsTheHandler() throws {
        let app = try Self.repoFile("FRUSExplorer/App/FRUSExplorerApp.swift")
        let install = "macAppDelegate.continuations.setHandler { continueActivity($0) }"
        #expect(app.components(separatedBy: install).count - 1 == 1, "the handler is installed in one place")
        #expect(try Self.isMacOnly(install, in: app))
        let boot = try Self.block("private func bootSearchInfrastructureOnce() async {", in: app)
        let installed = try #require(boot.range(of: install), "the boot that every window waits for must install it")
        // Before it waits for anything: a window that opens while the launch's work runs must not leave the activity waiting.
        if let wait = boot.range(of: "await ") {
            #expect(installed.upperBound < wait.lowerBound, "the handler must not wait for the launch's work")
        }

        let route = try Self.block("private func continueActivity(_ activity: NSUserActivity)", in: app)
        #expect(try Self.isMacOnly("private func continueActivity(_ activity: NSUserActivity)", in: app))
        for call in ["case .document: continueDocumentActivity(activity, from: nil)",
                     "case .semanticMap: continueSemanticMapActivity(activity, from: nil)",
                     "case .spotlight: continueSpotlightActivity(activity, from: nil)"] {
            #expect(route.contains(call), "«\(call)» is missing: that kind would be taken and dropped")
        }
    }

    @Test("A continued map opens Series Maps on the Mac, as every other Mac caller of openSemanticMap does")
    func continuedMapOpensSeriesMaps() throws {
        let app = try Self.repoFile("FRUSExplorer/App/FRUSExplorerApp.swift")
        let body = try Self.block("private func continueSemanticMapActivity(", in: app)
        let open = try #require(body.range(of: "appState.openSemanticMap(request, from: sceneID)"))
        let front = try #require(body.range(of: "openWindow.fronting(id: \"frus.semanticAnalytics\")"),
                                 "a map handed off with Series Maps closed would show nothing")
        #expect(open.upperBound <= front.lowerBound, "the hand-off must be set before the window comes forward")
        let unbind = try #require(body.range(of: "appState.bindTool(.semanticAnalytics, to: nil)"),
                                  "a continuation comes from no window: it must clear the map's provenance")
        #expect(unbind.upperBound <= front.lowerBound)
        // Mac-only: on iOS `openSemanticMap` presents the map itself, and there is no Series Maps window.
        let macGuard = try #require(body.range(of: "#if os(macOS)"))
        #expect(macGuard.upperBound <= unbind.lowerBound)
    }
}
