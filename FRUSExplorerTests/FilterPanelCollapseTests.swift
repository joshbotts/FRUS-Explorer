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
import SwiftData
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - FilterPanelCollapseTests

/// The Advanced Filters panel's collapsible groups, and the ordering that goes with them.
///
/// ## What collapsing is allowed to hide
/// Nothing the user must act on. Two of these sections carry a **refusal**: applying a custom
/// scope or a subject facet whose volumes are not indexed warns instead of silently returning
/// nothing, and `SearchFilterView` already fixed one round of that warning being unreachable. A
/// disclosure that could swallow it would reintroduce exactly that bug, so the group opens itself
/// and cannot be shut while the warning stands.
///
/// These are source audits. The panel is a SwiftUI `Form` with `@State` disclosure bindings that
/// no unit test can drive, and the alternative — no check at all — is how the ordering and the
/// warning coupling would drift apart in the two hand-maintained platform bodies.
///
/// Version history:
///   1.0 — filter-panel collapse: initial implementation
///   1.1 — 2026-12-13: L124 — ``FilterPersonFieldTests``, which types into the panel itself
///   1.2 — 2026-12-22 (row L170, the owner's answer 789): ``FilterSearchScopeTests``, *Search Scope* in a Keywords search
///         alone
@Suite("Filter panel collapse and ordering")
struct FilterPanelCollapseTests {

