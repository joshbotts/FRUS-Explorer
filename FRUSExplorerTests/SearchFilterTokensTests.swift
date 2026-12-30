// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import Testing
@testable import FRUSExplorer

/// The macOS Search window's filter token row (UI review M-4, design option 3a).
///
/// ## What is worth testing
/// Not that a token appears — that is a `compactMap`. What matters is the pair of claims the design
/// rests on, both of which are falsifiable:
///
/// 1. **"An absent token means the default."** That is what licenses removing the always-visible
///    Type chips, so it has to hold for every field including the two that had chips.
/// 2. **"No filters — all types, front matter included, everything indexed."** That sentence is
///    what licenses removing the chips *without losing honesty*, and it is a claim that can be
///    false: `SearchParameters` carries four narrowings no token represents, and a question, or a
///    search inside a held list, covers something else (#2385).
///
/// Version history:
///   1.0 — M-4 / design option 3a
///   1.1 — 2026-12-28 (row L184, #2385): the sentence for each thing a search can cover, and what Advanced…'s help names
///   1.2 — 2026-12-30 (row L196, the owner's answer 1035): **+ Filter** offers each search what can narrow it, and its help
///         names what it offers
@Suite("Search filter tokens")
struct SearchFilterTokensTests {

    /// A parameter set with nothing narrowing it.
    private func defaults() -> SearchParameters {
        SearchParameters(keywords: "wristonization")
    }

    private let noLabels = SearchFilterTokens.Labels()

    // MARK: - Absence is the default

    @Test("nothing set means no tokens at all")
    func atRestHasNoTokens() {
        #expect(SearchFilterTokens.tokens(parameters: defaults(), labels: noLabels).isEmpty)
    }