    private static func source() throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(
            contentsOf: root.appending(path: "FRUSExplorer/Search/SearchFilterView.swift"),
            encoding: .utf8)
        #expect(text.count > 1_000, "SearchFilterView.swift is implausibly small — did it move?")
        return text
    }

    /// The section order in one platform body, as a list of section-property names.
    private static func order(in body: String, from source: String) throws -> [String] {
        let start = try #require(source.range(of: body))
        let end = try #require(source.range(of: "}", range: source.range(of: "resultPreviewSection",
                                                                        range: start.upperBound..<source.endIndex)!.upperBound..<source.endIndex))
        let slice = source[start.upperBound..<end.lowerBound]
        var names: [String] = []
        for line in slice.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.hasPrefix("//") else { continue }
            for name in ["projectScopeSection", "dateRangeSection", "workingCorpusSection",
                         "customScopeSection", "subjectFacetSection", "volumeScopeSectionMac",
                         "volumeScopeSectioniOS", "personSection", "documentTypeSection",
                         "userTagsSection", "scopeSection", "resultPreviewSection"]
                where trimmed.contains(name) && !names.contains(name) {
                names.append(name)
            }
        }
        return names
    }

    // MARK: - Which groups collapse

    /// A closed set on purpose: collapsing a one-row section costs a click and saves nothing.
    @Test("Exactly the four unbounded groups collapse")
    func onlyTheRightGroupsCollapse() throws {
        let text = try Self.source()
        for group in ["case workingCorpus, customScope, subjectFacet, userTags"] {
            #expect(text.contains(group), "the collapsible set changed — is that deliberate?")
        }
        for section in ["workingCorpusSection", "customScopeSection", "subjectFacetSection",
                        "userTagsSection"] {
            let range = try #require(text.range(of: "private var \(section)"))
            let body = text[range.upperBound...].prefix(1_400)
            #expect(body.contains("collapsibleSection("), "\(section) is not collapsible")
        }
        // And the cheap ones are NOT wrapped — a collapsed one-row section is pure friction.
        for section in ["dateRangeSection", "documentTypeSection", "personSection"] {
            let range = try #require(text.range(of: "private var \(section)"))
            let body = text[range.upperBound...].prefix(900)
            #expect(!body.contains("collapsibleSection("),
                    "\(section) is cheap and should stay open")
        }
    }

    // MARK: - What a collapsed group must not swallow

    /// `customScopeSection` is `scopeWarningName`'s primary host. A refusal inside a shut group is
    /// the same defect as no refusal.
    @Test("A scope refusal forces its group open")
    func scopeRefusalForcesOpen() throws {
        let text = try Self.source()
        let range = try #require(text.range(of: "private var customScopeSection"))
        let body = text[range.upperBound...].prefix(1_400)
        #expect(body.contains("forced: scopeWarningName != nil"))
    }

    /// And the fallback host, which renders the warning precisely when the primary one does not
    /// exist — so its force condition has to carry the same `customScopes.isEmpty` guard.
    @Test("The facet fallback forces open under the same condition it renders under")
    func facetFallbackForcesOpen() throws {
        let text = try Self.source()
        let range = try #require(text.range(of: "private var subjectFacetSection"))
        // A generous window: this section's footer alone is ~250 characters of prose.
        let body = text[range.upperBound...].prefix(2_600)
        #expect(body.contains("forced: customScopes.isEmpty && scopeWarningName != nil"))
        #expect(body.contains("if customScopes.isEmpty, let warning = scopeWarningName"),
                "the render condition moved; the force condition must move with it")
    }

    /// `workingCorpusRow`'s own comment says this is the moment the truncation has to be legible.
    /// Collapsing may not defer that: the group opens itself when coverage is partial, and the
    /// collapsed label carries the capture provenance regardless.
    @Test("Partial coverage forces the corpus group open, and the summary carries provenance")
    func corpusCoverageForcesOpen() throws {
        let text = try Self.source()
        let range = try #require(text.range(of: "private var workingCorpusSection"))
        let body = text[range.upperBound...].prefix(1_400)
        #expect(body.contains("forced: workingCorpusNeedsAttention"))
        #expect(body.contains("summary: workingCorpusSummary"))

        // The force rule covers both a refusal and an incompletely-reachable applied corpus.
        let rule = try #require(text.range(of: "private var workingCorpusNeedsAttention"))
        let ruleBody = text[rule.upperBound...].prefix(600)
        #expect(ruleBody.contains("corpusWarningName != nil"))
        #expect(ruleBody.contains("!resolution.isComplete"))

        // And the collapsed label states what the set IS, not just how many there are.
        let summary = try #require(text.range(of: "private var workingCorpusSummary"))
        #expect(text[summary.upperBound...].prefix(700).contains("sourceDescription"),
                "a collapsed corpus group that hides the truncation is the bug this replaces")
    }

    /// Every collapsible section keeps its explanatory footer — the prose that says what the
    /// group is for sits outside the disclosure, so it reads whether open or shut.
    @Test("Collapsing does not take the footers with it")
    func footersSurvive() throws {
        let text = try Self.source()
        for footer in ["search.scope.custom.footer", "search.corpus.footer",
                       "search.subject.facet.footer"] {
            #expect(text.contains(footer), "\(footer) was lost in the conversion")
        }
    }

    // MARK: - Ordering, on both bodies

    @Test("Working corpora sit above volume scopes, and person above document type")
    func orderingSwaps() throws {
        let text = try Self.source()
        for body in ["private var macBody", "private var iOSBody"] {
            let order = try Self.order(in: body, from: text)
            let corpus = try #require(order.firstIndex(of: "workingCorpusSection"))
            let custom = try #require(order.firstIndex(of: "customScopeSection"))
            let person = try #require(order.firstIndex(of: "personSection"))
            #expect(corpus < custom, "\(body): working corpora must precede volume scopes")

            // `documentTypeSection` is iOS-only since M-4 — see `bothBodiesAgree`. Its ordering
            // rule is asserted where the section exists, rather than dropped: person still holds
            // this Form's only TextField and still has to sit above it.
            if body.contains("iOSBody") {
                let type = try #require(order.firstIndex(of: "documentTypeSection"))
                #expect(person < type,
                        "\(body): person holds the only TextField and must sit higher")
            } else {
                #expect(!order.contains("documentTypeSection"), """
                    macOS re-adopted the popover's Type picker — document type is edited in the \
                    Search window's filter token row now (M-4 §5), and two editors for one field \
                    is what that consolidation removed.
                    """)
            }
        }
    }

    /// The two bodies are hand-maintained forty lines apart and nothing else pins them together.
    /// Accidental divergence here is the standing hazard in this file.
    ///
    /// **Two sections are excluded as INTENTIONAL divergence, which this test's own message asks
    /// for rather than tolerates.** The volume-scope section has always been per-platform. The
    /// document-type section became macOS-absent in M-4: the Search window's filter token row is
    /// now that field's editor, carrying the same three options and the same three tooltips, and
    /// §5 of the design removes the popover's duplicate so document type has one editor per
    /// window. iOS has no token row, so it keeps the section.
    @Test("Both platform bodies order their shared sections identically")
    func bothBodiesAgree() throws {
        let text = try Self.source()
        let mac = try Self.order(in: "private var macBody", from: text)
            .filter { $0 != "volumeScopeSectionMac" }
        let iOS = try Self.order(in: "private var iOSBody", from: text)
            .filter { $0 != "volumeScopeSectioniOS" && $0 != "documentTypeSection" }
        #expect(mac == iOS,
                """
                The platform bodies diverged.
                macOS: \(mac)
                iOS:   \(iOS)
                Intentional divergence is defensible — update this test and say why. Accidental \
                divergence is the bug this catches.
                """)
    }
}

// MARK: - FilterSearchScopeTests

/// Filters offers *Search Scope* only where a Keywords search will read it (the owner's answer 789).
///
/// Until 1.1.1 the section stood in a Meaning search as well, with four choices that search never reads, and with
/// document text off it said *Results will match only in summaries and/or research notes*, which was untrue there. The
/// panel is hosted for real on iPhone, by `Form`'s own count of its sections and rows; which engine each host passes is
/// read in its source, since no test can open the Mac's window.
///
/// Version history:
///   1.0 — 2026-12-22: L170
@Suite("Filters ▸ Search Scope, in a Keywords search alone") @MainActor
struct FilterSearchScopeTests {

    /// A view model over an index with nothing in it, which is all these tests need of one.
    private static func viewModel() async throws -> (vm: SearchViewModel, remove: () -> Void) {
        let fixture = try await PersonIndexFixture()
        return (SearchViewModel(searchService: fixture.service), { fixture.remove() })
    }

    @Test("What a search reads counts as a filter in a Keywords search, and in a Meaning search it doesn't: the glyph stays unlit and Clear isn't offered")
    func whatASearchReadsCountsInKeywordsAlone() async throws {
        let (vm, remove) = try await Self.viewModel()
        defer { remove() }
        vm.documentTypeFilter = .all
        let choices: [(name: String, turnOff: () -> Void, turnOn: () -> Void)] = [
            ("document text", { vm.includeDocumentText = false }, { vm.includeDocumentText = true }),
            ("summaries", { vm.includeSummaries = false }, { vm.includeSummaries = true }),
            ("research notes", { vm.includeNotes = false }, { vm.includeNotes = true }),
            ("front matter", { vm.includeFrontMatter = false }, { vm.includeFrontMatter = true }),
        ]
        for choice in choices { choice.turnOn() }
        for choice in choices {
            choice.turnOff()
            vm.searchMode = .keywords
            #expect(vm.hasActiveFilters, "\(choice.name) is off, and a Keywords search reads it")
            vm.searchMode = .meaning
            #expect(!vm.hasActiveFilters, "\(choice.name) is off, and a Meaning search never reads it")
            choice.turnOn()
        }
        // A filter both engines read counts in both.
        vm.documentTypeFilter = .editorialNotesOnly
        for mode in SearchMode.allCases {
            vm.searchMode = mode
            #expect(vm.hasActiveFilters, "the document type narrows a \(mode.rawValue) search")
        }
    }

    /// The compiler makes each host pass an engine. Only its source says that it's the window's own: the Mac's panel has a
    /// view model of its own, whose engine nothing sets.
    @Test("Both hosts pass the engine their own search runs on")
    func hostsPassTheirOwnEngine() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        for (path, engine) in [("FRUSExplorer/Search/SearchView.swift", "searchMode: vm.searchMode"),
                               ("FRUSExplorer/App/SearchSheet.swift", "searchMode: searchVM.searchMode")] {
            let source = try String(contentsOf: root.appending(path: path), encoding: .utf8)
            let calls = source.components(separatedBy: "SearchFilterView(").dropFirst()
            #expect(calls.count == 1, "\(path) makes the panel \(calls.count) times")
            for call in calls { #expect(call.prefix(300).contains(engine), "\(path) doesn't pass \(engine)") }
        }
    }

    /// The Mac's body can't be hosted by this target, so its source says that the section waits for the same question.
    @Test("Each platform's body asks for the engine before it draws Search Scope")
    func bothBodiesAskForTheEngine() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Search/SearchFilterView.swift"),
                                encoding: .utf8)
        let drawn = source.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.contains("{ scopeSection }") || $0 == "scopeSection" }
        #expect(drawn.count == 2, "the two bodies draw it on \(drawn.count) lines: \(drawn)")
        for line in drawn { #expect(line.hasPrefix("if searchMode == .keywords"), "\(line)") }
    }

    #if os(iOS)
    @Test("In a Meaning search Filters has every section but Search Scope, and with document text off says nothing of it")
    func searchScopeIsLeftOutOfAMeaningSearch() async throws {
        let (vm, remove) = try await Self.viewModel()
        defer { remove() }
        vm.includeDocumentText = true
        let keywords = try await Self.form(vm, in: .keywords)
        let meaning = try await Self.form(vm, in: .meaning)
        #expect(keywords.sections - meaning.sections == 1, "keywords \(keywords), meaning \(meaning)")
        #expect(keywords.rows - meaning.rows == 4, "its four choices: keywords \(keywords), meaning \(meaning)")

        // The held list's two directions run the engine the field runs, so each has what that engine has.
        #expect(try await Self.form(vm, in: SearchLayerDirection.wordsInMatches.fieldEngine) == keywords)
        #expect(try await Self.form(vm, in: SearchLayerDirection.rankByMeaning.fieldEngine) == meaning)

        // With document text off, a Keywords search gains the sentence that says so, and the Clear Filters row.
        vm.includeDocumentText = false
        let narrowed = try await Self.form(vm, in: .keywords)
        #expect(narrowed.rows - keywords.rows == 2, "the sentence and Clear Filters: \(narrowed)")
        #expect(try await Self.form(vm, in: .meaning) == meaning, "a Meaning search doesn't say it")
        #expect(!vm.includeDocumentText, "the choice is kept for the next Keywords search")
    }

    /// Filters hosted in a window of the test host's, and what its form counts.
    private static func form(_ vm: SearchViewModel, in mode: SearchMode) async throws -> Counts {
        let container = try ModelContainer(
            for: Schema(ModelContainer.frusModelTypes),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to host Filters in")
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 700)
        window.rootViewController = UIHostingController(
            rootView: SearchFilterView(vm: vm, searchMode: mode).environment(AppState()).modelContainer(container))
        window.isHidden = false
        window.layoutIfNeeded()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        func form() -> UICollectionView? { all(UICollectionView.self, in: window).first }
        let deadline = ContinuousClock.now.advanced(by: .seconds(20))
        while form().map({ $0.numberOfSections == 0 }) ?? true, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
        let drawn = try #require(form(), "Filters drew no form")
        return Counts(sections: drawn.numberOfSections,
                      rows: (0..<drawn.numberOfSections).reduce(0) { $0 + drawn.numberOfItems(inSection: $1) })
    }

    /// How many sections and rows a form has.
    private struct Counts: Equatable, CustomStringConvertible {
        let sections: Int
        let rows: Int
        var description: String { "\(sections) sections, \(rows) rows" }
    }

    /// Every view of one kind in `view`'s tree, `view` included, outermost first.
    private static func all<Kind: UIView>(_ kind: Kind.Type, in view: UIView) -> [Kind] {
        [view as? Kind].compactMap(\.self) + view.subviews.flatMap { all(kind, in: $0) }
    }
    #endif
}

#if os(iOS)
// MARK: - FilterPersonFieldTests

/// Where Filters has its Person field once a typed name has been looked up: at the top of the form. On an iPhone the form
/// otherwise brings the field only as far up as the keyboard, which then covers the people it found.
///
/// The suite types into the real view, in a window of the test host's scene, over an index of four small volumes
/// (``PersonIndexFixture``).
///
/// Version history:
///   1.0 — 2026-12-13: L124
@Suite("Filters ▸ Person, above the people it finds") @MainActor
struct FilterPersonFieldTests {

    @Test("A name's first people bring the field to the top of Filters, and the letters after them move nothing")
    func fieldStandsAboveItsPeople() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let appState = AppState()
        appState.personMentionStore = try fixture.people()
        let container = try ModelContainer(
            for: Schema(ModelContainer.frusModelTypes),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to host Filters in")
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 520)
        window.rootViewController = UIHostingController(
            rootView: SearchFilterView(vm: SearchViewModel(searchService: fixture.service), searchMode: .keywords)
                .environment(appState).modelContainer(container))
        window.isHidden = false
        window.layoutIfNeeded()
        defer {
            window.endEditing(true)
            window.isHidden = true
            window.rootViewController = nil
        }

        func personField() -> UITextField? {
            Self.all(UITextField.self, in: window).first { $0.placeholder == "Search by person name…" }
        }
        #expect(await Self.settle { personField() != nil })
        let field = try #require(personField())
        let form = try #require(Self.all(UICollectionView.self, in: window).first { field.isDescendant(of: $0) })
        /// How far the field is below the top of what the form shows.
        func depth() -> CGFloat {
            field.convert(field.bounds, to: form).minY - form.contentOffset.y - form.adjustedContentInset.top
        }
        /// The form's rows, a person a row among them.
        func rows() -> Int { (0..<form.numberOfSections).reduce(0) { $0 + form.numberOfItems(inSection: $1) } }
        let (restingDepth, restingRows) = (depth(), rows())
        #expect(restingDepth > 60, "precondition: the field is \(restingDepth) pt down, so there is nowhere to bring it from")

        window.makeKey()
        #expect(field.becomeFirstResponder())
        field.insertText("k")
        #expect(await Self.settle { rows() == restingRows + 2 }, "Adenauer, Konrad and Ayub Khan: \(rows() - restingRows)")
        #expect(await Self.settle { depth() < 30 }, "the field is \(depth()) pt down, over people the keyboard covers")
        // Where VoiceOver is when it types: in a field that is still there, and still has the keyboard.
        #expect(personField() === field)
        #expect(field.isFirstResponder)

        // The reader brings the form down again, and types on.
        form.setContentOffset(CGPoint(x: 0, y: form.contentOffset.y - 80), animated: false)
        let chosenDepth = depth()
        field.insertText("o")
        #expect(await Self.settle { rows() == restingRows + 1 }, "Adenauer, Konrad: \(rows() - restingRows)")
        try await Task.sleep(for: .milliseconds(400))
        #expect(abs(depth() - chosenDepth) < 1, "the form moved from \(chosenDepth) to \(depth()) pt as the reader typed")
    }

    /// Every view of one kind in `view`'s tree, `view` included, outermost first.
    private static func all<Kind: UIView>(_ kind: Kind.Type, in view: UIView) -> [Kind] {
        [view as? Kind].compactMap(\.self) + view.subviews.flatMap { all(kind, in: $0) }
    }

    /// Lets the main queue run until `condition` holds or 20 s pass, and returns whether it held.
    private static func settle(until condition: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(20))
        while ContinuousClock.now < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return condition()
    }
}
#endif