    /// Rewritten for #1023. It compared `addable.count` to `SearchFilterField.allCases.count` —
    /// both sides moved together, so adding a case gave a green test that proved nothing. It now
    /// names the fields, so a new one has to be classified deliberately rather than counted.
    ///
    /// Since row L196 what the search covers decides one of them: a question to the whole series never finds front matter, so
    /// that filter did nothing there and is not offered. A held list may hold front matter, so there it is.
    @Test("every editable field that can narrow the search can be added when none is active, and only those",
          arguments: SearchFilterTokens.Coverage.allCases)
    func everyEditableFieldIsAddable(coverage: SearchFilterTokens.Coverage) {
        let addable = Set(SearchFilterTokens.addableFields(parameters: defaults(), labels: noLabels, over: coverage))
        let frontMatter: Set<SearchFilterField> = coverage == .meaning ? [] : [.frontMatter]
        #expect(addable == frontMatter.union([.date, .years, .volume, .person, .tags, .type, .subject]), """
            The + Filter menu offers \(addable.map(\.rawValue).sorted()). A field belongs here only \
            if it has an editor to open; `.topic` comes from the Subject Explorer and has none, so \
            listing it would put a permanently disabled row in the menu.
            """)
        #expect(!addable.contains(.topic))
        for field in addable {
            #expect(field.editor != .elsewhere, "\(field.rawValue) has no editor but is offered")
        }
    }

    /// The help named every field over every search, front matter with them, and *subject* where the menu's own row says
    /// *Subject area*. Read from the menu's names, so that a field added to one and not to the other fails here.
    @Test("+ Filter's help names each field it offers, in the menu's order and words, and no other",
          arguments: SearchFilterTokens.Coverage.allCases)
    func addHelpNamesWhatIsOffered(coverage: SearchFilterTokens.Coverage) throws {
        let help = SearchFilterTokens.addHelp(over: coverage)
        let offered = SearchFilterTokens.addableFields(parameters: defaults(), labels: noLabels, over: coverage)
        var rest = help[...]
        for field in offered {
            let name = field.displayName.lowercased()
            let found = try #require(rest.range(of: name), "\(field.rawValue) is offered, and the help doesn't name it in its place: \(help)")
            rest = rest[found.upperBound...]
        }
        for field in SearchFilterField.allCases where !offered.contains(field) && field != .topic {
            #expect(!help.contains(field.displayName.lowercased()), "the help names \(field.rawValue), which isn't offered: \(help)")
        }
        #expect(help.components(separatedBy: ",").count == offered.count, "a comma for each field but the last: \(help)")
    }

    /// A filter in force keeps its token whatever the search covers, since the token is how the reader takes it off.
    @Test("a front-matter filter that is on keeps its token over a question, though the menu would not offer it")
    func frontMatterTokenStaysOverAQuestion() {
        var params = defaults()
        params.includeFrontMatter = false
        #expect(SearchFilterTokens.tokens(parameters: params, labels: noLabels).map(\.field) == [.frontMatter])
    }

    /// The complement: a field with no editor still produces a token, because the token is how a
    /// filter says it is in force and how it is removed.
    @Test("a topic filter produces a token even though it has no editor")
    func topicFiltersAreVisibleAndRemovable() {
        var params = defaults()
        params.subjectRef = "rec00812a40defabcb"
        params.subjectName = "Berlin blockade"
        let tokens = SearchFilterTokens.tokens(parameters: params, labels: noLabels)
        let topic = tokens.first { $0.field == .topic }
        #expect(topic?.value == "Berlin blockade", """
            A topic filter must show its own name. Got \(topic?.value ?? "no token") — and a filter \
            in force with nothing on screen naming it is the failure this row exists to prevent.
            """)
        #expect(SearchFilterField.topic.editor == .elsewhere)
    }

    @Test("the two fields that used to have permanent chips are absent at their defaults")
    func defaultsProduceNoToken() {
        var params = defaults()
        params.documentTypeFilter = .all
        params.includeFrontMatter = true

        #expect(SearchFilterTokens.value(for: .type, parameters: params, labels: noLabels) == nil,
                "Type shows a token at `.all` — then 'an absent token means the default' is false for the one field the design removed a permanent control for")
        #expect(SearchFilterTokens.value(for: .frontMatter, parameters: params, labels: noLabels) == nil,
                "front matter shows a token while included, which is its default")
    }

    @Test("each field away from its default produces exactly one token")
    func nonDefaultsProduceTokens() {
        var params = defaults()
        params.documentTypeFilter = .editorialNotesOnly
        params.includeFrontMatter = false
        // #308's subject bucket. Its value is resolved from the bundled vocabulary rather than
        // from a `Labels` field, so it is set here and not there.
        params.subjectBucket = 0

        let tokens = SearchFilterTokens.tokens(
            parameters: params,
            labels: SearchFilterTokens.Labels(date: "1961 – 1963", years: "1962",
                                              volume: "frus1961-63v06", person: "Rusk",
                                              tags: "To read"))
        #expect(tokens.count == 8, "expected all eight, got \(tokens.map(\.field.rawValue))")
        #expect(SearchFilterTokens.addableFields(parameters: params, labels:
            SearchFilterTokens.Labels(date: "1961 – 1963", years: "1962",
                                      volume: "frus1961-63v06", person: "Rusk",
                                      tags: "To read"), over: .library).isEmpty,
                "+ Filter still offers a field that already has a token")
    }

    @Test("tokens keep a stable order as values change")
    func orderIsStable() {
        var params = defaults()
        params.documentTypeFilter = .documentsOnly
        let withDate = SearchFilterTokens.tokens(
            parameters: params, labels: SearchFilterTokens.Labels(date: "1961 – 1963"))
        // Date is declared before Type, so it leads regardless of which was set first. A row
        // ordered by "recently added" moves a token the reader is about to click.
        #expect(withDate.map(\.field) == [.date, .type])
    }

    // MARK: - The honesty claim

    @Test("the at-rest line states the default only when the default is true")
    func atRestCaptionIsHonestWhenNothingNarrows() {
        let caption = SearchFilterTokens.atRestCaption(parameters: defaults())
        #expect(caption.contains("everything indexed"))
    }

    /// The words are the owner's. What this holds is that each is true of its search: a question finds no front matter and
    /// isn't limited to the volumes on the Mac, and a held list is named by the row above, front matter in it or not.
    @Test("the at-rest line says what each kind of search covers, and only a search of the library says it covers everything indexed (#2385)")
    func atRestCaptionFollowsWhatTheSearchCovers() {
        let words = SearchFilterTokens.atRestCaption(parameters: defaults(), over: .library)
        let question = SearchFilterTokens.atRestCaption(parameters: defaults(), over: .meaning)
        let held = SearchFilterTokens.atRestCaption(parameters: defaults(), over: .heldList)
        #expect(words == "no filters — all types, front matter included, everything indexed")
        #expect(question == "no filters — documents and editorial notes")
        #expect(held == "no filters")
        for sentence in [question, held] {
            #expect(!sentence.contains("front matter") && !sentence.contains("indexed"), "\(sentence)")
        }
    }

    @Test("what narrows a search and has no token is named whatever the search covers", arguments: SearchFilterTokens.Coverage.allCases)
    func residualIsNamedWhateverTheSearchCovers(coverage: SearchFilterTokens.Coverage) {
        var params = defaults()
        params.documentIds = ["frus1961-63v06/d1"]
        for hasTokens in [false, true] {
            #expect(SearchFilterTokens.caption(parameters: params, hasTokens: hasTokens, over: coverage)
                    == "also narrowed by a document scope — see Advanced")
        }
        #expect(SearchFilterTokens.caption(parameters: defaults(), hasTokens: true, over: coverage) == nil,
                "a token says it all")
    }

    /// A Mac's tooltip, so its source is what a test can read. The document type left the panel for the token row (M-4), and
    /// the help went on naming it; Search Scope is there for a keyword search alone since row L170.
    @Test("Advanced…'s help names what its panel has for every search, or has once the reader has made some (#2385)")
    func advancedHelpNamesWhatItsPanelHas() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let window = try String(contentsOf: root.appending(path: "FRUSExplorer/App/SearchSheet.swift"), encoding: .utf8)
        let key = try #require(window.range(of: "localized: \"search.filter.advanced.help.v2\","), "the help has another key")
        let open = try #require(window.range(of: "defaultValue: \"", range: key.upperBound..<window.endIndex))
        let close = try #require(window.range(of: "\"", range: open.upperBound..<window.endIndex))
        let help = String(window[open.upperBound..<close.lowerBound])
        for absent in ["document type", "search scope"] {
            #expect(!help.localizedCaseInsensitiveContains(absent), "the panel has no \(absent) for every search: \(help)")
        }
        let filters = try String(contentsOf: root.appending(path: "FRUSExplorer/Search/SearchFilterView.swift"), encoding: .utf8)
        let mac = try #require(filters.range(of: "private var macBody: some View {"))
        let ios = try #require(filters.range(of: "private var iOSBody: some View {", range: mac.upperBound..<filters.endIndex))
        let panel = filters[mac.upperBound..<ios.lowerBound].split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.hasPrefix("//") }
        for (named, section) in [("date", "dateRangeSection"), ("subject", "subjectFacetSection"), ("volume", "volumeScopeSectionMac"),
                                 ("person", "personSection"), ("tags", "userTagsSection"), ("working corpora", "workingCorpusSection")] {
            #expect(help.contains(named), "the help stopped naming \(named): \(help)")
            #expect(panel.contains { $0.contains(section) }, "the panel has no \(section), and its help names \(named)")
        }
    }

    @Test("a working corpus is not 'everything indexed'")
    func documentScopeContradictsTheCaption() {
        var params = defaults()
        params.documentIds = ["frus1961-63v06/d1", "frus1961-63v06/d2"]

        #expect(SearchFilterTokens.tokens(parameters: params, labels: noLabels).isEmpty,
                "precondition: no token represents a document scope — that is why the caption matters")
        let caption = SearchFilterTokens.atRestCaption(parameters: params)
        #expect(!caption.contains("everything indexed"), """
            The row claims the whole corpus is being searched while an applied working corpus or a \
            project gate is narrowing it to a fixed document set. That sentence is the entire \
            licence for removing the always-visible Type chips; if it can be false the design's \
            honesty argument fails with it.
            """)
        #expect(caption.contains("Advanced"),
                "having said something is in force, the row must say where to find it")
    }

    @Test("a residual is named even when tokens are present")
    func residualIsStatedBesideTokens() {
        // The case a caption gated on `tokens.isEmpty` misses, and the reason `caption(_:hasTokens:)`
        // takes that flag rather than inferring it: a Date token beside an applied working corpus.
        // The corpus is the STRONGER narrowing and the token row is the surface that replaced the
        // disclosure chips, so saying only "Date · 1948" is a disclosure regression.
        var params = defaults()
        params.documentIds = ["frus1948v03/d17"]

        let caption = SearchFilterTokens.caption(parameters: params, hasTokens: true, over: .library)
        #expect(caption != nil,
                "a document scope went unstated because a token happened to be on screen")
        #expect(caption?.contains("Advanced") == true)
    }

    @Test("tokens with nothing residual need no caption at all")
    func noCaptionWhenTokensTellTheWholeTruth() {
        var params = defaults()
        params.documentTypeFilter = .documentsOnly
        #expect(SearchFilterTokens.caption(parameters: params, hasTokens: true, over: .library) == nil,
                "a redundant sentence beside a self-explanatory token is noise in a row this review calls dense")
    }

    @Test("each residual narrowing is named, and only when present")
    func residualsAreDetected() {
        var params = defaults()
        #expect(SearchFilterTokens.residualNarrowings(parameters: params).isEmpty)

        params.phrase = "supply chains"
        #expect(SearchFilterTokens.residualNarrowings(parameters: params) == [.phrase])

        params.excludedTerms = ["draft"]
        params.prefixWildcard = "wrist"
        params.documentIds = ["frus1961-63v06/d1"]
        #expect(Set(SearchFilterTokens.residualNarrowings(parameters: params))
                == Set([.documentScope, .phrase, .excludedTerms, .prefixWildcard]))
    }

    @Test("an empty project exclusion is not a narrowing, but a populated one is")
    func projectExclusionFollowsThePipelineContract() {
        var params = defaults()
        params.excludeDocumentIds = []
        #expect(SearchFilterTokens.residualNarrowings(parameters: params).isEmpty, """
            An EMPTY exclusion announced itself as a filter. The pipeline's own contract \
            (IndexingPipeline.swift, "an empty *exclusion* is a no-op, not 'match nothing'") makes \
            this the opposite of `documentIds`, where empty means match nothing — so this one is \
            tested non-empty and that one non-nil.
            """)

        params.excludeDocumentIds = ["frus1948v03/d17"]
        #expect(SearchFilterTokens.residualNarrowings(parameters: params) == [.projectExclusion],
                "a NOT IN over every already-read document was named by nothing in the window")
    }

    @Test("an empty excluded-terms list is not a narrowing")
    func emptyExcludedTermsIsNotResidual() {
        var params = defaults()
        params.excludedTerms = []
        #expect(SearchFilterTokens.residualNarrowings(parameters: params).isEmpty,
                "an empty array read as 'excluded terms in force' would make the caption cry wolf on every search")
    }

    // MARK: - Editors

    @Test("no token promises an editor the app does not have")
    func everyEditorExists() {
        // Years is the case: `facetYearKeys` has no editor anywhere in `SearchFilterView` — the
        // facet panel is its only producer. A chevron opening nothing is the defect class this
        // review keeps finding, so the field routes to the panel instead.
        #expect(SearchFilterField.years.editor == .facetPanel)
        // Type and front matter lose their popover controls in this change, so they must carry
        // their own menus or they become unreachable on macOS.
        #expect(SearchFilterField.type.editor == .inlineMenu)
        #expect(SearchFilterField.frontMatter.editor == .inlineMenu)
        // The remaining four are sections of the Advanced popover, which is the editor they open.
        for field in [SearchFilterField.date, .volume, .person, .tags] {
            #expect(field.editor == .advancedPopover, "\(field.rawValue) lost its editor")
        }
    }

    /// One set of names for one choice (the owner's answers 822 and 832). The Mac had names of its own until 1.1.1, and a
    /// chip on iPhone and iPad said *Documents*, which is a row in Facets.
    @Test("The type token, the chip and Filters give a choice of document type one name")
    @MainActor func typeNames() async throws {
        #expect(DocumentTypeFilter.all.searchName == "All")
        #expect(DocumentTypeFilter.documentsOnly.searchName == "Documents only")
        #expect(DocumentTypeFilter.editorialNotesOnly.searchName == "Editorial notes only")
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let vm = SearchViewModel(searchService: fixture.service)
        for choice in [DocumentTypeFilter.documentsOnly, .editorialNotesOnly] {
            let token = SearchFilterTokens.tokens(parameters: SearchParameters(documentTypeFilter: choice), labels: .init())
            #expect(token == [SearchFilterToken(field: .type, value: choice.searchName)])
            vm.documentTypeFilter = choice
            #expect(vm.activeNarrowings.map(\.label) == [choice.searchName])
        }
        #expect(SearchFilterTokens.tokens(parameters: SearchParameters(), labels: .init()).isEmpty, "the default is no token")
    }

    /// Until 1.1.1 Settings had a third set of names, *Documents & Editorial Notes* and *Primary Documents Only* among them,
    /// and said nothing of front matter.
    @Test("Settings gives the default document type Search's names in its own capitals, and says what Documents Only leaves out")
    func settingsNames() throws {
        let choices = [DocumentTypeFilter.all, .documentsOnly, .editorialNotesOnly]
        #expect(choices.map(\.settingsName) == ["All", "Documents Only", "Editorial Notes Only"])
        #expect(choices.map { $0.settingsName.lowercased() } == choices.map { $0.searchName.lowercased() })
        #expect(DocumentTypeFilter.documentsOnlySettingsNote.lowercased() == DocumentTypeFilter.documentsOnlyNote.lowercased())
        // What the pane draws and stores: these names, this sentence, and the values that Search reads back.
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Settings/SettingsView.swift")
        let pane = try String(contentsOf: url, encoding: .utf8)
        #expect(pane.contains("Text(choice.settingsName).tag(choice.rawValue)"))
        #expect(pane.contains("Text(DocumentTypeFilter.documentsOnlySettingsNote)"))
        #expect(choices.map(\.rawValue) == ["all", "documentsOnly", "editorialNotesOnly"])
    }
}

#if os(iOS)
// MARK: - NarrowingChipLabelTests

/// The ✕ on a filter's chip keeps its size beside the words at every text size (the owner's answer 860).
///
/// ## The defect it stops
/// The ✕ was 8 points whatever the text size, so at the largest the words of *Narrowed by* grew more than threefold and the ✕
/// beside them stayed a speck.
///
/// ## What it measures
/// The chip's width less its words' own, which leaves the ✕ and 19 points that don't grow: the gap before it and the
/// chip's margins. That is compared with how tall the same words are, at each size and at the usual one.
///
/// Version history:
///   1.0 — 2026-12-23: L170
@Suite("The ✕ on a filter's chip grows with its words (L170)") @MainActor
struct NarrowingChipLabelTests {

    /// How big `view` is at `size` with all the room it wants.
    private static func extent(of view: some View, at size: DynamicTypeSize) -> CGSize {
        UIHostingController(rootView: view.dynamicTypeSize(size)).sizeThatFits(in: CGSize(width: 5_000, height: 1_000))
    }

    /// How wide the chip's ✕ is at `size`, and how tall its words are.
    private static func cross(at size: DynamicTypeSize) -> (width: CGFloat, words: CGFloat) {
        let text = "Oct 16, 1962 – Oct 28, 1962", words = extent(of: Text(text).font(.caption), at: size)
        return (extent(of: NarrowingChipLabel(text: text), at: size).width - words.width - 19, words.height)
    }

    @Test("At every text size the ✕ is as big beside its words as it is at the usual one", arguments: DynamicTypeSize.allCases)
    func theCrossGrowsWithTheWords(_ size: DynamicTypeSize) throws {
        let usual = Self.cross(at: .large), here = Self.cross(at: size)
        #expect((6...12).contains(usual.width), "at the usual size the ✕ is \(usual.width) points wide")
        let grown = here.width / usual.width, words = here.words / usual.words
        // Where the words didn't grow, a ✕ of one size would pass.
        if size == .accessibility5 { try #require(words > 2.5, "precondition: the largest words are only \(words) times as tall") }
        #expect(abs(grown / words - 1) < 0.2, "the words are \(words) times as tall, and the ✕ \(grown) times as wide")
    }
}
#endif
