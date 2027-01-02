// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation

// MARK: - ToolbarAccessibilityAuditTests

/// Source-tree gate for the R-8 toolbar rule: **a toolbar item's name must live inside
/// its `label:` closure.**
///
/// ## What this catches that a UI test cannot
/// `ToolbarOverflowAccessibilityTests` proves the rule for one control on one screen. The
/// rule applies to every toolbar item in the app, and the failure mode is silent: an
/// icon-only item reads correctly in the bar and only mis-announces once the toolbar
/// happens to overflow — which depends on device width, Dynamic Type and how many items
/// a later change adds. Measured on iPad (iPadOS 26.5): the overflow row re-derives its
/// name from the label closure's content, so `Image(systemName: "chart.bar.xaxis")` +
/// `.accessibilityLabel("Analysis Tools")` announces "chart bar xaxis". `Label(name,
/// systemImage:)` announces `name` in both representations and still renders icon-only in
/// the bar. See `ControlHelpModifier`'s toolbar rule.
///
/// This scan therefore fails the suite for any *new* `ToolbarItem` whose label closure
/// opens with a bare `Image(systemName:)`.
///
/// ## Known exceptions
/// ``knownImageOnlyToolbarLabels`` records the sites this wave did not convert, with the
/// reason. It is an exception list, not permission: adding to it is a decision to leave a
/// control mis-announcing when its toolbar overflows. It has been empty since row L186.
///
/// Version history:
///   1.0 — Wave R / R-8: initial implementation
///   1.1 — 2026-12-28 (row L186, #2421): no exception is left
///   1.2 — 2026-12-31 (row L201, #2428): the Mac's three buttons that said by their color alone that they were on
///   1.3 — 2026-12-31 (row L217): and the one that opens the list beside a document's cross-references; and the menu that shows one kind
///          of source alone on *Series Maps* (`aKindOfSourceHasAMenu`); and a graph's list that hides no card
///          (`theGraphsListHidesNoCard`)
struct ToolbarAccessibilityAuditTests {

    // MARK: - Roots

    private static let projectRoot: URL = {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }()

    private static let sourceRoot: URL =
        projectRoot.appendingPathComponent("FRUSExplorer")

    /// Files allowed to keep image-only toolbar labels, with the count expected in each. None does: the last three were
    /// the buttons over the Mac Corpus Browser's sidebar, which R-8 could not verify and row L186 named, where the
    /// toolbar's » menu had listed them as three blank lines.
    ///
    /// The count is part of the contract: one image-only label more in a file listed here fails the test rather than
    /// being absorbed silently.
    static let knownImageOnlyToolbarLabels: [String: Int] = [:]

    // MARK: - Test

    /// The Research rail's button in the Mac's two windows, and Search's *Facets*, turned blue when they were on and told
    /// VoiceOver nothing, beside *Checklist* and *Select*, which say "On" or "Off" (L201, #2428). The button that opens the list
    /// beside a document's cross-references, on an iPad and a Mac, didn't say it by its color either (L217). Read from the
    /// source, since nothing on the Mac runs a unit test. That the words are asked for doesn't say that they arrive: an iPad's bar
    /// takes a button's name alone, so its button has the state there (`OnOrOff`), and
    /// `AuxWindowCloseTests.testTheGraphsListButtonSaysWhetherTheListIsOpen` reads it from the bar.
    @Test("The buttons whose color says they're on say so to VoiceOver as well", arguments: [
        ("App/MainWindowView.swift", "researchPanelVisible"), ("App/MacDocumentView.swift", "researchPanelVisible"),
        ("App/SearchSheet.swift", "showFacetPanel"), ("CrossReference/CrossReferenceGraphView.swift", "showReferenceList")])
    func colorIsNotTheOnlySign(_ file: String, _ state: String) throws {
        let code = NaturalLanguageReadinessScanTests.code(
            try String(contentsOf: Self.sourceRoot.appendingPathComponent(file), encoding: .utf8))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let press = try #require(code.range(of: "\(state).toggle()"), "\(file) has no button that turns \(state) on and off")
        let button = code[press.upperBound...].prefix(1_200)
        try #require(button.contains("(\(state) ? Color.accentColor : "), "precondition: the button's color says whether it's on")
        // The first three stand in the Mac's own windows. The graph's is in an iPad's bar as well.
        let asked = file.hasPrefix("App/") ? ".speaksWhetherOn(\(state))" : ".speaksWhetherOn(\(state), inABarAs: "
        #expect(button.contains(asked), "\(file): VoiceOver isn't told whether \(state) is on")
    }

    /// The state comes after the name, as VoiceOver would say a name and its value (L217).
    @Test("A button in a bar says its name, and then On or Off")
    func aBarsButtonSaysItsState() {
        #expect(OnOrOff.name("Toggle reference list", isOn: true) == "Toggle reference list, On")
        #expect(OnOrOff.name("Toggle reference list", isOn: false) == "Toggle reference list, Off")
    }

    /// Only their colors told the kinds of source apart on *Series Maps*, so a menu beside *Color by* shows one of them alone (L217, the
    /// owner's answer 1126). What is in color then goes by one mask, and what is said of the reader's scope by the scope itself. These are
    /// read from the source: the lines are the view's own, and one that read the other mask would give a wrong count and break nothing.
    @Test("A kind of source can be shown alone on Series Maps, by its name, and the scope's own lines still count the scope")
    func aKindOfSourceHasAMenu() throws {
        let code = NaturalLanguageReadinessScanTests.code(
            try String(contentsOf: Self.sourceRoot.appendingPathComponent("Semantic/Map/SemanticMapSpikeView.swift"), encoding: .utf8))
        func braces(_ header: String) throws -> Substring {
            let start = try #require(code.range(of: header), "the maps' page has no \(header)")
            let body = try #require(NaturalLanguageReadinessScanTests.braceBody(in: code, after: start.upperBound), "\(header) has no body")
            return code[body]
        }
        for header in ["private var showsScopeLine: Bool", "private func scopeLine(_ scopable: Set<String>) -> some View",
                       "private var readerSetCaption: some View", "private var readerSetScopeSentence: String?",
                       "private var termScopeSentence: String?", "private var dateRangeScopeSentence: String?",
                       "private var requestedVolumes: (ids: [String]?, name: String?)", "private var readersPlateScope: SemanticMapPlateScope?"] {
            let body = try braces(header)
            #expect(body.contains("model.readersScope") && !body.contains(/model\.scope\b/), "\(header) counts what is in color as the scope")
        }
        for header in ["private func exportRegionsCSV()", "private func exportMapFigure(_ format: AnalyticsFigureFormat)",
                       "private func chronologyProvenance(", "private func graphProvenance("] {
            let body = try braces(header)
            #expect(body.contains(/model\.scope\b/) && body.contains("scopeLabel: exportScopeLabel") && !body.contains("readersScope"),
                    "\(header) doesn't count what is in color, or doesn't name it")
        }
        #expect(try braces("private var lensRow: some View").split(separator: "kindMenu").count == 3, "the menu stands in the row at every text size")
        #expect(code.contains("kindRawValue: model.shownKind?.rawValue"), "another device, or the window opened again, shows every kind")
        let menu = try braces("struct SemanticMapKindMenu: View")
        #expect(menu.contains(".accessibilityValue(shown?.name() ?? lens.allKindsName)"), "VoiceOver isn't told which kind is shown")
    }

    /// VoiceOver has a graph's documents as a list (Q3), which stands in place of the canvas. On an iPhone the card of the document chosen
    /// floats over the canvas, in one stack with it. With the list in place of the stack, VoiceOver couldn't reach the card's *Recenter*
    /// and *View Document* (L217).
    @Test("VoiceOver's list of a graph's documents stands in place of the canvas alone, and not of the card over it")
    func theGraphsListHidesNoCard() throws {
        let code = MaskedSwift(try String(contentsOf: Self.sourceRoot.appendingPathComponent("CrossReference/CrossReferenceGraphView.swift"), encoding: .utf8))
            .compiled(for: .iOS).code
        let replaced = ["GeometryReader", "ZStack"].map { name in
            code.wordOffsets(name).compactMap { code.call(named: name, at: $0) }
                .filter { code.modifierChain(after: $0.end).contains { $0.name == "accessibilityRepresentation" } }.count
        }
        #expect(replaced == [1, 0], "the list stands in place of \(replaced[0]) canvases and \(replaced[1]) stacks")
    }

    @Test("ToolbarAccessibilityAudit: no toolbar item uses a bare Image(systemName:) as its label")
    func toolbarItemsNameThemselvesInTheirLabelClosure() throws {
        let findings = try Self.scanForImageOnlyToolbarLabels()

        var grouped: [String: [Int]] = [:]
        for finding in findings {
            grouped[finding.fileName, default: []].append(finding.line)
        }

        var violations: [String] = []
        for (fileName, lines) in grouped.sorted(by: { $0.key < $1.key }) {
            let allowed = Self.knownImageOnlyToolbarLabels[fileName] ?? 0
            if lines.count > allowed {
                let locations = lines.sorted().map(String.init).joined(separator: ", ")
                violations.append(
                    "\(fileName): \(lines.count) image-only toolbar label(s) at line(s) \(locations) "
                    + "— \(allowed) allowed"
                )
            }
        }
        // A shrinking exception list should be tightened, not left stale.
        for (fileName, allowed) in Self.knownImageOnlyToolbarLabels.sorted(by: { $0.key < $1.key }) {
            let actual = grouped[fileName]?.count ?? 0
            if actual < allowed {
                violations.append(
                    "\(fileName): only \(actual) image-only toolbar label(s) remain but \(allowed) are "
                    + "allowed — lower the count in knownImageOnlyToolbarLabels"
                )
            }
        }

        #expect(violations.isEmpty, Comment(rawValue: """
            Toolbar items must name themselves inside their `label:` closure:

                label: { Label(name, systemImage: "…") }      ✅
                label: { Image(systemName: "…") }             ❌

            When iPadOS collapses a toolbar item into the navigation-bar overflow it
            re-derives the row's accessible name from the label closure's content, so an
            `.accessibilityLabel` / `.controlHelp` applied outside it is discarded and
            VoiceOver reads the raw SF Symbol string. A bare `Label` still renders
            icon-only in the bar, so this costs nothing visually — and do NOT add
            `.labelStyle(.iconOnly)`, which strips the text the overflow needs.

            \(violations.joined(separator: "\n"))
            """))
    }

    /// The audit finds at least the sites it is meant to police — a scanner that silently
    /// stopped matching (a SwiftUI syntax change, a moved directory) would otherwise turn
    /// this suite green by finding nothing at all.
    @Test("ToolbarAccessibilityAudit: the scanner still recognises toolbar label closures")
    func scannerIsNotVacuous() throws {
        let scannedItems = try Self.countToolbarItems()
        #expect(scannedItems > 50, Comment(rawValue:
                "Expected the scan to walk many ToolbarItem declarations, found \(scannedItems). "
                + "The scanner has probably stopped matching and its green result means nothing."))
    }

    // MARK: - Scanner

    /// One image-only toolbar label.
    struct Finding {
        /// The source file's base name.
        let fileName: String
        /// 1-based line of the enclosing `ToolbarItem` declaration.
        let line: Int
    }

    /// Every Swift file under the app source root.
    private static func sourceFiles() throws -> [URL] {
        try FileManager.default
            .subpathsOfDirectory(atPath: sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
            .map { sourceRoot.appendingPathComponent($0) }
    }

    /// Scans every source file for `ToolbarItem`/`ToolbarItemGroup` bodies containing a
    /// `label:` closure that opens with `Image(systemName:`.
    static func scanForImageOnlyToolbarLabels() throws -> [Finding] {
        var findings: [Finding] = []
        for url in try sourceFiles() {
            let source = try String(contentsOf: url, encoding: .utf8)
            for (body, line) in toolbarItemBodies(in: source) where hasImageOnlyLabel(body) {
                findings.append(Finding(fileName: url.lastPathComponent, line: line))
            }
        }
        return findings
    }

    /// How many toolbar item declarations the scanner walked — the anti-vacuity measure.
    static func countToolbarItems() throws -> Int {
        var count = 0
        for url in try sourceFiles() {
            count += toolbarItemBodies(in: try String(contentsOf: url, encoding: .utf8)).count
        }
        return count
    }

    /// Brace-matched bodies of every `ToolbarItem(...)`/`ToolbarItemGroup(...)` trailing
    /// closure in `source`, paired with the 1-based line the declaration starts on.
    private static func toolbarItemBodies(in source: String) -> [(body: Substring, line: Int)] {
        let chars = Array(source)
        var results: [(Substring, Int)] = []
        var searchStart = source.startIndex

        while let declRange = source.range(of: #"ToolbarItem(Group)?\s*\("#,
                                           options: .regularExpression,
                                           range: searchStart..<source.endIndex) {
            searchStart = declRange.upperBound

            // Step past the argument list, then take the trailing closure.
            var index = source.distance(from: source.startIndex, to: declRange.upperBound)
            var depth = 1
            while index < chars.count, depth > 0 {
                if chars[index] == "(" { depth += 1 }
                if chars[index] == ")" { depth -= 1 }
                index += 1
            }
            guard let open = chars[index...].firstIndex(of: "{") else { continue }
            var close = open + 1
            depth = 1
            while close < chars.count, depth > 0 {
                if chars[close] == "{" { depth += 1 }
                if chars[close] == "}" { depth -= 1 }
                close += 1
            }
            guard close <= chars.count else { continue }

            let bodyStart = source.index(source.startIndex, offsetBy: open)
            let bodyEnd = source.index(source.startIndex, offsetBy: close)
            let line = source[source.startIndex..<declRange.lowerBound]
                .reduce(into: 1) { total, character in if character == "\n" { total += 1 } }
            results.append((source[bodyStart..<bodyEnd], line))
        }
        return results
    }

    /// Whether a toolbar item body contains a `label:` closure whose first expression is a
    /// bare `Image(systemName:)`. Interleaved comment lines are skipped, so documenting
    /// the rule at the call site does not defeat the check.
    private static func hasImageOnlyLabel(_ body: Substring) -> Bool {
        // `(?s)` so a `/* … */` comment may span lines; `NSString.CompareOptions` has no
        // dot-matches-newline flag, only the inline one.
        let pattern = #"(?s)label:\s*\{\s*(?:(?://[^\n]*\n|/\*.*?\*/)\s*)*Image\(systemName:"#
        return body.range(of: pattern, options: [.regularExpression]) != nil
    }
}

// MARK: - ResearchRailToggleTintSourceTests

/// The iPad Research-rail toggle asks for the accent colour where the toolbar reads it (#1761).
///
/// A toolbar draws its items' glyphs itself and does not read a `.foregroundStyle` set inside the item's `Label`:
/// asked for that way, the toggle's glyph was drawn black with the rail open, in S1's `research-rail` (iOS 27.0) and
/// the build-47 device frame. `.tint` on the button is read: measured by pixel on an iPad Pro 13-inch (M5) simulator
/// under iOS 27.0, the glyph is accent blue with the rail open and black with it closed. That measurement cannot run
/// here, so the source is held to the shape that was measured.
///
/// Version history:
///   1.0 — 2026-10-21: #1761
struct ResearchRailToggleTintSourceTests {

    private typealias Scan = NaturalLanguageReadinessScanTests

    @Test("The rail toggle tints its button, which the toolbar reads, and colours nothing inside its label")
    func railToggleTintsItsButton() throws {
        let source = Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: "FRUSExplorer/DocumentView/DocumentView.swift"),
                                          encoding: .utf8))
        let start = try #require(source.range(of: "private func documentToolbar(vm: DocumentViewModel) -> some ToolbarContent"),
                                 "documentToolbar(vm:) is no longer in DocumentView.swift")
        let toolbar = source[try #require(Scan.braceBody(in: source, after: start.upperBound))]
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(toolbar.contains("Label(Self.researchRailName, systemImage: \"doc.text.magnifyingglass\") } "
                                 + ".tint(railToggleActive ? Color.accentColor : Color.primary)"),
                "the toggle's button no longer takes the tint the toolbar draws: \(toolbar)")
        #expect(!toolbar.contains(".foregroundStyle(railToggleActive"),
                "the toggle asks for its colour inside its label again, which the toolbar does not draw")
    }
}

// MARK: - SegmentedPickerAccessibilityAuditTests

/// Source-tree gate for #1381: **every icon segment of a segmented `Picker` names itself.**
///
/// ## The defect it stops
/// The Word Cloud's Cloud / List switch built each segment from `Label(mode.label,
/// systemImage:)` and set no accessibility label. On the Mac (build 48, macOS 27) the window's
/// accessibility tree named the two segments "Mostly Cloudy" and "Numbered List": the SF
/// Symbols' own descriptions of `cloud` and `list.number`. So a VoiceOver user switching views
/// heard a weather condition. There, a segment's `Label` took its accessible name from its image.
/// That is the opposite of what ``ToolbarAccessibilityAuditTests`` measured for a toolbar *button*,
/// and that audit reads only a `ToolbarItem`'s `label:` closure, so it never sees a picker's
/// segments.
///
/// ## The rule
/// A segment built from `Label(…, systemImage:)`, from a `Label` whose closures draw
/// `Image(systemName:)` (`Label { … } icon: { … }` or `Label(title: { … }, icon: { … })`), or from
/// `Image(systemName:)` must carry `.accessibilityLabel` in its own modifier chain, the shape
/// `AnalyticsViewModePicker` uses. A `Label` segment is also named when the Picker's own chain
/// forces `.labelStyle(.titleAndIcon)`, so that the segment draws its words; the Search window's
/// reading switch does this. That style does not name an `Image` segment. An `.accessibilityLabel`
/// on the Picker itself names the control, not its segments, so it does not count either.
///
/// ## Each platform is read as it compiles
/// Both app targets compile all of `FRUSExplorer/` (`project.yml`), so every file is read twice:
/// once as iOS compiles it and once as macOS does. A `#if` branch the platform does not take is
/// blanked before anything is matched, so a modifier counts only on a platform that compiles it.
/// The rule holds on every platform where a Picker is segmented: an `.accessibilityLabel` or a
/// `.labelStyle(.titleAndIcon)` behind `#if os(iOS)` does not name a segment on the Mac, which is
/// where #1381 was seen. The scanner decides `os(…)`, `canImport(UIKit)`, `canImport(AppKit)`,
/// `targetEnvironment(macCatalyst)`, `true`, `false`, `!`, `&&`, `||` and parentheses. Anything
/// else, such as `DEBUG` or `targetEnvironment(simulator)`, can ship either way, so every branch
/// is kept; when such a `#if` sits inside a segmented Picker's call or its trailing chain, the
/// Picker is reported rather than judged.
///
/// ## What is in scope, and how it is found
/// A `Picker` is segmented when `.pickerStyle(.segmented)` is in its own trailing modifier chain.
/// A Picker is also segmented when a bare `name.pickerStyle(.segmented)` names a
/// `var name: some View` in the same file that declares it (`ArchivalAnalyticsView`'s
/// `modePicker`). Every match is on a call's balanced parentheses and braces, with comments and
/// string literals blanked first; nothing is matched on a window of lines. Every
/// `.pickerStyle(.segmented)` in the tree must reach a Picker by one of those two routes. A style
/// the scanner cannot trace, such as one set on a container, FAILS the suite rather than leaving
/// its segments unread. So does a segmented Picker whose content holds no `Text`, `Label` or
/// `Image` call at all, because its segments are drawn somewhere the scanner does not read.
///
/// Not in scope, and not reported:
/// - a segment drawn by a helper function or a stored view, when the same content also holds a
///   `Text`, `Label` or `Image` call (a content with none of them is reported, above);
/// - a segment drawn from an asset (`Image("name")`, `Image(_:bundle:)`, `Image(decorative:)`,
///   `Image(uiImage:)`, `Image(nsImage:)`, `Label(_:image:)`);
/// - a style passed as a value (`.pickerStyle(style)`), which is not read as segmented, and any
///   other style that draws icons, such as `.palette`.
/// A name set through a custom modifier or a wrapper view is not credited either, so that shape is
/// reported rather than missed. No segmented picker in the tree builds any of these today.
///
/// ## What it cannot see
/// This reads source, so it gives the same result on every test destination, and it cannot prove
/// what a rendered segment announces. #1381's names were read on a Mac, which has no UI-test
/// target, so the proof that a fix took is the Word Cloud window read in Accessibility Inspector.
///
/// Version history:
///   1.0 — #1381: initial implementation
///   1.1 — #1381 review: each platform is read as it compiles, a `Label(title:icon:)` segment is
///         read, a segmented Picker with no `Text` / `Label` / `Image` call is reported, and the
///         anti-vacuity floors sit in the tree tests they guard
struct SegmentedPickerAccessibilityAuditTests {

    // MARK: - Roots

    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The tree scanned once and shared by the tree tests, which would otherwise read every
    /// source file once per test and once per ``knownIconPickers`` argument.
    private static let tree = Result { try scanTree() }

    // MARK: - Tree tests

    @Test("SegmentedPickerAccessibility: every icon segment of a segmented Picker names itself")
    func everyIconSegmentNamesItself() throws {
        let files = try Self.tree.get()
        // Anti-vacuity, here rather than in a sibling test, because this assertion passes on its
        // own when it reads nothing. A missing source root is not the risk (listing it throws, which
        // fails every tree test); a masker, scanner or `#if` evaluator that stops finding pickers on
        // one platform is, and it would leave this test green on that platform. The floors are
        // loose (`> 20`, not the measured count), so they catch a platform that reads almost
        // nothing, not one that loses a few pickers.
        #expect(files.count > 100, "Scanned only \(files.count) Swift files under \(Self.sourceRoot.path)")
        for platform in Platform.allCases {
            let scans = files.compactMap { $0.scans.first { $0.platform == platform } }
            let pickers = scans.flatMap(\.pickers)
            #expect(pickers.count > 20, "Read only \(pickers.count) segmented pickers as \(platform) compiles them")
            #expect(pickers.contains { !$0.iconSegments.isEmpty },
                    "Read no icon segment as \(platform) compiles the tree")
        }

        var violations: [String] = []
        for file in files {
            for scan in file.scans {
                for picker in scan.pickers {
                    for segment in picker.unnamedSegments {
                        let shape = segment.kind == .label ? "Label(…, systemImage:)" : "Image(systemName:)"
                        let site = "\(file.path):\(segment.line) — a \(shape) segment of the segmented "
                            + "Picker at :\(picker.line), unnamed on "
                        if let index = violations.firstIndex(where: { $0.hasPrefix(site) }) {
                            violations[index] += " and \(scan.platform)"
                        } else {
                            violations.append(site + "\(scan.platform)")
                        }
                    }
                }
            }
        }
        #expect(violations.isEmpty, Comment(rawValue: """
            A segmented Picker's icon segment must name itself. Unnamed, it is announced by its \
            SF Symbol's own description ("Mostly Cloudy" for `cloud`, #1381):

                Label(mode.label, systemImage: mode.systemImage)
                    .tag(mode)
                    .accessibilityLabel(mode.label)                    ✅
                Picker(…) { Label(…) }.pickerStyle(.segmented)
                    .labelStyle(.titleAndIcon)                         ✅ (Label segments only)
                Label(mode.label, systemImage: mode.systemImage).tag(mode)  ❌
                #if os(iOS)
                .accessibilityLabel(mode.label)                        ❌ on macOS
                #endif

            \(violations.joined(separator: "\n"))
            """))
    }

    @Test("SegmentedPickerAccessibility: every segmented style reaches the Picker it styles")
    func everySegmentedStyleReachesItsPicker() throws {
        let files = try Self.tree.get()
        // Anti-vacuity: this assertion also passes when it reads nothing, so it states how much it read.
        for platform in Platform.allCases {
            let styles = files.reduce(0) { total, file in
                total + (file.scans.first { $0.platform == platform }?.segmentedStyleCount ?? 0)
            }
            #expect(styles > 20, "Found only \(styles) `.pickerStyle(.segmented)` modifiers as \(platform) compiles the tree")
        }

        let untraced = files.flatMap { file in
            file.scans.flatMap { scan in
                scan.untraced.map { "\(file.path):\($0.line) (\(scan.platform)) — \($0.reason)" }
            }
        }
        #expect(untraced.isEmpty, Comment(rawValue: """
            Each segmented style or Picker below was not read, so its segments were never judged. \
            Move the style onto the Picker's own chain, draw the segments in the Picker's content, \
            move the `#if` out of the Picker, or teach the scanner the shape:

            \(untraced.joined(separator: "\n"))
            """))
    }

    /// One real picker that exercises a branch of the rule, as it is built today.
    struct KnownIconPicker: Sendable, CustomTestStringConvertible {
        /// The file's base name.
        let file: String
        /// What its icon segments are built from.
        let kind: SegmentKind
        /// How many icon segments its content declares.
        let segments: Int
        /// `true` when the picker forces `.labelStyle(.titleAndIcon)` and sets no segment label;
        /// `false` when every segment carries `.accessibilityLabel` and the style is not forced.
        let namedByTitleAndIcon: Bool
        /// The platforms that compile the picker; on the others the file holds no icon picker.
        let platforms: Set<Platform>
        var testDescription: String { file }
    }

    /// The five files that held a segmented picker with icon segments when #1381 was fixed, each
    /// read the way it is built. `AnalyticsChartChrome` and `CrossReferenceGraphView` are the
    /// `Image` + `.accessibilityLabel` shape; `CrossReferenceGraphView`'s is the graph's
    /// compact-width switch, inside `#if os(iOS)` and drawn only when the horizontal size class is
    /// compact, so an iPad at a compact width shows it as well as an iPhone. Of the five, only
    /// `SearchSheet`'s reading switch is named by `.labelStyle(.titleAndIcon)`, which makes it the
    /// tree's witness for that branch, and the whole file is `#if os(macOS)`. `WordCloudView` and
    /// `DocumentTimelineView` are #1381's two sites. A new file with an icon picker is not added
    /// here automatically; ``everyIconSegmentNamesItself()`` still reads it.
    static let knownIconPickers: [KnownIconPicker] = [
        KnownIconPicker(file: "AnalyticsChartChrome.swift", kind: .image, segments: 2, namedByTitleAndIcon: false,
                        platforms: [.iOS, .macOS]),
        KnownIconPicker(file: "CrossReferenceGraphView.swift", kind: .image, segments: 2, namedByTitleAndIcon: false,
                        platforms: [.iOS]),
        KnownIconPicker(file: "SearchSheet.swift", kind: .label, segments: 1, namedByTitleAndIcon: true,
                        platforms: [.macOS]),
        KnownIconPicker(file: "WordCloudView.swift", kind: .label, segments: 1, namedByTitleAndIcon: false,
                        platforms: [.iOS, .macOS]),
        KnownIconPicker(file: "DocumentTimelineView.swift", kind: .label, segments: 2, namedByTitleAndIcon: false,
                        platforms: [.iOS, .macOS]),
    ]

    @Test("SegmentedPickerAccessibility: the known icon pickers are read the way they are built",
          arguments: knownIconPickers)
    func knownIconPickerIsReadAsBuilt(_ known: KnownIconPicker) throws {
        let files = try Self.tree.get().filter { ($0.path as NSString).lastPathComponent == known.file }
        #expect(files.count == 1, "\(known.file): found \(files.count) files by that name")
        for platform in Platform.allCases {
            let iconPickers = files.flatMap { $0.scans.filter { $0.platform == platform } }
                .flatMap(\.pickers).filter { !$0.iconSegments.isEmpty }
            guard known.platforms.contains(platform) else {
                #expect(iconPickers.isEmpty,
                        "\(known.file): \(platform) compiles an icon picker at \(iconPickers.map(\.line))")
                continue
            }
            let picker = try #require(iconPickers.count == 1 ? iconPickers.first : nil,
                "\(known.file): expected one segmented picker with icon segments on \(platform), found \(iconPickers.count)")
            #expect(picker.iconSegments.count == known.segments, "\(known.file) on \(platform)")
            #expect(picker.iconSegments.allSatisfy { $0.kind == known.kind }, "\(known.file) on \(platform)")
            #expect(picker.forcesTitleAndIcon == known.namedByTitleAndIcon, "\(known.file) on \(platform)")
            #expect(picker.iconSegments.allSatisfy { $0.hasAccessibilityLabel != known.namedByTitleAndIcon },
                    "\(known.file) on \(platform): segment labels \(picker.iconSegments.map(\.hasAccessibilityLabel))")
            #expect(picker.unnamedSegments.isEmpty,
                    "\(known.file) on \(platform): unnamed segments at lines \(picker.unnamedSegments.map(\.line))")
        }
    }

    @Test("SegmentedPickerAccessibility: the tree's by-reference picker is traced")
    func theTreesByReferencePickerIsTraced() throws {
        let files = try Self.tree.get().filter {
            ($0.path as NSString).lastPathComponent == "ArchivalAnalyticsView.swift"
        }
        for platform in Platform.allCases {
            let pickers = files.flatMap { $0.scans.filter { $0.platform == platform } }.flatMap(\.pickers)
            #expect(pickers.count == 1 && pickers.allSatisfy(\.segmentedByReference),
                    "ArchivalAnalyticsView's `modePicker.pickerStyle(.segmented)` on \(platform): \(pickers.map(\.line))")
        }
    }

    // MARK: - Scanner fixtures (one per rule the scan applies)

    /// Scans a fixture that holds no `#if`, which every platform must read the same way, and returns
    /// the macOS reading.
    private func scanAlike(_ source: String) -> FileScan {
        let scans = Self.scan(source)
        let mac = scans.first { $0.platform == .macOS } ?? scans[0]
        for scan in scans where scan.platform != mac.platform {
            #expect(scan.pickers == mac.pickers, "\(scan.platform) and macOS read the fixture differently")
            #expect(scan.untraced.map(\.line) == mac.untraced.map(\.line))
            #expect(scan.segmentedStyleCount == mac.segmentedStyleCount)
        }
        return mac
    }

    /// Scans `source`, requiring it to trace every style and to hold exactly one segmented picker,
    /// read the same way on every platform.
    private func onlyPicker(in source: String) throws -> SegmentedPicker {
        let scan = scanAlike(source)
        #expect(scan.untraced.isEmpty, "untraced styles: \(scan.untraced.map(\.reason))")
        return try #require(scan.pickers.count == 1 ? scan.pickers.first : nil,
                            "expected one segmented picker, found \(scan.pickers.count)")
    }

    @Test("Scanner: a Label(…, systemImage:) segment with no name is flagged")
    func flagsAnUnnamedLabelSegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker("View", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Label(mode.label, systemImage: mode.systemImage).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            """#)
        #expect(picker.iconSegments.map(\.kind) == [.label])
        #expect(picker.unnamedSegments.map(\.line) == [3])
    }

    @Test("Scanner: a segment's own .accessibilityLabel names a Label segment")
    func segmentAccessibilityLabelNamesALabelSegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker("View", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Label(mode.label, systemImage: mode.systemImage)
                        .tag(mode)
                        .accessibilityLabel(mode.label)
                }
            }
            .pickerStyle(.segmented)
            """#)
        #expect(picker.iconSegments.map(\.hasAccessibilityLabel) == [true])
        #expect(picker.unnamedSegments.isEmpty)
    }

    @Test("Scanner: .labelStyle(.titleAndIcon) on the Picker names its Label segments")
    func titleAndIconNamesLabelSegments() throws {
        let picker = try onlyPicker(in: #"""
            Picker(selection: $reading) {
                ForEach(Reading.allCases) { reading in
                    Label(reading.title, systemImage: reading.systemImage)
                        .tag(reading)
                }
            } label: {
                Text("Reading")
            }
            .pickerStyle(.segmented)
            .labelStyle(.titleAndIcon)
            """#)
        #expect(picker.forcesTitleAndIcon)
        #expect(picker.iconSegments.map(\.hasAccessibilityLabel) == [false])
        #expect(picker.unnamedSegments.isEmpty)
    }

    @Test("Scanner: .labelStyle(.titleAndIcon) does not name an Image segment")
    func titleAndIconDoesNotNameAnImageSegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker("Display", selection: $mode) {
                Image(systemName: "chart.bar").tag(Mode.chart)
            }
            .pickerStyle(.segmented)
            .labelStyle(.titleAndIcon)
            """#)
        #expect(picker.forcesTitleAndIcon)
        #expect(picker.unnamedSegments.map(\.kind) == [.image])
    }

    @Test("Scanner: a segment's own .accessibilityLabel names an Image segment")
    func segmentAccessibilityLabelNamesAnImageSegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker("Display", selection: $mode) {
                Image(systemName: "chart.bar")
                    .tag(Mode.chart)
                    .accessibilityLabel(String(localized: "k", defaultValue: "Chart"))
            }
            .pickerStyle(.segmented)
            """#)
        #expect(picker.iconSegments.map(\.kind) == [.image])
        #expect(picker.unnamedSegments.isEmpty)
    }

    @Test("Scanner: each segment is judged on its own chain")
    func eachSegmentIsJudgedOnItsOwnChain() throws {
        let picker = try onlyPicker(in: #"""
            Picker("Display", selection: $mode) {
                Image(systemName: "chart.bar")
                    .tag(Mode.chart)
                Image(systemName: "list.bullet")
                    .tag(Mode.table)
                    .accessibilityLabel("Table")
            }
            .pickerStyle(.segmented)
            """#)
        #expect(picker.iconSegments.count == 2)
        #expect(picker.unnamedSegments.map(\.line) == [2])
    }

    @Test("Scanner: an .accessibilityLabel on the Picker names no segment")
    func pickerAccessibilityLabelNamesNoSegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker("View", selection: $mode) {
                Label("Chart", systemImage: "chart.bar").tag(Mode.chart)
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("View mode")
            """#)
        #expect(picker.unnamedSegments.map(\.line) == [2])
    }

    @Test("Scanner: only segmented pickers are read")
    func onlySegmentedPickersAreRead() throws {
        let scan = scanAlike(#"""
            Picker("Menu", selection: $a) {
                Label("One", systemImage: "1.circle").tag(1)
            }
            .pickerStyle(.menu)
            Picker("Default", selection: $b) {
                Label("Two", systemImage: "2.circle").tag(2)
            }
            Picker("Segmented", selection: $c) {
                Text("Three").tag(3)
            }
            .pickerStyle(.segmented)
            """#)
        #expect(scan.untraced.isEmpty)
        #expect(scan.segmentedStyleCount == 1)
        #expect(scan.pickers.map(\.line) == [8])
    }

    @Test("Scanner: a Text segment needs no name")
    func textSegmentNeedsNoName() throws {
        let picker = try onlyPicker(in: #"""
            Picker("Scope", selection: $scope) {
                ForEach(Scope.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            """#)
        #expect(picker.iconSegments.isEmpty)
    }

    @Test("Scanner: the Picker's own label closure is not a segment")
    func thePickersLabelClosureIsNotASegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker(selection: $mode) {
                Text("Cloud").tag(Mode.cloud)
            } label: {
                Label("View", systemImage: "eye")
            }
            .pickerStyle(.segmented)
            """#)
        #expect(picker.iconSegments.isEmpty)
    }

    @Test("Scanner: a chain split by #if / #else is read as each platform compiles it")
    func theChainIsReadAsEachPlatformCompilesIt() throws {
        let source = #"""
            Picker("Format", selection: $isStructured) {
                Label("General", systemImage: "text.alignleft").tag(false)
            }
            #if os(macOS)
            .pickerStyle(.radioGroup)
            #else
            .pickerStyle(.segmented)
            #endif
            #if os(iOS)
            .labelStyle(.titleAndIcon)
            #endif
            """#
        let mac = Self.scan(source, for: .macOS)
        #expect(mac.untraced.isEmpty)
        #expect(mac.segmentedStyleCount == 0)
        #expect(mac.pickers.isEmpty)
        let iOS = Self.scan(source, for: .iOS)
        #expect(iOS.untraced.isEmpty)
        #expect(iOS.pickers.map(\.line) == [1])
        #expect(iOS.pickers.map(\.forcesTitleAndIcon) == [true])
        #expect(iOS.pickers.flatMap(\.unnamedSegments).isEmpty)
    }

    /// A segment named on one platform only, in each place the name can sit.
    struct PlatformNaming: Sendable, CustomTestStringConvertible {
        /// What the shape is.
        let label: String
        /// The fixture source.
        let source: String
        /// The 1-based lines of the unnamed segments on iOS.
        let unnamedOnIOS: [Int]
        /// The 1-based lines of the unnamed segments on macOS.
        let unnamedOnMacOS: [Int]
        /// The platforms that compile the Picker at all.
        var compiledOn: Set<Platform> = [.iOS, .macOS]
        var testDescription: String { label }

        /// The unnamed segment lines expected on `platform`.
        func unnamed(on platform: Platform) -> [Int] {
            platform == .iOS ? unnamedOnIOS : unnamedOnMacOS
        }
    }

    /// One fixture per placement of a platform-gated name. #1381 was seen on the Mac, so a name
    /// only iOS compiles must leave the Mac's segment unnamed; the rule also holds on iOS wherever
    /// iOS compiles the Picker, so a Mac-only name leaves iOS's segment unnamed.
    static let platformNamings: [PlatformNaming] = [
        PlatformNaming(label: "segment label on iOS only", source: #"""
            Picker("View", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Label(mode.label, systemImage: mode.systemImage)
                        .tag(mode)
                    #if os(iOS)
                        .accessibilityLabel(mode.label)
                    #endif
                }
            }
            .pickerStyle(.segmented)
            """#, unnamedOnIOS: [], unnamedOnMacOS: [3]),
        PlatformNaming(label: "segment label on macOS only", source: #"""
            Picker("View", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Label(mode.label, systemImage: mode.systemImage)
                        .tag(mode)
                    #if os(macOS)
                        .accessibilityLabel(mode.label)
                    #endif
                }
            }
            .pickerStyle(.segmented)
            """#, unnamedOnIOS: [3], unnamedOnMacOS: []),
        PlatformNaming(label: "segment label in both branches", source: #"""
            Picker("View", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Label(mode.label, systemImage: mode.systemImage)
                        .tag(mode)
                    #if os(iOS)
                        .accessibilityLabel(mode.label)
                    #else
                        .accessibilityLabel(mode.macLabel)
                    #endif
                }
            }
            .pickerStyle(.segmented)
            """#, unnamedOnIOS: [], unnamedOnMacOS: []),
        PlatformNaming(label: "titleAndIcon on iOS only", source: #"""
            Picker("View", selection: $mode) {
                Label("Cloud", systemImage: "cloud").tag(Mode.cloud)
            }
            .pickerStyle(.segmented)
            #if os(iOS)
            .labelStyle(.titleAndIcon)
            #endif
            """#, unnamedOnIOS: [], unnamedOnMacOS: [2]),
        // iOS takes the `#if`, so the `#elseif` is not taken there although its condition holds.
        PlatformNaming(label: "titleAndIcon under #elseif, after a branch iOS takes", source: #"""
            Picker("View", selection: $mode) {
                Label("Cloud", systemImage: "cloud").tag(Mode.cloud)
            }
            .pickerStyle(.segmented)
            #if canImport(UIKit)
            .labelStyle(.iconOnly)
            #elseif canImport(AppKit) || os(iOS)
            .labelStyle(.titleAndIcon)
            #endif
            """#, unnamedOnIOS: [2], unnamedOnMacOS: []),
        PlatformNaming(label: "nested: an iOS label inside a macOS-only picker", source: #"""
            #if !os(iOS)
            Picker("View", selection: $mode) {
                Label("Cloud", systemImage: "cloud")
                    .tag(Mode.cloud)
                #if os(iOS) || os(visionOS)
                    .accessibilityLabel("Cloud")
                #endif
            }
            .pickerStyle(.segmented)
            #endif
            """#, unnamedOnIOS: [], unnamedOnMacOS: [3], compiledOn: [.macOS]),
        PlatformNaming(label: "nested: a macOS label inside a picker both compile", source: #"""
            Picker("View", selection: $mode) {
                Image(systemName: "cloud")
                    .tag(Mode.cloud)
                #if os(macOS)
                #if canImport(AppKit) && !(os(iOS) || targetEnvironment(macCatalyst))
                    .accessibilityLabel("Cloud")
                #endif
                #endif
            }
            .pickerStyle(.segmented)
            """#, unnamedOnIOS: [2], unnamedOnMacOS: []),
    ]

    @Test("Scanner: a name counts only on a platform that compiles it", arguments: platformNamings)
    func aNameCountsOnlyWhereItIsCompiled(_ naming: PlatformNaming) {
        for platform in Platform.allCases {
            let scan = Self.scan(naming.source, for: platform)
            #expect(scan.untraced.isEmpty, "\(platform): \(scan.untraced.map(\.reason))")
            #expect(scan.pickers.count == (naming.compiledOn.contains(platform) ? 1 : 0), "\(platform)")
            #expect(scan.pickers.flatMap(\.unnamedSegments).map(\.line) == naming.unnamed(on: platform),
                    "\(platform)")
        }
    }

    @Test("Scanner: a #if it cannot decide inside a segmented Picker is reported, not judged")
    func anUndecidableDirectiveInsideAPickerIsReported() throws {
        let source = #"""
            Picker("View", selection: $mode) {
                Label("Cloud", systemImage: "cloud")
                    .tag(Mode.cloud)
                #if DEBUG
                    .accessibilityLabel("Cloud")
                #endif
            }
            .pickerStyle(.segmented)
            """#
        for platform in Platform.allCases {
            let scan = Self.scan(source, for: platform)
            #expect(scan.pickers.isEmpty, "\(platform)")
            #expect(scan.untraced.map(\.line) == [1], "\(platform): \(scan.untraced.map(\.reason))")
        }
        // Decided by the platform before the undecidable one is reached: nothing on iOS to judge.
        let gated = "#if os(macOS)\n" + source + "\n#endif"
        #expect(Self.scan(gated, for: .iOS).untraced.isEmpty)
        #expect(Self.scan(gated, for: .iOS).pickers.isEmpty)
        #expect(Self.scan(gated, for: .macOS).untraced.map(\.line) == [2])
        // Around the whole Picker it hides nothing inside it, so the Picker is read and judged.
        let around = "#if DEBUG\n" + #"""
            Picker("View", selection: $mode) {
                Label("Cloud", systemImage: "cloud").tag(Mode.cloud)
            }
            .pickerStyle(.segmented)
            """# + "\n#endif"
        let aroundPicker = try onlyPicker(in: around)
        #expect(aroundPicker.unnamedSegments.map(\.line) == [3])
    }

    @Test("Scanner: comments and string literals are not code")
    func commentsAndStringsAreNotCode() throws {
        let source = ##"""
            // Picker("Commented", selection: $x) { Label("x", systemImage: "x") }.pickerStyle(.segmented)
            /* .pickerStyle(.segmented) /* nested */ Picker( */
            Picker(String(localized: "k", defaultValue: "View ("), selection: $mode) {
                Label(String(localized: "k2", defaultValue: "Cloud :) {"), systemImage: "cloud").tag(Mode.cloud)
                Label(#"raw \(not an interpolation"#, systemImage: "list.number")
                    .tag(Mode.list)
                    .accessibilityLabel("List \(names[1]) \"(\"")
            }
            .pickerStyle(.segmented)
            """##
        let scan = scanAlike(source)
        #expect(scan.segmentedStyleCount == 1)
        let picker = try onlyPicker(in: source)
        #expect(picker.line == 3)
        #expect(picker.iconSegments.map(\.line) == [4, 5])
        #expect(picker.unnamedSegments.map(\.line) == [4])
    }

    @Test("Scanner: the Label builder form is one segment, not two")
    func labelBuilderFormIsOneSegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker("View", selection: $mode) {
                Label {
                    Text("Cloud")
                } icon: {
                    Image(systemName: "cloud")
                }
                .tag(Mode.cloud)
            }
            .pickerStyle(.segmented)
            """#)
        #expect(picker.iconSegments.map(\.kind) == [.label])
        #expect(picker.unnamedSegments.map(\.line) == [2])
    }

    @Test("Scanner: Label(title:icon:) written with parentheses is one symbol segment")
    func labelTitleIconArgumentFormIsASymbolSegment() throws {
        let picker = try onlyPicker(in: #"""
            Picker("View", selection: $mode) {
                Label(title: { Text("Cloud") }, icon: { Image(systemName: "cloud") })
                    .tag(Mode.cloud)
                Label(title: { Text("List") }) {
                    Image(systemName: "list.number")
                }
                .tag(Mode.list)
                .accessibilityLabel("List")
                Label(title: { Text("Asset") }, icon: { Image("asset") })
                    .tag(Mode.asset)
            }
            .pickerStyle(.segmented)
            """#)
        #expect(picker.iconSegments.map(\.kind) == [.label, .label])
        #expect(picker.iconSegments.map(\.line) == [2, 4])
        #expect(picker.unnamedSegments.map(\.line) == [2])
    }

    @Test("Scanner: a style on a property reference reaches the Picker the property declares")
    func aStyleOnAPropertyReferenceReachesItsPicker() throws {
        let picker = try onlyPicker(in: #"""
            private var modePicker: some View {
                Picker("Mode", selection: $mode) {
                    Image(systemName: "chart.bar").tag(Mode.chart)
                }
            }
            var body: some View {
                if compact {
                    modePicker.pickerStyle(.menu)
                } else {
                    modePicker.pickerStyle(.segmented)
                }
            }
            """#)
        #expect(picker.segmentedByReference)
        #expect(picker.unnamedSegments.map(\.line) == [3])
    }

    /// A `.pickerStyle(.segmented)` the scanner must report rather than skip.
    struct UntraceableShape: Sendable, CustomTestStringConvertible {
        /// What the shape is.
        let label: String
        /// The fixture source.
        let source: String
        /// The 1-based line the report must name.
        let line: Int
        var testDescription: String { label }
    }

    /// One fixture per way a style can fail to reach a Picker's segments.
    static let untraceableShapes: [UntraceableShape] = [
        UntraceableShape(label: "style on a container", source: #"""
            VStack {
                Picker("Mode", selection: $mode) { Text("A").tag(1) }
            }
            .pickerStyle(.segmented)
            """#, line: 4),
        UntraceableShape(label: "reference with no declaration", source: #"""
            var body: some View {
                modePicker.pickerStyle(.segmented)
            }
            """#, line: 2),
        UntraceableShape(label: "declaration with no Picker", source: #"""
            private var modePicker: some View {
                Text("Mode")
            }
            var body: some View {
                modePicker.pickerStyle(.segmented)
            }
            """#, line: 5),
        UntraceableShape(label: "Picker with no trailing content closure", source: #"""
            Picker("Mode", selection: $mode, content: {
                Label("A", systemImage: "a.circle").tag(1)
            })
            .pickerStyle(.segmented)
            """#, line: 1),
        UntraceableShape(label: "segments drawn by a helper", source: #"""
            Picker("View", selection: $mode) {
                ForEach(WordCloudViewMode.allCases, id: \.self) { segment(for: $0) }
            }
            .pickerStyle(.segmented)
            func segment(for mode: WordCloudViewMode) -> some View {
                Label(mode.label, systemImage: mode.systemImage).tag(mode)
            }
            """#, line: 1),
    ]

    @Test("Scanner: a segmented style it cannot trace is reported, not skipped",
          arguments: untraceableShapes)
    func untraceableStyleIsReported(_ shape: UntraceableShape) {
        let scan = scanAlike(shape.source)
        #expect(scan.pickers.isEmpty)
        #expect(scan.untraced.map(\.line) == [shape.line], "reasons: \(scan.untraced.map(\.reason))")
    }

    // MARK: - Model

    /// A platform the app targets compile `FRUSExplorer/` for; every file is read once for each.
    enum Platform: String, CaseIterable, Sendable, CustomStringConvertible {
        /// The iOS target, iPadOS included.
        case iOS
        /// The macOS target, where #1381 was seen.
        case macOS
        var description: String { rawValue }
    }

    /// What an icon segment is built from.
    enum SegmentKind: String, Sendable {
        /// `Label(…, systemImage:)`, or a `Label` whose closures draw `Image(systemName:)`.
        case label
        /// A bare `Image(systemName:)`.
        case image
    }

    /// One segment of a segmented picker that is drawn from an SF Symbol.
    struct IconSegment: Sendable, Equatable {
        /// What the segment is built from.
        let kind: SegmentKind
        /// 1-based line of the `Label` / `Image` call.
        let line: Int
        /// Whether the segment's own modifier chain carries `.accessibilityLabel`.
        let hasAccessibilityLabel: Bool
    }

    /// One segmented `Picker` declaration, as one platform compiles it.
    struct SegmentedPicker: Sendable, Equatable {
        /// 1-based line of the `Picker(` call.
        let line: Int
        /// `true` when the picker is segmented through `name.pickerStyle(.segmented)` on a
        /// property that declares it, rather than through its own chain.
        let segmentedByReference: Bool
        /// Whether the picker's own chain forces `.labelStyle(.titleAndIcon)`.
        let forcesTitleAndIcon: Bool
        /// The segments drawn from an SF Symbol, in source order.
        let iconSegments: [IconSegment]

        /// Whether `segment` announces a name rather than its symbol's description.
        func names(_ segment: IconSegment) -> Bool {
            segment.hasAccessibilityLabel || (segment.kind == .label && forcesTitleAndIcon)
        }

        /// The icon segments that announce their symbol's description.
        var unnamedSegments: [IconSegment] { iconSegments.filter { !names($0) } }
    }

    /// A segmented style or Picker whose segments the scanner did not judge.
    struct UntracedStyle: Sendable {
        /// 1-based line of the modifier, or of the Picker when the Picker was found.
        let line: Int
        /// Why the segments were not judged.
        let reason: String
    }

    /// What one file's scan found, as one platform compiles the file.
    struct FileScan: Sendable {
        /// The platform whose compiled code was read.
        let platform: Platform
        /// Every segmented picker whose segments were read, in source order.
        let pickers: [SegmentedPicker]
        /// Every segmented style or Picker whose segments were not judged.
        let untraced: [UntracedStyle]
        /// How many `.pickerStyle(.segmented)` modifiers the platform compiles in the file.
        let segmentedStyleCount: Int
    }

    // MARK: - Scanner

    /// Every Swift file under the app source root with its path relative to the root, scanned once
    /// per platform.
    static func scanTree() throws -> [(path: String, scans: [FileScan])] {
        try FileManager.default
            .subpathsOfDirectory(atPath: sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
            .map { path in
                let source = try String(contentsOf: sourceRoot.appendingPathComponent(path), encoding: .utf8)
                return (path, scan(source))
            }
    }

    /// Scans one Swift source file once for each platform, in ``Platform/allCases`` order.
    static func scan(_ source: String) -> [FileScan] {
        let masked = MaskedSwift(source)
        return Platform.allCases.map { scan(masked, for: $0) }
    }

    /// Scans one Swift source file as `platform` compiles it.
    static func scan(_ source: String, for platform: Platform) -> FileScan {
        scan(MaskedSwift(source), for: platform)
    }

    /// Scans masked source for segmented pickers and their icon segments, as `platform` compiles it.
    private static func scan(_ masked: MaskedSwift, for platform: Platform) -> FileScan {
        let (code, undecided) = masked.compiled(for: platform)
        let pickerCalls = code.occurrences(of: "Picker").compactMap { code.call(named: "Picker", at: $0) }
            .filter { $0.arguments != nil }
        let styleSites = code.occurrences(of: "pickerStyle").filter { offset in
            offset > 0 && code.bytes[offset - 1] == ASCII.dot
                && code.call(named: "pickerStyle", at: offset).map(code.isSegmentedStyle) == true
        }.map { $0 - 1 }

        var pickers: [SegmentedPicker] = []
        var untraced: [UntracedStyle] = []
        var traced: Set<Int> = []
        var recorded: Set<Int> = []

        func record(_ picker: MaskedSwift.Call, byReference: Bool) {
            guard recorded.insert(picker.start).inserted else { return }
            let line = code.line(at: picker.start)
            guard let content = picker.trailingClosure else {
                untraced.append(UntracedStyle(
                    line: line,
                    reason: "the segmented Picker has no trailing content closure, so its segments were not read"))
                return
            }
            let chain = code.modifierChain(after: picker.end)
            let extent = picker.start..<(chain.last?.end ?? picker.end)
            if let directive = undecided.first(where: extent.contains) {
                untraced.append(UntracedStyle(
                    line: line,
                    reason: "the `#if` at :\(code.line(at: directive)) inside the segmented Picker has a "
                        + "condition the scanner cannot decide for \(platform), so which of its modifiers "
                        + "\(platform) compiles is unknown"))
                return
            }
            guard code.holdsSegmentCall(content) else {
                untraced.append(UntracedStyle(
                    line: line,
                    reason: "the segmented Picker's content holds no Text, Label or Image call, so its "
                        + "segments are drawn somewhere the scanner does not read (a helper function?)"))
                return
            }
            pickers.append(SegmentedPicker(
                line: line,
                segmentedByReference: byReference,
                forcesTitleAndIcon: chain.contains(where: code.isTitleAndIconStyle),
                iconSegments: code.iconSegments(in: content)))
        }

        for picker in pickerCalls {
            let styles = code.modifierChain(after: picker.end).filter(code.isSegmentedStyle)
            guard !styles.isEmpty else { continue }
            styles.forEach { traced.insert($0.start) }
            record(picker, byReference: false)
        }
        for site in styleSites where !traced.contains(site) {
            switch code.pickersReferenced(beforeModifierAt: site, among: pickerCalls) {
            case .success(let referenced):
                referenced.forEach { record($0, byReference: true) }
            case .failure(let failure):
                untraced.append(UntracedStyle(line: code.line(at: site), reason: failure.reason))
            }
        }
        return FileScan(platform: platform,
                        pickers: pickers.sorted { $0.line < $1.line },
                        untraced: untraced.sorted { $0.line < $1.line },
                        segmentedStyleCount: styleSites.count)
    }
}

// MARK: - MacSheetToolbarPlacementAuditTests

/// Source-tree gate for #1377: **a view the Mac presents with `.sheet` puts no toolbar item where
/// a macOS sheet does not draw one.**
///
/// ## The defect it stops
/// On macOS, Export packet in the Archives Visits window opened `TripPacketSheet`, and the sheet
/// showed only Done. The sheet was one `NavigationStack` for both platforms, with Done at
/// `.confirmationAction`, the Options menu at `.secondaryAction`, and Share and Share as PDF at
/// `.primaryAction`. In the build-48 capture (macOS 27) the Mac sheet drew the `.confirmationAction`
/// item and nothing at `.primaryAction` or `.secondaryAction`. So a Mac reader could not share the
/// packet, scope it to one repository, copy a facility's inquiry draft, or change what it includes.
/// iOS gives the same `NavigationStack` a navigation bar, so all four items showed there, and
/// neither test target runs on macOS. (A Mac sheet does draw some toolbar items: #1461's Mac check
/// saw `Button`s drawn at `.primaryAction` and with no placement. See ``pendingMacChecks``.)
///
/// ## The rule
/// A toolbar item in a view the Mac presents with `.sheet` must sit at `.confirmationAction` or
/// `.cancellationAction`, the two placements #1377's rule admits. The capture saw a Mac sheet draw
/// the first; the second is the first's pair in the sheet's button row. Anything else fails:
/// `.primaryAction`, `.secondaryAction`, `.principal`, `.navigation`, `.destructiveAction`, and an
/// item that passes no `placement:` at all, which is `.automatic`. `.destructiveAction` fails
/// because no capture has shown a Mac sheet drawing it; the scan finds no Mac sheet that uses it.
/// The fix is a `#if os(macOS)` body that is a plain `VStack` with no `NavigationStack`, its buttons
/// laid out in the view: a header row, the content, and a bottom button bar whose confirming button
/// carries `.keyboardShortcut(.defaultAction)`. `ResearchNoteEditorView`'s Mac body is that shape
/// (Discard and Save in the bottom bar). `ArchiveVisitTierSheet`'s is the header-only form, with its
/// one Done in the header row.
///
/// ## How the sheets are found
/// The tree is read as macOS compiles it, through the `#if` evaluation
/// ``SegmentedPickerAccessibilityAuditTests`` uses, with comments and string literals blanked; every
/// match is on a call's balanced parentheses and braces, never on a window of lines.
/// 1. Every `.sheet(` call with an argument list is a presenter. Its content is the trailing
///    closure, or a `content:` closure in the argument list. A presenter whose content is not a
///    closure fails the suite rather than being skipped.
/// 2. The content is read together with the members of the presenting view it names
///    (`.sheet(…) { saveSearchSheet }`), the members those name, and so on.
/// 3. Each view type that code constructs (`Name(`, `Name {`, `Name<`, `Name.init(`) and the tree
///    declares as a `View` is presented. A view is read from its `body`, through the members `body`
///    reaches on the Mac, so an `iOSBody` that the Mac's `body` never names is not read
///    (`ResearchNoteEditorView`). The view types that code constructs are read the same way, to any
///    depth, because a toolbar item in a view the sheet composes is in the sheet too.
/// 4. Each `ToolbarItem(` / `ToolbarItemGroup(` in what was read is judged by the `placement:`
///    argument at the top level of its own argument list. A `placement:` in the item's content, in
///    a comment, or in a string literal is not the item's placement.
///
/// ## What it cannot see
/// - A view put straight into a `.toolbar { }` closure, with no `ToolbarItem` around it, also sits
///   at `.automatic`, and this scan does not read it. Measured 2026-09-24 over the tree as macOS
///   compiles it, with #1377's fix in: 66 `.toolbar { }` closures anywhere in the tree, none holding
///   a view outside a `ToolbarItem` or `ToolbarItemGroup` call.
/// - A view built by a function outside the presenting view, such as a factory on another type.
/// - A view presented by `.popover`, `.inspector`, or AppKit.
/// - Whether a macOS sheet really draws what it is given. This reads source, so it gives the same
///   result on every test destination, iPhone and iPad alike. The proof that a Mac sheet shows its
///   controls is the sheet opened on a Mac, which is the owner's check (the 2026-09-24 entry in
///   `Planning/DEVELOPMENT-PLAN.md`). The scan also cannot tell that a fix kept a sheet's controls
///   rather than deleting them; ``tripPacketSheetMacBodyHoldsItsControls()`` pins that for the
///   packet sheet, and ``archivalAllUnitsSheetMacBodyHoldsItsControls()`` for the Every Unit sheet.
///
/// ## Pending the owner's Mac check
/// ``pendingMacChecks`` lists the views the scan flags that #1377 does not fix, each with the
/// placements it holds and the files of the Mac `.sheet(` calls that reach it. It is not
/// permission. The plan (§4 item 14) has the owner open each one on a Mac before it is fixed or
/// split into its own issue. An entry is in one of two states: awaiting that check, or checked, its
/// controls seen drawn, and kept because this rule judges placement and no test has isolated what
/// else decides whether a Mac sheet draws an item; a checked entry's reason records what the check
/// saw. The list is exact on both placements and presenters: a listed view that gains an item, loses
/// one, gains a Mac presenter, loses one, or is fixed fails the suite until the list says so, and so
/// does a view listed twice.
///
/// Version history:
///   1.0 — #1377: initial implementation
///   1.1 — #1377 review, round 1: `pendingMacChecks` is exact on presenters as well as placements,
///          a view listed twice is reported rather than trapping, and `finish()`'s commit is pinned
///          (``tripPacketSheetFinishCommitsBeforeClosing()``)
///   1.2 — #1462: `ArchiveVisitEditorView` leaves `pendingMacChecks`, and a second rule keeps a view
///          whose Mac size and controls come from a window scene out of every Mac sheet
///          (``windowHostedViews``, read through the scan's new `reachedBy`)
///   1.3 — #1461: `ArchivalAllUnitsSheet` leaves `pendingMacChecks` with a Mac body of its own, and
///          ``archivalAllUnitsSheetMacBodyHoldsItsControls()`` pins that body's Export menu and Done;
///          the `ChartDataInspectorView` and `InAppBrowserView` entries record the same Mac check,
///          and the list's contract names its second state, checked and kept
///   1.4 — lane HYG (2026-10-01): `ArchivalNeighborsSheet` leaves `pendingMacChecks` —
///          `SearchView`'s presenter of it is `#if os(iOS)` now, so no Mac sheet reaches it
///   1.5 — L113 (#2107): `InAppBrowserView`'s presenters gain Browse's notice of a followed page, which
///          presents it by the form of About's link sheets and is named in the entry's reason as not checked on a Mac
///   1.6 — 2026-12-31 (row L200, #2420): the packet is a page of the visit's sheet on iPhone and iPad, so its two pins ask
///          for a bar with no Done there, and for a page that commits the topic as it leaves
struct MacSheetToolbarPlacementAuditTests {

    /// The platforms the scanner reads for; only the Mac's reading is judged.
    typealias Platform = SegmentedPickerAccessibilityAuditTests.Platform

    // MARK: - Roots

    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The tree read once, as macOS compiles it, and shared by the tree tests.
    private static let tree = Result { try scanTree(for: .macOS) }

    // MARK: - Pending the owner's Mac check

    /// A view the scan flags that #1377 does not fix: awaiting the owner's check on a Mac, or
    /// checked, its controls seen drawn, and kept under this rule, which judges placement alone.
    struct PendingMacCheck: Sendable {
        /// The view type that declares the items.
        let type: String
        /// The names of the placements its items sit at that the rule does not admit, sorted.
        let placements: [String]
        /// The file of each Mac `.sheet(` call that reaches the view, directly or through the views
        /// it presents or composes, sorted, once per call: a file with two such calls is listed
        /// twice. A file rather than `path:line`, so an edit above a presenter does not move the entry.
        let presenters: [String]
        /// Why it is listed and what the owner is to look at, and, once checked, what the check saw.
        let reason: String
    }

    /// The views the scan flags that #1377 left for the owner to confirm on a Mac first; both that
    /// remain have been checked and kept (the last paragraph).
    ///
    /// The first is one of the two #1377 names. The other, `ArchivalAllUnitsSheet`, left the list
    /// when #1461 gave it a Mac body, after the owner's Mac check found its Export menu undrawn
    /// (``archivalAllUnitsSheetMacBodyHoldsItsControls()`` pins that the body kept the menu). The
    /// second was found by this scan and is not in the issue, as were two that have left:
    /// `ArchiveVisitEditorView`, when #1462 moved both its Mac presenters to the Archives Visits
    /// window (``windowHostedViews`` now keeps it out of every Mac sheet), and
    /// `ArchivalNeighborsSheet`, when lane HYG (2026-10-01) gated its one Mac presenter,
    /// `SearchView`'s, to iOS — the Mac compiled that `.sheet(` and nothing on the Mac could set
    /// its target. That entry's reason rested on its presenters alone, which is why every entry
    /// records them: a new Mac presenter of a listed view fails the suite rather than widening a
    /// pending defect, or falsifying a reason, in silence.
    ///
    /// The same Mac check (2026-09-25, recorded in #1461) opened `ChartDataInspectorView` and
    /// `InAppBrowserView` and saw both draw their controls, which are `Button`s. They stay listed
    /// because this rule is by placement, and what has failed to draw so far — the Every Unit sheet's
    /// `Menu`, #1377's `Menu` and two `ShareLink`s — fits the KIND of control mattering, which no
    /// test has isolated. They are the list's checked-and-kept entries, and their reasons record the
    /// check.
    static let pendingMacChecks: [PendingMacCheck] = [
        PendingMacCheck(
            type: "ChartDataInspectorView", placements: ["primaryAction"],
            presenters: [
                "Analytics/ArchivalAnalyticsView.swift", "Analytics/ArchivalAnalyticsView.swift",
                "Analytics/CrossReferenceAnalyticsView.swift", "App/MacCorpusBrowserWindow.swift",
                "Browser/CompilationView.swift", "CrossReference/CrossReferenceGraphView.swift",
                "SeriesAnalytics/AdministrationProfilesDashboard.swift",
                "SeriesAnalytics/SeriesGeographyDashboard.swift", "SeriesAnalytics/SeriesProductionDashboard.swift",
                "SeriesAnalytics/SourceProvenanceDashboard.swift", "SeriesAnalytics/SourceProvenanceDashboard.swift",
                "SourceExplorer/CollectionBrowserView.swift", "SourceExplorer/CollectionDetailView.swift",
                "SourceExplorer/MacSourceExplorerView.swift",
            ],
            reason: "#1377 names it: Copy (the table as CSV) at .primaryAction, beside Done at "
                + ".cancellationAction; the analytics dashboards' and Source Explorer's table inspectors "
                + "present it on the Mac, and so does a collection's detail sheet (its timeline "
                + "inspector) wherever that sheet opens. Checked on a Mac 2026-09-25 (#1461), in "
                + "Archival Analytics' table inspector: Copy was drawn"),
        PendingMacCheck(
            type: "InAppBrowserView", placements: ["automatic"],
            presenters: [
                "Browser/VolumeView.swift", "Onboarding/IndexingEducationView.swift", "Settings/AboutView.swift",
                "Settings/AboutView.swift", "Settings/AboutView.swift",
            ],
            reason: "found by this scan: on the Mac, Back, Forward, Open in Browser and Close share one "
                + "ToolbarItemGroup with no placement, and About, Full Notices, the Research Guide and "
                + "Browse's notice of a followed page present the browser in a sheet — if the sheet draws "
                + "none of them it has no Close. "
                + "Checked on a Mac 2026-09-25 (#1461), in About's browser sheet: all four were drawn. "
                + "Browse's notice (L113, `FollowedPrintedPageButton` in VolumeView.swift, which the Mac's "
                + "Corpus Browser shows) presents the same view by the same form as About's link sheets and the "
                + "Research Guide's, `.sheet(item:)` over an optional URL whose content is `InAppBrowserView(url:)`; "
                + "it is not itself checked on a Mac"),
    ]

    // MARK: - Tree tests

    @Test("MacSheetToolbarPlacement: every toolbar item a Mac sheet presents is one the sheet draws")
    func everyMacSheetToolbarItemIsDrawn() throws {
        let scan = try Self.tree.get()
        // Anti-vacuity, in the test it guards, because the assertions below pass on a scan that
        // reads nothing. Measured 2026-09-24: 479 files, 136 presenters, 74 presented types. The
        // floors are loose so they catch a scanner that stops matching, not a tree that loses a few.
        #expect(scan.filesRead > 100, "Read only \(scan.filesRead) Swift files under \(Self.sourceRoot.path)")
        #expect(scan.presenters.count > 100, "Found only \(scan.presenters.count) .sheet( presenters the Mac compiles")
        #expect(scan.presentedTypes.count > 40, "Resolved only \(scan.presentedTypes.count) presented view types")
        #expect(scan.presentedTypes.contains("TripPacketSheet"),
                "TripPacketSheet is not among the types the Mac's sheets present, so #1377's own sheet went unread")

        let violations = Self.violations(in: scan, pending: Self.pendingMacChecks)
        #expect(violations.isEmpty, Comment(rawValue: """
            In #1377's capture a macOS sheet drew its `.confirmationAction` item and nothing at \
            `.primaryAction` or `.secondaryAction`, and #1461's drew no `Menu` at `.primaryAction`; \
            this rule admits only `.confirmationAction` and `.cancellationAction`. Give the view a \
            `#if os(macOS)` body that lays its buttons out itself — a header row, the content, and a \
            bottom button bar with the confirming button as `.keyboardShortcut(.defaultAction)`, as \
            the Mac bodies of `ResearchNoteEditorView` and `TripPacketSheet` do:

            \(violations.joined(separator: "\n"))
            """))
    }

    /// Everything the tree test reports for `scan` against `pending`, one line each: a presenter
    /// whose content was not read; a view with undrawn items that `pending` does not list; a listed
    /// view whose undrawn placements differ from the entry; a listed view whose presenters' files
    /// differ from the entry; an undrawn item written in a sheet's own content; a listed view no
    /// sheet reaches an undrawn item in any more; and a view `pending` lists more than once.
    ///
    /// Grouped by the view that declares the items, the last link of a finding's chain, because the
    /// defect is that view's and the list is keyed by it. An item in a sheet's content belongs to that
    /// presenter alone and is never listable.
    static func violations(in scan: Scan, pending: [PendingMacCheck]) -> [String] {
        var violations = scan.presenters.compactMap { presenter in
            presenter.untraced.map { "\(presenter.path):\(presenter.line) — \($0)" }
        }
        var undrawnByOwner: [String: [ToolbarItemSite]] = [:]
        var presentersByOwner: [String: Set<String>] = [:]
        var inlineByPresenter: [String: [ToolbarItemSite]] = [:]
        for finding in scan.findings {
            if let owner = finding.chain.last {
                undrawnByOwner[owner] = (scan.readings[owner]?.items ?? []).filter { !$0.isDrawnInAMacSheet }
                presentersByOwner[owner, default: []].insert(finding.presenter)
            } else {
                inlineByPresenter[finding.presenter, default: []].append(finding.item)
            }
        }
        /// One line per site, for a message.
        func sites(_ items: [ToolbarItemSite]) -> String {
            items.map { "\($0.path):\($0.line) \($0.call) at \($0.placementName)" }.joined(separator: "; ")
        }
        /// The file of a `path:line` presenter site.
        func file(_ site: String) -> String { site.split(separator: ":").dropLast().joined(separator: ":") }
        // A view listed twice is reported below; `uniqueKeysWithValues` would trap on it instead,
        // taking the test process down with no message.
        let listed = Dictionary(pending.map { ($0.type, $0) }, uniquingKeysWith: { first, _ in first })
        for (owner, undrawn) in undrawnByOwner.sorted(by: { $0.key < $1.key }) {
            let placements = undrawn.map(\.placementName).sorted()
            let presenterSites = (presentersByOwner[owner] ?? []).sorted()
            let presentedBy = presenterSites.joined(separator: ", ")
            if let entry = listed[owner] {
                if entry.placements != placements {
                    violations.append("\(owner): pendingMacChecks lists \(entry.placements), the scan finds "
                        + "\(placements) (\(sites(undrawn))) — update the entry")
                }
                let presenters = presenterSites.map(file).sorted()
                if entry.presenters != presenters {
                    violations.append("\(owner): pendingMacChecks lists presenters \(entry.presenters), the scan "
                        + "finds \(presenters) (\(presentedBy)) — update the entry, and its reason if a new "
                        + "presenter changes it")
                }
            } else {
                violations.append("\(owner), presented by \(presentedBy): \(sites(undrawn))")
            }
        }
        for (presenter, items) in inlineByPresenter.sorted(by: { $0.key < $1.key }) {
            violations.append("the content of the sheet at \(presenter): \(sites(items))")
        }
        for entry in pending where undrawnByOwner[entry.type] == nil {
            violations.append("\(entry.type): listed in pendingMacChecks, but no Mac sheet reaches an undrawn "
                + "item in it any more — remove the entry")
        }
        for (type, entries) in Dictionary(grouping: pending, by: \.type).sorted(by: { $0.key < $1.key })
        where entries.count > 1 {
            violations.append("\(type): listed \(entries.count) times in pendingMacChecks — keep one entry")
        }
        return violations
    }

    // MARK: - Views the Mac hosts only in a window (#1462)

    /// A view whose size and controls, on the Mac, come from the window scene that hosts it.
    struct WindowHostedView: Sendable {
        /// The view type.
        let type: String
        /// The file that declares it, under the source root.
        let path: String
        /// The window scene that hosts it on the Mac.
        let windowId: String
        /// Why a Mac sheet cannot host it.
        let reason: String
    }

    /// The views no Mac sheet may present or compose (#1462).
    ///
    /// ``everyMacSheetToolbarItemIsDrawn()`` catches a view whose toolbar a Mac sheet does not draw;
    /// this catches the other half of #1462, a view with no size of its own, which a macOS sheet
    /// collapses to its intrinsic height. It holds even for a version of the view that moved its
    /// controls out of the toolbar, which the placement rule would pass.
    static let windowHostedViews: [WindowHostedView] = [
        WindowHostedView(
            type: "ArchiveVisitEditorView", path: "TripPacket/ArchiveVisitEditorView.swift",
            windowId: "frus.archiveVisits",
            reason: "on the Mac the editor's body is a List with no size of its own, sized by the window "
                + "(MacArchiveVisitManagerView's frame and the scene's default size), and every control — "
                + "the Targets | Documents switcher, Filter, Export packet, About research targets, ⋯ — is "
                + "the window's toolbar. In a sheet (#1462) it collapsed to a strip holding only Done. Open "
                + "a plan on the Mac with AppState.openArchiveVisitWindow(on:using:)"),
    ]

    @Test("MacSheetToolbarPlacement: a view sized and controlled by its Mac window is in no Mac sheet (#1462)")
    func windowHostedViewsAreInNoMacSheet() throws {
        let scan = try Self.tree.get()
        // Anti-vacuity: the scan reached views through sheets at all. The floor is the one the tree
        // test sets for directly presented types; `reachedBy` holds those and every view they compose.
        #expect(scan.reachedBy.count > 40, "The Mac's sheets reached only \(scan.reachedBy.count) view types")
        for view in Self.windowHostedViews {
            let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(view.path), encoding: .utf8)
            #expect(source.contains("struct \(view.type): View"),
                    "\(view.path) no longer declares \(view.type), so this rule checks nothing — re-derive it")
            let presenters = scan.reachedBy[view.type] ?? []
            #expect(presenters.isEmpty, """
                \(view.type) is in a Mac sheet, presented or composed, at \(presenters.joined(separator: ", ")). \
                It belongs in the \(view.windowId) window: \(view.reason).
                """)
        }
    }

    @Test("MacSheetToolbarPlacement: reachedBy names every view a Mac sheet presents or composes, and no other")
    func reachedByNamesPresentedAndComposedViews() {
        let scan = Self.scan([
            SourceFile(path: "Host.swift", source: """
                struct Host: View {
                    @State private var shown = false
                    var body: some View {
                        Text("Host")
                            .sheet(isPresented: $shown) { Packet() }
                            #if os(iOS)
                            .sheet(isPresented: $shown) { Phone() }
                            #endif
                    }
                }
                """),
            SourceFile(path: "Packet.swift", source: """
                struct Packet: View {
                    var body: some View { VStack { Middle() } }
                }
                struct Middle: View {
                    var body: some View { Text("x") }
                }
                struct Phone: View {
                    var body: some View { Text("x") }
                }
                struct Window: View {
                    var body: some View { Middle() }
                }
                """),
        ], for: .macOS)
        #expect(scan.reachedBy == ["Packet": ["Host.swift:5"], "Middle": ["Host.swift:5"]], """
            A presented view and the view it composes are each reached by the presenter; a view only an \
            iOS presenter holds, and one no sheet holds, are not: \(scan.reachedBy)
            """)
    }

    @Test("MacSheetToolbarPlacement: the pending list must match the scan exactly, entry by entry")
    func pendingListMatchesExactly() {
        let scan = Self.scan([
            Self.host("""
                NavigationStack {
                    Packet().toolbar { ToolbarItem(placement: .navigation) { Button("Back") {} } }
                }
                """),
            Self.sheet("Packet", toolbar: "ToolbarItem(placement: .primaryAction) { Button(\"Share\") {} }"),
            SourceFile(path: "Referenced.swift", source: """
                struct Referenced: View {
                    @State private var item: Item?
                    var body: some View { Text("x").sheet(item: $item, content: makeSheet) }
                }
                """),
            SourceFile(path: "Other.swift", source: """
                struct Other: View {
                    @State private var shown = false
                    var body: some View {
                        Text("x").sheet(isPresented: $shown) { Packet() }
                            .sheet(isPresented: $shown) { Packet() }
                    }
                }
                """),
        ], for: .macOS)
        let content = "the content of the sheet at Host.swift:5"
        func check(_ pending: [PendingMacCheck], _ expected: [String], _ comment: Comment) {
            let found = Self.violations(in: scan, pending: pending)
            #expect(found.count == expected.count, comment)
            for (line, prefix) in zip(found, expected) {
                #expect(line.hasPrefix(prefix), "\(comment): \(line)")
            }
        }
        let untraced = "Referenced.swift:3 — "
        // Packet's presenters: Host.swift's one call and Other.swift's two, a file once per call.
        let presenters = ["Host.swift", "Other.swift", "Other.swift"]
        func entry(_ type: String, _ placements: [String], _ presenters: [String] = presenters) -> PendingMacCheck {
            PendingMacCheck(type: type, placements: placements, presenters: presenters, reason: "fixture")
        }
        check([], [untraced, "Packet, presented by Host.swift:5, Other.swift:4, Other.swift:5", content],
              "an unlisted view, an item in a sheet's content and an untraced presenter are each reported")
        check([entry("Packet", ["primaryAction"])], [untraced, content],
              "a listed view whose placements and presenters match is not reported")
        check([entry("Packet", ["secondaryAction"])],
              [untraced, "Packet: pendingMacChecks lists [\"secondaryAction\"]", content],
              "a listed view whose placements differ is reported, to update the entry")
        check([entry("Packet", ["primaryAction"], ["Other.swift", "Other.swift"])],
              [untraced, "Packet: pendingMacChecks lists presenters [\"Other.swift\", \"Other.swift\"], the scan "
                + "finds [\"Host.swift\", \"Other.swift\", \"Other.swift\"]", content],
              "a listed view that a sheet in a new file presents is reported, to update the entry")
        check([entry("Packet", ["primaryAction"], ["Host.swift", "Other.swift"])],
              [untraced, "Packet: pendingMacChecks lists presenters [\"Host.swift\", \"Other.swift\"]", content],
              "a second presenter in a file the entry already names is reported: a file counts once per call")
        check([entry("Packet", ["primaryAction"], presenters + ["Gone.swift"])],
              [untraced, "Packet: pendingMacChecks lists presenters [\"Host.swift\", \"Other.swift\", "
                + "\"Other.swift\", \"Gone.swift\"]", content],
              "a listed presenter that no longer reaches the view is reported, to update the entry")
        check([entry("Packet", ["primaryAction"]), entry("Gone", ["principal"])],
              [untraced, content, "Gone: listed in pendingMacChecks, but no Mac sheet reaches"],
              "a listed view no sheet reaches is reported, to remove the entry")
        check([entry("Packet", ["primaryAction"]), entry(content, ["navigation"])],
              [untraced, content, "\(content): listed in pendingMacChecks"],
              "an item in a sheet's content cannot be listed away")
    }

    @Test("MacSheetToolbarPlacement: a view listed twice in the pending list is reported, not trapped on")
    func aViewListedTwiceIsReported() {
        let scan = Self.scan([
            Self.host("Packet()"),
            Self.sheet("Packet", toolbar: "ToolbarItem(placement: .primaryAction) { Button(\"Share\") {} }"),
        ], for: .macOS)
        let entry = PendingMacCheck(type: "Packet", placements: ["primaryAction"], presenters: ["Host.swift"],
                                    reason: "fixture")
        #expect(Self.violations(in: scan, pending: [entry]).isEmpty, "fixture guard: one matching entry reports nothing")
        #expect(Self.violations(in: scan, pending: [entry, entry])
                    == ["Packet: listed 2 times in pendingMacChecks — keep one entry"])
    }

    @Test("MacSheetToolbarPlacement: the packet sheet's Mac body draws Options, both Shares, and Done")
    func tripPacketSheetMacBodyHoldsItsControls() throws {
        let mac = try #require(try Self.tree.get().readings["TripPacketSheet"],
                               "TripPacketSheet was not read as macOS compiles it")
        // No toolbar at all on the Mac, not merely no undrawn item: a Mac sheet's toolbar is the
        // chrome #1377 left, and a Done moved to the bottom bar is a button, not a toolbar item.
        #expect(mac.items.isEmpty, "the Mac body still declares toolbar items: \(mac.items.map { "\($0.line) \($0.placementName)" })")
        // The scan above passes on a Mac body with the controls deleted, so this pins that they stayed.
        #expect(mac.members.contains("optionsMenu"), "the Mac body does not reach optionsMenu (the repository scope, Copy inquiry draft, What to Include)")
        #expect(mac.calls["ShareLink"] == 2, "the Mac body makes \(mac.calls["ShareLink"] ?? 0) ShareLink calls, not two (Share and Share as PDF)")
        #expect(mac.defaultActions == [["finish"]],
                "the Mac body's .defaultAction buttons call \(mac.defaultActions); expected one Done calling finish(), which commits a pending topic edit before closing")

        // On iPhone and iPad the packet is a page of the visit's own sheet since row L200 (#2420), so
        // Back closes it and it has no Done. The other three items keep their places in the bar, and
        // the page commits a pending topic edit as it leaves, where Done did. The packet's own file is
        // enough to read it, since every member it reaches is declared there.
        let path = "TripPacket/TripPacketSheet.swift"
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8)
        let iOS = try #require(Self.scan([SourceFile(path: path, source: source)], for: .iOS,
                                         alsoReading: ["TripPacketSheet"]).readings["TripPacketSheet"],
                               "TripPacketSheet was not read as iOS compiles it")
        #expect(iOS.items.map(\.placementName) == ["primaryAction", "primaryAction", "secondaryAction"],
                "the packet's page holds \(iOS.items.map(\.placementName)); expected both Shares, then Options, and no Done")
        #expect(iOS.members.isSuperset(of: ["commitTopic", "optionsMenu"]),
                "the packet's page reaches \(iOS.members.sorted()), without the commit as it leaves or without Options")
        #expect(iOS.calls["ShareLink"] == 2)
        #expect(iOS.calls["NavigationStack"] == nil,
                "the packet has a stack of its own again, which would put a second bar inside the visit's sheet")
    }

    @Test("MacSheetToolbarPlacement: the Every Unit sheet's Mac body draws its Export menu and Done")
    func archivalAllUnitsSheetMacBodyHoldsItsControls() throws {
        // #1461: the owner's Mac check found the sheet drawing its list and Done and no Export menu,
        // which sat at `.primaryAction` in the one NavigationStack both platforms shared. So the
        // uncapped list — the reason the sheet exists (#825c) — could not leave the app on the Mac.
        let mac = try #require(try Self.tree.get().readings["ArchivalAllUnitsSheet"],
                               "ArchivalAllUnitsSheet was not read as macOS compiles it")
        #expect(mac.items.isEmpty, "the Mac body still declares toolbar items: \(mac.items.map { "\($0.line) \($0.placementName)" })")
        // The tree test passes on a Mac body with the menu deleted, so this pins that it stayed, and
        // that it still writes the uncapped table the screen draws.
        #expect(mac.calls["AnalyticsSectionExportControl"] == 1,
                "the Mac body makes \(mac.calls["AnalyticsSectionExportControl"] ?? 0) AnalyticsSectionExportControl calls, not one")
        #expect(mac.members.isSuperset(of: ["table", "provenance", "ranking"]),
                "the Mac body does not reach the uncapped table and its provenance: it reaches \(mac.members.sorted())")
        // One Done, as the sheet's default button. Its action is `dismiss()`, an environment value
        // rather than a member with a body, so the reading records no member for it.
        #expect(mac.defaultActions.count == 1,
                "the Mac body has \(mac.defaultActions.count) .defaultAction buttons, not one Done")

        // iOS keeps the NavigationStack's bar, which draws both items, and the same export.
        let path = "Analytics/ArchivalAllUnitsSheet.swift"
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8)
        let iOS = try #require(Self.scan([SourceFile(path: path, source: source)], for: .iOS,
                                         alsoReading: ["ArchivalAllUnitsSheet"]).readings["ArchivalAllUnitsSheet"],
                               "ArchivalAllUnitsSheet was not read as iOS compiles it")
        #expect(iOS.items.map(\.placementName) == ["primaryAction", "confirmationAction"])
        #expect(iOS.calls["AnalyticsSectionExportControl"] == 1)
        #expect(iOS.members.isSuperset(of: ["table", "provenance", "ranking"]))
    }

    /// `TripPacketSheet.commitTopic()`, statement for statement, with its whitespace collapsed.
    ///
    /// Every token is load-bearing. The debounce is cancelled first, so it cannot re-apply the edit
    /// after the packet has gone, and the edit is applied only when ``TripPacketTopicSentence/isUncommitted(draft:edited:)``
    /// says the model has not taken it, reading the field and the model's committed edit in that
    /// order. A `commitTopic()` that inverted the test or swapped its arguments would still be
    /// called by both platforms, which is all ``tripPacketSheetMacBodyHoldsItsControls()`` checks.
    static let tripPacketCommitStatements = "topicRenderTask?.cancel() "
        + "if let model, TripPacketTopicSentence.isUncommitted(draft: topicDraft, edited: model.topicSentence.edited) "
        + "{ applyTopicEdit() }"

    /// The Mac's `TripPacketSheet.finish()`, the same way: the commit, and `dismiss()` after it. iPhone and iPad have no
    /// `finish()` since row L200: nothing of the page's own closes it, so its body commits as it leaves.
    static let tripPacketFinishStatements = "commitTopic() dismiss()"

    @Test("MacSheetToolbarPlacement: the packet commits a pending topic edit as it closes, by the Mac's Done and by a page's Back")
    func tripPacketSheetFinishCommitsBeforeClosing() throws {
        // The view's private function cannot be driven from a test, so it is read, the way #1366's
        // round 2 pins `rebuild()`'s call to `openPlanDraft`: as each platform compiles the file,
        // comments and string literals blanked.
        let path = "TripPacket/TripPacketSheet.swift"
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8)
        for platform in [Platform.macOS, .iOS] {
            let code = MaskedSwift(source).compiled(for: platform).code
            let sheet = code.typeDeclarations(file: 0).filter { $0.name == "TripPacketSheet" && !$0.isExtension }
            try #require(sheet.count == 1, "\(platform): found \(sheet.count) TripPacketSheet declarations")
            /// Each member of the name, as its statements read with the whitespace collapsed.
            func statements(of name: String) -> [String] {
                code.members(in: sheet[0].body).filter { $0.name == name }.map { member in
                    code.text((member.body.lowerBound + 1)..<(member.body.upperBound - 1))
                        .split(whereSeparator: \.isWhitespace).joined(separator: " ")
                }
            }
            #expect(statements(of: "commitTopic") == [Self.tripPacketCommitStatements],
                    "\(platform): commitTopic() reads «\(statements(of: "commitTopic"))»")
            #expect(statements(of: "finish") == (platform == .macOS ? [Self.tripPacketFinishStatements] : []),
                    "\(platform): finish() reads «\(statements(of: "finish"))»")
            let commitsAsItLeaves = statements(of: "body").contains { $0.contains(".onDisappear { commitTopic() }") }
            #expect(commitsAsItLeaves == (platform == .iOS),
                    "\(platform): the body \(commitsAsItLeaves ? "commits" : "doesn't commit") the topic as it leaves")
        }
    }

    // MARK: - Scanner fixtures (one per rule the scan applies)

    /// A source file handed to the scanner.
    struct SourceFile: Sendable {
        /// The path the scan reports.
        let path: String
        /// The Swift source.
        let source: String
    }

    /// One shape of presenter and presented view, with what the Mac reading must find.
    struct SheetFixture: Sendable, CustomTestStringConvertible {
        /// What the shape is.
        let label: String
        /// The files, scanned together.
        let files: [SourceFile]
        /// The Mac presenters' directly presented types, in source order.
        let presented: [String]
        /// Each finding as `Chain>Owner.placement`, or `content.placement` for an item in the content.
        let findings: [String]
        var testDescription: String { label }
    }

    /// A presenter whose content is `content`, in a view named `Host`.
    private static func host(_ content: String) -> SourceFile {
        SourceFile(path: "Host.swift", source: """
            struct Host: View {
                @State private var shown = false
                var body: some View {
                    Text("Host")
                        .sheet(isPresented: $shown) {
                            \(content)
                        }
                }
            }
            """)
    }

    /// A view named `name` whose body holds `toolbar` inside a `NavigationStack`.
    private static func sheet(_ name: String, toolbar: String) -> SourceFile {
        SourceFile(path: "\(name).swift", source: """
            struct \(name): View {
                var body: some View {
                    NavigationStack {
                        Text("x")
                            .toolbar {
                                \(toolbar)
                            }
                    }
                }
            }
            """)
    }

    static let sheetFixtures: [SheetFixture] = [
        SheetFixture(label: "a .primaryAction and a .secondaryAction item are undrawn", files: [
            host("Packet()"),
            sheet("Packet", toolbar: """
                ToolbarItem(placement: .confirmationAction) { Button("Done") {} }
                ToolbarItem(placement: .primaryAction) { ShareLink(item: "x") }
                ToolbarItemGroup(placement: .secondaryAction) { Menu("Options") {} }
                """),
        ], presented: ["Packet"], findings: ["Packet.primaryAction", "Packet.secondaryAction"]),
        SheetFixture(label: "confirmation and cancellation are drawn, spelled either way", files: [
            host("Packet()"),
            sheet("Packet", toolbar: """
                ToolbarItem(placement: .confirmationAction) { Button("Done") {} }
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }
                ToolbarItem(placement: ToolbarItemPlacement.confirmationAction) { Button("Save") {} }
                """),
        ], presented: ["Packet"], findings: []),
        SheetFixture(label: "an item that passes no placement is .automatic, and undrawn", files: [
            host("Packet()"),
            sheet("Packet", toolbar: """
                ToolbarItemGroup { Button("Back") {} }
                ToolbarItem { Button("Close") {} }
                ToolbarItem(id: "share") { Button("Share") {} }
                """),
        ], presented: ["Packet"], findings: ["Packet.automatic", "Packet.automatic", "Packet.automatic"]),
        SheetFixture(label: "the placement is the item's own argument, not a nearby placement: text", files: [
            host("Packet()"),
            sheet("Packet", toolbar: """
                // ToolbarItem(placement: .primaryAction) in a comment is not an item
                ToolbarItem(placement: .confirmationAction) {
                    TextField("placement: .primaryAction", text: .constant(""))
                        .searchable(text: .constant(""), placement: .toolbar)
                }
                ToolbarItem(id: "copy",
                            placement:
                                .primaryAction) { Button("Copy") {} }
                """),
        ], presented: ["Packet"], findings: ["Packet.primaryAction"]),
        SheetFixture(label: "the iOS branch of a split body is not read on the Mac", files: [
            host("Packet()"),
            SourceFile(path: "Packet.swift", source: """
                struct Packet: View {
                    var body: some View {
                        #if os(iOS)
                        NavigationStack {
                            Text("x").toolbar { ToolbarItem(placement: .primaryAction) { Button("Share") {} } }
                        }
                        #else
                        VStack { Text("x"); Button("Done") {}.keyboardShortcut(.defaultAction) }
                        #endif
                    }
                }
                """),
        ], presented: ["Packet"], findings: []),
        SheetFixture(label: "the #else of #if os(iOS) is read on the Mac", files: [
            host("Packet()"),
            SourceFile(path: "Packet.swift", source: """
                struct Packet: View {
                    var body: some View {
                        NavigationStack {
                            Text("x").toolbar {
                                #if os(iOS)
                                ToolbarItem(placement: .confirmationAction) { Button("Done") {} }
                                #else
                                ToolbarItem(placement: .primaryAction) { Button("Done") {} }
                                #endif
                            }
                        }
                    }
                }
                """),
        ], presented: ["Packet"], findings: ["Packet.primaryAction"]),
        SheetFixture(label: "a presenter only iOS compiles presents nothing on the Mac", files: [
            SourceFile(path: "Host.swift", source: """
                struct Host: View {
                    @State private var shown = false
                    var body: some View {
                        Text("Host")
                            #if os(iOS)
                            .sheet(isPresented: $shown) { Packet() }
                            #endif
                    }
                }
                """),
            sheet("Packet", toolbar: "ToolbarItem(placement: .primaryAction) { Button(\"Share\") {} }"),
        ], presented: [], findings: []),
        SheetFixture(label: "a member the Mac's body never names is not read", files: [
            host("Editor()"),
            SourceFile(path: "Editor.swift", source: """
                struct Editor: View {
                    var body: some View {
                        #if os(macOS)
                        macBody
                        #else
                        iOSBody
                        #endif
                    }
                    #if os(macOS)
                    private var macBody: some View { VStack { Text("x") } }
                    #endif
                    private var iOSBody: some View {
                        NavigationStack { Text("x").toolbar { editorToolbar } }
                    }
                    @ToolbarContentBuilder
                    private var editorToolbar: some ToolbarContent {
                        ToolbarItem(placement: .destructiveAction) { Button("Delete") {} }
                    }
                }
                """),
        ], presented: ["Editor"], findings: []),
        SheetFixture(label: "a member the body reaches is read, through self. and a function", files: [
            host("Editor()"),
            SourceFile(path: "Editor.swift", source: """
                struct Editor: View {
                    var body: some View {
                        NavigationStack { Text("x").toolbar { self.editorToolbar(extra: true) } }
                    }
                    @ToolbarContentBuilder
                    private func editorToolbar(extra: Bool) -> some ToolbarContent {
                        ToolbarItem(placement: .confirmationAction) { Button("Save") {} }
                        ToolbarItem(placement: .destructiveAction) { Button("Delete") {} }
                    }
                }
                """),
        ], presented: ["Editor"], findings: ["Editor.destructiveAction"]),
        SheetFixture(label: "content that names a member of the presenting view is followed", files: [
            SourceFile(path: "Host.swift", source: """
                struct Host: View {
                    @State private var item: Item?
                    var body: some View {
                        Text("Host")
                            .sheet(item: $item) { item in
                                packetSheet(for: item)
                            }
                    }
                    private func packetSheet(for item: Item) -> some View {
                        Packet(item: item)
                    }
                }
                """),
            sheet("Packet", toolbar: "ToolbarItem(placement: .primaryAction) { Button(\"Share\") {} }"),
        ], presented: ["Packet"], findings: ["Packet.primaryAction"]),
        SheetFixture(label: "a labelled content: closure is the content", files: [
            SourceFile(path: "Host.swift", source: """
                struct Host: View {
                    @State private var item: Item?
                    var body: some View {
                        Text("Host").sheet(item: $item, onDismiss: { item = nil }, content: { Packet(item: $0) })
                    }
                }
                """),
            sheet("Packet", toolbar: "ToolbarItem(placement: .principal) { Text(\"Title\") }"),
        ], presented: ["Packet"], findings: ["Packet.principal"]),
        SheetFixture(label: "an item written in the sheet's content itself is read", files: [
            host("""
                NavigationStack {
                    Text("x").toolbar {
                        ToolbarItem(placement: .confirmationAction) { Button("Done") {} }
                        ToolbarItem(placement: .primaryAction) { Button("Share") {} }
                    }
                }
                """),
        ], presented: [], findings: ["content.primaryAction"]),
        SheetFixture(label: "a view the presented view composes is read, to any depth", files: [
            host("Packet()"),
            SourceFile(path: "Packet.swift", source: """
                struct Packet: View {
                    var body: some View { NavigationStack { Middle(depth: 1) } }
                }
                struct Middle: View {
                    let depth: Int
                    var body: some View { Inner { Text("x") } }
                }
                struct Inner<Content: View>: View {
                    @ViewBuilder let content: Content
                    var body: some View {
                        content.toolbar { ToolbarItem(placement: .primaryAction) { Button("Copy") {} } }
                    }
                }
                """),
        ], presented: ["Packet"], findings: ["Packet>Middle>Inner.primaryAction"]),
        SheetFixture(label: "a view no sheet presents is not read", files: [
            host("Text(\"nothing\")"),
            sheet("Window", toolbar: "ToolbarItem(placement: .primaryAction) { Button(\"Share\") {} }"),
        ], presented: [], findings: []),
        SheetFixture(label: "a same-named private view is taken from the presenter's own file", files: [
            SourceFile(path: "Clean.swift", source: """
                struct Clean: View {
                    @State private var shown = false
                    var body: some View { Text("x").sheet(isPresented: $shown) { Row() } }
                }
                private struct Row: View {
                    var body: some View { NavigationStack { Text("clean").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") {} } } } }
                }
                """),
            SourceFile(path: "Dirty.swift", source: """
                struct Dirty: View {
                    @State private var shown = false
                    var body: some View { Text("x").sheet(isPresented: $shown) { Row() } }
                }
                private struct Row: View {
                    var body: some View { NavigationStack { Text("dirty").toolbar { ToolbarItem(placement: .primaryAction) { Button("Share") {} } } } }
                }
                """),
        ], presented: ["Row", "Row"], findings: ["Row (Dirty.swift).primaryAction"]),
        SheetFixture(label: "an #if the scanner cannot decide keeps both branches, since either build can ship", files: [
            host("Packet()"),
            sheet("Packet", toolbar: """
                #if DEBUG
                ToolbarItem(placement: .primaryAction) { Button("Debug") {} }
                #else
                ToolbarItem(placement: .confirmationAction) { Button("Done") {} }
                #endif
                """),
        ], presented: ["Packet"], findings: ["Packet.primaryAction"]),
    ]

    @Test("MacSheetToolbarPlacement: the scanner reads each shape as the Mac compiles it", arguments: sheetFixtures)
    func scannerReadsEachShape(_ fixture: SheetFixture) {
        let scan = Self.scan(fixture.files, for: .macOS)
        #expect(scan.presenters.allSatisfy { $0.untraced == nil }, "\(scan.presenters.compactMap(\.untraced))")
        #expect(scan.presenters.flatMap(\.presentedTypes) == fixture.presented)
        #expect(scan.findings.map(\.description) == fixture.findings)
    }

    @Test("MacSheetToolbarPlacement: a presenter whose content is not a closure is reported, not skipped")
    func aContentReferenceIsReported() {
        let scan = Self.scan([SourceFile(path: "Host.swift", source: """
            struct Host: View {
                @State private var item: Item?
                var body: some View { Text("x").sheet(item: $item, content: makeSheet) }
                private func makeSheet(_ item: Item) -> some View { Text("x") }
            }
            """)], for: .macOS)
        #expect(scan.presenters.map(\.line) == [3])
        #expect(scan.presenters.compactMap(\.untraced).count == 1)
    }

    @Test("MacSheetToolbarPlacement: the chrome checks read a body's controls and its default button's action")
    func chromeReadingCountsControls() throws {
        let files = [Self.host("Packet()"), SourceFile(path: "Packet.swift", source: """
            struct Packet: View {
                var body: some View {
                    VStack {
                        HStack { Text("Title"); optionsMenu }
                        HStack {
                            share
                            Button("Cancel") { cancel() }.keyboardShortcut(.cancelAction)
                            Button("Done") { self.finish() }
                                .keyboardShortcut(.defaultAction)
                        }
                    }
                }
                private var optionsMenu: some View { Menu("Options") {} }
                private var share: some View { ShareLink(item: "x") }
                private var unreached: some View { ShareLink(item: "y") }
                private func finish() {}
                private func cancel() {}
            }
            """)]
        let reading = try #require(Self.scan(files, for: .macOS).readings["Packet"])
        #expect(reading.items.isEmpty)
        #expect(reading.members.isSuperset(of: ["body", "optionsMenu", "share", "finish", "cancel"]))
        #expect(!reading.members.contains("unreached"))
        #expect(reading.calls["ShareLink"] == 1, "the ShareLink in a member body never reaches is not counted")
        #expect(reading.defaultActions == [["finish"]])

        // `alsoReading` reads a view no sheet presents — the route the packet sheet's iOS check
        // takes — and reads it the same way; without it, an unpresented view is not read at all.
        let unpresented = [files[1]]
        #expect(Self.scan(unpresented, for: .macOS).readings.isEmpty)
        let alone = try #require(Self.scan(unpresented, for: .macOS, alsoReading: ["Packet"]).readings["Packet"])
        #expect(alone.members == reading.members)
        #expect(alone.calls == reading.calls)
        #expect(alone.defaultActions == reading.defaultActions)
    }

    // MARK: - Model

    /// The placements a macOS sheet draws: as buttons, not in a toolbar.
    static let drawnPlacements: Set<String> = ["confirmationAction", "cancellationAction"]

    /// One `ToolbarItem(` / `ToolbarItemGroup(` call, as one platform compiles it.
    struct ToolbarItemSite: Sendable, Equatable {
        /// The file's path relative to the scanned root.
        let path: String
        /// 1-based line of the call.
        let line: Int
        /// `ToolbarItem` or `ToolbarItemGroup`.
        let call: String
        /// The `placement:` argument as written, or `nil` when the call passes none.
        let placement: String?
        /// The lower-case names the item's content closure reads — members, locals and keywords
        /// alike — so a test can ask what a control calls.
        var reads: Set<String> = []

        /// The placement's member name — `primaryAction` for `.primaryAction` and for
        /// `ToolbarItemPlacement.primaryAction` — or `automatic` when the call passes none.
        var placementName: String {
            guard let placement else { return "automatic" }
            let member = placement.hasPrefix("ToolbarItemPlacement")
                ? String(placement.dropFirst("ToolbarItemPlacement".count)) : placement
            return member.hasPrefix(".") ? String(member.dropFirst()) : member
        }

        /// Whether a macOS sheet draws the item.
        var isDrawnInAMacSheet: Bool { MacSheetToolbarPlacementAuditTests.drawnPlacements.contains(placementName) }
    }

    /// One `.sheet(` call, as one platform compiles it.
    struct Presenter: Sendable {
        /// The file's path relative to the scanned root.
        let path: String
        /// 1-based line of the `.sheet(`.
        let line: Int
        /// The view types the content constructs directly, in source order.
        let presentedTypes: [String]
        /// Why the content was not read, when it was not.
        let untraced: String?
    }

    /// What the scan read of one view type, from its `body`.
    struct TypeReading: Sendable {
        /// Every toolbar item the reachable code declares, in the order it was read.
        let items: [ToolbarItemSite]
        /// The members read, by name: `body` and every member it reaches.
        let members: Set<String>
        /// The view types the reachable code constructs, in the order they were read.
        let composes: [String]
        /// How many calls the reachable code makes to each capitalized callee (`ShareLink`, `Button`).
        let calls: [String: Int]
        /// For each `Button` whose modifier chain carries `.keyboardShortcut(.defaultAction)`, the
        /// member names its action reads.
        let defaultActions: [Set<String>]
    }

    /// One toolbar item a Mac sheet does not draw.
    struct Finding: Sendable, CustomStringConvertible {
        /// The presenter, `path:line`.
        let presenter: String
        /// The presented view, then each view it composes down to the one declaring the item; empty
        /// when the item is written in the presenter's content.
        let chain: [String]
        /// The item.
        let item: ToolbarItemSite

        /// `Chain>Owner.placement`, or `content.placement`.
        var description: String {
            (chain.isEmpty ? "content" : chain.joined(separator: ">")) + "." + item.placementName
        }
    }

    /// What one reading of a set of files found.
    struct Scan: Sendable {
        /// How many files were read.
        let filesRead: Int
        /// Every `.sheet(` call the platform compiles, in file order.
        let presenters: [Presenter]
        /// Every view type read, presented or composed, by name.
        let readings: [String: TypeReading]
        /// Every undrawn toolbar item, once per presenter that reaches it.
        let findings: [Finding]
        /// Every view type a sheet holds, presented or composed at any depth, by the name it is
        /// reported by, with each presenter (`path:line`) that reaches it, in file order (#1462).
        let reachedBy: [String: [String]]

        /// The view types the presenters construct directly.
        var presentedTypes: Set<String> { Set(presenters.flatMap(\.presentedTypes)) }
    }

    // MARK: - Scanner

    /// Every Swift file under the app source root, read as `platform` compiles it.
    static func scanTree(for platform: Platform) throws -> Scan {
        let files = try FileManager.default
            .subpathsOfDirectory(atPath: sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
            .map { SourceFile(path: $0, source: try String(contentsOf: sourceRoot.appendingPathComponent($0), encoding: .utf8)) }
        return scan(files, for: platform)
    }

    /// Reads `files` together, as `platform` compiles them. Each type named in `alsoReading` is read
    /// from its `body` too, whether or not a sheet presents it, so a test can read one file's view
    /// as a platform compiles it without scanning the tree for that platform.
    static func scan(_ files: [SourceFile], for platform: Platform, alsoReading: [String] = []) -> Scan {
        let code = files.map { MaskedSwift($0.source).compiled(for: platform).code }
        let lines = code.map { LineIndex($0.bytes) }
        let declarationsByFile = code.enumerated().map { $0.element.typeDeclarations(file: $0.offset) }
        let declarations = Dictionary(grouping: declarationsByFile.joined(), by: \.name)
        let viewTypes = Set(declarations.filter { $0.value.contains(where: \.conformsToView) }.keys)

        /// The declarations `name` resolves to from `file`, and the name the scan reports it by. A
        /// name declared as a type more than once (two files' `private struct Row`) is taken from
        /// `file` when `file` declares it, and reported with that file's path.
        func resolve(_ name: String, from file: Int) -> (display: String, owner: [SheetDeclaration]) {
            let all = declarations[name] ?? []
            guard all.filter({ !$0.isExtension }).count > 1,
                  all.contains(where: { $0.file == file && !$0.isExtension }) else { return (name, all) }
            return ("\(name) (\(files[file].path))", all.filter { $0.file == file })
        }

        /// Each declaration's members, read once: the big views present many sheets, and each
        /// presenter's content is read through its own view's members.
        var memberCache: [SheetDeclaration.Span: [(name: String, body: Range<Int>)]] = [:]
        func members(of declaration: SheetDeclaration) -> [(name: String, body: Range<Int>)] {
            let key = SheetDeclaration.Span(file: declaration.file, range: declaration.body)
            if let cached = memberCache[key] { return cached }
            let found = code[declaration.file].members(in: declaration.body)
            memberCache[key] = found
            return found
        }

        /// The ranges read from `roots`, following the members of `owner` they name; with the
        /// names of the members read.
        func reach(from roots: [SheetDeclaration.Span], through owner: [SheetDeclaration])
            -> (spans: [SheetDeclaration.Span], members: Set<String>) {
            var membersByName: [String: [SheetDeclaration.Span]] = [:]
            for declaration in owner {
                for member in members(of: declaration) {
                    membersByName[member.name, default: []].append(.init(file: declaration.file, range: member.body))
                }
            }
            var read: [SheetDeclaration.Span] = []
            var names = Set<String>()
            var queue = roots
            var seen = Set<SheetDeclaration.Span>()
            while !queue.isEmpty {
                let span = queue.removeFirst()
                guard seen.insert(span).inserted else { continue }
                read.append(span)
                for name in code[span.file].memberReferences(in: span.range) {
                    guard let bodies = membersByName[name] else { continue }
                    names.insert(name)
                    queue += bodies
                }
            }
            return (read, names)
        }

        /// The toolbar items in `span`.
        func items(in span: SheetDeclaration.Span) -> [ToolbarItemSite] {
            code[span.file].toolbarItems(in: span.range, path: files[span.file].path, lines: lines[span.file])
        }

        /// Every reading so far, by the name it is reported by.
        var readings: [String: TypeReading] = [:]
        /// Each reading's composed views, with the file each is constructed in.
        var composedFrom: [String: [(name: String, file: Int)]] = [:]

        /// Reads `type`, as resolved from `file`, from its `body` — once per resolution — and
        /// returns the name it is reported by, the reading, and the views it composes, each with the
        /// file that constructs it, so a chain resolves every link where that link is written.
        func reading(of type: String, from file: Int)
            -> (display: String, reading: TypeReading, composes: [(name: String, file: Int)]) {
            let (display, owner) = resolve(type, from: file)
            if let cached = readings[display] { return (display, cached, composedFrom[display] ?? []) }
            let bodies = owner.flatMap { declaration in
                members(of: declaration)
                    .filter { $0.name == "body" }
                    .map { SheetDeclaration.Span(file: declaration.file, range: $0.body) }
            }
            let memberNames = Set(owner.flatMap { members(of: $0).map(\.name) })
            let (spans, reached) = reach(from: bodies, through: owner)
            var composes: [(name: String, file: Int)] = []
            var calls: [String: Int] = [:]
            var defaultActions: [Set<String>] = []
            var found: [ToolbarItemSite] = []
            for span in spans {
                let masked = code[span.file]
                for name in masked.constructedTypes(in: span.range, among: viewTypes)
                where !composes.contains(where: { $0.name == name }) {
                    composes.append((name, span.file))
                }
                masked.capitalizedCalls(in: span.range).forEach { calls[$0, default: 0] += 1 }
                defaultActions += masked.defaultActionButtons(in: span.range).map { $0.intersection(memberNames) }
                found += items(in: span)
            }
            let result = TypeReading(items: found, members: reached.union(bodies.isEmpty ? [] : ["body"]),
                                     composes: composes.map(\.name), calls: calls, defaultActions: defaultActions)
            readings[display] = result
            composedFrom[display] = composes
            return (display, result, composes)
        }

        var presenters: [Presenter] = []
        var findings: [Finding] = []
        var reachedBy: [String: [String]] = [:]
        for (file, masked) in code.enumerated() {
            for offset in masked.wordOffsets("sheet") where offset > 0 && masked.bytes[offset - 1] == ASCII.dot {
                guard let call = masked.call(named: "sheet", at: offset), let arguments = call.arguments else { continue }
                let line = lines[file].line(at: offset)
                let site = "\(files[file].path):\(line)"
                var content = call.trailingClosure
                if content == nil, let value = masked.topLevelArgument("content", in: arguments) {
                    let open = masked.skipBlanks(from: value.lowerBound)
                    if open < masked.bytes.count, masked.bytes[open] == ASCII.openBrace, let close = masked.closing(open) {
                        content = open..<close
                    }
                }
                guard let content else {
                    presenters.append(Presenter(path: files[file].path, line: line, presentedTypes: [],
                                                untraced: "the sheet's content is not a closure, so what it presents was not read"))
                    continue
                }
                let enclosing = declarationsByFile[file]
                    .filter { $0.body.contains(offset) }
                    .min { $0.body.count < $1.body.count }
                let owner = enclosing.map { resolve($0.name, from: file).owner } ?? []
                let (spans, _) = reach(from: [.init(file: file, range: content)], through: owner)
                var presented: [(name: String, file: Int)] = []
                for span in spans {
                    items(in: span)
                        .filter { !$0.isDrawnInAMacSheet }
                        .forEach { findings.append(Finding(presenter: site, chain: [], item: $0)) }
                    for name in code[span.file].constructedTypes(in: span.range, among: viewTypes)
                    where !presented.contains(where: { $0.name == name }) {
                        presented.append((name, span.file))
                    }
                }
                presenters.append(Presenter(path: files[file].path, line: line,
                                            presentedTypes: presented.map(\.name), untraced: nil))
                // Each view the sheet holds, presented or composed, read once per presenter, along the
                // first chain that reaches it; each link resolved from the file that constructs it.
                var queue = presented.map { (chain: [String](), next: $0) }
                var visited = Set<String>()
                while !queue.isEmpty {
                    let (chain, next) = queue.removeFirst()
                    let (display, read, composes) = reading(of: next.name, from: next.file)
                    guard visited.insert(display).inserted else { continue }
                    reachedBy[display, default: []].append(site)
                    let path = chain + [display]
                    read.items.filter { !$0.isDrawnInAMacSheet }
                        .forEach { findings.append(Finding(presenter: site, chain: path, item: $0)) }
                    queue += composes.map { (chain: path, next: $0) }
                }
            }
        }
        for type in alsoReading {
            if let file = declarations[type]?.first?.file { _ = reading(of: type, from: file) }
        }
        return Scan(filesRead: files.count, presenters: presenters, readings: readings, findings: findings,
                    reachedBy: reachedBy)
    }
}

// MARK: - ArchiveVisitMacToolbarFitTests

/// Source gate for #1378: **in the Mac Archives Visits window, Export packet can be reached at any
/// width, each icon-only toolbar control names itself, and a long plan name cannot widen the toolbar.**
///
/// ## The defect it stops
/// The window opened at 900 × 640 and its toolbar did not fit: Filter, Export packet and About
/// research targets went behind the overflow chevron (**>>**). Export packet is the only way to open
/// the packet on a Mac. The plan picker's label is the plan's name with no line limit, so a long
/// name made the toolbar wider still. And the Mac manual sent readers to an Export packet item in
/// the ⋯ menu that the Mac did not have.
///
/// ## The fix it pins
/// - The ⋯ menu carries Export packet on the Mac only. The window's minimum width (640 pt) is below
///   the width the toolbar needs, and a saved window frame does not take a new default size, so
///   the toolbar can still overflow. With the item in the ⋯ menu, Export packet is still in
///   reach when that happens. iOS gets no such item: the iPhone's consolidated menu lists Export
///   packet first and then the ⋯ items, so the item would show twice there.
/// - Every Export packet control runs the toolbar button's own action and is disabled by the
///   same rule, so the menu item cannot come to do something else.
/// - The toolbar button, icon-only on the Mac, carries a `.help` tooltip, as the Collections
///   window's Export… does.
/// - So do its icon-only neighbours on the Mac — Filter, About research targets and the ⋯ menu —
///   each under a key of its own. The ⋯ menu's is compiled for the Mac alone, because it names
///   Export packet and Rename, which only the Mac's ⋯ menu holds.
/// - The plan picker's name keeps to one line, cut at the tail, within a fixed width.
/// - The window opens at least as wide as ``measuredToolbarFitWidth``.
///
/// ## How it reads
/// Each file is read as one platform compiles it, through `MaskedSwift`'s `#if` evaluation, with
/// comments and string literals blanked. A localization key is read from the unmasked source at the
/// same byte range. Every match is a whole call with its balanced parentheses and braces, never a
/// window of lines. Two fixture tests pin the reading's own rules, one fixture per rule: an action
/// in a trailing closure or an `action:` argument, the packet flag set directly or through a member,
/// the label key matched whole, a `#if os(iOS)` control, a width written as a number or as a
/// constant, and a tooltip read from the control whose `label:` closure carries the key, past other
/// modifiers and through a platform `#if`.
///
/// ## Where it can fail
/// These are source scans, so they give the same result on every test destination, iPhone and iPad
/// alike, and none of them can see a Mac toolbar overflow (neither test target runs on macOS). They
/// fail when the source loses the fix. Whether the toolbar fits at the window's default size is
/// checked by eye on a Mac, at the width recorded in ``measuredToolbarFitWidth``
/// (`Planning/Completed/Open-Issues-Resolution-Plan-2026-09-23.md`, §4 item 14).
///
/// Version history:
///   1.0 — #1378: initial implementation
///   1.1 — #1378 review, round 1: Filter, About research targets and the ⋯ menu carry tooltips of
///         their own, and the plan the by-eye check lives in is named by its file
struct ArchiveVisitMacToolbarFitTests {

    /// The platforms the files are read for.
    typealias Platform = SegmentedPickerAccessibilityAuditTests.Platform

    /// The app's source root.
    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The plan editor, whose toolbar and ⋯ menu the window shows.
    static let editorPath = "TripPacket/ArchiveVisitEditorView.swift"
    /// The Mac window's root, which adds the plan picker at `.navigation`.
    static let managerPath = "TripPacket/MacArchiveVisitManagerView.swift"
    /// The scene declarations, where the window's default size is set.
    static let appPath = "App/FRUSExplorerApp.swift"

    /// The Export packet label's localization key, quotes included so `….export.help` is not it.
    static let exportKey = "\"archiveVisit.editor.export\""
    /// The toolbar button's tooltip key.
    static let exportHelpKey = "\"archiveVisit.editor.export.help\""

    /// The narrowest window, in points, that shows every item of the Archives Visits toolbar with no
    /// overflow chevron, with a plan whose name the picker cuts to its maximum width.
    ///
    /// Measured on macOS 27 (#1378) with a 77-character plan name, which the picker cuts at its cap,
    /// and a five-digit document count, widening the window 2 pt at a time from 640 pt and
    /// reading `NSToolbar.visibleItems`. Narrowing gives 1,004 pt, 10 pt less; this is the larger
    /// figure. The Session 2026-09-25 entry in `Planning/DEVELOPMENT-PLAN.md` has every run. The
    /// window's `defaultSize` must be at least this wide.
    static let measuredToolbarFitWidth = 1014

    /// The cap on the picker's plan name that ``measuredToolbarFitWidth`` was measured with, in points.
    /// A wider cap widens the toolbar, so changing it means measuring again.
    static let measuredPlanNameMaxWidth = 260

    // MARK: - Reading

    /// One Export packet control: a `Button` whose own call (arguments and closures, not its
    /// modifiers) carries ``exportKey``.
    struct ExportControl {
        /// The member of `ArchiveVisitEditorView` whose body holds it.
        let member: String
        /// 1-based line of the `Button`.
        let line: Int
        /// The action — the trailing closure or the `action:` argument — braces and whitespace
        /// folded away.
        let action: String
        /// The byte range of the action, in the file's masked code.
        let actionRange: Range<Int>?
        /// The argument list of each `.disabled(…)` on the button, whitespace collapsed.
        let disabled: [String]
        /// The unmasked argument list of the button's `.help(…)`, when it has one.
        let help: String?
    }

    /// `ArchiveVisitEditorView` as `platform` compiles it. File-private because it holds the
    /// file-private `MaskedSwift`.
    fileprivate struct EditorReading {
        /// The file's masked code as the platform compiles it.
        let code: MaskedSwift
        /// The editor's members with a body, by name.
        let members: [String: Range<Int>]
        /// Every Export packet control, in source order.
        let controls: [ExportControl]
        /// The file's unmasked UTF-8 bytes, for the keys the masked code blanks.
        let raw: [UInt8]

        /// For each `call` in `member`'s body whose `label:` closure carries `labelKey`, the unmasked
        /// argument list of every `.help(…)` in its modifier chain. The key is looked for in the
        /// `label:` closure alone, so a menu is never taken for one of its own items.
        func helps(ofCall call: String, labelled labelKey: String, in member: String) -> [[String]] {
            guard let body = members[member] else { return [] }
            return code.wordOffsets(call, in: body)
                .compactMap { code.call(named: call, at: $0) }
                .filter { found in
                    found.labelledClosures.contains { $0.label == "label" && unmasked($0.range).contains(labelKey) }
                }
                .map { found in
                    code.modifierChain(after: found.end)
                        .filter { $0.name == "help" }
                        .map { $0.arguments.map(unmasked) ?? "" }
                }
        }

        /// The unmasked source in `range`.
        func unmasked(_ range: Range<Int>) -> String {
            String(decoding: raw[range], as: UTF8.self)
        }

        /// How many `Button` calls the body of `member` holds.
        func buttonCount(in member: String) -> Int {
            guard let body = members[member] else { return 0 }
            return code.wordOffsets("Button", in: body).filter { code.call(named: "Button", at: $0) != nil }.count
        }

        /// Whether `control`'s action sets `showShare = true`, the flag the packet sheet is presented
        /// on — itself, or in the body of an editor member it calls.
        func opensThePacketSheet(_ control: ExportControl) -> Bool {
            guard let range = control.actionRange else { return false }
            let reached = [range] + code.memberReferences(in: range).compactMap { members[$0] }
            return reached.contains { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)).contains("showShare = true") }
        }
    }

    /// `text` with every run of whitespace collapsed to one space, trimmed.
    static func collapse(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The file at `path` under the source root.
    static func source(_ path: String) throws -> String {
        try String(contentsOf: sourceRoot.appendingPathComponent(path), encoding: .utf8)
    }

    /// Reads the editor as `platform` compiles it.
    fileprivate static func readEditor(for platform: Platform) throws -> EditorReading {
        try readEditor(source: try source(editorPath), for: platform)
    }

    /// Reads `raw`, the source of a file declaring `ArchiveVisitEditorView`, as `platform` compiles it.
    fileprivate static func readEditor(source raw: String, for platform: Platform) throws -> EditorReading {
        let rawBytes = Array(raw.utf8)
        let code = MaskedSwift(raw).compiled(for: platform).code
        let editor = code.typeDeclarations(file: 0).filter { $0.name == "ArchiveVisitEditorView" && !$0.isExtension }
        try #require(editor.count == 1, "\(platform): found \(editor.count) ArchiveVisitEditorView declarations in \(editorPath)")
        let members = code.members(in: editor[0].body)
        var controls: [ExportControl] = []
        for offset in code.wordOffsets("Button", in: editor[0].body) {
            guard let button = code.call(named: "Button", at: offset),
                  String(decoding: rawBytes[offset..<button.end], as: UTF8.self).contains(exportKey) else { continue }
            let owner = members.filter { $0.body.contains(offset) }.min { $0.body.count < $1.body.count }
            let actionRange = button.arguments.flatMap { code.topLevelArgument("action", in: $0) } ?? button.trailingClosure
            var action = actionRange.map { collapse(code.text($0)) } ?? ""
            if action.hasPrefix("{"), action.hasSuffix("}") { action = collapse(String(action.dropFirst().dropLast())) }
            let chain = code.modifierChain(after: button.end)
            controls.append(ExportControl(
                member: owner?.name ?? "<no member>",
                line: code.line(at: offset),
                action: action,
                actionRange: actionRange,
                disabled: chain.filter { $0.name == "disabled" }.map { $0.arguments.map { collapse(code.text($0)) } ?? "" },
                help: chain.first { $0.name == "help" }?.arguments
                    .map { String(decoding: rawBytes[$0], as: UTF8.self) }))
        }
        return EditorReading(code: code,
                             members: Dictionary(members.map { ($0.name, $0.body) }, uniquingKeysWith: { first, _ in first }),
                             controls: controls,
                             raw: rawBytes)
    }

    // MARK: - Tests

    @Test("#1378: on the Mac the ⋯ menu carries Export packet, and on iOS it does not")
    func theMoreMenuCarriesExportOnTheMacOnly() throws {
        let mac = try Self.readEditor(for: .macOS)
        let iOS = try Self.readEditor(for: .iOS)
        // Anti-vacuity: the ⋯ menu's body was found and read on both platforms. It holds Priority
        // Tiers…, Duplicate, Re-seed from Project and Delete everywhere, and Rename on the Mac.
        for (platform, reading) in [(Platform.macOS, mac), (.iOS, iOS)] {
            #expect(reading.buttonCount(in: "moreMenuItems") >= 4,
                    "\(platform): read \(reading.buttonCount(in: "moreMenuItems")) Buttons in moreMenuItems, expected its four shared items at least")
        }
        let macMenu = mac.controls.filter { $0.member == "moreMenuItems" }
        #expect(macMenu.count == 1, """
            The Mac's ⋯ menu (moreMenuItems) holds \(macMenu.count) Export packet items; it must hold one. \
            The window can be narrower than its toolbar (its minimum width is 640 pt), and a saved frame \
            does not take a new default size, so the toolbar button can go behind the overflow chevron. \
            The ⋯ item keeps the packet in reach, and it is what Docs/macOS-User-Manual.md describes.
            """)
        let iOSMenu = iOS.controls.filter { $0.member == "moreMenuItems" }
        #expect(iOSMenu.isEmpty, """
            iOS compiles an Export packet item into moreMenuItems (line(s) \(iOSMenu.map(\.line))). The \
            iPhone's consolidated menu lists Export packet first and then includes moreMenuItems, so the \
            item shows twice there: put it behind `#if os(macOS)`, as Rename is.
            """)
        // Every Export packet control each platform compiles, by the member that holds it.
        #expect(mac.controls.map(\.member).sorted() == ["exportToolbarItem", "moreMenuItems"],
                "macOS compiles Export packet controls in \(mac.controls.map { "\($0.member):\($0.line)" })")
        #expect(iOS.controls.map(\.member).sorted() == ["editorToolbar", "exportToolbarItem"],
                "iOS compiles Export packet controls in \(iOS.controls.map { "\($0.member):\($0.line)" })")
    }

    @Test("#1378: every Export packet control runs the toolbar button's action and is disabled by its rule")
    func everyExportControlRunsTheButtonsAction() throws {
        for platform in [Platform.macOS, .iOS] {
            let reading = try Self.readEditor(for: platform)
            let buttons = reading.controls.filter { $0.member == "exportToolbarItem" }
            try #require(buttons.count == 1, "\(platform): found \(buttons.count) Export packet buttons in exportToolbarItem")
            let button = buttons[0]
            #expect(reading.opensThePacketSheet(button), """
                \(platform): the toolbar button's action «\(button.action)» does not set showShare = true, \
                itself or in an editor member it calls, so it no longer opens the packet sheet.
                """)
            #expect(button.disabled.count == 1 && button.disabled.first?.isEmpty == false,
                    "\(platform): the toolbar button carries \(button.disabled) as .disabled arguments; expected one rule")
            let others = reading.controls.filter { $0.member != "exportToolbarItem" }
            #expect(others.count == 1, "\(platform): expected one other Export packet control, found \(others.count)")
            for control in others {
                #expect(control.action == button.action, """
                    \(platform): the Export packet item in \(control.member) (line \(control.line)) runs \
                    «\(control.action)», but the toolbar button runs «\(button.action)». Every Export packet \
                    control must run the same action.
                    """)
                #expect(control.disabled == button.disabled, """
                    \(platform): the Export packet item in \(control.member) (line \(control.line)) is disabled \
                    by \(control.disabled), the toolbar button by \(button.disabled). A plan with no documents \
                    has nothing to export, whichever control is used.
                    """)
            }
        }
    }

    @Test("#1378: the Export packet toolbar button carries a tooltip on the Mac")
    func theExportButtonHasHelp() throws {
        let mac = try Self.readEditor(for: .macOS)
        let buttons = mac.controls.filter { $0.member == "exportToolbarItem" }
        try #require(buttons.count == 1, "found \(buttons.count) Export packet buttons in exportToolbarItem")
        let help = try #require(buttons[0].help, """
            The Export packet toolbar button has no .help. On the Mac it is drawn as an icon alone, so the \
            tooltip is where it says what it does, as the Collections window's Export… does.
            """)
        #expect(help.contains(Self.exportHelpKey) && help.contains("defaultValue:"),
                "the tooltip must be localized under \(Self.exportHelpKey) with a defaultValue: — found \(help)")
    }

    /// The Mac toolbar's other icon-only controls: the editor member holding each, its call, the key
    /// its `label:` closure carries, and the key of the tooltip that is its own.
    static let iconOnlyNeighbours: [(member: String, call: String, labelKey: String, helpKey: String)] = [
        ("filterToolbarMenu", "Menu", "\"archiveVisit.filter.menu\"", "\"archiveVisit.filter.menu.help\""),
        ("infoToolbarItem", "Button", "\"archiveVisit.editor.about\"", "\"archiveVisit.editor.about.help\""),
        ("moreToolbarItem", "Menu", "\"archiveVisit.editor.more\"", "\"archiveVisit.editor.more.help\""),
    ]

    @Test("#1378: on the Mac, Filter, About research targets and ⋯ each carry a tooltip of their own")
    func theToolbarsOtherIconsHaveHelp() throws {
        let mac = try Self.readEditor(for: .macOS)
        for control in Self.iconOnlyNeighbours {
            let helps = mac.helps(ofCall: control.call, labelled: control.labelKey, in: control.member)
            try #require(helps.count == 1, """
                macOS: found \(helps.count) \(control.call) calls whose label: carries \(control.labelKey) in \
                \(control.member), expected one — re-derive this test
                """)
            #expect(helps[0].count == 1 && helps[0].allSatisfy { $0.contains(control.helpKey) && $0.contains("defaultValue:") }, """
                macOS: the \(control.call) in \(control.member) carries \(helps[0].count) .help modifiers \(helps[0]). \
                It is drawn as its icon alone in the Mac toolbar, beside Export packet's button, so it needs \
                one tooltip of its own, localized under \(control.helpKey) with a defaultValue:.
                """)
        }
        // iOS compiles the ⋯ menu without its tooltip, which names Export packet and Rename.
        let iOS = try Self.readEditor(for: .iOS)
        let iOSMore = iOS.helps(ofCall: "Menu", labelled: "\"archiveVisit.editor.more\"", in: "moreToolbarItem")
        try #require(iOSMore.count == 1, "iOS: found \(iOSMore.count) ⋯ menus in moreToolbarItem, expected one")
        #expect(iOSMore[0].isEmpty, """
            iOS compiles the ⋯ menu's tooltip \(iOSMore[0]), which names Export packet and Rename; iPad's ⋯ \
            menu holds neither. Keep it behind `#if os(macOS)`.
            """)
    }

    @Test("#1378: the plan picker's name keeps to one line, cut at the tail, within a fixed width")
    func thePlanPickerLabelIsCapped() throws {
        let raw = try Self.source(Self.managerPath)
        let code = MaskedSwift(raw).compiled(for: .macOS).code
        let manager = code.typeDeclarations(file: 0).filter { $0.name == "MacArchiveVisitManagerView" && !$0.isExtension }
        try #require(manager.count == 1, "found \(manager.count) MacArchiveVisitManagerView declarations")
        let picker = try #require(code.members(in: manager[0].body).first { $0.name == "planPickerMenu" },
                                  "MacArchiveVisitManagerView has no planPickerMenu — re-derive this test")
        let menus = code.wordOffsets("Menu", in: picker.body).compactMap { code.call(named: "Menu", at: $0) }
        try #require(menus.count == 1, "planPickerMenu makes \(menus.count) Menu calls, expected one")
        let label = try #require(menus[0].labelledClosures.first { $0.label == "label" }?.range,
                                 "the plan picker's Menu has no label: closure")
        let names = code.wordOffsets("Text", in: label)
            .compactMap { code.call(named: "Text", at: $0) }
            .filter { $0.arguments.map { code.text($0).contains("selectedPlan?.displayName") } == true }
        try #require(names.count == 1, "the picker's label holds \(names.count) Texts of the plan's name, expected one")
        let chain = code.modifierChain(after: names[0].end)
        let modifiers = chain.map { "\($0.name)\($0.arguments.map { Self.collapse(code.text($0)) } ?? "")" }
        #expect(modifiers.contains("lineLimit(1)"), "the plan's name has no .lineLimit(1): its modifiers are \(modifiers)")
        #expect(modifiers.contains("truncationMode(.tail)"),
                "the plan's name is not cut at the tail (.truncationMode(.tail)): its modifiers are \(modifiers)")
        // A line limit alone narrows nothing in a toolbar, which gives an item its content's own width:
        // measured, the toolbar needed exactly as much room with it as without it. Only a maximum
        // width makes the name truncate.
        let caps = chain.filter { $0.name == "frame" }
            .compactMap { $0.arguments.flatMap { code.topLevelArgument("maxWidth", in: $0) } }
            .map { Self.collapse(code.text($0)) }
        try #require(caps.count == 1, "the plan's name must carry one .frame(maxWidth:), found \(caps)")
        let cap = try #require(Self.literalWidth(caps[0], in: code),
                               "the name's maximum width «\(caps[0])» is neither a number nor a static let set to one")
        #expect(cap == Self.measuredPlanNameMaxWidth, """
            The picker caps the plan's name at \(cap) pt, but measuredToolbarFitWidth \
            (\(Self.measuredToolbarFitWidth) pt) was measured with a \(Self.measuredPlanNameMaxWidth) pt cap. \
            A wider cap widens the toolbar: measure again on a Mac and update both numbers, and the \
            window's default size if the new fit is wider.
            """)
    }

    /// The value of a width written as `text`: a number, or the name of a `static let` in `code`
    /// set to one (`Self.planNameMaxWidth`); `nil` otherwise.
    fileprivate static func literalWidth(_ text: String, in code: MaskedSwift) -> Int? {
        if let value = Int(text) { return value }
        guard let name = text.split(separator: ".").last.map(String.init),
              let pattern = try? NSRegularExpression(
                pattern: #"static\s+let\s+"# + NSRegularExpression.escapedPattern(for: name)
                    + #"\s*(?::\s*CGFloat\s*)?=\s*([0-9]+)(?![0-9.])"#) else { return nil }
        let all = code.text(0..<code.bytes.count)
        let matches = pattern.matches(in: all, range: NSRange(all.startIndex..., in: all))
        guard matches.count == 1, let range = Range(matches[0].range(at: 1), in: all) else { return nil }
        return Int(all[range])
    }

    @Test("#1378: the Archives Visits window opens at least as wide as its toolbar")
    func theWindowOpensWideEnoughForItsToolbar() throws {
        let raw = try Self.source(Self.appPath)
        let rawBytes = Array(raw.utf8)
        let code = MaskedSwift(raw).compiled(for: .macOS).code
        let windows = code.wordOffsets("Window")
            .compactMap { code.call(named: "Window", at: $0) }
            .filter { String(decoding: rawBytes[$0.start..<$0.end], as: UTF8.self).contains("\"frus.archiveVisits\"") }
        try #require(windows.count == 1, "the Mac compiles \(windows.count) Window scenes with id frus.archiveVisits")
        let sizes = code.modifierChain(after: windows[0].end).filter { $0.name == "defaultSize" }
        try #require(sizes.count == 1, "the Archives Visits window carries \(sizes.count) .defaultSize modifiers")
        let width = try #require(sizes[0].arguments
            .flatMap { code.topLevelArgument("width", in: $0) }
            .flatMap { Int(Self.collapse(code.text($0))) }, "the window's .defaultSize passes no literal width:")
        #expect(Self.measuredToolbarFitWidth > 900,
                "the measured fit width must be recorded, and #1378 saw the toolbar overflow at 900 pt")
        #expect(width >= Self.measuredToolbarFitWidth, """
            The Archives Visits window opens \(width) pt wide, below the \(Self.measuredToolbarFitWidth) pt at \
            which its toolbar was measured to show every item, so a new window opens with Filter, Export \
            packet and About research targets behind the overflow chevron (#1378).
            """)
    }

    // MARK: - Scanner fixtures (one per rule the reading applies)

    /// A stand-in editor with one Export packet control per shape the reading must tell apart.
    static let editorFixture = #"""
        struct ArchiveVisitEditorView: View {
            @State private var showShare = false
            var body: some View { Text("x") }
            private var inline: some View {
                Button {
                    showShare = true
                } label: {
                    Label(String(localized: "archiveVisit.editor.export", defaultValue: "Export packet"),
                          systemImage: "square.and.arrow.up")
                }
                .disabled(isEmpty)
            }
            private var viaArgument: some View {
                Button(action: exportPacket) {
                    Label(String(localized: "archiveVisit.editor.export", defaultValue: "Export packet"),
                          systemImage: "square.and.arrow.up")
                }
                .help(String(localized: "archiveVisit.editor.export.help", defaultValue: "Tip"))
            }
            private var elsewhere: some View {
                Button { showTiers = true } label: {
                    Label(String(localized: "archiveVisit.editor.export", defaultValue: "Export packet"),
                          systemImage: "square.and.arrow.up")
                }
            }
            private var helpKeyOnly: some View {
                Button { showShare = true } label: {
                    Label(String(localized: "archiveVisit.editor.export.help", defaultValue: "Not an export label"),
                          systemImage: "x")
                }
            }
            #if os(iOS)
            private var iOSOnly: some View {
                Button { showShare = true } label: {
                    Label(String(localized: "archiveVisit.editor.export", defaultValue: "Export packet"),
                          systemImage: "square.and.arrow.up")
                }
            }
            #endif
            private func exportPacket() { showShare = true }
        }
        """#

    @Test("#1378 scanner: an action is read from a trailing closure or action:, directly or through a member")
    func readingTellsTheControlShapesApart() throws {
        let mac = try Self.readEditor(source: Self.editorFixture, for: .macOS)
        let iOS = try Self.readEditor(source: Self.editorFixture, for: .iOS)
        // The label key is matched with its closing quote, so `….export.help` is not an export control;
        // and a control inside `#if os(iOS)` is one on iOS only.
        #expect(mac.controls.map(\.member) == ["inline", "viaArgument", "elsewhere"])
        #expect(iOS.controls.map(\.member) == ["inline", "viaArgument", "elsewhere", "iOSOnly"])
        let byMember = Dictionary(mac.controls.map { ($0.member, $0) }, uniquingKeysWith: { first, _ in first })
        let inline = try #require(byMember["inline"])
        let viaArgument = try #require(byMember["viaArgument"])
        let elsewhere = try #require(byMember["elsewhere"])
        // A trailing closure: braces folded away, and the flag set in it directly.
        #expect(inline.action == "showShare = true")
        #expect(mac.opensThePacketSheet(inline))
        #expect(inline.disabled == ["(isEmpty)"])
        #expect(inline.help == nil)
        // An `action:` argument naming a member, which sets the flag in its own body.
        #expect(viaArgument.action == "exportPacket")
        #expect(mac.opensThePacketSheet(viaArgument))
        #expect(viaArgument.disabled.isEmpty)
        #expect(viaArgument.help?.contains(Self.exportHelpKey) == true)
        // A closure that sets some other flag does not open the sheet.
        #expect(elsewhere.action == "showTiers = true")
        #expect(!mac.opensThePacketSheet(elsewhere))
    }

    /// A stand-in toolbar with one tooltip per shape the reading must tell apart.
    static let tooltipFixture = #"""
        struct ArchiveVisitEditorView: View {
            var body: some View { Text("x") }
            private var pastAnotherModifier: some View {
                Menu {
                    Button("Item") { }
                } label: {
                    Label(String(localized: "fixture.menu", defaultValue: "Menu"), systemImage: "x")
                }
                .disabled(false)
                .help(String(localized: "fixture.menu.help", defaultValue: "Tip"))
            }
            private var keyInAnItem: some View {
                Menu {
                    Button { } label: { Label(String(localized: "fixture.menu", defaultValue: "Menu"), systemImage: "x") }
                } label: {
                    Label(String(localized: "fixture.other", defaultValue: "Other"), systemImage: "x")
                }
                .help(String(localized: "fixture.other.help", defaultValue: "Tip"))
            }
            private var macOnly: some View {
                Menu {
                    Button("Item") { }
                } label: {
                    Label(String(localized: "fixture.menu", defaultValue: "Menu"), systemImage: "x")
                }
                #if os(macOS)
                .help(String(localized: "fixture.mac.help", defaultValue: "Tip"))
                #endif
            }
        }
        """#

    @Test("#1378 scanner: a tooltip is read from the control whose label: carries the key, through a platform #if")
    func readingFindsATooltipByItsControlsLabel() throws {
        let mac = try Self.readEditor(source: Self.tooltipFixture, for: .macOS)
        let iOS = try Self.readEditor(source: Self.tooltipFixture, for: .iOS)
        let key = "\"fixture.menu\""
        // Read past another modifier in the chain.
        let past = mac.helps(ofCall: "Menu", labelled: key, in: "pastAnotherModifier")
        #expect(past.count == 1 && past.first?.count == 1 && past.first?.first?.contains("\"fixture.menu.help\"") == true,
                "read \(past)")
        // The key carried by one of the menu's items, not by its label:, is not the menu's.
        #expect(mac.helps(ofCall: "Menu", labelled: key, in: "keyInAnItem").isEmpty)
        // A tooltip behind `#if os(macOS)` is the Mac's alone.
        let macOnly = mac.helps(ofCall: "Menu", labelled: key, in: "macOnly")
        #expect(macOnly.count == 1 && macOnly.first?.first?.contains("\"fixture.mac.help\"") == true, "read \(macOnly)")
        let iOSOnly = iOS.helps(ofCall: "Menu", labelled: key, in: "macOnly")
        #expect(iOSOnly.count == 1 && iOSOnly.first?.isEmpty == true, "iOS read \(iOSOnly)")
    }

    @Test("#1378 scanner: a maximum width is read as a number or as a static let set to one")
    func literalWidthReadsANumberOrAConstant() {
        func code(_ source: String) -> MaskedSwift { MaskedSwift(source).compiled(for: .macOS).code }
        let declared = code("enum A { static let planNameMaxWidth: CGFloat = 260 }")
        #expect(Self.literalWidth("240", in: declared) == 240, "a number is its own value")
        #expect(Self.literalWidth("Self.planNameMaxWidth", in: declared) == 260, "a constant is read from its declaration")
        #expect(Self.literalWidth("planNameMaxWidth", in: code("enum A { static let planNameMaxWidth = 250 }")) == 250,
                "a declaration with no type annotation is read too")
        #expect(Self.literalWidth("Self.cap", in: code("enum A { static let cap: CGFloat = 2.5e2 }")) == nil,
                "a value that is not a whole number is not read as its leading digits")
        #expect(Self.literalWidth("Self.cap", in: code("enum A { static let cap = 1 }\nenum B { static let cap = 2 }")) == nil,
                "a name declared twice is not guessed between")
        #expect(Self.literalWidth("Self.cap", in: declared) == nil, "an undeclared name has no value")
    }
}

// MARK: - MacToolbarWindowFitTests

/// Source gate for MAC-3 (L21, #1921): **the Search and Corpus Analytics windows open at least as wide
/// as their toolbars**, as #1378 pinned the Archives Visits window (`ArchiveVisitMacToolbarFitTests`).
///
/// ## The defect it stops
/// Search opened at 820 pt and Corpus Analytics at 760, and their toolbars needed more (the UI review
/// put it at about 1,250 and 1,060), so a new window opened with Facets and Export behind the
/// overflow chevron (») (HIG `toolbars.md`: "avoid layouts that cause toolbar items to overflow by
/// default"). Both capture sittings had widened the two windows to 1,440 pt, which is why no frame
/// showed it, and the Quick Start sent readers to Facets "in the title bar".
///
/// ## The widths, measured
/// Measured on 2026-11-16 in the Mac check copy (macOS 27, a 1,710 × 1,107 pt screen), built at
/// `1b5c5312`, the branch before this commit: each window was set 2 pt at a time through System
/// Events, widening from below its fit and narrowing from above it, and its toolbar's items read at
/// each width (`tools/mac-check-copy/README.md`, *Driving and reading the copy*). Search's toolbar is
/// the Reading switch and five buttons; at 820 pt all five were in the » menu, and they came out one
/// at a time from 940 pt, Facets last, at **1,342 pt** in both directions. Corpus Analytics opens on
/// By Year, where its toolbar is widest (the Measure and Values switches show only on By Year and By
/// Decade): nine items, of which seven were in the » menu at 760 pt, all of them out at **1,090 pt**
/// in both directions. Each opens a little wider than its figure: Search at 1,380, Corpus Analytics
/// at 1,120.
///
/// ## Where it can fail
/// A source scan, as #1378's is: it fails when a window's `.defaultSize` is below the width its
/// toolbar was measured to need, or wider than the narrowest screen it must fit, a 13-inch MacBook
/// Air's at its default resolution. A saved window frame does not take a new default size, so a
/// window a reader has narrowed still overflows, and its items are still in the » menu.
///
/// Version history:
///   1.0 — L21 (MAC-3): initial implementation
struct MacToolbarWindowFitTests {

    /// A tool window whose toolbar was measured, by the scene id it is declared with.
    struct MeasuredWindow {
        /// The `Window` scene's id.
        let id: String
        /// The window's name, for the failure message.
        let name: String
        /// The narrowest width, in points, at which its toolbar showed every item with no » menu,
        /// widening the window from its minimum (the figure #1378 recorded).
        let measuredFit: Int
    }

    /// The two windows MAC-3 names.
    static let windows: [MeasuredWindow] = [
        MeasuredWindow(id: "frus.search", name: "Search", measuredFit: 1342),
        MeasuredWindow(id: "frus.analytics", name: "Corpus Analytics", measuredFit: 1090),
    ]

    /// The width, in points, of a 13-inch MacBook Air's screen at its default resolution: 1,470 on
    /// the M2 and later models, 1,440 on the M1. A default wider than the narrower of the two
    /// opens clipped to the screen there.
    static let narrowestDefaultScreenWidth = 1440

    @Test("MAC-3: the Search and Corpus Analytics windows open at least as wide as their toolbars, and fit a 13-inch MacBook Air")
    func theWindowsOpenWideEnoughForTheirToolbars() throws {
        let raw = try ArchiveVisitMacToolbarFitTests.source(ArchiveVisitMacToolbarFitTests.appPath)
        let rawBytes = Array(raw.utf8)
        let code = MaskedSwift(raw).compiled(for: .macOS).code
        for window in Self.windows {
            let scenes = code.wordOffsets("Window")
                .compactMap { code.call(named: "Window", at: $0) }
                .filter { String(decoding: rawBytes[$0.start..<$0.end], as: UTF8.self).contains("\"\(window.id)\"") }
            try #require(scenes.count == 1, "the Mac compiles \(scenes.count) Window scenes with id \(window.id)")
            let sizes = code.modifierChain(after: scenes[0].end).filter { $0.name == "defaultSize" }
            try #require(sizes.count == 1, "the \(window.name) window carries \(sizes.count) .defaultSize modifiers")
            let width = try #require(sizes[0].arguments
                .flatMap { code.topLevelArgument("width", in: $0) }
                .flatMap { Int(ArchiveVisitMacToolbarFitTests.collapse(code.text($0))) },
                "the \(window.name) window's .defaultSize passes no literal width:")
            #expect(window.measuredFit > 900, "the \(window.name) toolbar's measured width must be recorded")
            #expect(width >= window.measuredFit, """
                The \(window.name) window opens \(width) pt wide, below the \(window.measuredFit) pt at which its \
                toolbar was measured to show every item, so a new window opens with items behind the » menu \
                (MAC-3, #1921).
                """)
            #expect(width <= Self.narrowestDefaultScreenWidth, """
                The \(window.name) window opens \(width) pt wide, wider than a 13-inch MacBook Air's screen at its \
                default resolution (\(Self.narrowestDefaultScreenWidth) pt).
                """)
        }
    }
}

// MARK: - MacCollectionsWindowSourceTests

/// Source gate for the Mac Collections window's polish lane (MACCOL): **the toolbar picker caps a long collection
/// name (#1446), the ⚙ Collection popover's Note rests capped like the Introduction beside it (#1449), and the detail
/// pane writes only the field the reader edits and follows the others (#1413's shape on the Mac).**
///
/// ## The defects it stops
/// - **#1446.** The picker's label was the collection's whole name with no line limit, and a toolbar item is as wide
///   as its content, so a long name pushed Add, Sort, Collection settings, Export and the inspector toggle behind the
///   overflow chevron — the defect #1378 fixed in the Archives Visits window. Its counts printed ungrouped ("12345").
/// - **#1449.** The Note was a plain `TextEditor` in a 60–140 pt frame: a note past about seven lines scrolled inside
///   it and was cut through a line, while the Introduction directly below rested capped with an ellipsis.
/// - **The detail pane (#1413's shape).** Seven `onChange` handlers each called `saveMetadata()`, which wrote all seven
///   fields from the pane's `@State` copies, and the pane followed only the name. So any edit put the pane's stale
///   copies over a description, subtitle, author line or flag another writer had changed — iCloud bringing an edit from
///   another device — and following a rename from the Manage Collections sheet wrote the other six back.
///
/// - **#2220 (L135).** With a project active, the project banner was drawn above the pane, in the window's own stack,
///   over the view that carries `.inspector`. That view then laid out as though it began under the toolbar: while the
///   inspector was closed, a blank strip the toolbar's height covered the Contents label and the top of the first row,
///   and the banner's gray rose under the toolbar. With nothing hidden, the gray was only as wide as the banner's words.
/// - **#2233 (L135).** Beside a row's text in a narrow column, with the inspector open, the Configure pill was the view
///   that gave way: it read *Con-fig-ure*, and at the window's narrowest a letter to a line.
///
/// ## How it reads
/// `MacCollectionManagerView.swift` as the Mac compiles it, through `MaskedSwift`, comments and string literals
/// blanked; every match is a whole call with its balanced parentheses and braces, never a window of lines.
///
/// ## Where it can fail
/// These are source scans: they give the same answer on every test destination, and none can see the Mac draw (no
/// test target runs on macOS). The toolbar's fit with a long name was measured once, in a scratch copy of the app
/// (the 2026-10-01 entry of `Planning/DEVELOPMENT-PLAN.md`, review round 1); the Note's ellipsis and an edit surviving
/// a change from another device are the owner's checks on a Mac, through `tools/mac-check-copy`. The rules the pane
/// commits and follows by — `CollectionEditorCommit`, `FrontMatterModelSync` — are the iOS editor's, which
/// `CollectionEditorNamingTests` drives in a hosted editor; what these scans add is that the Mac pane calls them, opens
/// the Note on the saved note, and saves each write it makes.
///
/// Version history:
///   1.0 — MACCOL (#1446, #1449, and the detail pane's per-field commit): initial implementation
///   1.1 — MACCOL review, round 1: the pane's setter and `commitNote` save what they wrote, the Note's editor opens on
///         the pane's copy of the note, and Manage Collections' rows group their counts
///   1.2 — L135: the project banner is drawn inside the pane, above its columns, at the column's width (#2220), and the
///         Configure pill's label keeps to one line (#2233)
///   1.3 — L149: the live preview keeps a floor beside Contents, 263 points (the owner's answer 630)
///   1.4 — L192 (#2409): a letter typed in Collection settings doesn't draw the pane. Its four texts are an object's, it
///         holds no query and is compared before it's drawn, and what's typed is saved once the reader pauses
struct MacCollectionsWindowSourceTests {

    /// The Collections window, from the app's source root.
    static let managerPath = "Collections/MacCollectionManagerView.swift"

    /// The seven fields the detail pane holds copies of, by the pane's own names, with the collection property each one is.
    /// The three switches are `@State`s, and since L192 the four texts are one object's (``aLetterDoesNotDrawThePane()``).
    static let paneFields: [(state: String, property: String)] = [
        ("texts.name", "name"), ("texts.note", "note"), ("texts.subtitle", "subtitle"), ("texts.authorLine", "authorLine"),
        ("includeColophon", "includeColophon"), ("includeProjectProvenance", "includeProjectProvenance"),
        ("includeMethodAppendix", "includeMethodAppendix"),
    ]

    /// The window's file as the Mac compiles it, its unmasked bytes, and one declared type's members by name.
    fileprivate struct Reading {
        let code: MaskedSwift
        let raw: [UInt8]
        let typeBody: Range<Int>
        let members: [String: Range<Int>]

        /// The unmasked source in `range`.
        func unmasked(_ range: Range<Int>) -> String { String(decoding: raw[range], as: UTF8.self) }
    }

    /// Reads `type` in the window's file as the Mac compiles it.
    fileprivate static func read(_ type: String) throws -> Reading {
        let raw = try ArchiveVisitMacToolbarFitTests.source(managerPath)
        #expect(raw.utf8.count > 10_000, "\(managerPath) read \(raw.utf8.count) bytes; the scan read nothing")
        let code = MaskedSwift(raw).compiled(for: .macOS).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == type && !$0.isExtension }
        try #require(declarations.count == 1, "found \(declarations.count) \(type) declarations in \(managerPath)")
        let members = code.members(in: declarations[0].body)
        return Reading(code: code, raw: Array(raw.utf8), typeBody: declarations[0].body,
                       members: Dictionary(members.map { ($0.name, $0.body) }, uniquingKeysWith: { first, _ in first }))
    }

    // MARK: - #1446

    /// The picker's name keeps to one line, cut at the tail, within the Archives picker's measured cap — a line limit
    /// alone narrows nothing in a toolbar (#1378 measured it) — and every count it prints is grouped.
    @Test("#1446: the collection picker's name keeps to one line, cut at the tail, within a fixed width")
    func theCollectionPickerLabelIsCapped() throws {
        let reading = try Self.read("MacCollectionManagerView")
        let code = reading.code
        let picker = try #require(reading.members["collectionPickerMenu"],
                                  "MacCollectionManagerView has no collectionPickerMenu — re-derive this test")
        let menus = code.wordOffsets("Menu", in: picker).compactMap { code.call(named: "Menu", at: $0) }
        try #require(menus.count == 1, "collectionPickerMenu makes \(menus.count) Menu calls, expected one")
        let label = try #require(menus[0].labelledClosures.first { $0.label == "label" }?.range,
                                 "the collection picker's Menu has no label: closure")
        let names = code.wordOffsets("Text", in: label)
            .compactMap { code.call(named: "Text", at: $0) }
            .filter { $0.arguments.map { code.text($0).contains("collectionDisplayName") } == true }
        try #require(names.count == 1, "the picker's label holds \(names.count) Texts of the collection's name, expected one")
        let chain = code.modifierChain(after: names[0].end)
        let modifiers = chain.map { "\($0.name)\($0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } ?? "")" }
        #expect(modifiers.contains("lineLimit(1)"), "the collection's name has no .lineLimit(1): its modifiers are \(modifiers)")
        #expect(modifiers.contains("truncationMode(.tail)"),
                "the collection's name is not cut at the tail (.truncationMode(.tail)): its modifiers are \(modifiers)")
        let caps = chain.filter { $0.name == "frame" }
            .compactMap { $0.arguments.flatMap { code.topLevelArgument("maxWidth", in: $0) } }
            .map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) }
        try #require(caps.count == 1, "the collection's name must carry one .frame(maxWidth:), found \(caps)")
        let cap = try #require(ArchiveVisitMacToolbarFitTests.literalWidth(caps[0], in: code),
                               "the name's maximum width «\(caps[0])» is neither a number nor a static let set to one")
        #expect(cap == ArchiveVisitMacToolbarFitTests.measuredPlanNameMaxWidth, """
            The picker caps the collection's name at \(cap) pt; the Archives picker's measured cap is \
            \(ArchiveVisitMacToolbarFitTests.measuredPlanNameMaxWidth) pt. A wider cap widens the toolbar, so a new \
            value needs measuring on a Mac.
            """)
        // Every count the picker prints is grouped: in its label and in each row of its menu. The rows print theirs in
        // a string interpolation, which the masked code blanks, so the counts are read from the unmasked body with
        // each line's `//` comment cut.
        let body = reading.unmasked(picker).components(separatedBy: "\n")
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
            .joined(separator: "\n")
        let counts = body.components(separatedBy: "documentCount").count - 1
        let grouped = body.components(separatedBy: "documentCount.formatted()").count - 1
        #expect(counts >= 2, "the picker prints \(counts) counts; its label and its rows each print one")
        #expect(grouped == counts, "the picker prints \(counts - grouped) of its \(counts) document counts ungrouped")
    }

    /// Manage Collections' rows print the same count as the picker, grouped the same way: before MACCOL they printed it
    /// ungrouped ("12345") beside the picker's ungrouped label, and the lane grouped both.
    @Test("#1446: Manage Collections' rows group their counts as the picker does")
    func manageCollectionsRowsGroupTheirCounts() throws {
        let reading = try Self.read("ManageCollectionRow")
        let body = reading.unmasked(reading.typeBody).components(separatedBy: "\n")
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
            .joined(separator: "\n")
        let counts = body.components(separatedBy: "documentCount").count - 1
        let grouped = body.components(separatedBy: "documentCount.formatted()").count - 1
        #expect(counts >= 1, "ManageCollectionRow prints \(counts) counts; each row prints its collection's")
        #expect(grouped == counts, "ManageCollectionRow prints \(counts - grouped) of its \(counts) document counts ungrouped")
    }

    // MARK: - #1449

    /// The Note rests capped like the Introduction: the popover's form holds no `TextEditor`, and its Note is the shared
    /// capped editor in its plain-text mode — no formatting bar, because the collection's note is a plain `String?`
    /// and a stored rich-text field would be a CloudKit schema change — committing the field it edits.
    @Test("#1449: the popover's Note is the capped editor in plain-text mode, not a fixed-height TextEditor")
    func thePopoverNoteRestsCapped() throws {
        let reading = try Self.read("CollectionDetailPane")
        let code = reading.code
        let form = try #require(reading.members["macCollectionSettingsForm"],
                                "CollectionDetailPane has no macCollectionSettingsForm — re-derive this test")
        let editors = code.wordOffsets("TextEditor", in: form).compactMap { code.call(named: "TextEditor", at: $0) }
        #expect(editors.isEmpty, "the popover still draws \(editors.count) TextEditor(s), at lines \(editors.map { code.line(at: $0.start) })")
        let capped = code.wordOffsets("RichTextEditor", in: form)
            .compactMap { code.call(named: "RichTextEditor", at: $0) }
            .filter { $0.arguments.map { code.text($0).contains(".noteInPopover") } == true }
        try #require(capped.count == 1, "the popover holds \(capped.count) RichTextEditor(s) capped .noteInPopover, expected one")
        let arguments = try #require(capped[0].arguments)
        let plain = code.topLevelArgument("plainText", in: arguments).map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) }
        #expect(plain == "true", "the Note's editor is not in plain-text mode (plainText: \(plain ?? "absent"))")
        // The editor reads its text once, when it is made, and `commitNote` writes back everything it holds: opened on
        // anything but the pane's copy of the note, the reader's first keystroke would save over the note.
        let seed = code.topLevelArgument("plainFallback", in: arguments).map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) }
        #expect(seed == "texts.note", "the Note's editor opens on «\(seed ?? "nothing")», not the pane's copy of the collection's note")
        let report = try #require(capped[0].trailingClosure, "the Note's editor hands its edits to nothing")
        #expect(code.memberReferences(in: report).contains("commitNote"),
                "the Note's edits do not reach commitNote: «\(ArchiveVisitMacToolbarFitTests.collapse(code.text(report)))»")
        let commitNote = try #require(reading.members["commitNote"], "CollectionDetailPane has no commitNote")
        #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(commitNote))
                    .contains("CollectionEditorCommit.text(plain, to: \\.note, of: collection)"),
                "commitNote does not commit the note through CollectionEditorCommit.text")
        #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(commitNote))
                    .contains("if CollectionEditorCommit.text(plain, to: \\.note, of: collection) { typing.save(modelContext) }"),
                "commitNote does not save the note it wrote: left to autosave, it is lost when the app is closed first")
    }

    // MARK: - The detail pane's per-field commit (#1413's shape)

    /// Each field commits only itself, from its own control: no member of the pane writes two of the seven fields,
    /// none of them is saved from an `onChange`, and each control's binding is `committing($field)` handing the matching
    /// `CollectionEditorCommit` rule its own field.
    @Test("The detail pane writes only the field the reader edits, from that field's control")
    func eachPaneFieldCommitsOnlyItself() throws {
        let reading = try Self.read("CollectionDetailPane")
        let code = reading.code
        #expect(reading.members["saveMetadata"] == nil,
                "CollectionDetailPane still declares saveMetadata(), which wrote all seven fields from stale copies")
        for (member, body) in reading.members {
            let written = Self.paneFields.filter { field in
                !code.wordOffsets(field.property, in: body).filter { offset in
                    let before = code.text(max(body.lowerBound, offset - 11)..<offset)
                    let after = code.text(offset..<min(body.upperBound, offset + field.property.utf8.count + 3))
                    return before.hasSuffix("collection.")
                        && after.trimmingCharacters(in: .whitespaces).dropFirst(field.property.count)
                            .trimmingCharacters(in: .whitespaces).hasPrefix("=")
                        && !after.contains("==")
                }.isEmpty
            }
            #expect(written.count <= 1, "\(member) writes \(written.map(\.property)) on the collection: one edit writes one field")
        }
        let onChanges = code.wordOffsets("onChange", in: reading.typeBody).compactMap { offset -> String? in
            guard let call = code.call(named: "onChange", at: offset), let arguments = call.arguments,
                  let of = code.topLevelArgument("of", in: arguments) else { return nil }
            return ArchiveVisitMacToolbarFitTests.collapse(code.text(of))
        }
        let saved = onChanges.filter { value in Self.paneFields.contains { $0.state == value } }
        #expect(saved.isEmpty, "the pane reacts to its own field copies with onChange(of:) \(saved); each commits from its control")
        for field in Self.paneFields where field.property != "note" {
            let bindings = code.wordOffsets("committing", in: reading.typeBody)
                .compactMap { code.call(named: "committing", at: $0) }
                .filter { $0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } == "($\(field.state))" }
            try #require(bindings.count == 1, "\(field.state) is bound through committing($\(field.state)) \(bindings.count) times, expected once")
            let commit = try #require(bindings[0].trailingClosure, "committing($\(field.state)) names no commit")
            let rule = ArchiveVisitMacToolbarFitTests.collapse(code.text(commit))
            let expected = field.property == "name"
                ? "CollectionEditorCommit.name($0, to: collection)"
                : field.state.hasPrefix("include")
                    ? "CollectionEditorCommit.flag($0, to: \\.\(field.property), of: collection)"
                    : "CollectionEditorCommit.text($0, to: \\.\(field.property), of: collection)"
            #expect(rule == "{ \(expected) }", "committing($\(field.state)) commits «\(rule)», expected «{ \(expected) }»")
        }
        let committing = try #require(reading.members["committing"], "CollectionDetailPane has no committing(_:_:)")
        let setter = ArchiveVisitMacToolbarFitTests.collapse(code.text(committing))
        #expect(setter.contains("field.wrappedValue = newValue") && setter.contains("if commit(newValue)"),
                "committing(_:_:) does not set the field and commit only when the rule wrote: «\(setter)»")
        #expect(setter.contains("if commit(newValue) { typing.save(modelContext) }"),
                "committing(_:_:) does not save what its rule wrote: left to autosave, an edit is lost when the app is closed first: «\(setter)»")
    }

    /// The pane follows every field another writer changes — the iOS editor's `FrontMatterModelSync`, given all seven
    /// of the pane's copies — so a field the reader edits next starts from what the collection holds, and following
    /// writes nothing (the modifier has no way to). The Note is the exception while the ⚙ popover is open: its editor
    /// reads its text once, when the popover opens, so the copy follows and the editor on screen does not (the pane's
    /// own comment says so).
    ///
    /// Since L192 the modifier is applied by one of the pane's own, `CollectionPaneFollow`, which the pane hands its texts whole
    /// and its three switches (``aLetterDoesNotDrawThePane()``).
    @Test("The detail pane follows every field another writer changes")
    func thePaneFollowsEveryField() throws {
        let pane = try Self.read("CollectionDetailPane")
        let applied = pane.code.wordOffsets("CollectionPaneFollow", in: pane.typeBody)
            .compactMap { pane.code.call(named: "CollectionPaneFollow", at: $0)?.arguments }
        try #require(applied.count == 1, "the pane applies CollectionPaneFollow \(applied.count) times, expected once")
        for (label, handed) in [("texts", "texts"), ("includeColophon", "$includeColophon"),
                                ("includeProjectProvenance", "$includeProjectProvenance"),
                                ("includeMethodAppendix", "$includeMethodAppendix"), ("collection", "collection")] {
            let given = pane.code.topLevelArgument(label, in: applied[0]).map { ArchiveVisitMacToolbarFitTests.collapse(pane.code.text($0)) }
            #expect(given == handed, "the pane hands CollectionPaneFollow «\(given ?? "nothing")» as its \(label), not \(handed)")
        }

        let reading = try Self.read("CollectionPaneFollow")
        let code = reading.code
        let syncs = code.wordOffsets("FrontMatterModelSync", in: reading.typeBody)
            .compactMap { code.call(named: "FrontMatterModelSync", at: $0) }
        try #require(syncs.count == 1, "CollectionPaneFollow applies FrontMatterModelSync \(syncs.count) times, expected once")
        let arguments = try #require(syncs[0].arguments)
        let labels = ["collectionName", "collectionNote", "collectionSubtitle", "collectionAuthorLine",
                      "includeColophon", "includeProjectProvenance", "includeMethodAppendix"]
        for (label, field) in zip(labels, Self.paneFields) {
            let bound = code.topLevelArgument(label, in: arguments).map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) }
            #expect(bound == "$\(field.state)", "FrontMatterModelSync's \(label) is bound to «\(bound ?? "nothing")», not $\(field.state)")
        }
        let collection = code.topLevelArgument("collection", in: arguments).map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) }
        #expect(collection == "collection", "FrontMatterModelSync follows «\(collection ?? "nothing")», not the pane's collection")
    }

    // MARK: - #2409 (L192)

    /// A letter typed in Collection settings doesn't draw the pane. Four things keep it still, which its own comment gives,
    /// and one line undoes each: then a collection of 307 documents falls behind a quick typist again. What the pane draws
    /// from the entries is shared with iPhone and iPad, and `TypingInALongCollectionTests` counts how often that reads them.
    @Test("#2409: the detail pane reads none of the texts typed beside it, holds no query, and is compared before it's drawn")
    func aLetterDoesNotDrawThePane() throws {
        let pane = try Self.read("CollectionDetailPane")
        let code = pane.code
        #expect(code.wordOffsets("Query", in: pane.typeBody).isEmpty,
                "the pane holds a query, and SwiftData draws what holds one at every change to any stored model")

        // Its body hands the four texts on whole. It makes no binding to one either: a binding reads the text as it's made, and
        // four of them had each letter draw the pane (L192's walk of the Mac app, 2026-12-30).
        let body = try #require(pane.members["body"], "CollectionDetailPane has no body")
        let texts = code.wordOffsets("texts", in: body)
        #expect(texts.count >= 2, "the pane's body names its texts \(texts.count) times, so this looks in the wrong place")
        let read = texts.filter { code.text($0..<$0 + 6) == "texts." }
        #expect(read.isEmpty, "the pane's body reads a text the reader types, at lines \(read.map { code.line(at: $0) })")

        // Each of the popover's fields is drawn apart from the form, whose steps read the entries.
        let form = try #require(pane.members["macCollectionSettingsForm"], "CollectionDetailPane has no macCollectionSettingsForm")
        let apart = ["DrawnApart", "AuthorLinePrompt"].flatMap { name in
            code.wordOffsets(name, in: form).compactMap { code.call(named: name, at: $0)?.trailingClosure }
        }
        let fields = code.wordOffsets("HeldText", in: form)
        #expect(fields.count == 3, "the popover has \(fields.count) fields of one line, expected three")
        let withTheForm = fields.filter { field in !apart.contains { $0.contains(field) } }
        #expect(withTheForm.isEmpty, "a letter in the field at line \(withTheForm.map { code.line(at: $0) }) draws the form's two steps")

        // The window is drawn at each letter, since it holds queries. It compares the pane first, by all that it hands it.
        let window = try Self.read("MacCollectionManagerView")
        let windowBody = try #require(window.members["body"], "MacCollectionManagerView has no body")
        let made = try #require(window.code.wordOffsets("CollectionDetailPane", in: windowBody).first
            .flatMap { window.code.call(named: "CollectionDetailPane", at: $0) }, "the window makes no CollectionDetailPane")
        #expect(window.code.modifierChain(after: made.end).first?.name == "equatable", "the window doesn't compare the pane before it's drawn")
        // It makes a new pane each time it's drawn, so what a new one reads of the entries is kept (`KeptReading`), and the pane's
        // own initializer reads none of them.
        let first = made.arguments.flatMap { window.code.topLevelArgument("firstOutline", in: $0) }
            .map { ArchiveVisitMacToolbarFitTests.collapse(window.code.text($0)) }
        #expect(first == "firstOutline.value(of: [c]) { CollectionEntryOrdering.modelOrder(of: c) }",
                "each letter reads every entry for a pane's first outline: «\(first ?? "nothing")»")
        #expect(code.wordOffsets("modelOrder", in: pane.typeBody).isEmpty, "each letter reads every entry, in the pane's initializer")
        // The type is named where it's kept too, with no arguments.
        let compared = code.wordOffsets("CollectionPaneInputs", in: pane.typeBody)
            .compactMap { code.call(named: "CollectionPaneInputs", at: $0)?.arguments }
        let inputs = try #require(compared.first, "the pane keeps nothing to compare")
        for label in ["collection", "notes", "tags", "banner"] {
            #expect(code.topLevelArgument(label, in: inputs) != nil, "the pane isn't drawn when its \(label) changes")
        }
        // So the banner, which the window makes, is made of what's compared and nothing else.
        let banner = try #require(window.members["projectFilterBanner"], "MacCollectionManagerView has no projectFilterBanner")
        for name in ["appState", "activeProjectDisplayName", "hiddenCollectionCount"] {
            #expect(window.code.wordOffsets(name, in: banner).isEmpty, "the banner reads \(name), and the pane isn't drawn when it changes")
        }
    }

    /// What's typed waits for the reader to pause, so each way out of Collection settings saves it: closing the popover,
    /// going to another app, quitting, and choosing another collection. Manage Collections, which renames, does the same.
    ///
    /// The popover's own `onDisappear` isn't one of them. This test once asked for it, and it passed while the app, closed
    /// right after a letter, lost what was typed: SwiftUI didn't call it. What's read here is that the app listens to
    /// AppKit's word instead; that the word comes was seen in a hidden copy of the app.
    @Test("#2409: what's typed is saved at once where the reader leaves before the pause")
    func leavingSavesWhatWasTyped() throws {
        for type in ["CollectionDetailPane", "MacManageCollectionsSheet"] {
            let reading = try Self.read(type)
            #expect(ArchiveVisitMacToolbarFitTests.collapse(reading.code.text(reading.typeBody))
                        .contains(".modifier(SavesTypingAtOnce(typing: typing))"), "\(type) leaves what was typed unsaved")
        }
        let leaving = try Self.read("SavesTypingAtOnce")
        let ways = ArchiveVisitMacToolbarFitTests.collapse(leaving.code.text(leaving.typeBody))
        for way in ["NSPopover.willCloseNotification", "NSApplication.willResignActiveNotification",
                    "NSApplication.willTerminateNotification", ".onDisappear { typing.saveNow() }"] {
            #expect(ways.contains(way), "what was typed isn't saved at \(way)")
        }
        #expect(ways.components(separatedBy: "typing.saveNow()").count - 1 == 4)
    }

    // MARK: - #2220 and #2233 (L135)

    /// With a collection open, the window hands its project banner to the pane, which draws it above its columns,
    /// inside the stack that carries `.inspector`; the window draws it itself only where no collection is open, and
    /// there is no inspector. Drawn above the pane, the banner left a blank strip the toolbar's height over the Contents
    /// label while the inspector was closed (L135's walk of 1.1 (1865)'s code, and a harness at 1,140 and 849 points
    /// wide, where the inner placement drew no strip with the inspector open or closed).
    @Test("#2220: with a collection open, the project banner is drawn inside the pane that carries the inspector")
    func theBannerIsDrawnInsideThePane() throws {
        let manager = try Self.read("MacCollectionManagerView")
        let code = manager.code
        let body = try #require(manager.members["body"], "MacCollectionManagerView has no body")
        let panes = code.wordOffsets("CollectionDetailPane", in: body)
            .compactMap { code.call(named: "CollectionDetailPane", at: $0) }
        try #require(panes.count == 1, "the window's body makes \(panes.count) CollectionDetailPanes, expected one")
        let arguments = try #require(panes[0].arguments, "the window's CollectionDetailPane has no arguments")
        let banner = code.topLevelArgument("banner", in: arguments).map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) }
        #expect(banner == "projectFilterBanner", "the pane is handed «\(banner ?? "no banner")», not the window's projectFilterBanner")
        let drawnByTheWindow = code.wordOffsets("projectFilterBanner", in: body).filter { !arguments.contains($0) }
        #expect(drawnByTheWindow.count == 1 && drawnByTheWindow.allSatisfy { $0 > panes[0].end }, """
            The window's body draws projectFilterBanner \(drawnByTheWindow.count) times outside the pane's call; expected \
            once, after it, where no collection is open. Drawn above the pane, the banner leaves a blank strip over the \
            Contents label while the inspector is closed (#2220).
            """)

        let pane = try Self.read("CollectionDetailPane")
        let paneCode = pane.code
        let paneBody = try #require(pane.members["body"], "CollectionDetailPane has no body")
        let stack = try #require(paneCode.call(named: "VStack", at: paneCode.skipBlanks(from: paneBody.lowerBound + 1)),
                                 "the pane's body does not open on a VStack")
        let rows = try #require(stack.trailingClosure, "the pane's VStack has no content")
        let first = paneCode.text(paneCode.skipBlanks(from: rows.lowerBound + 1)..<rows.upperBound)
            .split(whereSeparator: { !($0.isLetter || $0.isNumber || $0 == "_") }).first.map(String.init)
        #expect(first == "banner", "the pane's stack opens on «\(first ?? "nothing")», not the banner above its columns")
        let modifiers = paneCode.modifierChain(after: stack.end).map(\.name)
        #expect(modifiers.contains("inspector"),
                "the stack that draws the banner does not carry the inspector, so the banner is above it: \(modifiers)")
    }

    /// The banner takes the column's width before its gray is drawn, so with nothing hidden (no Show All after its
    /// words) the gray spans the column rather than sitting behind the words alone.
    @Test("#2220: the project banner spans the column before its gray is drawn")
    func theBannerSpansTheColumn() throws {
        let manager = try Self.read("MacCollectionManagerView")
        let code = manager.code
        let banner = try #require(manager.members["projectFilterBanner"], "MacCollectionManagerView has no projectFilterBanner")
        let stack = try #require(code.wordOffsets("HStack", in: banner).first.flatMap { code.call(named: "HStack", at: $0) },
                                 "projectFilterBanner draws no HStack")
        let modifiers = code.modifierChain(after: stack.end)
            .map { "\($0.name)\($0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } ?? "")" }
        let frame = modifiers.firstIndex(of: "frame(maxWidth: .infinity, alignment: .leading)")
        let background = modifiers.firstIndex { $0.hasPrefix("background(") }
        #expect(frame != nil && background != nil && frame! < background!, """
            The banner's modifiers are \(modifiers): it needs .frame(maxWidth: .infinity, alignment: .leading) before \
            its .background, or the gray is only as wide as the words (#2220).
            """)
    }

    /// The Configure pill's label keeps to one line, at its own width, so beside a row's text in a narrow column the
    /// row's text gives way: in the Collections window with the inspector open the pill read *Con-fig-ure* at 1,140
    /// points, and a letter to a line at the window's narrowest, 849 (L135's walk; a harness at 849 points drew the
    /// label on one line with these two modifiers). iPhone and iPad compile the pill too, so it is read as each does.
    @Test("#2233: the Configure pill's label keeps to one line, at its own width",
          arguments: SegmentedPickerAccessibilityAuditTests.Platform.allCases)
    func theConfigurePillKeepsToOneLine(_ platform: SegmentedPickerAccessibilityAuditTests.Platform) throws {
        let path = CollectionRowChipContrastSourceTests.rowsPath
        let code = MaskedSwift(try ArchiveVisitMacToolbarFitTests.source(path)).compiled(for: platform).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == "ConfigurePill" && !$0.isExtension }
        try #require(declarations.count == 1, "found \(declarations.count) ConfigurePill declarations in \(path)")
        let labels = code.wordOffsets("Label", in: declarations[0].body).compactMap { code.call(named: "Label", at: $0) }
        try #require(labels.count == 1, "ConfigurePill draws \(labels.count) Labels, expected one")
        let modifiers = code.modifierChain(after: labels[0].end)
            .map { "\($0.name)\($0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } ?? "")" }
        #expect(modifiers.contains("lineLimit(1)"), "the pill's label has no .lineLimit(1): its modifiers are \(modifiers)")
        #expect(modifiers.contains("fixedSize(horizontal: true, vertical: false)"),
                "the pill's label is not held at its own width: its modifiers are \(modifiers)")
    }

    /// The live preview keeps a floor beside Contents, so the window stops narrowing before the preview gives way with
    /// the inspector open (L149). Without one it was 68 points wide at the window's narrowest, 829, with *Render All*
    /// squeezed to 10 points. The floor is the owner's 263 points (answer 630, over 280), held from both sides: at least
    /// 263, the width the owner chose for the preview (at 239, L149's measure found its boxed contents list at about 17
    /// characters a line, against 20 at 263), and at most 263, so the window with the inspector open fits 1,024 points,
    /// a 13-inch MacBook Air at its largest text setting.
    @Test("L149: the live preview keeps a usable width when the window narrows with the inspector open")
    func thePreviewKeepsAFloor() throws {
        let pane = try Self.read("CollectionDetailPane")
        let code = pane.code
        let previews = code.wordOffsets("CollectionPreviewView", in: pane.typeBody)
            .compactMap { code.call(named: "CollectionPreviewView", at: $0) }
        try #require(previews.count == 1, "CollectionDetailPane draws \(previews.count) CollectionPreviewViews, expected one")
        let modifiers = code.modifierChain(after: previews[0].end)
            .map { "\($0.name)\($0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } ?? "")" }
        #expect(modifiers.first == "frame(minWidth: MacCollectionManagerView.previewMinWidth, maxWidth: .infinity)", """
            The preview's modifiers are \(modifiers): without a floor on its width, the preview is the column that gives \
            way when the window narrows with the inspector open (L149).
            """)
        let manager = try Self.read("MacCollectionManagerView")
        let body = manager.code.text(manager.typeBody)
        let declaration = "static let previewMinWidth: CGFloat = "
        let start = try #require(body.range(of: declaration), "MacCollectionManagerView declares no previewMinWidth")
        let floor = try #require(Int(String(body[start.upperBound...].prefix { $0.isNumber })),
                                 "previewMinWidth's value doesn't read as a whole number of points")
        #expect(floor >= 263, "previewMinWidth is \(floor) points; the owner chose 263 for the preview (answer 630), and at 239 its boxed contents list falls to about 17 characters a line, from 20 at 263 (L149)")
        #expect(floor <= 263, """
            previewMinWidth is \(floor) points; above 263, the Collections window with the inspector open is wider than \
            1,024 points, a 13-inch MacBook Air at its largest text setting (the owner's answer 630)
            """)
    }
}

// MARK: - CollectionListBannerSourceTests

/// Source gate for the project line above the iPhone's and iPad's list of collections (L149). It reads
/// `CollectionListView.swift` as iOS compiles it, comments and string literals blanked, as
/// `MacCollectionsWindowSourceTests.theBannerSpansTheColumn` reads the Mac's banner, which had the same rule until #2220.
/// With a project active and no collection outside it hidden, the line has no Show All after its words, so nothing
/// stretches it: its gray sat behind the words alone, centered above the list, on the iPhone 17 and the iPad (L149's look).
///
/// Version history:
///   1.0 — L149: initial implementation
struct CollectionListBannerSourceTests {

    /// The list, from the app's source root.
    static let listPath = "Collections/CollectionListView.swift"

    /// The line takes the column's width before its gray is drawn, so with nothing hidden the gray spans the column.
    @Test("L149: the project line above the list of collections spans the column before its gray is drawn")
    func theProjectLineSpansTheColumn() throws {
        let raw = try ArchiveVisitMacToolbarFitTests.source(Self.listPath)
        #expect(raw.utf8.count > 10_000, "\(Self.listPath) read \(raw.utf8.count) bytes; the scan read nothing")
        let code = MaskedSwift(raw).compiled(for: .iOS).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == "CollectionListView" && !$0.isExtension }
        try #require(declarations.count == 1,
                     "found \(declarations.count) CollectionListView declarations in \(Self.listPath)")
        let banner = try #require(code.members(in: declarations[0].body).first { $0.name == "projectFilterBanner" }?.body,
                                  "CollectionListView has no projectFilterBanner")
        let stack = try #require(code.wordOffsets("HStack", in: banner).first.flatMap { code.call(named: "HStack", at: $0) },
                                 "projectFilterBanner draws no HStack")
        let modifiers = code.modifierChain(after: stack.end)
            .map { "\($0.name)\($0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } ?? "")" }
        let frame = modifiers.firstIndex(of: "frame(maxWidth: .infinity, alignment: .leading)")
        let background = modifiers.firstIndex { $0.hasPrefix("background(") }
        #expect(frame != nil && background != nil && frame! < background!, """
            The project line's modifiers are \(modifiers): it needs .frame(maxWidth: .infinity, alignment: .leading) \
            before its .background, or the gray is only as wide as the words (L149).
            """)
    }
}

// MARK: - OnboardingDockSourceTests

/// Source gate for two first-run defects L135 fixed. No test target runs on macOS, so these read `OnboardingView.swift`
/// as each platform compiles it, comments and string literals blanked; what the Mac draws was seen in the Mac check
/// copy, with the first run in its last launch.
///
/// - **#2238.** On the Mac the choice of what to download sat beside the question, in a 320-point frame it drew past
///   (326 points on macOS 27.3, 368 where the issue was found), out of line with Continue, and the question broke onto
///   two lines. It now sits under the question, as on iPhone and iPad, at its own width.
/// - **#2240.** The Ready step chose its sentence from one flag, whether Finish would leave the reader with nothing to
///   read, so a Skip on a device that holds volumes was told they would download. It now reads the two facts that flag
///   was made of, the ones `completeOnboarding()` stores its outcome from; `OnboardingCopyTests` drives the choice.
///
/// Version history:
///   1.0 — L135 (#2238, #2240): initial implementation
///   1.1 — L152: the dock's actions must be empty on the Mac alone, whose dock is a row; on iOS, where L152 put the
///         question, the choices and the caption in one region above the buttons, the caption must follow the choice
@Suite("Onboarding — the choice of what to download, and the Ready sentence")
struct OnboardingDockSourceTests {

    /// The first run's view, under the app's source root.
    static let path = "Onboarding/OnboardingView.swift"

    /// The view as `platform` compiles it, with the body of its member `name`.
    private static func member(_ name: String, for platform: SegmentedPickerAccessibilityAuditTests.Platform)
        throws -> (code: MaskedSwift, body: Range<Int>) {
        let code = MaskedSwift(try ArchiveVisitMacToolbarFitTests.source(path)).compiled(for: platform).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == "OnboardingView" && !$0.isExtension }
        try #require(declarations.count == 1, "found \(declarations.count) OnboardingView declarations in \(path)")
        let found = code.members(in: declarations[0].body).filter { $0.name == name }
        try #require(found.count == 1, "OnboardingView has \(found.count) members named \(name), expected one")
        return (code, found[0].body)
    }

    /// The control is drawn once, in the dock's content under the question; its own modifiers set no maximum width, which
    /// a segmented control draws past, and on the Mac hold it at its own width. On the Mac, whose dock is a row, the
    /// dock's actions hold nothing, so no button sits beside the choice. On iOS the actions sit under the content, and
    /// since L152 the caption is in it too, after the choice, so the question, the choices and the caption scroll as one
    /// region above the buttons.
    @Test("#2238: the choice of what to download sits under the question, at its own width",
          arguments: SegmentedPickerAccessibilityAuditTests.Platform.allCases)
    func theChoiceSitsUnderTheQuestion(_ platform: SegmentedPickerAccessibilityAuditTests.Platform) throws {
        let (code, dock) = try Self.member("scopeDock", for: platform)
        let controls = code.wordOffsets("scopeSegmentedControl", in: dock)
        try #require(controls.count == 1, "\(platform): the scope step draws its choice \(controls.count) times, expected once")
        let layouts = code.wordOffsets("dockLayout", in: dock).compactMap { code.call(named: "dockLayout", at: $0) }
            .filter { $0.arguments?.contains(controls[0]) == true }
        try #require(layouts.count == 1, "\(platform): the choice is in \(layouts.count) dockLayout calls, expected one")
        let arguments = try #require(layouts[0].arguments)
        let content = try #require(code.topLevelArgument("content", in: arguments), "the dock's layout has no content")
        #expect(content.contains(controls[0]), "\(platform): the choice is not in the dock's content, under the question")
        let title = code.wordOffsets("scopeTitle", in: content)
        #expect(title.count == 1 && title.allSatisfy { $0 < controls[0] }, "\(platform): the choice is not under the question")
        switch platform {
        case .macOS:
            let actions = try #require(code.topLevelArgument("actions", in: arguments), "the dock's layout has no actions")
            #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(actions)) == "{ EmptyView() }",
                    "\(platform): the dock's actions are «\(ArchiveVisitMacToolbarFitTests.collapse(code.text(actions)))», not empty")
        case .iOS:
            let captions = code.wordOffsets("scopeCaption", in: content)
            #expect(captions.count == 1 && captions.allSatisfy { $0 > controls[0] },
                    "iOS: the caption is not in the dock's content after the choice, so the words don't scroll as one region (L152)")
        }

        let (controlCode, control) = try Self.member("scopeSegmentedControl", for: platform)
        let picker = try #require(controlCode.call(named: "Picker", at: controlCode.skipBlanks(from: control.lowerBound + 1)),
                                  "scopeSegmentedControl does not open on a Picker")
        let modifiers = controlCode.modifierChain(after: picker.end)
        let caps = modifiers.filter { $0.name == "frame" }
            .compactMap { $0.arguments.flatMap { controlCode.topLevelArgument("maxWidth", in: $0) } }
        #expect(caps.isEmpty, "\(platform): the choice carries a maximum width, which a segmented control draws past (#2238)")
        if platform == .macOS {
            #expect(modifiers.contains { $0.name == "fixedSize" }, "the Mac's choice is not held at its own width")
        }
    }

    /// The Ready step's sentence reads both facts, by the names `completeOnboarding()` reads them, and the step shows it.
    @Test("#2240: the Ready step's sentence reads what the device holds and what the finish queued")
    func theReadySentenceReadsBothFacts() throws {
        let facts = """
            hasVolumes: OnboardingViewModel.hasDownloadedVolumes( in: appState.downloadManager?.volumesDirectory), \
            hasQueuedDownloads: !appState.downloadQueue.isEmpty)
            """
        let (code, sentence) = try Self.member("readySentence", for: .iOS)
        #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(sentence)).contains("OnboardingCopy.readyBody( \(facts)"),
                "the Ready step's sentence does not read what the device holds and what the finish queued")
        let (_, dock) = try Self.member("readyDock", for: .iOS)
        #expect(code.wordOffsets("readySentence", in: dock).count == 1, "the Ready step does not show readySentence")
        let (_, complete) = try Self.member("completeOnboarding", for: .iOS)
        #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(complete)).contains("OnboardingCompletion.finishedEmpty( \(facts)"),
                "completeOnboarding() no longer stores its outcome from the facts the sentence reads")
    }
}

// MARK: - AppSceneSourceTests

/// Source gate for defects of the app's scene file that L135, L149 and L165 fixed. The unit target runs on iOS, so the
/// Mac's half is read as the Mac compiles `FRUSExplorerApp.swift`, comments and string literals blanked; what the menus
/// and the alert do was seen in the Mac check copy (plan of record, L135). In this file because `MaskedSwift` is private
/// to it.
///
/// - **#2267.** File ▸ New listed *New New Project Window* and *New About FRUS Explorer Window*, since macOS puts
///   *New* and *Window* around each titled window group's title. `.commandsRemoved()` takes each group's entry out,
///   and File ▸ New Project… opens the New Project window, in the Research menu's words. The same issue's graph
///   window is `MacSharedWindowTests`'.
/// - **#2268.** A collection file that couldn't be opened showed two alerts, one with no reason in front of the one
///   that gives it, and one OK closed both. Every platform declares one now.
///
/// - **L149.** *New Project Home Window* and *New Research Note Window* opened on *No Project Selected* and *No Note
///   Being Composed*, with or without a project active, since each group's window needs a value File ▸ New can't
///   give. `.commandsRemoved()` takes both out too (the owner's answer 615). A tab bar's "+" opened them the same way,
///   since SwiftUI's window controller answers it with a new window of the group and no value, so neither window takes
///   tabs now (`.windowTabbingDisallowed()`, the owner's answer 629).
/// - **#2319.** Four more windows had the same "+": Archival Neighbors, Related Documents and Cross-Volume Provenance,
///   which take no tabs since L165, and a document's own window, which keeps them: its "+" opens the start page.
///
/// Version history:
///   1.0 — L135 (#2267, #2268): initial implementation
///   1.1 — L149: Project Home and Research Note add nothing to File ▸ New, and take no tabs
///   1.2 — L165 (#2319): Archival Neighbors, Related Documents and Cross-Volume Provenance take no tabs either, every
///          group with a hint for no value is held to the same, and a document window's "+" opens the start page
@Suite("The app's scenes: File ▸ New on the Mac, and one alert for a collection file (#2267, #2268)")
struct AppSceneSourceTests {

    /// The app's scene file, under the app's source root.
    static let path = "App/FRUSExplorerApp.swift"

    /// The scene file as the Mac compiles it, comments and literals blanked, for reading a call's modifiers.
    private static func macScenes() throws -> MaskedSwift {
        MaskedSwift(try ArchiveVisitMacToolbarFitTests.source(path)).compiled(for: .macOS).code
    }

    // MARK: #2267

    /// `.commandsRemoved()` on each of the two groups takes its entry out of File ▸ New; the group still opens by
    /// `openWindow`, which ``WindowTargetingTests`` pins (`bothStillFront`).
    @Test("About and New Project add nothing to File ▸ New", arguments: ["AboutWindowID", "NewProjectWindowID"])
    func aboutAndNewProjectLeaveFileNew(_ marker: String) throws {
        try Self.expectNoFileNewEntry(marker)
    }

    /// L149: each group's window needs a value File ▸ New can't give, so its entry opened an empty window.
    @Test("L149: Project Home and Research Note add nothing to File ▸ New",
          arguments: ["ProjectHomeRequest", "NoteComposerRequest"])
    func projectHomeAndResearchNoteLeaveFileNew(_ marker: String) throws {
        try Self.expectNoFileNewEntry(marker)
    }

    /// The one Mac window group whose arguments name `marker`'s type carries `.commandsRemoved()`.
    private static func expectNoFileNewEntry(_ marker: String) throws {
        let code = try Self.macScenes()
        let group = try Self.macGroup(marker, in: code)
        let modifiers = code.modifierChain(after: group.end).map(\.name)
        #expect(modifiers.contains("commandsRemoved"),
                "the \(marker) group's modifiers are \(modifiers): without .commandsRemoved(), File ▸ New lists it")
    }

    /// The one Mac window group whose arguments name `marker`'s type.
    private static func macGroup(_ marker: String, in code: MaskedSwift) throws -> MaskedSwift.Call {
        let groups = code.wordOffsets("WindowGroup").compactMap { code.call(named: "WindowGroup", at: $0) }
            .filter { group in group.arguments.map { code.text($0).contains("\(marker).self") } == true }
        try #require(groups.count == 1, "the Mac declares \(groups.count) window groups for \(marker), expected one")
        return groups[0]
    }

    /// L149 (the owner's answer 629) and L165 (#2319): the window's root view, the first view in its group's content,
    /// carries `.windowTabbingDisallowed()`. Without it, View ▸ Show Tab Bar, or Prefer tabs: Always with a second
    /// window of the group, gives the window a tab bar, whose "+" opened it on its hint (seen in the Mac check copy,
    /// plan of record, L149 and L165).
    @Test("L149 and #2319: a window that needs a value takes no tabs",
          arguments: ["ProjectHomeRequest", "NoteComposerRequest", "ArchivalNeighborsRequest", "RelatedDocumentsRequest",
                      "CrossVolumeProvenanceRequest"])
    func windowsThatNeedAValueTakeNoTabs(_ marker: String) throws {
        let code = try Self.macScenes()
        try Self.expectNoTabs(try Self.macGroup(marker, in: code), named: marker, in: code)
    }

    /// L165 (#2319): a group that draws a hint where its value is missing is one a tab bar's "+" opens on that hint, so
    /// its window takes no tabs. Read over every group the Mac declares, so that a new one is held to it too.
    @Test("#2319: every window group with a hint for no value takes no tabs")
    func everyGroupWithAHintTakesNoTabs() throws {
        let code = try Self.macScenes()
        let hinted = code.wordOffsets("WindowGroup").compactMap { code.call(named: "WindowGroup", at: $0) }
            .filter { group in group.trailingClosure.map { !code.wordOffsets("ContentUnavailableView", in: $0).isEmpty } == true }
        try #require(hinted.count >= 5, "the scan found \(hinted.count) window groups with a hint, where L165 left five")
        for group in hinted {
            let arguments = group.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } ?? "unnamed"
            try Self.expectNoTabs(group, named: arguments, in: code)
        }
    }

    /// L165 (#2319, the owner's answer 734): documents' windows keep their tabs, so where the group has no value it draws
    /// the page a new main window opens on, `ContentView`, and no hint.
    @Test("#2319: in a document window's tab bar, + opens the start page")
    func theDocumentWindowsPlusOpensTheStartPage() throws {
        let code = try Self.macScenes()
        let content = try #require(try Self.macGroup("DocumentWindowID", in: code).trailingClosure, "the document group draws nothing")
        #expect(code.wordOffsets("ContentView", in: content).count == 1,
                "with no value, the document group doesn't draw the start page a new main window opens on")
        #expect(code.wordOffsets("ContentUnavailableView", in: content).isEmpty, "with no value, the document group draws a hint")
        #expect(code.wordOffsets("windowTabbingDisallowed", in: content).isEmpty, "a document's window takes no tabs")
    }

    /// The first view in the group's content, the window's root view, carries `.windowTabbingDisallowed()`.
    private static func expectNoTabs(_ group: MaskedSwift.Call, named name: String, in code: MaskedSwift) throws {
        let content = try #require(group.trailingClosure, "the \(name) group draws nothing")
        let parameters = try #require(code.wordOffsets("in", in: content).first, "the \(name) group's content takes no value")
        let root = code.skipBlanks(from: parameters + 2)
        var nameEnd = root
        while nameEnd < content.upperBound, MaskedSwift.isIdentifier(code.bytes[nameEnd]) { nameEnd += 1 }
        let view = try #require(code.call(named: code.text(root..<nameEnd), at: root),
                                "the \(name) group's content doesn't open on a view")
        let modifiers = code.modifierChain(after: view.end).map(\.name)
        #expect(modifiers.contains("windowTabbingDisallowed"),
                "the \(name) window's root view carries \(modifiers): without .windowTabbingDisallowed(), a tab bar's + opens it empty")
    }

    /// L149: the hook sets the window's mode as its view moves into the window, before AppKit shows the window and,
    /// with Prefer tabs: Always, adds it to another window's tabs. Set later, as `HostWindowAccessor` attaches, a second
    /// Project Home would already be a tab of the first.
    @Test("L149: the no-tabs hook sets the window's mode before the window is shown")
    func theNoTabsHookActsBeforeTheWindowShows() throws {
        let code = MaskedSwift(try ArchiveVisitMacToolbarFitTests.source("App/DocumentWindowID.swift")).compiled(for: .macOS).code
        let declared = code.wordOffsets("windowTabbingDisallowed").filter { $0 >= 5 && code.text($0 - 5..<$0) == "func " }
        try #require(declared.count == 1, "DocumentWindowID.swift declares \(declared.count) windowTabbingDisallowed(), expected one")
        let open = try #require(code.bytes[declared[0]...].firstIndex(of: UInt8(ascii: "{")), "windowTabbingDisallowed() has no body")
        let close = try #require(code.closing(open), "windowTabbingDisallowed()'s body doesn't close")
        #expect(code.wordOffsets("WindowTabbingDisallower", in: open..<close).count == 1,
                "windowTabbingDisallowed() doesn't mount WindowTabbingDisallower")
        let hooks = code.wordOffsets("viewWillMove").compactMap { code.call(named: "viewWillMove", at: $0) }
            .filter { hook in hook.trailingClosure != nil && hook.arguments.map { code.text($0).contains("toWindow") } == true }
        try #require(hooks.count == 1, "DocumentWindowID.swift overrides viewWillMove(toWindow:) \(hooks.count) times, expected once")
        let body = try #require(hooks[0].trailingClosure, "viewWillMove(toWindow:) has no body")
        #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(body)).contains("newWindow?.tabbingMode = .disallowed"),
                "viewWillMove(toWindow:) doesn't set the window's tabbingMode to .disallowed")
    }

    @Test("File ▸ New Project… opens the New Project window, as Research ▸ New Project… does")
    func fileNewProjectOpensTheWindow() throws {
        let app = try ArchiveVisitMacToolbarFitTests.source(Self.path)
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
        let app = try ArchiveVisitMacToolbarFitTests.source(Self.path)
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

// MARK: - WrappingFooterSourceTests

/// Source gate for #1475: **on the Mac, the footer under a `List` section wraps instead of ending mid-word.**
///
/// ## The defect it stops
/// A macOS `List` section footer is drawn on one line and cut with an ellipsis: the Topic sheet's Covering volumes note
/// ("…including volumes you have not do…") and Manage collections' ("…doesn't re…"). Measured in an offscreen harness
/// that hosts a `List` of the shape these sheets use at 420 pt on macOS 27 (`work/MACCOL/harness/footer.swift` in the
/// lane's durable folder): the footer slot draws its text on one line whatever modifiers the text carries — bare, with
/// `.fixedSize(horizontal: false, vertical: true)` (#600's failed first attempt), and with #1096's per-text
/// `fixedSize` plus a full-width frame, each 14 pt tall and cut — and with a line limit lifted as well the text grows
/// but the footer's row does not, so a four-line footer shows its middle two lines. The text moved into a section ROW
/// of its own (#600's idiom) wraps: 39 pt for the Topic sheet's three-sentence footer, 26 pt for Manage collections'.
///
/// ## What it pins
/// `WrappingFooterSection` is a `Section` with the same trailing closures — content, header, footer — that draws its
/// footer in the footer slot on iOS, where footers wrap, and on the Mac as a row of a section of its own, styled as a
/// footer, with no separator, and only when the footer draws something (`Group(subviews:)`): measured in review round
/// 1's harness (`work/MACCOL/harness/r1/empty.swift`), a footer that is an `if` with nothing to say, drawn as a section
/// regardless, left a 20 pt band — 108 pt between the rows around it against 88 pt with no footer — and gated, none.
/// The three footers #1475 names — the Topic sheet's first footer and its Covering volumes footer, and Project Home's
/// Manage collections footer — are each in one, with the Focus Tags footer the lane converted beside them; and, the
/// tree-wide half, no footer the Mac draws in a `List` is left in a `Section`'s footer slot. ``ListFooterCensus`` reads
/// every Swift file as the Mac compiles it and follows each footer to the `List` or `Form` that draws it.
///
/// ## Where it can fail
/// Source scans, so the same answer on every destination. The census follows a footer through the members of its own
/// type — a `private var section: some View` a `List` names — and through a view type constructed in a `List` in any
/// file; it cannot follow a footer handed over as a value (a closure parameter, an `AnyView`), and one it cannot place
/// counts as not in a `List`. `theCensusTracesAFooter` pins each rule on a fixture. Whether each footer wraps at its
/// sheet's minimum width is the owner's check on a Mac.
///
/// Version history:
///   1.0 — #1475: initial implementation
///   1.1 — #1475 review, round 1: the tree-wide census (`noMacListFooterIsLeftInTheFooterSlot`) and its fixtures; the
///         Mac footer's section is drawn only when the footer draws something; the named list says which footers the
///         issue names (three) and which the lane added (Focus Tags)
struct WrappingFooterSourceTests {

    /// The footers converted by name: the three #1475 names — the Topic sheet's first footer and its Covering volumes
    /// footer, and Project Home's Manage collections footer — and the Focus Tags footer, which the lane converted with
    /// them. Each is a file under the app's source root and the footer's key.
    static let footers: [(path: String, key: String)] = [
        ("Browser/SubjectIndexView.swift", "subjects.detail.footer"),
        ("Browser/SubjectIndexView.swift", "subjects.detail.volumes.footer"),
        ("ProjectContext/ProjectHomeView.swift", "project.collections.manage.footer"),
        ("ProjectContext/ProjectHomeView.swift", "project.focusTags.footer"),
    ]

    /// Where `WrappingFooterSection` is declared.
    static let declarationPath = "Theme/FRUSTheme.swift"

    /// The app's source root.
    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// How many `List` footers the app draws through `WrappingFooterSection` — 43 when round 1 of the
    /// #1475 review converted the last of them. A floor, so a census that found nothing cannot pass.
    static let wrappedListFooterFloor = 43

    @Test("#1475: each footer the issue names, and Focus Tags beside them, sits in a WrappingFooterSection's footer",
          arguments: footers.indices)
    func footerIsWrapped(_ index: Int) throws {
        let (path, key) = Self.footers[index]
        let raw = try ArchiveVisitMacToolbarFitTests.source(path)
        let bytes = Array(raw.utf8)
        let code = MaskedSwift(raw).compiled(for: .macOS).code
        let quoted = "\"\(key)\""
        let sections = code.wordOffsets("WrappingFooterSection").compactMap { code.call(named: "WrappingFooterSection", at: $0) }
        let holding = sections.filter { section in
            section.labelledClosures.contains { $0.label == "footer" && String(decoding: bytes[$0.range], as: UTF8.self).contains(quoted) }
        }
        let uses = raw.components(separatedBy: quoted).count - 1
        try #require(uses == 1, "\(path) names \(key) \(uses) times; this test reads exactly one footer")
        #expect(holding.count == 1, """
            \(key) (\(path)) is not the footer of a WrappingFooterSection, so on the Mac it is a List footer, drawn on one \
            line and cut mid-word (#1475). \(sections.count) WrappingFooterSection(s) in the file.
            """)
    }

    /// Every footer the Mac draws in a `List` goes through `WrappingFooterSection` — the issue's own Fix, "then to the
    /// other List footers that the Mac reaches". Round 1 of the review found 39 more than the lane converted, among them
    /// the Clusters list's paragraph-long cluster note, the four long footers of the Changed by an update review sheet
    /// and Source Explorer's collection detail.
    @Test("#1475: no List footer the Mac draws is left in a Section's footer slot")
    func noMacListFooterIsLeftInTheFooterSlot() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        let files = try paths.map { path in
            (path: path, source: try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8))
        }
        #expect(files.count > 300, "scanned \(files.count) Swift files under \(Self.sourceRoot.path)")
        let footers = ListFooterCensus(files: files, platform: .macOS).footers
        let wrapped = footers.filter { $0.inList && $0.wrapped }
        let unwrapped = footers.filter { $0.inList && !$0.wrapped }
        let elsewhere = footers.filter { !$0.inList }
        #expect(wrapped.count >= Self.wrappedListFooterFloor, """
            the census found \(wrapped.count) List footers drawn through WrappingFooterSection, under the \
            \(Self.wrappedListFooterFloor) measured: it is not finding them
            """)
        #expect(elsewhere.count >= 50, "the census found \(elsewhere.count) footers outside a List; the app has Forms full of them")
        #expect(unwrapped.isEmpty, """
            \(unwrapped.count) List footer(s) the Mac draws are in a Section's footer slot, where a macOS List cuts them to \
            one line (#1475). Make each a WrappingFooterSection: \(unwrapped.map(\.description).joined(separator: ", "))
            """)
    }

    /// One census fixture: Swift files, and what the census should say about each footer in them, in file order.
    struct ListFooterFixture: Sendable, CustomTestStringConvertible {
        /// What the fixture shows.
        let label: String
        /// The files, named `F0.swift`, `F1.swift`, … in order.
        let files: [String]
        /// For each footer the census finds: whether a `List` draws it, and whether it is a `WrappingFooterSection`'s.
        let expected: [(inList: Bool, wrapped: Bool)]
        var testDescription: String { label }

        /// Every fixture, one rule each.
        static let all: [ListFooterFixture] = [
            ListFooterFixture(label: "a footer written in a List's closure", files: ["""
                struct V: View { var body: some View { List { Section { Text("a") } footer: { Text("b") } } } }
                """], expected: [(true, false)]),
            ListFooterFixture(label: "a footer in a member the List names", files: ["""
                struct V: View {
                    var body: some View { List { notes } }
                    private var notes: some View { Section { Text("a") } footer: { Text("b") } }
                }
                """], expected: [(true, false)]),
            ListFooterFixture(label: "a member a function names, and the List names the function", files: ["""
                struct V: View {
                    var body: some View { List { outer(1) } }
                    private func outer(_ n: Int) -> some View { self.inner }
                    private var inner: some View { Section { Text("a") } footer: { Text("b") } }
                }
                """], expected: [(true, false)]),
            ListFooterFixture(label: "a member a Form names (control)", files: ["""
                struct V: View {
                    var body: some View { Form { notes } }
                    private var notes: some View { Section { Text("a") } footer: { Text("b") } }
                }
                """], expected: [(false, false)]),
            ListFooterFixture(label: "a view type constructed in a List in another file", files: ["""
                struct Notes: View { var body: some View { Section { Text("a") } footer: { Text("b") } } }
                """, """
                struct Host: View { var body: some View { List { Notes() } } }
                """], expected: [(true, false)]),
            ListFooterFixture(label: "a List only iOS compiles", files: ["""
                struct V: View {
                    var body: some View {
                        #if os(iOS)
                        List { notes }
                        #else
                        Form { notes }
                        #endif
                    }
                    private var notes: some View { Section { Text("a") } footer: { Text("b") } }
                }
                """], expected: [(false, false)]),
            ListFooterFixture(label: "a Form in a sheet on a List's row: the nearest container decides", files: ["""
                struct V: View {
                    @State private var shown = false
                    var body: some View {
                        List { Text("r").sheet(isPresented: $shown) { Form { Section { Text("a") } footer: { Text("b") } } } }
                    }
                }
                """], expected: [(false, false)]),
            ListFooterFixture(label: "a WrappingFooterSection in a List (control)", files: ["""
                struct V: View { var body: some View { List { WrappingFooterSection { Text("a") } footer: { Text("b") } } } }
                """], expected: [(true, true)]),
            ListFooterFixture(label: "a member of the same name in another type is not this one", files: ["""
                struct A: View {
                    var body: some View { List { notes } }
                    private var notes: some View { Text("x") }
                }
                struct B: View {
                    var body: some View { Form { notes } }
                    private var notes: some View { Section { Text("a") } footer: { Text("b") } }
                }
                """], expected: [(false, false)]),
            ListFooterFixture(label: "another value's property of the same name is not a use", files: ["""
                struct V: View {
                    let model: Model
                    var body: some View { List { Text(verbatim: model.notes) } }
                    private var notes: some View { Section { Text("a") } footer: { Text("b") } }
                }
                """], expected: [(false, false)]),
        ]
    }

    /// The census on each fixture says what the fixture expects, footer by footer.
    @Test("#1475 census: a footer is followed to the List or Form that draws it", arguments: ListFooterFixture.all)
    func theCensusTracesAFooter(_ fixture: ListFooterFixture) {
        let files = fixture.files.enumerated().map { (path: "F\($0.offset).swift", source: $0.element) }
        let found = ListFooterCensus(files: files, platform: .macOS).footers
        #expect(found.map { $0.inList } == fixture.expected.map { $0.inList }
                    && found.map { $0.wrapped } == fixture.expected.map { $0.wrapped },
                "\(fixture.label): the census read \(found.map { "\($0) inList=\($0.inList) wrapped=\($0.wrapped)" })")
    }

    @Test("#1475: on the Mac the footer is a row of its own section, drawn only when it has something to draw; on iOS it stays in the footer slot")
    func theSectionDrawsItsFooterAsARowOnTheMac() throws {
        let raw = try ArchiveVisitMacToolbarFitTests.source(Self.declarationPath)
        for platform in [ArchiveVisitMacToolbarFitTests.Platform.macOS, .iOS] {
            let code = MaskedSwift(raw).compiled(for: platform).code
            let declarations = code.typeDeclarations(file: 0).filter { $0.name == "WrappingFooterSection" && !$0.isExtension }
            try #require(declarations.count == 1, "\(platform): \(declarations.count) WrappingFooterSection declarations")
            let body = try #require(code.members(in: declarations[0].body).first { $0.name == "body" }?.body,
                                    "\(platform): WrappingFooterSection has no body")
            let sections = code.wordOffsets("Section", in: body).compactMap { code.call(named: "Section", at: $0) }
            let slotted = sections.filter { $0.labelledClosures.contains { $0.label == "footer" } }
            switch platform {
            case .macOS:
                #expect(slotted.isEmpty, "macOS: the footer is still drawn in a Section's footer slot, which cuts it")
                // The footer is read as its subviews, and its section is drawn only when it has any: an empty footer
                // (`if` with nothing to say) would otherwise leave an empty section, a 20 pt band, on the Mac.
                let groups = code.wordOffsets("Group", in: body).compactMap { code.call(named: "Group", at: $0) }
                    .filter { $0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } == "(subviews: footer)" }
                try #require(groups.count == 1, "macOS: the footer is not read through Group(subviews: footer), so an empty one still draws a section")
                let group = try #require(groups[0].trailingClosure)
                #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(group)).hasPrefix("{ subviews in if !subviews.isEmpty {"),
                        "macOS: the footer's section is not drawn only when the footer has subviews: «\(ArchiveVisitMacToolbarFitTests.collapse(code.text(group)))»")
                let rows = sections.filter { $0.trailingClosure.map { group.contains($0.lowerBound) } == true }
                try #require(rows.count == 1, "macOS: \(rows.count) Sections draw the footer as a row, expected one")
                let row = try #require(rows[0].trailingClosure)
                let stacks = code.wordOffsets("VStack", in: row).compactMap { code.call(named: "VStack", at: $0) }
                try #require(stacks.count == 1, "macOS: the footer row holds \(stacks.count) VStacks, expected the one holding the footer")
                let stack = try #require(stacks[0].trailingClosure)
                #expect(ArchiveVisitMacToolbarFitTests.collapse(code.text(stack)).contains("ForEach(subviews)"),
                        "macOS: the footer row does not draw the footer's subviews")
                let modifiers = code.modifierChain(after: stacks[0].end)
                    .map { "\($0.name)\($0.arguments.map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) } ?? "")" }
                #expect(modifiers.contains("fixedSize(horizontal: false, vertical: true)")
                            && modifiers.contains("frame(maxWidth: .infinity, alignment: .leading)"),
                        "macOS: the footer row does not take the list's width and its own height: \(modifiers)")
                #expect(modifiers.contains("listRowSeparator(.hidden)"), "macOS: the footer row draws a separator: \(modifiers)")
            case .iOS:
                let rows = sections.filter { $0.trailingClosure.map { code.wordOffsets("footer", in: $0).isEmpty == false } == true }
                #expect(slotted.count == 1 && rows.isEmpty, "iOS: the footer left the footer slot, where iOS wraps it")
            }
        }
    }
}

/// Every `Section` and `WrappingFooterSection` footer in a set of Swift files as one platform compiles them, and whether
/// a `List` draws it (#1475): the census behind ``WrappingFooterSourceTests``.
///
/// A footer is in a `List` when the nearest `List` or `Form` closure around it is a `List`'s. Outside both, it is in a
/// member of its type — a computed property or a function — and the census follows the member to every place its own
/// type names it (bare or after `self.`, never `other.member`, and never in another type that declares a member of the
/// same name), and a view type's `body` to every place any file constructs the type (`Name(` or `Name {`), and asks
/// the same question there. A footer it cannot follow — a global function's, or one handed over as a value — is not
/// in a `List`.
///
/// Version history:
///   1.0 — #1475 review, round 1: initial implementation
fileprivate struct ListFooterCensus {

    /// One footer: where it is, whether it is a `WrappingFooterSection`'s, and whether a `List` draws it.
    struct Footer: CustomStringConvertible {
        /// The file's path as given.
        let path: String
        /// The 1-based line of the `Section` or `WrappingFooterSection` call.
        let line: Int
        /// Whether the call is a `WrappingFooterSection`.
        let wrapped: Bool
        /// Whether a `List` draws the footer.
        let inList: Bool
        var description: String { "\(path):\(line)" }
    }

    /// One file as the platform compiles it.
    private struct File {
        /// The file's path as given.
        let path: String
        /// The masked code the platform compiles.
        let code: MaskedSwift
        /// The trailing closures of the file's `List` calls.
        let lists: [Range<Int>]
        /// The trailing closures of the file's `Form` calls.
        let forms: [Range<Int>]
        /// Every member with a body — computed property or function — with the type that declares it.
        let members: [(type: String, name: String, body: Range<Int>)]
        /// The braces of each type's declarations — its own and its extensions' — by name.
        let typeBodies: [String: [Range<Int>]]
    }

    /// Every footer found, by path and then line.
    let footers: [Footer]

    /// Reads `sources`, each a path and its Swift source, as `platform` compiles them.
    init(files sources: [(path: String, source: String)], platform: SegmentedPickerAccessibilityAuditTests.Platform) {
        let files = sources.map { file -> File in
            let code = MaskedSwift(file.source).compiled(for: platform).code
            func closures(_ name: String) -> [Range<Int>] {
                code.wordOffsets(name).compactMap { code.call(named: name, at: $0)?.trailingClosure }
            }
            let types = code.typeDeclarations(file: 0)
            return File(path: file.path, code: code, lists: closures("List"), forms: closures("Form"),
                        members: types.flatMap { type in code.members(in: type.body).map { (type.name, $0.name, $0.body) } },
                        typeBodies: Dictionary(grouping: types, by: \.name).mapValues { $0.map(\.body) })
        }
        var found: [Footer] = []
        for (index, file) in files.enumerated() {
            for name in ["Section", "WrappingFooterSection"] {
                for offset in file.code.wordOffsets(name) {
                    guard let call = file.code.call(named: name, at: offset),
                          call.labelledClosures.contains(where: { $0.label == "footer" }) else { continue }
                    var visited = Set<String>()
                    found.append(Footer(path: file.path, line: file.code.line(at: offset), wrapped: name != "Section",
                                        inList: Self.reachesList(file: index, offset: offset, files: files, visited: &visited)))
                }
            }
        }
        footers = found.sorted { ($0.path, $0.line) < ($1.path, $1.line) }
    }

    /// Whether the code at `offset` in `files[file]` is drawn in a `List`. `visited` holds the members already followed.
    private static func reachesList(file index: Int, offset: Int, files: [File], visited: inout Set<String>) -> Bool {
        let file = files[index]
        let list = file.lists.filter { $0.contains(offset) }.map(\.count).min()
        let form = file.forms.filter { $0.contains(offset) }.map(\.count).min()
        if let list { return form.map { list < $0 } ?? true }
        if form != nil { return false }
        guard let member = file.members.filter({ $0.body.contains(offset) }).min(by: { $0.body.count < $1.body.count }),
              visited.insert("\(file.path)|\(member.type).\(member.name)").inserted else { return false }
        if member.name == "body" {
            for (other, candidate) in files.enumerated() {
                for use in candidate.code.wordOffsets(member.type)
                where candidate.code.constructsType(at: use, named: member.type)
                    && reachesList(file: other, offset: use, files: files, visited: &visited) {
                    return true
                }
            }
            return false
        }
        for body in file.typeBodies[member.type] ?? [] {
            for use in file.code.wordOffsets(member.name, in: body)
            where !member.body.contains(use) && file.code.referencesOwnMember(at: use)
                && reachesList(file: index, offset: use, files: files, visited: &visited) {
                return true
            }
        }
        return false
    }
}

extension MaskedSwift {
    /// Whether the word at `offset` names a member of the enclosing type that it is not declaring: bare or after
    /// `self.` (`other.name` is another value's), and not right after `var`, `let` or `func`.
    fileprivate func referencesOwnMember(at offset: Int) -> Bool {
        if offset > 0, bytes[offset - 1] == ASCII.dot {
            return offset >= 5 && text(offset - 5..<offset - 1) == "self"
                && (offset == 5 || !Self.isIdentifier(bytes[offset - 6]))
        }
        return !["var", "let", "func"].contains(word(before: offset))
    }

    /// Whether the type name `name` at `offset` is a construction — followed by `(` or `{` — rather than a declaration
    /// (`struct Name {`, `extension Name {`) or a member of something else (`x.Name`).
    fileprivate func constructsType(at offset: Int, named name: String) -> Bool {
        if offset > 0, bytes[offset - 1] == ASCII.dot { return false }
        let next = skipBlanks(from: offset + name.utf8.count)
        guard next < bytes.count, bytes[next] == ASCII.openParen || bytes[next] == ASCII.openBrace else { return false }
        return !["struct", "class", "enum", "actor", "extension", "protocol"].contains(word(before: offset))
    }

    /// The identifier that ends just before `offset`, blanks between skipped; empty when none does.
    private func word(before offset: Int) -> String {
        var end = offset
        while end > 0, Self.isBlank(bytes[end - 1]) { end -= 1 }
        var start = end
        while start > 0, Self.isIdentifier(bytes[start - 1]) { start -= 1 }
        return text(start..<end)
    }
}

// MARK: - HeadingGraySourceTests (L164)

/// Source gate: **on iPhone and iPad, no text in a list's heading or footer has a gray of its own.**
///
/// ## The defect it stops
/// iOS draws a section's heading, and a grouped list's footer, in a gray of its own, and `.foregroundStyle(.secondary)` on
/// a text there is half of that gray: 1.71:1 on the gray around the list and 1.74:1 in a plain list, beside words at 3.29:1
/// and 3.44:1. Eight lines read so (the owner's answers 828 and 840), Chronology's under each day's heading among them.
///
/// ## What it pins
/// Every `Text` in the heading or footer of a `Section` or a `WrappingFooterSection`, as iOS compiles it, chains no
/// `.secondary`, `.tertiary` or `.quaternary`: written there, passed to `header:` or `footer:`, or in a member of the same
/// type that is named there.
///
/// A gray on the slot's OUTERMOST stack or label is not read, because iOS doesn't halve that one: New Batch Run's footer
/// under **Start** has one, and reads 3.29:1. `CaptionStyleTests.aGrayOnAGray` draws both.
///
/// ## Where it can fail
/// Source scans, so the same answer on every destination. A heading that is a view type of its own is not followed, and a
/// gray on a stack inside the outermost one, which iOS halves as it does a text's, is not read. A plain list's footer has no
/// gray of its own on iOS, so a text there may have one; none does.
///
/// Version history:
///   1.0 — L164: initial implementation
struct HeadingGraySourceTests {

    /// One text with a gray of its own in a heading or a footer.
    struct Gray: Hashable, CustomStringConvertible {
        /// The file, under the source root.
        let path: String
        /// The 1-based line of the `Text`.
        let line: Int
        /// The text's arguments, with comments and strings blanked and the spaces taken out.
        let text: String
        var description: String { "\(path):\(line) Text\(text)" }
    }

    /// How many headings and footers iOS compiles: a floor, so a scan that found none cannot pass.
    static let slotFloor = 250

    /// The app's source root.
    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// Every heading and footer in `source` as iOS compiles it, and each text in one that has a gray of its own.
    static func read(_ source: String, path: String) -> (slots: Int, grays: Set<Gray>) {
        let code = MaskedSwift(source).compiled(for: .iOS).code
        let types = code.typeDeclarations(file: 0)
        let members = types.flatMap { type in code.members(in: type.body).map { (type: type.name, name: $0.name, body: $0.body) } }
        var slots = 0
        var grays: Set<Gray> = []
        /// Reads the texts in `range`, then those of each member of `type` it names.
        func read(_ range: Range<Int>, in type: String?, visited: inout Set<String>) {
            for offset in code.wordOffsets("Text", in: range) {
                guard let text = code.call(named: "Text", at: offset), let arguments = text.arguments else { continue }
                let isGray = code.modifierChain(after: text.end).contains { modifier in
                    guard modifier.name == "foregroundStyle", let style = modifier.arguments else { return false }
                    return ["(.secondary)", "(.tertiary)", "(.quaternary)"].contains(code.text(style).filter { !$0.isWhitespace })
                }
                if isGray {
                    grays.insert(Gray(path: path, line: code.line(at: offset),
                                      text: code.text(arguments).filter { !$0.isWhitespace }))
                }
            }
            for member in members where member.type == type && !member.body.contains(range.lowerBound) {
                guard code.wordOffsets(member.name, in: range).contains(where: { code.referencesOwnMember(at: $0) }),
                      visited.insert(member.name).inserted else { continue }
                read(member.body, in: type, visited: &visited)
            }
        }
        for name in ["Section", "WrappingFooterSection"] {
            for offset in code.wordOffsets(name) {
                guard let call = code.call(named: name, at: offset) else { continue }
                let type = types.filter { $0.body.contains(offset) }.min { $0.body.count < $1.body.count }?.name
                var ranges = call.labelledClosures.filter { ["header", "footer"].contains($0.label) }.map(\.range)
                if let arguments = call.arguments, ["header", "footer"].contains(where: { code.passesLabel($0, arguments) }) {
                    ranges.append(arguments)
                }
                for range in ranges {
                    slots += 1
                    var visited: Set<String> = []
                    read(range, in: type, visited: &visited)
                }
            }
        }
        return (slots, grays)
    }

    @Test("No text in a list's heading or footer has a gray of its own on iPhone and iPad")
    func noTextHasAGrayOfItsOwn() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        #expect(paths.count > 300, "scanned \(paths.count) Swift files under \(Self.sourceRoot.path)")
        var slots = 0
        var grays: Set<Gray> = []
        for path in paths {
            let found = Self.read(try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8), path: path)
            slots += found.slots
            grays.formUnion(found.grays)
        }
        #expect(slots >= Self.slotFloor, "the scan found \(slots) headings and footers, under \(Self.slotFloor): it is not finding them")
        #expect(grays.isEmpty, """
            \(grays.count) line(s) of a heading or footer are grayed twice on iPhone and iPad, once by the list and once by the \
            app. Take the app's gray off: \(grays.map(\.description).sorted().joined(separator: ", "))
            """)
    }

    /// One fixture: a file, and the texts in it that have a gray of their own in a heading or footer.
    struct Fixture: Sendable, CustomTestStringConvertible {
        /// What the fixture shows.
        let label: String
        /// The file.
        let source: String
        /// The arguments of each text the scan should find, in no order.
        let expected: Set<String>
        var testDescription: String { label }

        /// Every fixture, one rule each.
        static let all: [Fixture] = [
            Fixture(label: "a text in a footer", source: """
                struct V: View { var body: some View { List { Section { Text(a) } footer: { Text(b).font(.caption).foregroundStyle(.secondary) } } } }
                """, expected: ["(b)"]),
            Fixture(label: "a count inside a heading's stack", source: """
                struct V: View { var body: some View { List { Section { Text(a) } header: { HStack { Text(b); Text(c).foregroundStyle( .tertiary ) } } } } }
                """, expected: ["(c)"]),
            Fixture(label: "a gray on the footer's outermost stack, which iOS doesn't halve (control)", source: """
                struct V: View { var body: some View { List { Section { Text(a) } footer: { VStack { Text(b) }.foregroundStyle(.secondary) } } } }
                """, expected: []),
            Fixture(label: "a gray in a row (control)", source: """
                struct V: View { var body: some View { List { Section { Text(a).foregroundStyle(.secondary) } footer: { Text(b) } } } }
                """, expected: []),
            Fixture(label: "a color, which is no level (control)", source: """
                struct V: View { var body: some View { List { Section { Text(a) } footer: { Text(b).foregroundStyle(Color.secondary) } } } }
                """, expected: []),
            Fixture(label: "a text in a function the heading names", source: """
                struct V: View {
                    var body: some View { List { Section { Text(a) } header: { title(1) } } }
                    private func title(_ n: Int) -> some View { VStack { Text(b); Text(c).foregroundStyle(.secondary) } }
                }
                """, expected: ["(c)"]),
            Fixture(label: "a text passed to footer:", source: """
                struct V: View { var body: some View { Form { Section(footer: Text(b).foregroundStyle(.secondary)) { Text(a) } } } }
                """, expected: ["(b)"]),
            Fixture(label: "a gray only the Mac compiles (control)", source: """
                struct V: View { var body: some View { List { Section { Text(a) } footer: {
                    Text(b)
                    #if os(macOS)
                        .foregroundStyle(.secondary)
                    #endif
                } } } }
                """, expected: []),
            Fixture(label: "a WrappingFooterSection's footer", source: """
                struct V: View { var body: some View { List { WrappingFooterSection { Text(a) } footer: { Text(b).foregroundStyle(.secondary) } } } }
                """, expected: ["(b)"]),
        ]
    }

    @Test("The scan reads each fixture as it should", arguments: Fixture.all)
    func theScanReadsAFixture(_ fixture: Fixture) {
        let found = Self.read(fixture.source, path: "F.swift")
        #expect(found.slots == 1, "\(fixture.label): the scan found \(found.slots) headings and footers in it, expected one")
        #expect(Set(found.grays.map(\.text)) == fixture.expected, "\(fixture.label): the scan found \(found.grays.map(\.description))")
    }
}

// MARK: - ChosenRowSourceTests (L164)

/// Source gate for #2317: **each list whose rows can be chosen on an iPhone or iPad says which rows are.**
///
/// ## The defect it stops
/// With Increase Contrast on, a caption is the system's label gray, and a row chosen on an iPad is solid blue: dark gray on
/// blue, 2.06:1. `CaptionStyle` gives a chosen row's captions the row's own text color instead, and knows a chosen row by
/// `View.chosenInList(_:)`, since SwiftUI marks only one of several.
///
/// ## What it pins
/// Every `List(selection:)` iOS compiles is in a file that applies `chosenInList` at least once for each such list, but the
/// ones in ``neverChosen``. `CaptionStyleTests.aCaptionInAChosenRow` reads what the mark does.
///
/// On a Mac one line needs the mark too: Settings' warning that a corpus isn't all on this Mac, which `RowStatusStyle` turns
/// white in a chosen row. Browse's list of corpora needs none there, since its chosen rows have no fill.
///
/// ## Where it can fail
/// A source scan: it counts the marks and doesn't follow them to their list, and can't see that a row is marked by the
/// wrong choice.
///
/// Version history:
///   1.0 — L164 (#2317): initial implementation
///   1.1 — L164: `theMacsListOfCorporaSaysWhichRowsAreChosen`
struct ChosenRowSourceTests {

    /// Files whose list takes a selection and whose rows iOS never chooses: the Research sidebar's are buttons with no tag.
    static let neverChosen: Set<String> = ["Research/ResearchView.swift"]

    /// How many lists let a reader choose rows on an iPhone or iPad: Collections, Settings' working corpora, and Browse's
    /// working corpora and a corpus's documents. A floor, so a scan that found none cannot pass.
    static let listFloor = 4

    /// The app's source root.
    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// How many lists in `source` take a selection as `platform` compiles it, and how many times it marks a row.
    static func read(_ source: String, as platform: SegmentedPickerAccessibilityAuditTests.Platform = .iOS) -> (lists: Int, marks: Int) {
        let code = MaskedSwift(source).compiled(for: platform).code
        let lists = code.wordOffsets("List").filter { offset in
            code.call(named: "List", at: offset)?.arguments.map { code.opensWithLabel("selection", $0) } == true
        }
        return (lists.count, code.wordOffsets("chosenInList").count)
    }

    @Test("#2317: each list whose rows can be chosen on an iPhone or iPad says which are")
    func eachListSaysWhichRowsAreChosen() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        #expect(paths.count > 300, "scanned \(paths.count) Swift files under \(Self.sourceRoot.path)")
        var lists = 0
        for path in paths where !Self.neverChosen.contains(path) {
            let found = Self.read(try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8))
            lists += found.lists
            #expect(found.lists == 0 || found.marks >= found.lists, """
                \(path) has \(found.lists) list(s) whose rows can be chosen, and marks a row \(found.marks) time(s). Give each \
                row .chosenInList(…), or its captions are dark gray on blue when it is chosen on an iPad with Increase Contrast on
                """)
        }
        #expect(lists >= Self.listFloor, "the scan found \(lists) such lists, under the \(Self.listFloor) there are")
    }

    @Test("On a Mac, Settings' list of working corpora says which rows are chosen")
    func theMacsListOfCorporaSaysWhichRowsAreChosen() throws {
        let view = Self.sourceRoot.appendingPathComponent("Settings/WorkingCorporaView.swift")
        let found = Self.read(try String(contentsOf: view, encoding: .utf8), as: .macOS)
        #expect(found.lists == 1 && found.marks == 1, """
            on a Mac, Settings' working corpora are \(found.lists) list(s) whose rows can be chosen, with a row marked \
            \(found.marks) time(s), expected one of each. In a chosen row with no mark the warning is 1.03:1 on the blue
            """)
    }
}

// MARK: - MacListLastRowsSourceTests

/// Source gate for #2088: **every `List` the Mac compiles has its last rows measured before a scroll reaches them.**
///
/// ## The defect it stops
/// A macOS `List` is an `NSOutlineView` that counts a row it has not drawn yet as 24 pt (`defaultMinListRowHeight`)
/// and measures the row only when it first draws it. Dragging the scroll bar's knob to its foot stops at the end that
/// estimate gives; the rows that then come on screen are measured, the list grows, and its last rows stay out of
/// sight until a second scroll. L38 saw it on the Berlin crisis subject sheet, 51 pt short with the area
/// door under the Done bar (#1931). L115 measured it in a self-driving harness on macOS 27.2, with the sheet's shape:
/// 38 pt short with six two-line volumes, 236 pt with twelve and 500 pt with sixty.
///
/// ## What it pins
/// `View.measuresLastRows()` puts a view behind the list that has the list's table make and measure the rows a scroll
/// to the end lands among, before the reader scrolls. It must be the list's FIRST modifier: the view behind the list
/// finds the list's table by having the list's own frame, which a `.padding` or `.frame` before it would change.
/// `everyMacListMeasuresItsLastRows` reads every Swift file under `FRUSExplorer/` as the Mac compiles it and fails on a
/// `List` call whose modifier chain does not open with it; `theCensusReadsAList` pins the census's rules on fixtures,
/// and `theModifierMeasuresOnTheMacAlone` that the modifier draws that view on the Mac and changes nothing on iOS.
/// `theMacConcordanceDrawsNoList` holds the Concordance to its table on the Mac at every width (#2225): swapping its
/// `List` for the table in a live resize stopped the app.
///
/// ## Where it can fail
/// Source scans, so the same answer on every destination, and no scan can see a list end short. Whether a list's
/// first scroll stops at its end is the harness's measurement, which L115 took on each list shape it tried, and the
/// owner's check on a Mac. A list the census cannot see as a `List` call, such as one handed over as a value, is not
/// read.
///
/// Version history:
///   1.0 — L115 (#2088): initial implementation
///   1.1 — L130 (#2225): `theMacConcordanceDrawsNoList`, and the census reads a file as either platform compiles it
struct MacListLastRowsSourceTests {

    /// Where `measuresLastRows()` is declared.
    static let declarationPath = "Theme/FRUSTheme.swift"

    /// The app's source root.
    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// How many `List` calls the Mac compiles: 109 when L115 applied the modifier to every one, and 108 since #2225 took
    /// the Concordance's `List` off the Mac, which draws its lines as a table at every width
    /// (`theMacConcordanceDrawsNoList`). A floor, so a census that found nothing cannot pass.
    static let macListFloor = 108

    /// The words that declare a type, after which `List` is the name being declared and not a call.
    static let declaringWords: Set<String> = ["struct", "class", "enum", "actor", "protocol", "extension", "typealias"]

    /// One `List` call the Mac compiles.
    struct MacList: CustomStringConvertible {
        /// The file, under the source root.
        let path: String
        /// The 1-based line the call starts on.
        let line: Int
        /// The name of the first modifier chained onto the list, or `nil` when none is.
        let firstModifier: String?
        /// Whether the list measures its last rows, first.
        var measuresLastRows: Bool { firstModifier == "measuresLastRows" }
        /// Where the list is, and what its chain opens with.
        var description: String { "\(path):\(line) (first modifier: \(firstModifier ?? "none"))" }
    }

    /// Every `List` call in `source` as the Mac compiles it, in file order, or as `platform` does. A `List` after a
    /// `.` is a member of another type (`ListOrderPreferences.List`) unless it is `SwiftUI.List`; one after a
    /// declaring word is a type being declared; and one with neither arguments nor a trailing closure is a type
    /// named, not a call.
    static func lists(in source: String, path: String,
                      for platform: SegmentedPickerAccessibilityAuditTests.Platform = .macOS) -> [MacList] {
        let code = MaskedSwift(source).compiled(for: platform).code
        return code.wordOffsets("List").compactMap { offset in
            if offset > 0, code.bytes[offset - 1] == ASCII.dot {
                guard word(before: offset - 1, in: code) == "SwiftUI" else { return nil }
            } else if let previous = word(before: offset, in: code), declaringWords.contains(previous) {
                return nil
            }
            guard let call = code.call(named: "List", at: offset),
                  call.arguments != nil || call.trailingClosure != nil else { return nil }
            return MacList(path: path, line: code.line(at: offset),
                           firstModifier: code.modifierChain(after: call.end).first?.name)
        }
    }

    /// The identifier that ends just before `offset`, past any blanks, or `nil` when none does.
    private static func word(before offset: Int, in code: MaskedSwift) -> String? {
        var end = offset
        while end > 0, MaskedSwift.isBlank(code.bytes[end - 1]) { end -= 1 }
        var start = end
        while start > 0, MaskedSwift.isIdentifier(code.bytes[start - 1]) { start -= 1 }
        return start < end ? code.text(start..<end) : nil
    }

    /// Every `List` the Mac compiles opens its modifier chain with `measuresLastRows()`.
    @Test("#2088: every List the Mac compiles applies measuresLastRows() first")
    func everyMacListMeasuresItsLastRows() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        #expect(paths.count > 300, "scanned \(paths.count) Swift files under \(Self.sourceRoot.path)")
        let lists = try paths.flatMap { path in
            Self.lists(in: try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8),
                       path: path)
        }
        #expect(lists.count >= Self.macListFloor, """
            the census found \(lists.count) List calls the Mac compiles, under the \(Self.macListFloor) measured: it is \
            not finding them
            """)
        let unmeasured = lists.filter { !$0.measuresLastRows }
        #expect(unmeasured.isEmpty, """
            \(unmeasured.count) of the \(lists.count) Lists the Mac compiles do not apply measuresLastRows() first, so a \
            first scroll to the end of one stops short of its last rows (#2088). Write `}.measuresLastRows()` on each \
            List's closing line: \(unmeasured.map(\.description).joined(separator: ", "))
            """)
    }

    /// The Concordance draws its lines as its table at every width on the Mac, and never as a `List` (#2225).
    @Test("#2225: the Mac compiles no List in the Concordance, and iOS one")
    func theMacConcordanceDrawsNoList() throws {
        let path = MacLazyStackSourceTests.concordancePath
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8)
        let mac = Self.lists(in: source, path: path)
        #expect(mac.isEmpty, """
            the Mac compiles \(mac.count) List call(s) in the Concordance: \(mac.map(\.description).joined(separator: ", ")). \
            A Mac List is an NSTableView, and the Concordance swapped one for its table when a resize took its width \
            under the table's natural width. A drag of the window's corner across that width stopped the app, on each \
            of three drags in the check copy: the swap took the table out of a window in a live resize, and SwiftUI \
            asserted on a row the list no longer held (#2225). On the Mac, draw the table at every width.
            """)
        // The census reads this file: iOS keeps its List where the lines fit, since the stop is in AppKit's end of a
        // live resize, which UIKit's lists don't go through.
        let iOS = Self.lists(in: source, path: path, for: .iOS)
        #expect(iOS.count == 1, "iOS compiles \(iOS.count) List calls in \(path), not one: the census is not reading it")
    }

    /// One census fixture: a Swift file, and the first modifier the census should read on each `List` in it.
    struct MacListFixture: Sendable, CustomTestStringConvertible {
        /// What the fixture shows.
        let label: String
        /// The file.
        let source: String
        /// For each `List` call the census should find, in file order, the first modifier chained onto it.
        let expected: [String?]
        /// The fixture's label, as the test's argument.
        var testDescription: String { label }

        /// Every fixture, one rule each.
        static let all: [MacListFixture] = [
            MacListFixture(label: "the modifier first, on the List's closing line", source: """
                struct V: View { var body: some View { List { Text("a") }.measuresLastRows().listStyle(.plain) } }
                """, expected: ["measuresLastRows"]),
            MacListFixture(label: "a List(selection:) with a trailing closure, the modifier on the next line", source: """
                struct V: View {
                    @State private var picked: Int?
                    var body: some View {
                        List(selection: $picked) {
                            Text("a")
                        }
                        .measuresLastRows()
                    }
                }
                """, expected: ["measuresLastRows"]),
            MacListFixture(label: "the modifier after another: read as the other", source: """
                struct V: View { var body: some View { List { Text("a") }.frame(minHeight: 200).measuresLastRows() } }
                """, expected: ["frame"]),
            MacListFixture(label: "a List with arguments and no modifier", source: """
                struct V: View { let items: [Item]; var body: some View { List(items) { item in Text(item.name) } } }
                """, expected: [nil]),
            MacListFixture(label: "a modifier only iOS compiles is not the Mac's first", source: """
                struct V: View {
                    var body: some View {
                        List { Text("a") }
                        #if os(iOS)
                        .listStyle(.insetGrouped)
                        #endif
                        .measuresLastRows()
                    }
                }
                """, expected: ["measuresLastRows"]),
            MacListFixture(label: "a List only iOS compiles is not the Mac's", source: """
                struct V: View {
                    var body: some View {
                        #if os(iOS)
                        List { Text("a") }
                        #else
                        Form { Text("a") }
                        #endif
                    }
                }
                """, expected: []),
            MacListFixture(label: "a List in a sheet on another List's row: each is read on its own", source: """
                struct V: View {
                    @State private var shown = false
                    var body: some View {
                        List {
                            Text("r").sheet(isPresented: $shown) { List { Text("a") } }
                        }
                        .measuresLastRows()
                    }
                }
                """, expected: ["measuresLastRows", nil]),
            MacListFixture(label: "a List in a comment or a string is not a call", source: """
                // List { Text("a") }.frame(height: 9)
                struct V: View { var body: some View { Text("List { }") } }
                """, expected: []),
            MacListFixture(label: "a type of the same name, declared or reached through its owner, is not SwiftUI's", source: """
                enum Order {
                    enum List { case notes }
                    static func order(for list: List) -> Order.List { list }
                }
                """, expected: []),
            MacListFixture(label: "SwiftUI.List is SwiftUI's List", source: """
                struct V: View { var body: some View { SwiftUI.List { Text("a") } } }
                """, expected: [nil]),
        ]
    }

    /// The census on each fixture reads what the fixture expects, list by list.
    @Test("#2088 census: a List the Mac compiles is read with the first modifier chained onto it",
          arguments: MacListFixture.all)
    func theCensusReadsAList(_ fixture: MacListFixture) {
        let found = Self.lists(in: fixture.source, path: "F.swift")
        #expect(found.map(\.firstModifier) == fixture.expected, "\(fixture.label): the census read \(found)")
    }

    /// On the Mac the modifier puts the measuring view behind the list; on iOS it returns the view unchanged.
    @Test("#2088: on the Mac measuresLastRows() puts the measuring view behind the list; on iOS it changes nothing")
    func theModifierMeasuresOnTheMacAlone() throws {
        let raw = try ArchiveVisitMacToolbarFitTests.source(Self.declarationPath)
        for platform in [ArchiveVisitMacToolbarFitTests.Platform.macOS, .iOS] {
            let code = MaskedSwift(raw).compiled(for: platform).code
            let bodies = code.typeDeclarations(file: 0)
                .filter { $0.name == "View" && $0.isExtension }
                .flatMap { code.members(in: $0.body) }
                .filter { $0.name == "measuresLastRows" }
            try #require(bodies.count == 1, "\(platform): \(bodies.count) measuresLastRows() in extensions of View")
            let body = ArchiveVisitMacToolbarFitTests.collapse(code.text(bodies[0].body))
            switch platform {
            case .macOS:
                #expect(body == "{ background(LastRowsMeasure()) }", "macOS: measuresLastRows() reads «\(body)»")
            case .iOS:
                #expect(body == "{ self }", "iOS: measuresLastRows() reads «\(body)»")
            }
        }
    }
}

// MARK: - MacListScrollSourceTests

/// Source pin for #2222: **`ScrollViewProxy.scrollList(to:anchor:)` scrolls a Mac `List` at once, and an iOS one with
/// the default animation.**
///
/// ## The defect it stops
/// A macOS `List` counts each row it hasn't drawn as 24 pt (#2088). An animated scroll to a row sets out for the place
/// that count gives and draws the rows it passes, which take their real height as they come, so it stops short. L131
/// measured it in a self-driving harness with Chronology's rows, about 62 pt, on macOS 27.3: a bar for October 24, 1962
/// stopped with that day's heading 444 pt below the list's top, and October 31's took three clicks. A scroll at once
/// landed on the day at the first click, in either direction, at the top or the middle.
///
/// ## What it pins
/// The helper's body as each platform compiles it. Chronology's bars and the Cross-Reference graph's reference list
/// scroll through it (`ChronologyMacListAndCardTests`). It is not a gate over the app's other scrolls to a row: L131
/// listed the animated ones for a later row.
///
/// Version history:
///   1.0 — L131 (#2222): initial implementation
struct MacListScrollSourceTests {

    /// On the Mac the helper scrolls at once; on iOS within `withAnimation`, as the app's scrolls to a row ran before.
    @Test("#2222: scrollList(to:anchor:) scrolls a Mac list at once, and an iOS one with the default animation")
    func theHelperScrollsAtOnceOnTheMac() throws {
        let raw = try ArchiveVisitMacToolbarFitTests.source(MacListLastRowsSourceTests.declarationPath)
        for platform in [ArchiveVisitMacToolbarFitTests.Platform.macOS, .iOS] {
            let code = MaskedSwift(raw).compiled(for: platform).code
            let bodies = code.typeDeclarations(file: 0)
                .filter { $0.name == "ScrollViewProxy" && $0.isExtension }
                .flatMap { code.members(in: $0.body) }
                .filter { $0.name == "scrollList" }
            try #require(bodies.count == 1, "\(platform): \(bodies.count) scrollList(to:anchor:) in extensions of ScrollViewProxy")
            let body = ArchiveVisitMacToolbarFitTests.collapse(code.text(bodies[0].body))
            switch platform {
            case .macOS:
                #expect(body == "{ scrollTo(id, anchor: anchor) }", "macOS: scrollList(to:anchor:) reads «\(body)»")
            case .iOS:
                #expect(body == "{ withAnimation { scrollTo(id, anchor: anchor) } }",
                        "iOS: scrollList(to:anchor:) reads «\(body)»")
            }
        }
    }
}

// MARK: - MacLazyStackSourceTests

/// Source gate for row L120: **every lazy stack or grid the Mac compiles is one L120 measured, and the one kept lazy
/// over rows that can run to thousands counts the rows it has not drawn exactly.**
///
/// ## The defect it stops
/// A `LazyVStack` or `LazyVGrid` in a `ScrollView` counts the children it has not drawn by the ones it has. On the Mac
/// a drag of the scroll bar's knob to its foot, or a jump there, stops where that count ends, and when the count is
/// short the last rows stay out of sight until a second scroll. It is #2088's defect, which L115's `measuresLastRows()`
/// fixed for a `List` and cannot reach here (the plan's §3 *Found by L115*). L120 measured every lazy stack and grid
/// the Mac compiles, in a self-driving harness with rows like the app's and as many of them: the search window's tips
/// stopped up to 103 points short, the series cards' lists up to 8 and 5, and the Concordance's table up to 148. In the
/// check copy (the owner's walk, answer 274) the tips stopped about 20 points short.
///
/// ## What it pins
/// - `everyMacLazyContainerWasMeasured` counts the `LazyVStack`, `LazyHStack`, `LazyVGrid` and `LazyHGrid` calls in
///   every Swift file under `FRUSExplorer/` as the Mac compiles it, and fails on a file whose count is not
///   `measured`'s, the census L120 left, with what its harness found for each. A new one is to be measured, or laid out
///   whole (a `VStack`, a `Grid` or a `Layout`), and the census updated.
/// - `theConcordanceGivesEachLineOneChild` and `theConcordanceDrawsNoLineTextEmpty`: the Concordance's table, kept lazy
///   for a page of thousands of lines, gives the lazy stack one child per line and draws none of a line's texts empty
///   (`ConcordanceView.holdingItsHeight(_:)`, which `ConcordanceMetricsTests` drives), so every child is one
///   height and the count is exact.
/// - `theCensusReadsALazyContainer` pins the census's rules on fixtures.
///
/// ## Where it can fail
/// Source scans, so the same answer on every destination, and no scan can see a list end short: the harness measured
/// that, and its figures are L120's record. A lazy container the census cannot see as a call, such as one inside a
/// type of the app's own, is not read.
///
/// Version history:
///   1.0 — row L120: initial implementation
struct MacLazyStackSourceTests {

    /// The app's source root.
    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The Concordance's view, under the source root.
    static let concordancePath = "Search/ConcordanceView.swift"

    /// SwiftUI's lazy stacks and grids.
    static let lazyNames = ["LazyVStack", "LazyHStack", "LazyVGrid", "LazyHGrid"]

    /// One file's lazy containers, as L120 measured them.
    struct Measured: Sendable {
        /// How many the Mac compiles in the file.
        let count: Int
        /// What L120's harness found, or why it did not need to measure.
        let finding: String
    }

    /// Every file whose lazy containers the Mac compiles, as L120 left them, with what its harness found. The search
    /// window's tips (`App/SearchSheet.swift`) and the series cards' lists (`Semantic/Series/SeriesSelectionCards.swift`)
    /// stopped short and are laid out whole, so neither file is here.
    static let measured: [String: Measured] = [
        "Search/ConcordanceView.swift": Measured(count: 1, finding: """
            the table, kept lazy for a page of thousands of lines: one child per line, each one height \
            (theConcordanceGivesEachLineOneChild and theConcordanceDrawsNoLineTextEmpty), and a scroll to its end \
            landed there at 60, 300 and 2,000 lines
            """),
        "Onboarding/OnboardingView.swift": Measured(count: 1, finding: """
            the volume and subseries picker: a scroll to its end landed there with the manifest's 553 volumes in the \
            manifest's order and with the 107 one-line subseries; other orders of the volumes stopped short, which the \
            comment at the stack says
            """),
        "Semantic/Map/SemanticMapSpikeView.swift": Measured(count: 1, finding: """
            the map's legend, twelve entries under a 48-point cap: none short
            """),
        "ProjectContext/ProjectHomeView.swift": Measured(count: 3, finding: """
            the summary tiles, at the page's top, and the focus subjects' and tags' chips, nested in the page's stack \
            below the fold: none short
            """),
        "DocumentView/ResearchRailView.swift": Measured(count: 1, finding: """
            the rail's seven tiles, at its top: none short
            """),
        "Analytics/AnalyticsView.swift": Measured(count: 2, finding: """
            a chart's source legend, six to twelve entries under the section's heading: none short; and the exported \
            figure's legend, drawn into an image and never scrolled
            """),
        "Browser/CorpusView.swift": Measured(count: 1, finding: """
            six tiles in one row of a List, which draws the row whole: no scroll view of its own
            """),
        "Chronology/ChronologyView.swift": Measured(count: 1, finding: """
            the legend above the list: no scroll view
            """),
        "Collections/CollectionExportSheet.swift": Measured(count: 1, finding: """
            the format grid: no scroll view on the Mac, where the sheet is a stack
            """),
    ]

    /// One lazy container the Mac compiles.
    struct LazyContainer: CustomStringConvertible {
        /// Which of `lazyNames`.
        let name: String
        /// The 1-based line its call starts on.
        let line: Int
        /// The container and its line.
        var description: String { "\(name) at line \(line)" }
    }

    /// Every lazy container in `source` as the Mac compiles it, in file order: a call of one of `lazyNames`, with
    /// arguments or a trailing closure. After a `.` it is a member of another type unless that type is `SwiftUI`, and
    /// after a declaring word it is a type being declared.
    static func lazyContainers(in source: String) -> [LazyContainer] {
        let code = MaskedSwift(source).compiled(for: .macOS).code
        return lazyNames.flatMap { name in
            code.wordOffsets(name).compactMap { offset -> LazyContainer? in
                if offset > 0, code.bytes[offset - 1] == ASCII.dot {
                    guard word(endingAt: offset - 1, in: code) == "SwiftUI" else { return nil }
                } else if let previous = word(endingAt: offset, in: code),
                          MacListLastRowsSourceTests.declaringWords.contains(previous) {
                    return nil
                }
                guard let call = code.call(named: name, at: offset),
                      call.arguments != nil || call.trailingClosure != nil else { return nil }
                return LazyContainer(name: name, line: code.line(at: offset))
            }
        }
        .sorted { $0.line < $1.line }
    }

    /// The identifier that ends just before `offset`, past any blanks, or `nil` when none does.
    private static func word(endingAt offset: Int, in code: MaskedSwift) -> String? {
        var end = offset
        while end > 0, MaskedSwift.isBlank(code.bytes[end - 1]) { end -= 1 }
        var start = end
        while start > 0, MaskedSwift.isIdentifier(code.bytes[start - 1]) { start -= 1 }
        return start < end ? code.text(start..<end) : nil
    }

    /// Each file under the source root counts the lazy containers `measured` holds for it.
    @Test("Row L120: every lazy stack or grid the Mac compiles is one L120 measured")
    func everyMacLazyContainerWasMeasured() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        #expect(paths.count > 300, "scanned \(paths.count) Swift files under \(Self.sourceRoot.path)")
        var found: [String: [LazyContainer]] = [:]
        for path in paths {
            let containers = Self.lazyContainers(
                in: try String(contentsOf: Self.sourceRoot.appendingPathComponent(path), encoding: .utf8))
            if !containers.isEmpty { found[path] = containers }
        }
        let total = found.values.map(\.count).reduce(0, +)
        let measuredTotal = Self.measured.values.map(\.count).reduce(0, +)
        #expect(total >= measuredTotal - 2, """
            the census found \(total) lazy containers the Mac compiles, where L120 left \(measuredTotal): it is not \
            finding them
            """)
        let differing = Set(found.keys).union(Self.measured.keys).sorted().filter {
            (found[$0]?.count ?? 0) != (Self.measured[$0]?.count ?? 0)
        }
        #expect(differing.isEmpty, """
            \(differing.count) file(s) hold a different number of lazy stacks and grids the Mac compiles than L120 \
            measured. On the Mac a lazy stack or grid in a scroll view counts the rows it has not drawn by the ones it \
            has, and a first scroll to its end can stop short of its last rows (row L120). Measure each new one with \
            rows like the real ones, or lay it out whole (a VStack, a Grid or a Layout), then update `measured`: \
            \(differing.map { path in
                "\(path) holds \(found[path]?.map(\.description).joined(separator: ", ") ?? "none"), measured \(Self.measured[path]?.count ?? 0)"
            }.joined(separator: "; "))
            """)
    }

    /// The Concordance's lazy stack gives each line one child: a `VStack` holding the line and its divider, with
    /// nothing after it but its modifiers.
    @Test("Row L120: the Concordance's lazy table gives each line one child")
    func theConcordanceGivesEachLineOneChild() throws {
        let code = MaskedSwift(try ArchiveVisitMacToolbarFitTests.source(Self.concordancePath))
            .compiled(for: .macOS).code
        let stacks = code.wordOffsets("LazyVStack").compactMap { code.call(named: "LazyVStack", at: $0) }
        try #require(stacks.count == 1, "\(Self.concordancePath) holds \(stacks.count) LazyVStack calls, not one")
        let stack = try #require(stacks[0].trailingClosure, "the LazyVStack has no closure")
        let lists = code.wordOffsets("ForEach", in: stack).compactMap { code.call(named: "ForEach", at: $0) }
        try #require(lists.count == 1, "the LazyVStack holds \(lists.count) ForEach calls, not one")
        let closure = try #require(lists[0].trailingClosure, "the ForEach has no closure")

        // The closure's one statement, after its `line in`: a VStack, and nothing after it but its modifiers.
        var index = code.skipBlanks(from: closure.lowerBound + 1)
        for parameter in ["line", "in"] {
            #expect(code.text(index..<min(index + parameter.utf8.count, closure.upperBound)) == parameter,
                    "the ForEach's closure does not open with «line in»")
            index = code.skipBlanks(from: index + parameter.utf8.count)
        }
        var nameEnd = index
        while nameEnd < closure.upperBound, MaskedSwift.isIdentifier(code.bytes[nameEnd]) { nameEnd += 1 }
        let first = code.text(index..<nameEnd)
        try #require(first == "VStack", """
            each line's first child is \(first), not one VStack holding the line and its divider: as two children, \
            a line and a 1-point divider, the lazy stack's count of the lines it has not drawn drifted, and a jump to \
            the end of 300 lines stopped 143 points short (row L120)
            """)
        let line = try #require(code.call(named: "VStack", at: index), "the VStack could not be read")
        let end = code.modifierChain(after: line.end).last?.end ?? line.end
        #expect(code.skipBlanks(from: end) == closure.upperBound - 1, """
            each line has a child after its VStack: «\(ArchiveVisitMacToolbarFitTests.collapse(code.text(end..<closure.upperBound - 1)))»
            """)
    }

    /// The Concordance's row draws each of a line's texts that can be empty through `holdingItsHeight(_:)`: both
    /// sides of the match, and the label. The match is a word, never empty.
    @Test("Row L120: the Concordance's row draws no text of a line empty")
    func theConcordanceDrawsNoLineTextEmpty() throws {
        let code = MaskedSwift(try ArchiveVisitMacToolbarFitTests.source(Self.concordancePath))
            .compiled(for: .macOS).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == "ConcordanceView" && !$0.isExtension }
        try #require(declarations.count == 1, "\(declarations.count) declarations of ConcordanceView")
        let rows = code.members(in: declarations[0].body).filter { $0.name == "row" }
        try #require(rows.count == 1, "\(rows.count) members named row in ConcordanceView")
        let row = ArchiveVisitMacToolbarFitTests.collapse(code.text(rows[0].body))
        for text in ["line.left", "line.right", "sourceLabel(line)"] {
            #expect(row.contains("Text(Self.holdingItsHeight(\(text)))"), """
                the row does not draw \(text) through holdingItsHeight(_:): an empty Text stands a point taller than \
                one that holds anything, so a line with \(text) empty would be taller than the rest (row L120)
                """)
            #expect(!row.contains("Text(\(text))"), "the row draws \(text) as it is, which may be empty")
        }
    }

    /// One census fixture: a Swift file, and the lazy containers the census should find in it.
    struct LazyFixture: Sendable, CustomTestStringConvertible {
        /// What the fixture shows.
        let label: String
        /// The file.
        let source: String
        /// The containers the census should find, by name, in file order.
        let expected: [String]
        /// The fixture's label, as the test's argument.
        var testDescription: String { label }

        /// Every fixture, one rule each.
        static let all: [LazyFixture] = [
            LazyFixture(label: "each lazy stack and grid, with arguments or a trailing closure", source: """
                struct V: View {
                    var body: some View {
                        ScrollView { LazyVStack(spacing: 0) { Text("a") } }
                        ScrollView(.horizontal) { LazyHStack { Text("a") } }
                        LazyVGrid(columns: []) { Text("a") }
                        LazyHGrid(rows: [], content: { Text("a") })
                    }
                }
                """, expected: ["LazyVStack", "LazyHStack", "LazyVGrid", "LazyHGrid"]),
            LazyFixture(label: "one only iOS compiles is not the Mac's", source: """
                struct V: View {
                    var body: some View {
                        #if os(iOS)
                        LazyVStack { Text("a") }
                        #else
                        VStack { Text("a") }
                        #endif
                    }
                }
                """, expected: []),
            LazyFixture(label: "one in a comment or a string is not a call", source: """
                // LazyVStack { Text("a") }
                struct V: View { var body: some View { Text("LazyVGrid(columns: [])") } }
                """, expected: []),
            LazyFixture(label: "a type of the same name, declared or reached through its owner, is not SwiftUI's", source: """
                enum Layouts { struct LazyVStack { } }
                let made = Layouts.LazyVStack()
                """, expected: []),
            LazyFixture(label: "SwiftUI.LazyVStack is SwiftUI's", source: """
                struct V: View { var body: some View { ScrollView { SwiftUI.LazyVStack { Text("a") } } } }
                """, expected: ["LazyVStack"]),
        ]
    }

    /// The census on each fixture finds what the fixture expects.
    @Test("Row L120 census: a lazy stack or grid the Mac compiles is read as one", arguments: LazyFixture.all)
    func theCensusReadsALazyContainer(_ fixture: LazyFixture) {
        let found = Self.lazyContainers(in: fixture.source)
        #expect(found.map(\.name) == fixture.expected, "\(fixture.label): the census read \(found)")
    }
}

// MARK: - CollectionRowChipContrastSourceTests

/// Source gate for #1477's contrast half: **the collection row's accent chips and the heading's prompt read the row's
/// background prominence**, so on a selected Mac row they are drawn by ``CollectionChipStyle``'s selected colours
/// rather than accent on the accent selection. `CollectionChipStyleTests` drives the style function itself; a scan
/// alone would pass a view that read the value and ignored it, and a style test alone a view that never asked.
///
/// Version history:
///   1.0 — #1477: initial implementation
struct CollectionRowChipContrastSourceTests {

    static let rowsPath = "Collections/CollectionEntryRows.swift"

    @Test("#1477: ConfigurePill and EntryStatusChip draw through CollectionChipStyle at the row's prominence",
          arguments: ["ConfigurePill", "EntryStatusChip"])
    func chipReadsProminence(_ type: String) throws {
        let raw = try ArchiveVisitMacToolbarFitTests.source(Self.rowsPath)
        let code = MaskedSwift(raw).compiled(for: .macOS).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == type && !$0.isExtension }
        try #require(declarations.count == 1, "found \(declarations.count) \(type) declarations")
        let text = ArchiveVisitMacToolbarFitTests.collapse(code.text(declarations[0].body))
        #expect(text.contains("@Environment(\\.backgroundProminence) private var backgroundProminence"),
                "\(type) does not read the row's background prominence")
        #expect(text.contains("CollectionChipStyle.colors(on: backgroundProminence)"),
                "\(type) does not ask CollectionChipStyle for its colours at that prominence")
        #expect(!text.contains("FRUSTheme.overrideChip"),
                "\(type) still draws a fixed theme colour, accent on the accent selection of a selected row")
    }

    @Test("#1477: the heading's prompt is drawn at the row's prominence")
    func headingPromptReadsProminence() throws {
        let raw = try ArchiveVisitMacToolbarFitTests.source(Self.rowsPath)
        let bytes = Array(raw.utf8)
        let code = MaskedSwift(raw).compiled(for: .macOS).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == "CollectionHeadingRow" && !$0.isExtension }
        try #require(declarations.count == 1, "found \(declarations.count) CollectionHeadingRow declarations")
        let fields = code.wordOffsets("TextField", in: declarations[0].body)
            .compactMap { code.call(named: "TextField", at: $0) }
            .filter { $0.arguments.map { String(decoding: bytes[$0], as: UTF8.self).contains("\"collection.heading.placeholder\"") } == true }
        try #require(fields.count == 1, "CollectionHeadingRow has \(fields.count) heading fields, expected one")
        let arguments = try #require(fields[0].arguments)
        let prompt = code.topLevelArgument("prompt", in: arguments).map { ArchiveVisitMacToolbarFitTests.collapse(code.text($0)) }
        #expect(prompt?.contains("backgroundProminence") == true,
                "the heading's prompt is not drawn at the row's prominence (prompt: \(prompt ?? "absent"))")
        let text = ArchiveVisitMacToolbarFitTests.collapse(code.text(declarations[0].body))
        #expect(text.contains("@Environment(\\.backgroundProminence) private var backgroundProminence"),
                "CollectionHeadingRow does not read the row's background prominence")
    }

    /// In a chosen row the note's words stood black on the accent color, 3.84 to 1 (L191's finding). They stand on a text
    /// field's ground there now. What's drawn on it has to be told that it isn't on the accent color, or the formatting
    /// bar's buttons are white on white, as the row's first pictures showed (L192). That the words themselves aren't black on
    /// a dark ground is `RichTextOwnColorTests`' to say.
    @Test("A chosen note's words stand on a ground of their own, and its formatting bar is drawn for that ground")
    func theNoteStandsOnAGroundOfItsOwn() throws {
        let rows = MaskedSwift(try ArchiveVisitMacToolbarFitTests.source(Self.rowsPath)).compiled(for: .macOS).code
        let row = try #require(rows.typeDeclarations(file: 0).first { $0.name == "CollectionProseRow" && !$0.isExtension })
        let text = ArchiveVisitMacToolbarFitTests.collapse(rows.text(row.body))
        #expect(text.contains(".environment(\\.backgroundProminence, .standard) .background(backgroundProminence == .increased"),
                "what stands on the note's ground is still drawn for the accent color, or the ground is gone")
    }
}

// MARK: - SystemOrangeAuditTests

/// Source gate for #2260: **the system's orange colors no warning.** A warning takes ``FRUSTheme/warningText``,
/// which `WarningColorContrastTests` holds to 4.5:1 on every background, and the system's orange stays only where it
/// marks a kind of thing in a chart, a graph or a palette, or tints a wash under words in the text's own color.
///
/// ## The defect it stops
/// On `v2` at `d47d940c` the app named the system's orange on 109 lines in 50 files. 66 of them colored a warning's
/// words, such as a passage *Left out* of a collection or a highlight Review Changes can't find, and 17 a warning's
/// icon beside words in the text's color: #FF8D28 in light appearance, 2.31:1 on white.
///
/// ## What it reads
/// Every Swift file under `FRUSExplorer/` and `FRUSExplorerWidgets/`, with comments and string literals blanked and
/// every `#if` branch kept. Each line that names `.orange` or `systemOrange` must be one of ``allowed``, by its file and
/// its code with whitespace collapsed, as many times as the entry says, and each entry must still be found: the list is
/// exact, not a permission. The kit and the other shared code the app compiles are Foundation only, as
/// `FRUSCoreKitBoundaryTests` and `SharedKitsBoundaryTests` hold them, so none of them can name a SwiftUI, UIKit or
/// AppKit color: the scan reads the app's folder alone, and #1604's list of such walks gives this file's reason.
///
/// ## Where it can fail
/// It reads names, so an orange spelled by its components passes it. And it can't tell an allowed line's use from a
/// warning's: each entry's reason is the review, read when the entry is added.
///
/// Version history:
///   1.0 — L140 (#2260): initial implementation
struct SystemOrangeAuditTests {

    /// A line that may name the system's orange.
    struct Allowed: Sendable {
        /// The file, from the repository root.
        let path: String
        /// The line's code, its whitespace collapsed.
        let code: String
        /// How many lines of the file read so.
        let count: Int
        /// Why the line's orange is not a warning's color.
        let reason: String
    }

    /// The lines that may name the system's orange, each with its reason.
    static let allowed: [Allowed] = [
        Allowed(path: "FRUSExplorer/Analytics/ArchivalRepositoryCategory+Color.swift",
                code: "case .otherInstitution: return .orange", count: 1,
                reason: "a custodian's color in Archival Analytics' charts"),
        Allowed(path: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                code: "range: [Color.accentColor, Color.orange]", count: 1,
                reason: "the out-degree series in Cross-Reference Analytics' chart"),
        Allowed(path: "FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift",
                code: ".blue, .teal, .indigo, .purple, .pink, .orange, .green, .red, .cyan, .mint", count: 1,
                reason: "the comparison cloud's palette for its words"),
        Allowed(path: "FRUSExplorer/Analytics/WordCloud/WordCloudExport.swift",
                code: ".blue, .teal, .indigo, .purple, .pink, .orange, .green, .red, .cyan, .mint", count: 1,
                reason: "the exported cloud's palette for its words"),
        Allowed(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                code: ".blue, .teal, .indigo, .purple, .pink, .orange, .green, .red, .cyan, .mint", count: 1,
                reason: "the cloud's palette for its words"),
        Allowed(path: "FRUSExplorer/App/MacCorpusBrowserWindow.swift",
                code: ".background((isInterrupted ? Color.orange : Color.secondary).opacity(0.12))", count: 1,
                reason: "the wash under the interrupted search's banner, whose words are the text's color"),
        Allowed(path: "FRUSExplorer/App/SearchSheet.swift",
                code: ".background(Color.orange.opacity(0.08))", count: 1,
                reason: "the wash under a warning banner, whose words are the text's color"),
        Allowed(path: "FRUSExplorer/Browser/ScopeBrowseView.swift",
                code: ".listRowBackground(Color.orange.opacity(0.12))", count: 2,
                reason: "the wash under a scope's banner row and the downloaded filter's (L186), whose words are the text's color"),
        Allowed(path: "FRUSExplorer/Citation/CitationLookupView.swift",
                code: "case .sharedPage: return .orange", count: 1,
                reason: "a match strategy's color: its icon takes it, and its words are mixed 45% toward the text's"),
        Allowed(path: "FRUSExplorer/Citation/CitationLookupView.swift",
                code: "case .bestGuess: return .orange", count: 1,
                reason: "a match strategy's color: its icon takes it, and its words are mixed 45% toward the text's"),
        Allowed(path: "FRUSExplorer/CrossReference/CrossReferenceGraphView.swift",
                code: "item(color: .orange, text: String(", count: 2,
                reason: "the legend's dot for the documents this one cites; its words are the text's color"),
        Allowed(path: "FRUSExplorer/CrossReference/CrossReferenceGraphView.swift",
                code: ".background(.orange.opacity(0.08))", count: 1,
                reason: "the wash under the graph's banner, whose words are the text's color"),
        Allowed(path: "FRUSExplorer/CrossReference/CrossReferenceGraphView.swift",
                code: "case .outbound: fillColor = isSelected ? .orange.opacity(0.7) : .orange.opacity(0.3)", count: 1,
                reason: "the fill of a document this one cites, on the graph's canvas"),
        Allowed(path: "FRUSExplorer/CrossReference/CrossReferenceGraphView.swift",
                code: "case .outbound: fillColor = .orange.opacity(strength)", count: 1,
                reason: "the fill of a group of documents this one cites, on the graph's canvas"),
        Allowed(path: "FRUSExplorer/CrossReference/ReferenceListPanel.swift",
                code: "case .outbound: return .orange", count: 1,
                reason: "the icon of a document this one cites, matching the graph's fill"),
        Allowed(path: "FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift",
                code: "drawEdge(&context, from: from, to: to, color: .orange, weight: CGFloat(edge.count) / maxCount,", count: 1,
                reason: "the line to a volume that the one at the center cites, on Volume Connections' canvas (L190)"),
        Allowed(path: "FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift",
                code: "context.fill(disc.intersection(Path(right)), with: .color(.orange.opacity(strength)))", count: 1,
                reason: "half the fill of a volume that both cites the one at the center and is cited by it"),
        Allowed(path: "FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift",
                code: "context.fill(disc, with: .color((citing.contains(id) ? Color.blue : .orange).opacity(strength)))", count: 1,
                reason: "the fill of a volume that the one at the center cites"),
        Allowed(path: "FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift",
                code: "if let referencesFrom { count(referencesFrom, arrow: \"arrow.right\", color: .orange) }", count: 1,
                reason: "the arrow beside a count in the volume's panel, in its line's color; the words are the text's"),
        Allowed(path: "FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift",
                code: "Rectangle().fill(meaning == .citedBy ? Color.orange : .blue)", count: 1,
                reason: "a swatch of Volume Connections' key; its words are the text's color"),
        Allowed(path: "FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift",
                code: "Rectangle().fill(meaning == .cites ? Color.blue : .orange)", count: 1,
                reason: "a swatch of Volume Connections' key; its words are the text's color"),
        Allowed(path: "FRUSExplorer/DocumentView/DocumentChangeBanner.swift",
                code: ".background(.orange.opacity(0.08))", count: 1,
                reason: "the wash under a document's change banner, whose words are the text's color"),
        Allowed(path: "FRUSExplorer/SeriesAnalytics/PoliticalParty+Color.swift",
                code: "case .nationalUnion: return .orange", count: 1,
                reason: "a party's color in About the Series' charts"),
        Allowed(path: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                code: "case .lotFile: return .orange", count: 1,
                reason: "a source's color in About the Series' provenance charts"),
        Allowed(path: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                code: "case .unrecognized: return .orange", count: 1,
                reason: "a source's color in About the Series' provenance charts"),
        Allowed(path: "FRUSExplorer/Settings/SettingsComponents.swift",
                code: "case \"figures\": return .orange", count: 1,
                reason: "the figures' part of the storage bar, and its legend's dot"),
        Allowed(path: "FRUSExplorer/SourceExplorer/ConfidenceChip.swift",
                code: ": Color.orange.opacity(0.18),", count: 1,
                reason: "the wash under a confidence chip, whose word is the text's color"),
        Allowed(path: "FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift",
                code: ".background(Color.orange.opacity(0.18), in: Capsule())", count: 2,
                reason: "the wash under the Unverified chip, whose word is the text's color"),
        Allowed(path: "FRUSExplorer/Theme/FRUSTheme.swift",
                code: ".blue, .orange, .green, .purple, .pink, .teal,", count: 1,
                reason: "the charts' series palette"),
        Allowed(path: "FRUSExplorer/Theme/FRUSTheme.swift",
                code: "? UIColor.systemOrange.resolvedColor(with: traits)", count: 1,
                reason: "the warning color's dark value, the system's orange (the owner's answer 680)"),
        Allowed(path: "FRUSExplorer/Theme/FRUSTheme.swift",
                code: "? NSColor.systemOrange", count: 1,
                reason: "the warning color's dark value, the system's orange (the owner's answer 680)"),
        Allowed(path: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                code: ".foregroundStyle(.orange.opacity(0.9))", count: 1,
                reason: """
                    the slice's undated label, on the map's own dark ground (#0F1217) in both appearances: 6.76:1 in \
                    light and 6.96:1 in dark, where the warning color's light value would read 2.96:1
                    """),
    ]

    /// A line of the app's code that names the system's orange.
    struct Use: Sendable {
        /// The file, from the repository root.
        let path: String
        /// The line's number.
        let line: Int
        /// The line's code, its whitespace collapsed.
        let code: String
    }

    /// The repository root.
    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// The folders read: the app's and the widgets', whose code is the only code that can draw a color.
    static let directories = ["FRUSExplorer", "FRUSExplorerWidgets"]

    /// How many files the walk read, and every line naming `.orange` or `systemOrange` outside comments and strings.
    static func uses() throws -> (files: Int, uses: [Use]) {
        let pattern = try NSRegularExpression(pattern: #"\.orange(?![A-Za-z0-9_])|(?<![A-Za-z0-9_])systemOrange(?![A-Za-z0-9_])"#)
        let files = try directories.flatMap { directory in
            let root = repoRoot.appendingPathComponent(directory)
            return try FileManager.default.subpathsOfDirectory(atPath: root.path)
                .filter { $0.hasSuffix(".swift") }
                .map { root.appendingPathComponent($0) }
        }
        .sorted { $0.path < $1.path }
        var found: [Use] = []
        for file in files {
            let raw = try String(contentsOf: file, encoding: .utf8)
            let masked = String(decoding: MaskedSwift(raw).bytes, as: UTF8.self)
            let maskedLines = masked.split(separator: "\n", omittingEmptySubsequences: false)
            let rawLines = raw.split(separator: "\n", omittingEmptySubsequences: false)
            let path = String(file.path.dropFirst(repoRoot.path.count + 1))
            for (index, line) in maskedLines.enumerated() {
                let text = String(line)
                guard pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil else { continue }
                let code = index < rawLines.count ? ArchiveVisitMacToolbarFitTests.collapse(String(rawLines[index])) : text
                found.append(Use(path: path, line: index + 1, code: code))
            }
        }
        return (files.count, found)
    }

    @Test("#2260: no line names the system's orange but those allowed, each with its reason")
    func theSystemOrangeStaysOnlyWhereAllowed() throws {
        let (files, uses) = try Self.uses()
        // A walk that reads nothing finds nothing: 431 files on 2026-12-18.
        #expect(files > 300, "read only \(files) Swift files: the walk is broken")
        let key = { (path: String, code: String) in "\(path)\t\(code)" }
        let found = Dictionary(grouping: uses) { key($0.path, $0.code) }
        let allowedCounts = Dictionary(Self.allowed.map { (key($0.path, $0.code), $0.count) }, uniquingKeysWith: +)
        let unexpected = found.filter { $0.value.count > (allowedCounts[$0.key] ?? 0) }
            .flatMap { $0.value }.sorted { ($0.path, $0.line) < ($1.path, $1.line) }
        #expect(unexpected.isEmpty, """
            \(unexpected.count) lines name the system's orange where no entry allows it. A warning's words and its icon \
            take FRUSTheme.warningText; an orange that is not a warning's needs an entry in SystemOrangeAuditTests.allowed, \
            with its reason:
            \(unexpected.map { "\($0.path):\($0.line): \($0.code)" }.joined(separator: "\n"))
            """)
        let missing = Self.allowed.filter { (found[key($0.path, $0.code)]?.count ?? 0) < $0.count }
        #expect(missing.isEmpty, """
            \(missing.count) allowed lines are no longer found as the list has them; remove or correct each entry:
            \(missing.map { "\($0.path) ×\($0.count): \($0.code)" }.joined(separator: "\n"))
            """)
    }
}

// MARK: - CaveatGrayAuditTests

/// Source gate for #2260's caveats: **a caveat a reader must read is drawn in the captions' gray, not the palest.**
/// The owner's answer 681 moved 36 caveats from `.tertiary`, the gray for what a reader may pass over, to `.secondary`,
/// the gray the app draws its dates, ids and most captions in. L164 moved one line more, which explains and is no caveat.
///
/// ## The defect it stops
/// On `v2` at `d47d940c` 36 caveats, each saying what a figure, a list or a count leaves out or can't show, were
/// drawn in the palest gray: 1.84:1 on white in an iPhone list's rows, 1.72:1 on white outside a list, and 1.88:1 on
/// the Mac's white (the review's IPS-2 and IPA-8). In the captions' gray they read 4.00:1, 3.44:1 and 3.95:1.
///
/// ## What it reads
/// Each caveat's file, where its anchor, code in the caveat's own text such as its localization key, appears exactly
/// ``Caveat/count`` times. The first `.foregroundStyle(` at or after each, outside comments and string literals and
/// within eight lines, must be `.foregroundStyle(.secondary)`.
///
/// ## Where it can fail
/// It names 36 lines, not a rule: a caveat added in the palest gray passes it, and the other 185 uses of
/// `.tertiary` on `v2` at `d47d940c` (ids, dates, counts, separators, hints and icons, which a reader may pass over)
/// are outside it by design. A caveat whose code is rewritten fails until its anchor follows it.
///
/// Version history:
///   1.0 — L140 (#2260, the owner's answer 681): initial implementation
///   1.1 — L164: the Mac's line under *Downloading…*, that indexing will begin when the download completes
///   1.2 — L174: 35 caveats, since the Mac's Free Up Space no longer has a line under its size
struct CaveatGrayAuditTests {

    /// A caveat, by its file and the anchor that finds it.
    struct Caveat: Sendable, CustomTestStringConvertible {
        /// The file, from the repository root.
        let path: String
        /// Code in the caveat's own text that its file holds exactly ``count`` times: its localization key with its
        /// quotation marks, or a call.
        let anchor: String
        /// How many caveats the anchor finds in its file.
        let count: Int

        /// How the caveat reads in a test's name.
        var testDescription: String { "\((path as NSString).lastPathComponent): \(anchor)" }

        /// A caveat in `path`, found by `anchor` `count` times.
        init(_ path: String, _ anchor: String, count: Int = 1) {
            self.path = path
            self.anchor = anchor
            self.count = count
        }
    }

    /// The 35 caveats, 31 the iPhone draws, 16 of them in a list's rows and 15 outside one, and 4 the Mac alone; and one
    /// line of the Mac's that explains.
    static let caveats: [Caveat] = [
        // The iPhone, in a list's rows.
        Caveat("FRUSExplorer/Browser/ClustersBrowseView.swift", #""browser.clusters.row.notIndexed""#),
        Caveat("FRUSExplorer/Browser/CorpusBrowseView.swift", #""browser.corpora.row.notIndexed""#),
        Caveat("FRUSExplorer/Browser/FrontMatterPersonsView.swift", #""browser.persons.empty.stillSearchable""#),
        Caveat("FRUSExplorer/Chronology/ChronologyView.swift", #""chronology.undated.note""#),
        Caveat("FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift", "RelatedDocumentsCounts.poolCut("),
        Caveat("FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift", "RelatedDocumentsCounts.offIndexMoreVolumes("),
        Caveat("FRUSExplorer/RelatedDocuments/AxisWeightRow.swift", #""related.weights.axis.unavailable""#),
        Caveat("FRUSExplorer/RelatedDocuments/AxisWeightRow.swift", "Text(caption)"),
        Caveat("FRUSExplorer/Research/ResearchView.swift", #""research.row.moreHighlights %lld""#),
        Caveat("FRUSExplorer/SourceExplorer/SourceExplorerView.swift", "SourceExplorerCopy.neighborsNotShown("),
        Caveat("FRUSExplorer/SourceExplorer/CollectionDetailView.swift", #""collection.detail.aliases.more.many""#),
        Caveat("FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift", #""archiveVisit.seeding.inherited""#),
        Caveat("FRUSExplorer/Search/SearchFilterView.swift", "if let source = corpus.sourceDescription, !source.isEmpty {"),
        Caveat("FRUSExplorer/Settings/VolumesStorageHubView.swift", #""settings.storage.compact.caveat""#),
        // The iPhone, outside a list: panels, cards and popovers.
        Caveat("FRUSExplorer/Analytics/AnalyticsView.swift", "Text(CorpusAnalyticsCopy.shareCaption(byDecade:"),
        Caveat("FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift", #""crossRefAnalytics.row.notDownloaded""#,
               count: 2),
        Caveat("FRUSExplorer/CrossReference/CrossReferenceGraphView.swift", #""graph.node.downloadQueued.detail""#),
        Caveat("FRUSExplorer/Search/QueryInspectorView.swift", "QueryInspectorCopy.denominator(indexedVolumeCount:"),
        Caveat("FRUSExplorer/Search/QueryInspectorView.swift", "ZeroResultCopy.denominator(for: scope,"),
        Caveat("FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift", #""semanticMap.nearest.fence""#),
        Caveat("FRUSExplorer/Search/FacetPanelView.swift", "FacetPanelCopy.undated(facets.undatedCount)"),
        Caveat("FRUSExplorer/Search/FacetPanelView.swift", "FacetPanelCopy.stoppedAt(bound)"),
        Caveat("FRUSExplorer/Search/FacetPanelView.swift", "FacetPanelCopy.pageRange(page)"),
        Caveat("FRUSExplorer/Search/FacetPanelView.swift", "FacetPanelCopy.subjectsCoverage(facets)"),
        Caveat("FRUSExplorer/Search/FacetPanelView.swift", "FacetPanelCopy.provenanceCoverage(coverage)"),
        Caveat("FRUSExplorer/Search/FacetPanelView.swift", #""facets.provenance.openProfile.detail.many""#),
        Caveat("FRUSExplorer/SeriesAnalytics/TopCollectionsCard.swift", "Text(TopCollectionsCopy.method)"),
        Caveat("FRUSExplorer/Analytics/GlossAlternatesLink.swift", #""archival.gloss.alsoNames.why""#),
        // The Mac alone.
        Caveat("FRUSExplorer/Chronology/ChronologyView.swift", "ChronologyMagnifierText.more("),
        Caveat("FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift", "SourceExplorerCopy.neighborsNotShown("),
        Caveat("FRUSExplorer/App/SearchSheet.swift", "if let caption = filterRowCaption {"),
        Caveat("FRUSExplorer/Settings/MacVolumesStorageHub.swift", #""settings.storage.compact.caveat""#),
        Caveat("FRUSExplorer/App/MacCorpusBrowserWindow.swift", #""corpus.volume.downloading.detail""#),
    ]

    /// The repository root.
    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// The captions' gray, as a line takes it, and as one in a row of Research does, which asks what the row is drawn on
    /// (``ResearchRowColor``, L217).
    private static let captionsGray = [".foregroundStyle(.secondary)", ".foregroundStyle(ResearchRowColor(caption: .secondary))"]

    @Test("#2260: the list names 33 caveats and the Mac's line")
    func namesThirtyFour() {
        #expect(Self.caveats.reduce(0) { $0 + $1.count } == 34)
    }

    @Test("#2260: each caveat is drawn in the captions' gray, not the palest (the owner's answer 681)",
          arguments: caveats)
    func drawsInTheCaptionsGray(_ caveat: Caveat) throws {
        let raw = try String(contentsOf: Self.repoRoot.appending(path: caveat.path), encoding: .utf8)
        let masked = String(decoding: MaskedSwift(raw).bytes, as: UTF8.self)
        let rawLines = raw.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let maskedLines = masked.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let anchors = rawLines.indices.filter { rawLines[$0].contains(caveat.anchor) }
        try #require(anchors.count == caveat.count, """
            \(caveat.path) holds \(caveat.anchor) \(anchors.count) times, where the list expects \(caveat.count): \
            move the anchor to the caveat's code as it reads now
            """)
        for anchor in anchors {
            let styled = (anchor..<min(anchor + 9, maskedLines.count)).first { maskedLines[$0].contains(".foregroundStyle(") }
            let line = try #require(styled, """
                \(caveat.path):\(anchor + 1): no .foregroundStyle( within eight lines of \(caveat.anchor)
                """)
            let style = ArchiveVisitMacToolbarFitTests.collapse(maskedLines[line])
            #expect(Self.captionsGray.contains { style.hasSuffix($0) }, """
                \(caveat.path):\(line + 1): the caveat at \(caveat.anchor) is drawn by \
                \(ArchiveVisitMacToolbarFitTests.collapse(rawLines[line])), where a caveat takes the captions' gray, \
                .foregroundStyle(.secondary) (the owner's answer 681)
                """)
        }
    }
}

// MARK: - ArchiveVisitMacEntryPointTests

/// Source gate for #1462: **on the Mac, Project Home's Plan a Visit and Review Changes' Open the plan
/// open the plan in the Archives Visits window, and iOS keeps its sheet.**
///
/// ## The defect it stops
/// Both entry points presented `NavigationStack { ArchiveVisitEditorView }` in a `.sheet` on every
/// platform. On the Mac the editor's controls are all toolbar items, which a macOS sheet does not
/// draw, and its body is a `List` with no size of its own, which a macOS sheet collapses: the Mac
/// by-eye check of 2026-09-25 saw a strip about 40 pt tall holding only Done.
///
/// ## What it pins
/// ``MacSheetToolbarPlacementAuditTests/windowHostedViews`` keeps the editor out of every Mac sheet,
/// and a Mac entry point that did nothing at all would pass it. So this suite pins the other half:
/// each entry point's control reaches its opener, the opener's Mac branch hands the plan to the
/// window and its iOS branch sets the sheet's state, the hand-off names the plan before it fronts the
/// window by the scene's id, and the window passes its own selection and the request itself to
/// ``ArchiveVisitWindowHandoff/take(request:selection:planIds:)`` — which
/// `ArchiveVisitWindowHandoffTests` drives, both writes included — on appear, when the request
/// changes, and when its plans do.
///
/// ## Where it can fail
/// These read source as each platform compiles it, with comments and string literals blanked, so
/// they give the same answer on every test destination. None can see the window come forward; that
/// is the owner's check on a Mac, from both entry points.
///
/// Version history:
///   1.0 — #1462: initial implementation
///   1.1 — #1462 review, round 1: the window's consumer must hand `take` the window's selection and
///         `appState.pendingArchiveVisitSelection` themselves. It used to be checked only for calling
///         the resolver, so deleting its write to the selection, or its clearing of the request,
///         passed every test
struct ArchiveVisitMacEntryPointTests {

    /// The platforms the files are read for.
    typealias Platform = SegmentedPickerAccessibilityAuditTests.Platform

    /// The app's source root.
    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The Mac window's root, which also declares the hand-off.
    static let managerPath = "TripPacket/MacArchiveVisitManagerView.swift"

    /// One entry point to a plan.
    struct EntryPoint: Sendable {
        /// The file, under the source root.
        let path: String
        /// The view that declares it.
        let type: String
        /// The localization key of the control's label, quotes included.
        let labelKey: String
        /// The member that opens the plan.
        let opener: String
        /// The state the iOS sheet is presented on.
        let sheetState: String
    }

    /// Project Home's Plan a Visit and Review Changes' Open the plan.
    static let entryPoints: [EntryPoint] = [
        EntryPoint(path: "ProjectContext/ProjectHomeView.swift", type: "ProjectHomeView",
                   labelKey: "\"project.home.planVisit\"", opener: "planVisit", sheetState: "editingPlan"),
        EntryPoint(path: "DocumentView/DocumentChangeReviewSheet.swift", type: "DocumentChangeReviewSheet",
                   labelKey: "\"document.review.other.openPlan %@\"", opener: "openPlan", sheetState: "planToOpen"),
    ]

    /// A type as one platform compiles it. File-private because it holds the file-private `MaskedSwift`.
    fileprivate struct TypeReading {
        /// The file's masked code as the platform compiles it.
        let code: MaskedSwift
        /// The file's unmasked UTF-8 bytes, for the literals the masked code blanks.
        let raw: [UInt8]
        /// The type's braces.
        let body: Range<Int>
        /// Its members with a body, by name.
        let members: [String: Range<Int>]

        /// Every call of `name` in `range`.
        func calls(_ name: String, in range: Range<Int>) -> [MaskedSwift.Call] {
            code.wordOffsets(name, in: range).compactMap { code.call(named: name, at: $0) }
        }

        /// The text of `range`, whitespace collapsed.
        func collapsed(_ range: Range<Int>) -> String {
            ArchiveVisitMacToolbarFitTests.collapse(code.text(range))
        }

        /// The unmasked source in `range`.
        func unmasked(_ range: Range<Int>) -> String {
            String(decoding: raw[range], as: UTF8.self)
        }
    }

    /// Reads the one declaration of `type` in `path` — its extension when `extension` is set — as
    /// `platform` compiles it.
    fileprivate static func read(_ path: String, type: String, extension isExtension: Bool = false,
                                 for platform: Platform) throws -> TypeReading {
        let raw = try String(contentsOf: sourceRoot.appendingPathComponent(path), encoding: .utf8)
        let code = MaskedSwift(raw).compiled(for: platform).code
        let declarations = code.typeDeclarations(file: 0).filter { $0.name == type && $0.isExtension == isExtension }
        try #require(declarations.count == 1,
                     "\(platform): found \(declarations.count) \(isExtension ? "extensions of" : "declarations of") \(type) in \(path)")
        let members = code.members(in: declarations[0].body)
        return TypeReading(code: code, raw: Array(raw.utf8), body: declarations[0].body,
                           members: Dictionary(members.map { ($0.name, $0.body) }, uniquingKeysWith: { first, _ in first }))
    }

    @Test("#1462: on the Mac, Plan a Visit and Open the plan hand the plan to the window; iOS presents the sheet")
    func eachEntryPointOpensThePlanWhereItsPlatformCan() throws {
        for entry in Self.entryPoints {
            for platform in [Platform.macOS, .iOS] {
                let reading = try Self.read(entry.path, type: entry.type, for: platform)
                // The control reaches the opener.
                let controls = reading.calls("Button", in: reading.body).filter { button in
                    button.labelledClosures.contains { $0.label == "label" && reading.unmasked($0.range).contains(entry.labelKey) }
                }
                try #require(controls.count == 1,
                             "\(platform): \(entry.type) has \(controls.count) Buttons labelled \(entry.labelKey), expected one")
                let action = try #require(controls[0].trailingClosure, "\(platform): the \(entry.labelKey) Button has no action closure")
                #expect(reading.code.memberReferences(in: action).contains(entry.opener),
                        "\(platform): the \(entry.labelKey) Button's action «\(reading.collapsed(action))» does not call \(entry.opener)")

                let opener = try #require(reading.members[entry.opener], "\(platform): \(entry.type) has no \(entry.opener)")
                let handoffs = reading.calls("openArchiveVisitWindow", in: opener)
                let setsSheet = reading.collapsed(opener).contains("\(entry.sheetState) = ")
                switch platform {
                case .macOS:
                    #expect(handoffs.count == 1, """
                        macOS: \(entry.type).\(entry.opener) makes \(handoffs.count) openArchiveVisitWindow calls. On the \
                        Mac the plan opens in the Archives Visits window, whose toolbar is the editor's only chrome \
                        and whose frame its only size; a sheet showed a strip holding only Done (#1462).
                        """)
                    #expect(reading.code.wordOffsets(entry.sheetState, in: reading.body).isEmpty, """
                        macOS compiles \(entry.type).\(entry.sheetState), the state the editor's sheet is presented \
                        on. Keep the state and its .sheet behind `#if os(iOS)`.
                        """)
                case .iOS:
                    #expect(handoffs.isEmpty, "iOS: \(entry.type).\(entry.opener) calls openArchiveVisitWindow, a Mac-only hand-off")
                    #expect(setsSheet, "iOS: \(entry.type).\(entry.opener) no longer sets \(entry.sheetState), so the editor's sheet never opens")
                }
            }
        }
    }

    @Test("#1462: the hand-off names the plan before it brings the Archives Visits window forward")
    func theHandoffNamesThePlanThenFrontsTheWindow() throws {
        let reading = try Self.read(Self.managerPath, type: "AppState", extension: true, for: .macOS)
        let handoff = try #require(reading.members["openArchiveVisitWindow"],
                                   "MacArchiveVisitManagerView.swift's AppState extension has no openArchiveVisitWindow")
        let statements = reading.collapsed((handoff.lowerBound + 1)..<(handoff.upperBound - 1))
        #expect(statements.hasPrefix("pendingArchiveVisitSelection = plan.id openWindow.fronting(id:"), """
            openArchiveVisitWindow must set the request and then front the window, in that order: a window \
            fronted first appears on whichever plan it was last on. It reads «\(statements)».
            """)
        let fronts = reading.calls("fronting", in: handoff)
        try #require(fronts.count == 1, "openArchiveVisitWindow makes \(fronts.count) fronting calls")
        let id = try #require(fronts[0].arguments.map(reading.unmasked))
        #expect(id.contains("\"frus.archiveVisits\""), "the hand-off fronts «\(id)», not the Archives Visits window")
    }

    @Test("#1462: the window takes the request on appear, when the request changes, and when its plans change")
    func theWindowTakesTheRequest() throws {
        let reading = try Self.read(Self.managerPath, type: "MacArchiveVisitManagerView", for: .macOS)
        let takers = reading.members.filter { reading.collapsed($0.value).contains("ArchiveVisitWindowHandoff.take(") }
        try #require(takers.count == 1, "\(takers.count) members of the window take the request, expected one: \(takers.keys.sorted())")
        let taker = try #require(takers.first)
        let consumer = taker.key
        // Both writes are `take`'s, which ArchiveVisitWindowHandoffTests drives, so the window must hand
        // it the state itself: a copy would leave the window where it was, or the request set — and a
        // request left set snaps the window back to its plan on the next change to the plan list.
        let takes = reading.calls("take", in: taker.value)
        try #require(takes.count == 1, "\(consumer) makes \(takes.count) take calls")
        let expected = [("request", "&appState.pendingArchiveVisitSelection"), ("selection", "&selectedId"),
                        ("planIds", "plans.map(\\.id)")]
        for (label, value) in expected {
            let argument = takes[0].arguments
                .flatMap { reading.code.topLevelArgument(label, in: $0) }
                .map(reading.collapsed)
            #expect(argument == value, """
                \(consumer) passes take's \(label): «\(argument ?? "nothing")», expected «\(value)». The window's \
                selection and the pending request must be the ones written.
                """)
        }
        let selectedPlan = try #require(reading.members["selectedPlan"],
                                        "MacArchiveVisitManagerView no longer declares selectedPlan — re-derive this test")
        #expect(reading.collapsed(selectedPlan).contains("$0.id == selectedId"),
                "the window no longer shows the plan `selectedId` names, so writing it shows nothing")
        let body = try #require(reading.members["body"], "MacArchiveVisitManagerView has no body")
        /// The modifier calls named `name` in the body whose closure calls the consumer.
        func consuming(_ name: String) -> [String] {
            reading.calls(name, in: body)
                .filter { call in call.trailingClosure.map { reading.code.memberReferences(in: $0).contains(consumer) } == true }
                .map { call in call.arguments.map(reading.collapsed) ?? "" }
        }
        #expect(consuming("onAppear").count == 1, "the window does not take a request pending when it opens (\(consumer) in .onAppear)")
        let changes = consuming("onChange")
        #expect(changes.contains { $0.contains("appState.pendingArchiveVisitSelection") },
                "the window does not take a request made while it is open: its .onChange calls to \(consumer) observe \(changes)")
        #expect(changes.contains { $0.contains("plans") }, """
            The window does not retry a request when its plans change, so a plan not listed yet when the \
            request arrived is never selected: its .onChange calls to \(consumer) observe \(changes)
            """)
    }
}

/// A type declaration — `struct`, `class`, `enum`, `actor`, or an `extension` — as one platform
/// compiles it, for ``MacSheetToolbarPlacementAuditTests``.
private struct SheetDeclaration {
    /// A byte range in one file.
    struct Span: Hashable {
        /// The file's index in the scan.
        let file: Int
        /// The range, braces included.
        let range: Range<Int>
    }

    /// The file's index in the scan.
    let file: Int
    /// The declared name, the last component of a dotted extension name.
    let name: String
    /// Whether this is an `extension` rather than the type's own declaration.
    let isExtension: Bool
    /// The declaration's braces.
    let body: Range<Int>
    /// Whether the header names `View` (`: View`, `: View, Equatable`, `<Content: View>: View`).
    let conformsToView: Bool
}

/// The offset each line of a file starts at, so a line number is a binary search rather than a
/// count of every byte before it (``MaskedSwift/line(at:)``, which this audit would call hundreds
/// of times over files of 100 KB and more).
private struct LineIndex {
    /// The offset of each line's first byte, the first line's included.
    let starts: [Int]

    /// Indexes `bytes`, whose newlines are the source's own (masking keeps them).
    init(_ bytes: [UInt8]) {
        var starts = [0]
        var index = 0
        while index < bytes.count {
            if bytes[index] == ASCII.newline { starts.append(index + 1) }
            index += 1
        }
        self.starts = starts
    }

    /// The 1-based line holding `offset`: how many lines start at or before it.
    func line(at offset: Int) -> Int {
        var low = 0
        var high = starts.count
        while low < high {
            let middle = (low + high) / 2
            if starts[middle] <= offset { low = middle + 1 } else { high = middle }
        }
        return low
    }
}

// MARK: - MaskedSwift: sheet reading

extension MaskedSwift {

    /// Whether `byte` is an ASCII capital, the first letter of a type name.
    static func isUppercase(_ byte: UInt8) -> Bool {
        byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z")
    }

    /// The identifier that starts at `offset`, when a whole identifier does.
    private func identifier(at offset: Int, before end: Int) -> Range<Int>? {
        guard offset < end, Self.isIdentifier(bytes[offset]),
              offset == 0 || !Self.isIdentifier(bytes[offset - 1]) else { return nil }
        var close = offset
        while close < end, Self.isIdentifier(bytes[close]) { close += 1 }
        return offset..<close
    }

    /// Whether the identifier `word` spells `spelling`, compared byte by byte.
    private func spells(_ spelling: [UInt8], _ word: Range<Int>) -> Bool {
        guard word.count == spelling.count else { return false }
        var index = 0
        while index < spelling.count {
            if bytes[word.lowerBound + index] != spelling[index] { return false }
            index += 1
        }
        return true
    }

    /// The whole identifiers in `range` (the whole file when `nil`), read with plain index loops.
    ///
    /// ``occurrences(of:in:)`` gives the same offsets for one word, but its generic range
    /// iteration dominated a Debug run of this audit, which reads every file in the tree as macOS
    /// compiles it and walks its words several times over: for type declarations, `.sheet(` calls,
    /// member references, constructed views and toolbar items.
    private func words(in range: Range<Int>? = nil) -> [Range<Int>] {
        let bounds = range ?? 0..<bytes.count
        var found: [Range<Int>] = []
        var index = bounds.lowerBound
        while index < bounds.upperBound {
            guard Self.isIdentifier(bytes[index]) else { index += 1; continue }
            var end = index + 1
            while end < bytes.count, Self.isIdentifier(bytes[end]) { end += 1 }
            // A word that starts before the range, or runs past it, is not a whole word in it.
            if index == 0 || !Self.isIdentifier(bytes[index - 1]), end <= bounds.upperBound {
                found.append(index..<end)
            }
            index = end
        }
        return found
    }

    /// Offsets of `word` as a whole identifier in `range` (the whole file when `nil`).
    func wordOffsets(_ word: String, in range: Range<Int>? = nil) -> [Int] {
        let spelling = Array(word.utf8)
        return words(in: range).filter { spells(spelling, $0) }.map(\.lowerBound)
    }

    /// Every type declaration in the file, nested ones included.
    func typeDeclarations(file: Int) -> [SheetDeclaration] {
        let keywords = ["struct", "class", "enum", "actor", "extension"].map { Array($0.utf8) }
        let extensionKeyword = Array("extension".utf8)
        var found: [SheetDeclaration] = []
        for word in words() {
            guard let keyword = keywords.first(where: { spells($0, word) }) else { continue }
            let nameStart = skipBlanks(from: word.upperBound)
            var nameEnd = nameStart
            while nameEnd < bytes.count, Self.isIdentifier(bytes[nameEnd]) || bytes[nameEnd] == ASCII.dot {
                nameEnd += 1
            }
            let qualified = text(nameStart..<nameEnd)
            let name = qualified.split(separator: ".").last.map(String.init) ?? qualified
            // `class func` and `class var` declare members, not types.
            guard let first = name.utf8.first, Self.isUppercase(first) else { continue }
            var open = nameEnd
            while open < bytes.count, bytes[open] != ASCII.openBrace { open += 1 }
            guard open < bytes.count, let close = closing(open) else { continue }
            let header = text(nameEnd..<open)
                .split(whereSeparator: { !($0.isLetter || $0.isNumber || $0 == "_") })
            found.append(SheetDeclaration(file: file, name: name, isExtension: keyword == extensionKeyword,
                                          body: open..<close, conformsToView: header.contains("View")))
        }
        return found
    }

    /// The members declared directly inside a type's braces `body` that have a body of their own —
    /// computed properties and functions — by name, with that body's braces.
    func members(in body: Range<Int>) -> [(name: String, body: Range<Int>)] {
        var found: [(name: String, body: Range<Int>)] = []
        let end = body.upperBound - 1
        var index = body.lowerBound + 1
        var depth = 0
        while index < end {
            if bytes[index] == ASCII.openBrace { depth += 1; index += 1; continue }
            if bytes[index] == ASCII.closeBrace { depth -= 1; index += 1; continue }
            guard depth == 0, let keyword = identifier(at: index, before: end) else { index += 1; continue }
            let word = text(keyword)
            guard word == "var" || word == "func",
                  let nameRange = identifier(at: skipBlanks(from: keyword.upperBound), before: end) else {
                index = keyword.upperBound
                continue
            }
            var scan = nameRange.upperBound
            if word == "func" {
                guard let open = bytes[scan..<end].firstIndex(of: ASCII.openParen), let close = closing(open) else {
                    index = nameRange.upperBound
                    continue
                }
                scan = close
            }
            // The body opens before the declaration ends: `=` begins a stored property's initialiser,
            // and a line break outside brackets ends a property's declaration.
            var bracketDepth = 0
            var bodyOpen: Int?
            while scan < end {
                let current = bytes[scan]
                if current == ASCII.openBrace, bracketDepth == 0 { bodyOpen = scan; break }
                if current == ASCII.openParen || current == UInt8(ascii: "[") || current == UInt8(ascii: "<") {
                    bracketDepth += 1
                } else if current == ASCII.closeParen || current == UInt8(ascii: "]") || current == UInt8(ascii: ">") {
                    bracketDepth = max(0, bracketDepth - 1)
                } else if bracketDepth == 0, current == UInt8(ascii: "=") {
                    break
                } else if word == "var", bracketDepth == 0, current == ASCII.newline {
                    break
                }
                scan += 1
            }
            guard let open = bodyOpen, let close = closing(open) else {
                index = nameRange.upperBound
                continue
            }
            found.append((text(nameRange), open..<close))
            index = close
        }
        return found
    }

    /// The identifiers in `range` that can name a member of the enclosing type: lower-case, and
    /// bare or after `self.` (`x.name` names a member of `x`).
    func memberReferences(in range: Range<Int>) -> Set<String> {
        var names = Set<String>()
        for word in words(in: range) where !Self.isUppercase(bytes[word.lowerBound]) {
            let start = word.lowerBound
            let dotted = start > 0 && bytes[start - 1] == ASCII.dot
            let afterSelf = dotted && start >= 5 && text(start - 5..<start - 1) == "self"
                && (start == 5 || !Self.isIdentifier(bytes[start - 6]))
            if !dotted || afterSelf { names.insert(text(word)) }
        }
        return names
    }

    /// Whether the identifier `word` is called: followed by `(`, or by a `{` after blanks.
    private func isCalled(_ word: Range<Int>) -> Bool {
        guard word.upperBound < bytes.count else { return false }
        if bytes[word.upperBound] == ASCII.openParen { return true }
        let brace = skipBlanks(from: word.upperBound)
        return brace < bytes.count && bytes[brace] == ASCII.openBrace
    }

    /// The view types among `viewTypes` that `range` constructs — `Name(`, `Name {`, `Name<`, or
    /// `Name.init(` — in the order first constructed. A name after a `.` is a member, not a type.
    func constructedTypes(in range: Range<Int>, among viewTypes: Set<String>) -> [String] {
        var names: [String] = []
        for word in words(in: range) where Self.isUppercase(bytes[word.lowerBound]) {
            let name = text(word)
            guard viewTypes.contains(name), word.lowerBound == 0 || bytes[word.lowerBound - 1] != ASCII.dot,
                  !names.contains(name) else { continue }
            let generic = word.upperBound < bytes.count && bytes[word.upperBound] == UInt8(ascii: "<")
            let initializer = text(word.upperBound..<min(word.upperBound + 6, bytes.count)) == ".init("
            if isCalled(word) || generic || initializer { names.append(name) }
        }
        return names
    }

    /// Every call in `range` to a capitalized callee — `ShareLink(`, `Button {` — by callee name.
    func capitalizedCalls(in range: Range<Int>) -> [String] {
        words(in: range)
            .filter { Self.isUppercase(bytes[$0.lowerBound]) && ($0.lowerBound == 0 || bytes[$0.lowerBound - 1] != ASCII.dot) }
            .filter(isCalled)
            .map(text)
    }

    /// For each `Button` in `range` whose modifier chain carries `.keyboardShortcut(.defaultAction)`,
    /// the member names its action reads: the trailing closure, or the `action:` argument.
    func defaultActionButtons(in range: Range<Int>) -> [Set<String>] {
        wordOffsets("Button", in: range).compactMap { offset -> Set<String>? in
            guard let button = call(named: "Button", at: offset),
                  modifierChain(after: button.end).contains(where: { modifier in
                      modifier.name == "keyboardShortcut"
                          && modifier.arguments.map { text($0).contains(".defaultAction") } == true
                  }) else { return nil }
            let action = button.arguments.flatMap { topLevelArgument("action", in: $0) } ?? button.trailingClosure
            return action.map { memberReferences(in: $0) } ?? []
        }
    }

    /// The value of the argument labelled `label` at the top level of `arguments` (parentheses
    /// included), or `nil` when the call does not pass it.
    func topLevelArgument(_ label: String, in arguments: Range<Int>) -> Range<Int>? {
        var depth = 0
        var segmentStart = arguments.lowerBound + 1
        var segments: [Range<Int>] = []
        for index in (arguments.lowerBound + 1)..<(arguments.upperBound - 1) {
            let byte = bytes[index]
            if byte == ASCII.openParen || byte == ASCII.openBrace || byte == UInt8(ascii: "[") {
                depth += 1
            } else if byte == ASCII.closeParen || byte == ASCII.closeBrace || byte == UInt8(ascii: "]") {
                depth -= 1
            } else if byte == UInt8(ascii: ","), depth == 0 {
                segments.append(segmentStart..<index)
                segmentStart = index + 1
            }
        }
        segments.append(segmentStart..<(arguments.upperBound - 1))
        for segment in segments {
            guard let word = identifier(at: skipBlanks(from: segment.lowerBound), before: segment.upperBound),
                  text(word) == label else { continue }
            let colon = skipBlanks(from: word.upperBound)
            guard colon < segment.upperBound, bytes[colon] == ASCII.colon else { continue }
            return (colon + 1)..<segment.upperBound
        }
        return nil
    }

    /// Every `ToolbarItem(` / `ToolbarItemGroup(` call in `range`, in source order, with the
    /// `placement:` it passes; `lines` is this file's line index.
    func toolbarItems(in range: Range<Int>, path: String,
                      lines: LineIndex) -> [MacSheetToolbarPlacementAuditTests.ToolbarItemSite] {
        ["ToolbarItem", "ToolbarItemGroup"]
            .flatMap { name in
                wordOffsets(name, in: range).compactMap { offset -> (Int, MacSheetToolbarPlacementAuditTests.ToolbarItemSite)? in
                    guard let item = call(named: name, at: offset),
                          item.arguments != nil || item.trailingClosure != nil else { return nil }
                    let placement = item.arguments
                        .flatMap { topLevelArgument("placement", in: $0) }
                        .map { text($0).trimmingCharacters(in: .whitespacesAndNewlines) }
                    return (offset, .init(path: path, line: lines.line(at: offset), call: name, placement: placement,
                                          reads: item.trailingClosure.map { memberReferences(in: $0) } ?? []))
                }
            }
            .sorted { $0.0 < $1.0 }
            .map(\.1)
    }
}

// MARK: - Compilation branches

/// How one platform compiles each line of a Swift file whose comments and string literals are
/// already blanked: whether it takes the line, which `#if` branches enclose it, and the blocks the
/// file's directives open.
///
/// `MaskedSwift.compiled(for:)` is built on this walk — the segmented-picker, Mac sheet and toolbar
/// fit audits read a file through it — and the Mac tap-copy scan
/// (`CodingStandardsAuditTests.macTextNeverSaysTap`) reads it line by line. One walk, so the two
/// readings cannot disagree about what a platform compiles.
///
/// `os(…)`, `canImport(UIKit)`, `canImport(AppKit)`, `targetEnvironment(macCatalyst)`, `true`,
/// `false`, `!`, `&&`, `||` and parentheses are decided. Anything else, such as `DEBUG` or
/// `canImport(Accessibility)`, can ship either way, so a branch behind it is kept and its lines read
/// `nil`. `CodingStandardsAuditTests.compilationBranchRules` pins each gate kind, one fixture each.
///
/// Version history:
///   1.0 — 2026-09-25: #1380 — lifted out of `MaskedSwift.compiled(for:)`, which now blanks what
///         this walk decides, and extended to report each line's enclosing branches and the file's
///         blocks, so the Mac tap-copy scan could read a line's gate without a second evaluator
struct CompilationBranches {

    /// A platform the app targets compile `FRUSExplorer/` for.
    typealias Platform = SegmentedPickerAccessibilityAuditTests.Platform

    /// One `#if` / `#elseif` / `#else` branch enclosing a line.
    struct Branch: Equatable, Sendable {
        /// The directive that opens it: `if`, `elseif` or `else`.
        let keyword: String
        /// Its own condition as written, trimmed; empty for `#else`.
        let condition: String
        /// The conditions of the block's earlier branches, in order — for an `#else`, the ones it
        /// negates.
        let earlier: [String]
    }

    /// One `#if` … `#endif` block.
    struct Block: Equatable, Sendable {
        /// The 1-based line of its `#if`.
        let opens: Int
        /// The 1-based line of its `#endif`, or `nil` when the file ends first.
        var closes: Int?
        /// How many branches enclose its `#if`: zero for a top-level block.
        let depth: Int
    }

    /// One source line as the platform compiles it.
    struct Line: Equatable, Sendable {
        /// `true` when the platform compiles the line, `false` when it does not, and `nil` when an
        /// enclosing condition cannot be decided and either build can ship it.
        let compiled: Bool?
        /// Whether the line is a `#if` / `#elseif` / `#else` / `#endif` directive.
        let isDirective: Bool
        /// The branches enclosing the line, outermost first. A directive line is enclosed by the
        /// branches around its block, not by its own.
        let branches: [Branch]
    }

    /// The platform the lines were decided for.
    let platform: Platform
    /// Every line, in order: `lines[n - 1]` is line `n`.
    let lines: [Line]
    /// Each line's byte range in the source, newline excluded, indexed like `lines`.
    let lineRanges: [Range<Int>]
    /// Every block, in the order they open.
    let blocks: [Block]
    /// The byte offsets of the directive lines of every block with a branch the platform cannot
    /// decide, when the code around that block is not already excluded.
    let undecidedDirectives: [Int]
    /// The top-level block that holds every line of code in the file but its imports, when there
    /// is one — `SupportingViews.swift`'s `#if os(macOS)` … `#endif`.
    let fileWideBlock: Block?

    /// Decides every line of `masked`, a Swift file with its comments and string literals blanked,
    /// for `platform`.
    init(masked bytes: [UInt8], platform: Platform) {
        /// One open block, as the walk reads it.
        struct Frame {
            /// Whether the code around the block is compiled.
            let outer: Bool?
            /// Whether every earlier branch's condition was false.
            var noneTaken: Bool?
            /// Whether the current branch is taken, before `outer` is applied.
            var taken: Bool?
            /// The current branch.
            var branch: Branch
            /// The offsets of the block's directive lines so far.
            var directives: [Int]
            /// Whether any of its branches was undecidable.
            var undecided: Bool
            /// The block's index in `blocks`.
            let block: Int
        }
        var stack: [Frame] = []
        var lines: [Line] = []
        var lineRanges: [Range<Int>] = []
        var blocks: [Block] = []
        var undecided: [Int] = []
        func close(_ frame: Frame) {
            if frame.undecided, frame.outer != false { undecided += frame.directives }
        }
        var lineStart = 0
        while lineStart < bytes.count {
            var lineEnd = lineStart
            while lineEnd < bytes.count, bytes[lineEnd] != ASCII.newline { lineEnd += 1 }
            lineRanges.append(lineStart..<lineEnd)
            let number = lineRanges.count
            let enclosing = stack.last.map { Self.and($0.outer, $0.taken) } ?? true
            var first = lineStart
            while first < lineEnd, bytes[first] == ASCII.space || bytes[first] == ASCII.tab { first += 1 }
            var keywordEnd = min(first + 1, lineEnd)
            while keywordEnd < lineEnd, MaskedSwift.isIdentifier(bytes[keywordEnd]) { keywordEnd += 1 }
            let keyword = first < lineEnd && bytes[first] == ASCII.pound
                ? String(decoding: bytes[(first + 1)..<keywordEnd], as: UTF8.self) : ""
            let conditionBytes = Array(bytes[keywordEnd..<lineEnd])
            let condition = String(decoding: conditionBytes, as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            switch keyword {
            case "if":
                let value = Self.evaluate(conditionBytes, for: platform)
                lines.append(Line(compiled: enclosing, isDirective: true, branches: stack.map(\.branch)))
                blocks.append(Block(opens: number, closes: nil, depth: stack.count))
                stack.append(Frame(outer: enclosing, noneTaken: Self.not(value), taken: value,
                                   branch: Branch(keyword: keyword, condition: condition, earlier: []),
                                   directives: [first], undecided: value == nil, block: blocks.count - 1))
            case "elseif", "else":
                guard var frame = stack.popLast() else {
                    lines.append(Line(compiled: enclosing, isDirective: true, branches: []))
                    break
                }
                lines.append(Line(compiled: frame.outer, isDirective: true, branches: stack.map(\.branch)))
                let value = keyword == "else" ? true : Self.evaluate(conditionBytes, for: platform)
                frame.taken = Self.and(frame.noneTaken, value)
                frame.noneTaken = Self.and(frame.noneTaken, Self.not(value))
                frame.branch = Branch(keyword: keyword, condition: keyword == "else" ? "" : condition,
                                      earlier: frame.branch.earlier + [frame.branch.condition])
                frame.directives.append(first)
                frame.undecided = frame.undecided || frame.taken == nil
                stack.append(frame)
            case "endif":
                guard var frame = stack.popLast() else {
                    lines.append(Line(compiled: enclosing, isDirective: true, branches: []))
                    break
                }
                lines.append(Line(compiled: frame.outer, isDirective: true, branches: stack.map(\.branch)))
                frame.directives.append(first)
                blocks[frame.block].closes = number
                close(frame)
            default:
                lines.append(Line(compiled: enclosing, isDirective: false, branches: stack.map(\.branch)))
            }
            lineStart = lineEnd + 1
        }
        stack.forEach(close)
        self.platform = platform
        self.lines = lines
        self.lineRanges = lineRanges
        self.blocks = blocks
        self.undecidedDirectives = undecided.sorted()
        self.fileWideBlock = blocks.first { block in
            guard block.depth == 0, let closes = block.closes else { return false }
            return lineRanges.indices.allSatisfy { index in
                let number = index + 1
                if number >= block.opens && number <= closes { return true }
                return Self.isBlankOrImport(bytes[lineRanges[index]])
            }
        }
    }

    /// The line numbered `number`, or `nil` past the end.
    func line(_ number: Int) -> Line? {
        number >= 1 && number <= lines.count ? lines[number - 1] : nil
    }

    /// Whether a masked line holds nothing but whitespace, or an `import` (with any attributes).
    static func isBlankOrImport(_ line: ArraySlice<UInt8>) -> Bool {
        let text = String(decoding: line, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return true }
        let words = text.split(separator: " ")
        guard let first = words.firstIndex(where: { !$0.hasPrefix("@") }) else { return false }
        return words[first] == "import"
    }

    // MARK: Conditions

    /// Decides a `#if` / `#elseif` condition for `platform`: `nil` when it cannot.
    static func evaluate(_ text: [UInt8], for platform: Platform) -> Bool? {
        var parser = Condition(text: text, platform: platform)
        return parser.parse()
    }

    /// `a && b`: false when either is false, true when both are true, otherwise undecided.
    static func and(_ lhs: Bool?, _ rhs: Bool?) -> Bool? {
        if lhs == false || rhs == false { return false }
        return lhs == true && rhs == true ? true : nil
    }

    /// `a || b`: true when either is true, false when both are false, otherwise undecided.
    static func or(_ lhs: Bool?, _ rhs: Bool?) -> Bool? {
        if lhs == true || rhs == true { return true }
        return lhs == false && rhs == false ? false : nil
    }

    /// `!a`, undecided when `a` is.
    static func not(_ value: Bool?) -> Bool? { value.map { !$0 } }

    /// A `#if` condition evaluator over three values: `true`, `false`, and `nil` for undecidable.
    private struct Condition {
        /// The condition's bytes.
        let text: [UInt8]
        /// The platform deciding `os(…)` and `canImport(…)`.
        let platform: Platform
        /// The read position.
        var index = 0
        /// Set when the text is not a condition this grammar reads; the result is then `nil`.
        var failed = false

        /// Starts an evaluator over `text`.
        init(text: [UInt8], platform: Platform) {
            self.text = text
            self.platform = platform
        }

        /// The whole condition's value.
        mutating func parse() -> Bool? {
            let value = disjunction()
            skipSpaces()
            return failed || index < text.count ? nil : value
        }

        /// Steps over spaces and tabs.
        mutating func skipSpaces() {
            while index < text.count, text[index] == ASCII.space || text[index] == ASCII.tab { index += 1 }
        }

        /// Consumes `token` when it is next.
        mutating func consume(_ token: String) -> Bool {
            skipSpaces()
            let bytes = Array(token.utf8)
            guard index + bytes.count <= text.count, Array(text[index..<index + bytes.count]) == bytes else {
                return false
            }
            index += bytes.count
            return true
        }

        /// `a || b || …`.
        mutating func disjunction() -> Bool? {
            var value = conjunction()
            while consume("||") { value = CompilationBranches.or(value, conjunction()) }
            return value
        }

        /// `a && b && …`.
        mutating func conjunction() -> Bool? {
            var value = unary()
            while consume("&&") { value = CompilationBranches.and(value, unary()) }
            return value
        }

        /// `!a`, or a primary.
        mutating func unary() -> Bool? {
            consume("!") ? CompilationBranches.not(unary()) : primary()
        }

        /// `( … )`, `name`, or `name(argument)`.
        mutating func primary() -> Bool? {
            if consume("(") {
                let value = disjunction()
                if !consume(")") { failed = true }
                return value
            }
            skipSpaces()
            let nameStart = index
            while index < text.count, MaskedSwift.isIdentifier(text[index]) { index += 1 }
            guard index > nameStart else { failed = true; return nil }
            let name = String(decoding: text[nameStart..<index], as: UTF8.self)
            guard index < text.count, text[index] == ASCII.openParen else {
                switch name {
                case "true": return true
                case "false": return false
                default: return nil
                }
            }
            let argumentStart = index + 1
            while index < text.count, text[index] != ASCII.closeParen { index += 1 }
            guard index < text.count else { failed = true; return nil }
            let argument = String(decoding: text[argumentStart..<index], as: UTF8.self)
                .trimmingCharacters(in: .whitespaces)
            index += 1
            switch (name, argument) {
            case ("os", "iOS"): return platform == .iOS
            case ("os", "macOS"): return platform == .macOS
            case ("os", _): return false
            case ("canImport", "UIKit"): return platform == .iOS
            case ("canImport", "AppKit"): return platform == .macOS
            case ("targetEnvironment", "macCatalyst"): return false
            default: return nil
            }
        }
    }
}

// MARK: - UnconstructedViewAuditTests

/// Source-tree gate for #1484: **every `View` the app declares is named by code somewhere besides
/// its own declaration.**
///
/// ## The defect it stops
/// `PromptsListView` was a complete Settings screen that nothing constructed: the iOS and Mac
/// prompt managers had replaced it, and the file stayed, compiling, with an empty state telling a
/// reader to "Tap +" on a screen no reader could reach. `GlobalContextView` was the same shape
/// for longer, and carried a filter defect two other doc comments had to warn about. A view that
/// nothing names costs more than its lines: it is swept by every copy scan, quoted by every doc
/// comment that says "as X does", and repaired by lanes that cannot tell it is dead (#1358 fixed
/// `GlobalContextView`'s document count). Both were found by reading. This finds the next one.
///
/// ## The rule
/// Every Swift file under `FRUSExplorer/` is read with comments and string literals blanked and
/// with EVERY `#if` branch kept, since a view the Mac alone constructs is still constructed. A
/// type whose header names `View` must then be named by at least one identifier that is not its
/// own `struct` (or `class` / `enum` / `actor`) declaration and not an `extension` of it.
///
/// ## What it cannot see
/// - A view named only inside its own body or extension — a recursive row, a `Self`-less static.
/// - A view constructed only by code that is itself dead: `SubseriesListView` was constructed by
///   `BrowserView.splitLayout`, which nothing called, and this scan passed it.
/// - Two types of one name (`private struct Row` in two files): a use of either counts for both.
/// - A view named only inside a string interpolation, which is blanked with its string.
/// So a pass says nothing is unnamed, not that nothing is dead.
///
/// ## Known and not yet deleted
/// ``knownUnnamed`` lists the views this scan found that lane HYG did not delete, because the
/// lane's text named the views it was to delete. It is not permission. The list is exact: a
/// listed view that is deleted, or named again, fails the suite until the list says so.
///
/// Version history:
///   1.0 — #1484 (lane HYG, 2026-10-01): initial implementation
struct UnconstructedViewAuditTests {

    /// A source file handed to the scan.
    typealias SourceFile = MacSheetToolbarPlacementAuditTests.SourceFile

    private static let sourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The views no code names, each with the file that declares it and what it is.
    ///
    /// Both were found by this scan on 2026-10-01 and are reported in lane HYG's return as dead
    /// code to delete; neither is in the lane's text, and each brings strings of its own
    /// (`search.filter.chip.clear.*`, `document.crossProject.*`) that a deletion has to follow
    /// into the copy scans.
    static let knownUnnamed: [String: String] = [
        "FilterChip": "App/SearchSheet.swift — a filter chip with a clear button that the Mac "
            + "Search window's chips no longer use",
        "CrossProjectNoteIndicator": "DocumentView/DocumentView.swift — the disclosure for notes "
            + "filed under other projects, and the only user of `CrossProjectNoteRow` beside it",
    ]

    /// What the scan read.
    struct Census: Sendable {
        /// How many files were read.
        let filesRead: Int
        /// Every type whose header names `View`, by name, with the path of each file declaring it.
        let declared: [String: [String]]
        /// The declared names no identifier names outside the type's own declarations.
        let unnamed: [String]
    }

    /// Reads `files` together.
    static func census(of files: [SourceFile]) -> Census {
        var declared: [String: [String]] = [:]
        var mentions: [String: Int] = [:]
        var ownMentions: [String: Int] = [:]
        for (index, file) in files.enumerated() {
            let code = MaskedSwift(file.source)
            for declaration in code.typeDeclarations(file: index) {
                // The name after `struct` or `extension` is the type naming itself.
                ownMentions[declaration.name, default: 0] += 1
                if declaration.conformsToView, !declaration.isExtension {
                    declared[declaration.name, default: []].append(file.path)
                }
            }
            for (word, count) in code.capitalizedWordCounts() {
                mentions[word, default: 0] += count
            }
        }
        let unnamed = declared.keys
            .filter { mentions[$0, default: 0] <= ownMentions[$0, default: 0] }
            .sorted()
        return Census(filesRead: files.count, declared: declared, unnamed: unnamed)
    }

    /// Why `census` and `known` disagree, one line per view; empty when they agree.
    static func violations(in census: Census, known: [String: String]) -> [String] {
        var out: [String] = []
        for name in census.unnamed where known[name] == nil {
            out.append("\(name) (\((census.declared[name] ?? []).joined(separator: ", "))): no code names it "
                       + "outside its own declaration — construct it, or delete it with its strings")
        }
        for name in known.keys.sorted() where !census.unnamed.contains(name) {
            out.append(census.declared[name] == nil
                       ? "\(name): listed in knownUnnamed, and the tree no longer declares it — drop the entry"
                       : "\(name): listed in knownUnnamed, and code names it now — drop the entry")
        }
        return out
    }

    @Test("UnconstructedView: every View the app declares is named by code besides its own declaration")
    func everyDeclaredViewIsNamed() throws {
        let files = try FileManager.default
            .subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
            .map { SourceFile(path: $0, source: try String(contentsOf: Self.sourceRoot.appendingPathComponent($0),
                                                           encoding: .utf8)) }
        let census = Self.census(of: files)
        // Anti-vacuity, in the test it guards: a scan that reads nothing finds nothing unnamed.
        // Measured 2026-10-01 with lane HYG's deletions in: 480 files, 394 types whose header names
        // View (401 in 483 files before them). The floors are loose so they catch a scanner that
        // stops matching, not a tree that loses a few.
        print("[UnconstructedView] \(census.filesRead) files, \(census.declared.count) types naming View, "
              + "unnamed: \(census.unnamed)")
        #expect(census.filesRead > 400, "Read only \(census.filesRead) Swift files under \(Self.sourceRoot.path)")
        #expect(census.declared.count > 300, "Found only \(census.declared.count) types whose header names View")
        #expect(census.declared["TripPacketSheet"] == ["TripPacket/TripPacketSheet.swift"],
                "TripPacketSheet is not among the views the scan declared, so the scan is not reading headers")

        let violations = Self.violations(in: census, known: Self.knownUnnamed)
        #expect(violations.isEmpty, Comment(rawValue: """
            A view nothing constructs is a screen no reader can reach, kept compiling and swept by \
            every copy scan (#1484: PromptsListView, GlobalContextView):

            \(violations.joined(separator: "\n"))
            """))
    }

    // MARK: Fixtures (one per rule the scan applies)

    /// A fixture: files, and the views the scan must report unnamed.
    struct Fixture: Sendable, CustomTestStringConvertible {
        let name: String
        let files: [String]
        let unnamed: [String]
        var testDescription: String { name }
    }

    static let fixtures: [Fixture] = [
        Fixture(name: "a view constructed in another file is named",
                files: ["struct Screen: View { var body: some View { Text(verbatim: \"x\") } }",
                        "struct Host: View { var body: some View { Screen() } }\nlet host = Host()"],
                unnamed: []),
        Fixture(name: "a view nothing constructs is reported",
                files: ["struct Screen: View { var body: some View { EmptyView() } }",
                        "struct Host: View { var body: some View { EmptyView() } }\nlet host = Host()"],
                unnamed: ["Screen"]),
        Fixture(name: "a comment or a string naming a view is not code naming it",
                files: ["""
                    struct Screen: View { var body: some View { EmptyView() } }
                    // Screen() is what Settings used to push.
                    /* Screen */
                    let path = "Views/Screen.swift"
                    let note = \"\"\"
                        Screen()
                        \"\"\"
                    """],
                unnamed: ["Screen"]),
        Fixture(name: "a view's own extension does not name it",
                files: ["struct Screen: View { var body: some View { EmptyView() } }",
                        "extension Screen { static let title = 1 }"],
                unnamed: ["Screen"]),
        Fixture(name: "a type that is not a View is not this scan's to report",
                files: ["struct Model { let id: Int }\nfinal class Store: NSObject {}\nenum Kind { case a }"],
                unnamed: []),
        Fixture(name: "a generic view built with a trailing closure is named",
                files: ["struct Box<Content: View>: View { let content: Content; var body: some View { content } }",
                        "struct Host: View { var body: some View { Box { EmptyView() } } }\nlet host = Host()"],
                unnamed: []),
        Fixture(name: "a view only one platform constructs is named",
                files: ["struct MacPane: View { var body: some View { EmptyView() } }",
                        "struct Host: View {\n    var body: some View {\n        #if os(macOS)\n        MacPane()\n"
                            + "        #else\n        EmptyView()\n        #endif\n    }\n}\nlet host = Host()"],
                unnamed: []),
        Fixture(name: "a view named as a type, not constructed, is still named",
                files: ["struct Screen: View { var body: some View { EmptyView() } }",
                        "let kind: any View.Type = Screen.self"],
                unnamed: []),
    ]

    @Test("UnconstructedView: the scan reports exactly the unnamed views", arguments: fixtures)
    func scanReportsTheUnnamed(_ fixture: Fixture) {
        let files = fixture.files.enumerated().map { SourceFile(path: "File\($0.offset).swift", source: $0.element) }
        #expect(Self.census(of: files).unnamed == fixture.unnamed)
    }

    @Test("UnconstructedView: knownUnnamed is exact — a listed view that is named or gone fails")
    func knownListIsExact() {
        let dead = SourceFile(path: "Dead.swift", source: "struct Dead: View { var body: some View { EmptyView() } }")
        let used = SourceFile(path: "Used.swift",
                              source: "struct Used: View { var body: some View { EmptyView() } }\nlet used = Used()")
        let census = Self.census(of: [dead, used])
        #expect(Self.violations(in: census, known: ["Dead": "kept"]).isEmpty)
        #expect(Self.violations(in: census, known: [:]).map { String($0.prefix(18)) } == ["Dead (Dead.swift):"])
        #expect(Self.violations(in: census, known: ["Dead": "kept", "Used": "kept"])
                == ["Used: listed in knownUnnamed, and code names it now — drop the entry"])
        #expect(Self.violations(in: census, known: ["Dead": "kept", "Gone": "kept"])
                == ["Gone: listed in knownUnnamed, and the tree no longer declares it — drop the entry"])
    }
}

extension MaskedSwift {
    /// How many times each capitalized identifier occurs in the file — every type name it spells.
    func capitalizedWordCounts() -> [String: Int] {
        var counts: [String: Int] = [:]
        for word in words() where Self.isUppercase(bytes[word.lowerBound]) {
            counts[text(word), default: 0] += 1
        }
        return counts
    }
}

// MARK: - SecondButtonInARowSourceTests

/// A row that holds a second button gives each a style of its own.
///
/// On iPhone and iPad, a button in a list's row with no style of its own answers a touch anywhere on the row (found by row L173), so
/// the reader who touches the first button, or the words between them, gets the second one's action too, or instead.
///
/// The first test reads the rows listed in it, whose buttons come from more than one place. The second reads every stack in a file that
/// draws a list or a form for iPhone and iPad, which is where a row of several buttons is written.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): Look Up in NARA's link to a record it found, and a plan's *Show all* under a target
///   1.1 — 2026-12-23 (row L175, the owner's answer 855): every stack of several buttons, on iPhone and iPad. Row L174's
///         `buttonsAnswerAlone()` counts as a style: it is one there
///   1.2 — 2026-12-28 (row L182): the first test reads what an iPhone and an iPad compile, as the second does. On the Mac a
///         plan's *Show all* is a link, by a style in the Mac's own branch
@Suite("A second button in a list's row has a style of its own (row L175)")
struct SecondButtonInARowSourceTests {

    /// The styles a button may have in such a row, each of which keeps its touches to itself.
    private static let ownTouches = [".borderless", ".plain", ".bordered", ".borderedProminent"]

    @Test("Each button in a row of two keeps its touches to itself", arguments: [
        // A record found in the passage: the citation that fills in the search, and under it the link to the record.
        ("SourceExplorer/NARACatalogLookupView.swift", "candidateCitationsSection", ["Button", "catalogLink"]),
        // A target in an Archives Visit, and the button under its first eight documents.
        ("TripPacket/ArchiveVisitEditorView.swift", "showAllButton", ["Button"]),
    ])
    func eachButtonHasItsOwnStyle(_ path: String, _ declaration: String, _ buttons: [String]) throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer").appendingPathComponent(path)
        let source = try String(contentsOf: url, encoding: .utf8)
        let start = try #require(source.range(of: "private var \(declaration): some View {")
                                     ?? source.range(of: "private func \(declaration)("), "\(path) no longer declares \(declaration)")
        let rest = source[start.lowerBound...]
        let end = try #require(rest.range(of: "\n    }\n"), "\(declaration)'s end")
        let code = MaskedSwift(String(rest[..<end.upperBound])).compiled(for: .iOS).code
        for button in buttons {
            let offsets = code.wordOffsets(button)
            #expect(!offsets.isEmpty, "\(declaration) has no \(button)")
            for offset in offsets {
                let call = try #require(code.call(named: button, at: offset))
                let styles = code.modifierChain(after: call.end).filter { $0.name == "buttonStyle" }
                    .compactMap { $0.arguments.map(code.text) }
                #expect(styles.contains { style in Self.ownTouches.contains { style.contains($0) } },
                        "\(button) in \(declaration), \(path): \(styles)")
            }
        }
    }

    /// The stacks of several buttons with no style that aren't a row of a list, by file and declaration, each with where it is drawn.
    private static let notARow: [String: String] = [
        "Collections/CollectionListView.swift, projectFilterBanner": "a banner above the list",
        "TripPacket/ArchiveVisitEditorView.swift, sectionHeader": "the links in a section's header",
    ]

    /// A letter's films, a scan's two links, and a filing period's page and manuals were each a row of several links with no style, so on
    /// iPhone and iPad a touch on one ran them all (row L175, finding 22). The list above is exact: a stack that gains a style
    /// leaves it.
    @Test("On iPhone and iPad, a row that stacks several buttons gives them a style")
    func stackedButtonsKeepTheirTouches() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        let containers = ["VStack", "HStack", "ZStack", "LazyVStack", "LazyHStack", "ViewThatFits", "FlowLayout", "Group", "ForEach"]
        // What these hold is not drawn in the row.
        let elsewhere = ["Menu", "contextMenu", "swipeActions", "confirmationDialog", "alert", "popover", "sheet", "toolbar", "accessibilityActions"]
        var read = 0, unstyled: [String: Int] = [:]
        for path in try FileManager.default.subpathsOfDirectory(atPath: root.path).sorted() where path.hasSuffix(".swift") {
            let code = MaskedSwift(try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)).compiled(for: .iOS).code
            guard ["List", "Form", "Section", "WrappingFooterSection"].contains(where: { !code.wordOffsets($0).isEmpty }) else { continue }
            read += 1
            func calls(_ names: [String]) -> [MaskedSwift.Call] {
                names.flatMap { name in code.wordOffsets(name).compactMap { code.call(named: name, at: $0) } }
            }
            func hasStyle(_ call: MaskedSwift.Call) -> Bool {
                code.modifierChain(after: call.end).contains { ["buttonStyle", "buttonsAnswerAlone"].contains($0.name) }
            }
            let boxes = calls(containers), hidden = calls(elsewhere)
            let buttons = calls(["Button", "Link", "ShareLink"]).filter { button in
                !hasStyle(button) && !hidden.contains { $0.start < button.start && button.start < $0.end }
                    && !boxes.contains { $0.start < button.start && button.start < $0.end && hasStyle($0) }
            }
            for stack in boxes where stack.name.hasSuffix("Stack") || ["ViewThatFits", "FlowLayout"].contains(stack.name) {
                let inside = buttons.filter { stack.start < $0.start && $0.start < stack.end }
                // One button for each of a list's things is several.
                let isRepeated = inside.contains { button in
                    boxes.contains { $0.name == "ForEach" && stack.start < $0.start && $0.start < button.start && button.start < $0.end }
                }
                guard inside.count > 1 || isRepeated else { continue }
                unstyled["\(path), \(Self.declaration(holding: stack.start, in: code))"] = code.line(at: stack.start)
            }
        }
        #expect(read > 60, "read \(read) files that draw a list or a form")
        for (place, line) in unstyled.sorted(by: { $0.key < $1.key }) where Self.notARow[place] == nil {
            Issue.record("\(place) (line \(line)): several buttons with no style share a row")
        }
        #expect(Set(Self.notARow.keys).subtracting(unstyled.keys) == [], "these have a style now, or have gone: take them off the list")
    }

    /// The property or function that holds `offset`, by the nearest declaration above it at a member's indent.
    private static func declaration(holding offset: Int, in code: MaskedSwift) -> String {
        for line in code.text(0..<offset).split(separator: "\n", omittingEmptySubsequences: true).reversed() {
            guard line.hasPrefix("    "), !line.hasPrefix("     ") else { continue }
            let words = line.split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "_" })
            if let at = words.firstIndex(where: { $0 == "var" || $0 == "func" }), at + 1 < words.count { return String(words[at + 1]) }
        }
        return "?"
    }
}

// MARK: - ControlsOwnElementSourceTests

/// No button, link or other control has an element of accessibility's put in its place.
///
/// `.accessibilityElement(children: .ignore)` on a control makes a new element under the name the chain gives it. VoiceOver reads
/// that as it read the control, but the new element answers no to a press, on a Mac and on an iPhone. An iPhone still has a touch
/// to try, and a Mac has nothing else. A collection's steps and its template cards were so (row L201, #2428), and the word cloud's
/// list before them (row L194). A control takes a name and a value without the line. Where its parts are to be one element, the
/// line goes on the control's label, as on the Concordance's rows.
///
/// Version history:
///   1.0 — 2026-12-31 (row L201): initial implementation
@Suite("A control keeps its own element of accessibility, the one that can be pressed (row L201)")
struct ControlsOwnElementSourceTests {

    /// What a reader presses, turns, opens or types in.
    private static let controls = ["Button", "NavigationLink", "Link", "ShareLink", "Toggle", "Menu", "Picker", "DatePicker", "Stepper",
                                   "Slider", "DisclosureGroup", "TextField"]
    /// What holds them. One element in place of a stack takes every control in it out of reach.
    private static let containers = ["HStack", "VStack", "ZStack", "LazyHStack", "LazyVStack", "Grid", "GridRow", "Group", "ViewThatFits",
                                     "GeometryReader", "ScrollView", "List", "Form", "Section"]

    /// The lines of `source` where an element stands in place of a control, or of a container with a control in it.
    private static func read(_ source: String, for platform: SegmentedPickerAccessibilityAuditTests.Platform) -> [Int] {
        let code = MaskedSwift(source).compiled(for: platform).code
        func calls(_ names: [String]) -> [MaskedSwift.Call] {
            names.flatMap { name in code.wordOffsets(name).compactMap { code.call(named: name, at: $0) } }
        }
        func isReplaced(_ call: MaskedSwift.Call) -> Bool {
            code.modifierChain(after: call.end).contains { modifier in
                guard modifier.name == "accessibilityElement" else { return false }
                // With no word about its children it ignores them.
                let arguments = modifier.arguments.map(code.text) ?? ""
                return arguments.contains(".ignore") || !arguments.contains("children")
            }
        }
        let pressed = calls(controls)
        let boxes = calls(containers).filter { box in
            isReplaced(box) && pressed.contains { box.start < $0.start && $0.start < box.end }
        }
        return (pressed.filter(isReplaced) + boxes).map { code.line(at: $0.start) }.sorted()
    }

    @Test("No control has another element in its place", arguments: SegmentedPickerAccessibilityAuditTests.Platform.allCases)
    func noControlIsReplaced(_ platform: SegmentedPickerAccessibilityAuditTests.Platform) throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        var read = 0, replaced: [String] = []
        for path in try FileManager.default.subpathsOfDirectory(atPath: root.path).sorted() where path.hasSuffix(".swift") {
            let source = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            guard source.contains(".accessibilityElement(") else { continue }
            read += 1
            replaced += Self.read(source, for: platform).map { "\(path):\($0)" }
        }
        // Anti-vacuity: 25 places in 22 files ignored their children on 2026-12-31, and more contain or combine them.
        #expect(read > 25, "read only \(read) files")
        #expect(replaced.isEmpty, "Take the line off the control, or put it on the control's label. \(replaced)")
    }

    @Test("The scan finds a control with another element in its place, by itself or in a stack, and nothing else",
          arguments: SegmentedPickerAccessibilityAuditTests.Platform.allCases)
    func theScanFindsThem(_ platform: SegmentedPickerAccessibilityAuditTests.Platform) {
        let source = """
        struct Rows: View { var body: some View {
            Button { go() } label: { Text("Go") }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
            NavigationLink { Detail() } label: { Text("In") }
                .accessibilityElement()
            HStack { Text("A"); Toggle("B", isOn: $b) }
                .accessibilityElement(children: .ignore)
            Button { go() } label: { VStack { Text("Go") }.accessibilityElement(children: .ignore).accessibilityLabel("Go") }
                .accessibilityLabel("Go")
            HStack { Text("A"); Text("B") }.accessibilityElement(children: .ignore)
            Menu("M") { Button("N") { go() } }.accessibilityElement(children: .contain)
        } }
        """
        #expect(Self.read(source, for: platform) == [2, 5, 7])
    }
}

// MARK: - HitShapeSourceTests

/// The shape that widens what a button takes (`minimumHitTarget()`) is only on the label of a plain button, the one style of
/// iOS's that heeds it (row L217).
///
/// ## The defect it stops
/// #1918 and the rows after it put the shape on the labels of nine buttons and three menus: Search's *Filter*, *Checklist* and two
/// page arrows, Facets' *Clear* and *Apply*, the two under a document, and a summary's *Stop*. Nothing came of it, since a button
/// of iOS's own style, a borderless or a bordered one takes no notice of its label's shape, and a menu takes none. L201 did it once
/// more, on the ⓘ at the head of the Research rail, and the test of that had read that the line was in the source. Those stand in
/// front of a hidden twin now (`hitTwin(disabled:action:)`, `SearchView.menuHitTwin`).
///
/// ## Where it can fail
/// A scan of the source, as iOS compiles it. It reads the style on the button's own chain, so a style set on a view that holds the
/// button isn't seen, and the button has to say it. What a finger meets is `SearchHitAreaTests`' and `RailHeadHitAreaTests`'.
///
/// Version history:
///   1.0 — 2027-01-01 (row L217): initial implementation
@Suite("A button's 44 points are given in a way that its style heeds (L217)")
struct HitShapeSourceTests {

    /// How many shapes `source` has, and the lines of those that no plain button's label holds.
    private static func read(_ source: String) -> (shapes: Int, unheeded: [Int]) {
        let code = MaskedSwift(source).compiled(for: .iOS).code
        let shapes = code.wordOffsets("minimumHitTarget").filter { $0 > 0 && code.bytes[$0 - 1] == UInt8(ascii: ".") }
        let plain = code.wordOffsets("Button").compactMap { code.call(named: "Button", at: $0) }.filter { button in
            code.modifierChain(after: button.end).contains { $0.name == "buttonStyle" && ($0.arguments.map(code.text) ?? "").contains(".plain") }
        }
        return (shapes.count, shapes.filter { shape in !plain.contains { $0.start < shape && shape < $0.end } }.map { code.line(at: $0) })
    }

    @Test("The shape is on no label whose button takes no notice of it")
    func everyShapeIsHeeded() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        var shapes = 0, unheeded: [String] = []
        for path in try FileManager.default.subpathsOfDirectory(atPath: root.path).sorted() where path.hasSuffix(".swift") {
            let found = Self.read(try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8))
            shapes += found.shapes
            unheeded += found.unheeded.map { "\(path):\($0)" }
        }
        // Anti-vacuity: six on 2027-01-01.
        #expect(shapes >= 6, "read only \(shapes) shapes")
        #expect(unheeded.isEmpty, "Give the button the plain style, or put a twin behind it (hitTwin). \(unheeded)")
    }

    @Test("The scan tells a plain button from the others, and from a menu")
    func theScanTellsThemApart() {
        let found = Self.read("""
        struct Bar: View { var body: some View {
            Button { go() } label: { Image(systemName: "a").minimumHitTarget() }
                .disabled(isOff)
                .buttonStyle(.plain)
            Button { go() } label: { Image(systemName: "b").minimumHitTarget() }
            Button { go() } label: {
                Text("C")
                    .minimumHitTarget()
            }
            .buttonStyle(.bordered)
            Menu { items } label: { Image(systemName: "d").minimumHitTarget() }
            // Button("E") { go() }.minimumHitTarget()
        } }
        func minimumHitTarget() {}
        """)
        #expect(found.shapes == 4)
        #expect(found.unheeded == [5, 8, 11])
    }
}

// MARK: - ChipHeadingSourceTests

/// Every "Likely" or "Possible" chip stands in a `ChipHeading` with the title it qualifies.
///
/// Side by side in a stack of their own, the two shared a line at every text size, and the title broke into pieces of three letters at
/// the large ones (row L175, the owner's answer 821). There were twelve such stacks, six in each Source Explorer.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): initial implementation
@Suite("A confidence chip stands in a heading that gives it room (row L175)")
struct ChipHeadingSourceTests {

    @Test("No confidence chip shares a plain stack with its title")
    func everyConfidenceChipIsInAChipHeading() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        var chips = 0
        var outside: [String] = []
        for path in try FileManager.default.subpathsOfDirectory(atPath: root.path).sorted() where path.hasSuffix(".swift") {
            // Its own file declares it.
            guard !path.hasSuffix("/ConfidenceChip.swift") else { continue }
            let code = MaskedSwift(try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8))
            let found = code.wordOffsets("ConfidenceChip")
            guard !found.isEmpty else { continue }
            let slots = code.wordOffsets("ChipHeading")
                .compactMap { code.call(named: "ChipHeading", at: $0) }
                .flatMap(\.labelledClosures).filter { $0.label == "chips" }.map(\.range)
            chips += found.count
            outside += found.filter { offset in !slots.contains { $0.contains(offset) } }.map { "\(path):\(code.line(at: $0))" }
        }
        // Anti-vacuity: six in each view on 2026-12-23.
        #expect(chips >= 12, "read only \(chips) chips")
        #expect(outside.isEmpty, "Give each a ChipHeading: its title first, and the chip under `chips:`. \(outside)")
    }
}

// MARK: - MenuSecondLineAuditTests

/// Source-tree gate for row L169: **a menu's second line is a text beside the name, and never in one view with it.**
///
/// ## The defect it stops
/// A menu item can say a second thing in smaller type under its name, and a menu takes that line from a text beside the
/// item's `Label`, or beside its first text. A second text inside the label's own title, or in a stack with the first,
/// reads the same in code, and the menu draws the name alone, with no warning (iOS 26.5, 27.0 and 27.2, macOS 27.3).
/// Five items were written so: *Facets* and *Concordance* in the binoculars menu, whose lines say what each covers;
/// *Save this search* in the More menu, whose line says why it is dimmed while a list is held; and every option of the
/// collection export sheet's *Paper size* and *Format*, whose lines are the sheet's dimensions and what the format is
/// for. Every test passed, since none read an open menu's second lines, and a picture of the menu found it.
///
/// A menu's own label loses a text in the same way on the Mac, in the borderless style alone: the closed control draws
/// the label's first text and one of its images (macOS 27.3). So the Search window's **Type** and **Front matter**
/// filters, whose label was their name and their value, showed "Type" with *Documents only* chosen, from M-4 to 1.1.
/// VoiceOver was given the value all along, so nothing read by accessibility showed it. A picture of the window did, on
/// 2026-12-22 (row L170, the owner's answer 846).
///
/// ## The rules
/// Every Swift file under `FRUSExplorer/` is read with comments and string literals blanked and every `#if` branch
/// kept, but for the fourth rule, which reads the Mac's; the kit draws no view.
/// 1. A `Label`'s title, written as a closure with `icon:` after it or as the `title:` argument, may hold one `Text` at
///    a time: a stack is one view, so its texts are not counted, and of an `if` and its `else` only the branch with more
///    is.
/// 2. No option of a `Picker`, and no item of a `Menu` or a `contextMenu`, is a stack of two texts. An option is one
///    view, so its name and its line stand in a `Button`'s label; the picker answers the tap.
/// 3. A `Picker` in the menu style whose options are buttons names its own closed value (`currentValueLabel:`). The
///    Mac's closed control draws the chosen option's own view, so without it the reader sees a button inside the control
///    (macOS 27.3); a stack of two lines ran out of it above and below.
/// 4. The label of a `Menu` in the borderless style holds one text, wherever it stands in the label, a function or a
///    property of the same file that the label calls included. Two things to say are one `Text` made of two:
///    `Text("\(Text(name).foregroundStyle(.secondary)) \(Text(value))")`. The other styles draw a label whole.
///
/// ## What it cannot see
/// - Whether a label is in a menu. It holds every title to the first rule: a text under a name is a stack's to place
///   outside a menu, and beside the label inside one.
/// - Whether a picker draws a menu. It holds every picker to the second: a list of rows in a form would draw a stack
///   whole, and none is written so; one that is needs an exception here, with its reason.
/// - An item written in a property or a view of its own, outside the menu's braces.
/// - A second line that is not written as `Text(`, such as a view of the app's own.
/// - A borderless menu's label that is built in another file, and a style set on a view that holds the menu.
/// - A `switch` as a choice between texts. No title holds one.
///
/// Version history:
///   1.0 — row L169 (2026-12-22): initial implementation
///   1.1 — row L170 (2026-12-23): the fourth rule
@Suite("A menu's second line stands beside the name (row L169)")
struct MenuSecondLineAuditTests {

    /// A view in which a menu would lose a text: a `Label`'s title, or a stack.
    struct Finding: Equatable, CustomStringConvertible {
        /// The file, under the repository root.
        let path: String
        /// The 1-based line the label or the stack starts on.
        let line: Int
        /// How many texts it can draw at once.
        let texts: Int
        /// The place and the count.
        var description: String { "\(path):\(line), \(texts) texts" }
    }

    /// The app's source tree.
    private static let sourceRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("FRUSExplorer")

    /// Reads every `Label` in `source` whose title is written as views.
    ///
    /// - Returns: How many such titles were read, and the ones that can draw more than one text side by side.
    static func scan(_ source: String, path: String) -> (read: Int, findings: [Finding]) {
        let code = MaskedSwift(source)
        var read = 0
        var findings: [Finding] = []
        for offset in code.wordOffsets("Label") {
            guard let label = code.call(named: "Label", at: offset),
                  let title = label.labelledClosures.contains(where: { $0.label == "icon" })
                      ? label.trailingClosure
                      : label.arguments.flatMap({ code.topLevelArgument("title", in: $0) }) else { continue }
            read += 1
            let texts = code.textsSideBySide(in: title)
            if texts > 1 { findings.append(Finding(path: path, line: code.line(at: offset), texts: texts)) }
        }
        return (read, findings)
    }

    /// Reads the options of every `Picker`, and the items of every `Menu` and `contextMenu`, written in `source`.
    ///
    /// - Returns: How many were read; each stack in one that can draw more than one text side by side; and the line of
    ///   each picker in the menu style whose options are buttons and whose closed value has no name of its own.
    static func scanMenus(_ source: String, path: String) -> (read: Int, stacks: [Finding], unnamed: [String]) {
        let code = MaskedSwift(source)
        var read = 0
        // A picker inside a menu is read twice, so each stack is kept by its place.
        var stacks: [Int: Int] = [:]
        var unnamed: [String] = []
        for name in ["Picker", "Menu", "contextMenu"] {
            for offset in code.wordOffsets(name) {
                guard let call = code.call(named: name, at: offset),
                      let items = call.trailingClosure
                          ?? call.arguments.flatMap({ code.topLevelArgument("content", in: $0) }) else { continue }
                read += 1
                for stack in code.stacks(in: items) {
                    let texts = code.textsSideBySide(in: stack.content)
                    if texts > 1 { stacks[stack.start] = texts }
                }
                guard name == "Picker", !code.wordOffsets("Button", in: items).isEmpty,
                      code.modifierChain(after: call.end).contains(where: {
                          $0.name == "pickerStyle" && code.text($0.arguments ?? 0..<0).contains(".menu")
                      }),
                      !call.labelledClosures.contains(where: { $0.label == "currentValueLabel" }) else { continue }
                unnamed.append("\(path):\(code.line(at: offset))")
            }
        }
        let findings = stacks.sorted { $0.key < $1.key }
            .map { Finding(path: path, line: code.line(at: $0.key), texts: $0.value) }
        return (read, findings, unnamed)
    }

    /// Reads the label of every `Menu` that the Mac draws in the borderless style, written in `source`.
    ///
    /// - Returns: How many were read, and the ones that hold more than one text, of which such a menu draws the first.
    static func scanBorderlessLabels(_ source: String, path: String) -> (read: Int, findings: [Finding]) {
        let code = MaskedSwift(source).compiled(for: .macOS).code
        var read = 0
        var findings: [Finding] = []
        for offset in code.wordOffsets("Menu") {
            guard let menu = code.call(named: "Menu", at: offset), code.isBorderless(menu),
                  let label = menu.labelledClosures.first(where: { $0.label == "label" })?.range else { continue }
            read += 1
            let texts = code.textsInAll(of: label)
            if texts > 1 { findings.append(Finding(path: path, line: code.line(at: offset), texts: texts)) }
        }
        return (read, findings)
    }

    /// Every Swift file of the app, by its path under `FRUSExplorer/`, with its text.
    private static func appSources() throws -> [(path: String, text: String)] {
        try FileManager.default.subpathsOfDirectory(atPath: sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }.sorted()
            .map { ("FRUSExplorer/\($0)", try String(contentsOf: sourceRoot.appendingPathComponent($0), encoding: .utf8)) }
    }

    /// Every label's title in the app.
    @Test("No Label's title holds two Texts: a menu draws the first alone")
    func noTitleHoldsTwoTexts() throws {
        let files = try Self.appSources()
        var read = 0
        var findings: [Finding] = []
        for file in files {
            let found = Self.scan(file.text, path: file.path)
            read += found.read
            findings += found.findings
        }
        // Anti-vacuity, in the test it guards. Measured 2026-12-22: 430 files, 61 titles written as views.
        print("[MenuSecondLine] \(files.count) files, \(read) label titles written as views, two texts in \(findings.count)")
        #expect(files.count > 300, "Read only \(files.count) Swift files under \(Self.sourceRoot.path)")
        #expect(read > 40, "Found only \(read) labels whose title is written as views")
        #expect(findings.isEmpty, Comment(rawValue: """
            A Label's title holds two texts, and a menu draws the first alone, so no reader sees the second. In a \
            menu, write the item as Label(name, systemImage:) with the second Text beside it, as \
            ResultSelectionBar.actionsMenu does; a Picker's option holds the two in a Button, as \
            SearchView.examineMenuItems does. Anywhere else, put the two in a stack:

            \(findings.map(\.description).joined(separator: "\n"))
            """))
    }

    /// Every picker's options and every menu's items in the app.
    @Test("No menu's option or item is a stack of two Texts, and a menu picker of buttons names its closed value")
    func noMenuItemStacksItsTexts() throws {
        let files = try Self.appSources()
        var read = 0
        var stacks: [Finding] = []
        var unnamed: [String] = []
        for file in files {
            let found = Self.scanMenus(file.text, path: file.path)
            read += found.read
            stacks += found.stacks
            unnamed += found.unnamed
        }
        // Anti-vacuity, in the test it guards. Measured 2026-12-22: 430 files, 269 pickers and menus.
        print("[MenuSecondLine] \(files.count) files, \(read) pickers and menus, \(stacks.count) stacks of texts, \(unnamed.count) unnamed")
        #expect(files.count > 300, "Read only \(files.count) Swift files under \(Self.sourceRoot.path)")
        #expect(read > 200, "Found only \(read) pickers and menus")
        #expect(stacks.isEmpty, Comment(rawValue: """
            A menu's option or item is a stack of two texts, and the menu draws the first alone, so no reader sees the \
            second. Write the option as Button { … } label: { Text(name); Text(line) } with its tag after it, as \
            CollectionExportSheet.paperOptions does:

            \(stacks.map(\.description).joined(separator: "\n"))
            """))
        #expect(unnamed.isEmpty, Comment(rawValue: """
            A picker in the menu style has buttons for options and does not name its closed value, so on the Mac its \
            closed control draws a button inside itself. Give it currentValueLabel: { Text(…) } with the chosen \
            option's name:

            \(unnamed.joined(separator: "\n"))
            """))
    }

    /// Every borderless menu's label on the Mac.
    @Test("No borderless menu's label holds two Texts: the Mac draws the first alone")
    func noBorderlessLabelHoldsTwoTexts() throws {
        var read: [String] = []
        var findings: [Finding] = []
        for file in try Self.appSources() {
            let found = Self.scanBorderlessLabels(file.text, path: file.path)
            read += Array(repeating: file.path, count: found.read)
            findings += found.findings
        }
        // Anti-vacuity, in the test it guards. Measured 2026-12-23: eight, three of them the Search window's. Row L196 took one
        // of the three, + Filter, out of the borderless style, which drew its label without its outline (#2405).
        print("[MenuSecondLine] \(read.count) borderless menus on the Mac, more than one text in \(findings.count)")
        #expect(read.count >= 6, "Found only \(read.count) borderless menus: \(read)")
        #expect(read.count { $0 == "FRUSExplorer/App/SearchSheet.swift" } >= 2, "the Search window's filters were not read: \(read)")
        #expect(findings.isEmpty, Comment(rawValue: """
            A borderless menu's label holds more than one text, and the Mac draws the first alone, so no reader sees the \
            rest. Make them one, as MacSearchWindowView.filterTokenBody does: \
            Text("\\(Text(name).foregroundStyle(.secondary)) \\(Text(value))")

            \(findings.map(\.description).joined(separator: "\n"))
            """))
    }

    // MARK: Fixtures (one per rule the scan applies)

    /// A fixture: a label's source, and how many texts the scan must count in its title, `nil` when it reads no title.
    struct Fixture: Sendable, CustomTestStringConvertible {
        let name: String
        let source: String
        let texts: Int?
        var testDescription: String { name }
    }

    static let fixtures: [Fixture] = [
        Fixture(name: "two texts in the title closure",
                source: "Label { Text(\"Save\"); Text(why) } icon: { Image(systemName: \"bookmark\") }", texts: 2),
        Fixture(name: "a second text under a condition, as the three menu items had it",
                source: """
                    Label {
                        Text(String(localized: "search.mode.facets", defaultValue: "Facets"))
                        if !route.describes(list) { Text(ResultReading.facetsDenominatorDescription) }
                    } icon: {
                        Image(systemName: "chart.bar.doc.horizontal")
                    }
                    """, texts: 2),
        Fixture(name: "a second text under an if let",
                source: "Label { Text(reading.title)\nif let line = reading.line { Text(line) } } icon: { Image(systemName: name) }",
                texts: 2),
        Fixture(name: "a group's texts are the title's own",
                source: "Label { Group { Text(a); Text(b) } } icon: { Image(systemName: name) }", texts: 2),
        Fixture(name: "a title given as an argument",
                source: "Label(title: { Text(a); Text(b) }, icon: { Image(systemName: name) })", texts: 2),
        Fixture(name: "the second text beside the label",
                source: "Button(action: save) { Label { Text(a) } icon: { Image(systemName: name) }\nText(why) }", texts: 1),
        Fixture(name: "a stack is one view",
                source: "Label { VStack(alignment: .leading) { Text(a); Text(b) } } icon: { Image(systemName: name) }",
                texts: 0),
        Fixture(name: "an if and its else are one text at a time",
                source: "Label { if on { Text(a) } else if late { Text(b) } else { Text(c) } } icon: { Image(systemName: name) }",
                texts: 1),
        Fixture(name: "a modifier's text is not the title's",
                source: "Label { Text(a).overlay(alignment: .top) { Text(b) }.badge(Text(c)) } icon: { Image(systemName: name) }",
                texts: 1),
        Fixture(name: "a text in the icon is not the title's",
                source: "Label { Text(a) } icon: { Text(b) }", texts: 1),
        Fixture(name: "a comment or a string is not code",
                source: "Label { Text(\"Text(b)\") /* Text(c) */ } icon: { Image(systemName: name) } // Text(d)", texts: 1),
        Fixture(name: "a label given as words has no title to read",
                source: "Label(\"Save\", systemImage: \"bookmark\")\nText(why)", texts: nil),
    ]

    /// A fixture: a picker's or a menu's source, how many texts the scan must find in each stack of them, and how many
    /// pickers it must say name no closed value.
    struct MenuFixture: Sendable, CustomTestStringConvertible {
        let name: String
        let source: String
        let stacks: [Int]
        var unnamed = 0
        var testDescription: String { name }
    }

    static let menuFixtures: [MenuFixture] = [
        MenuFixture(name: "an option that is a stack, as the export sheet's two menus had it",
                    source: """
                        Picker(selection: $size) {
                            Text(notChosen).tag(Size?.none)
                            ForEach(sizes) { size in
                                VStack(alignment: .leading) {
                                    Text(size.displayName)
                                    Text(size.dimensions)
                                }
                                .tag(Size?.some(size))
                            }
                        } label: { Text(name) }
                        .pickerStyle(.menu)
                        """, stacks: [2]),
        MenuFixture(name: "the same as a button, the closed value named",
                    source: """
                        Picker(selection: $size) {
                            ForEach(sizes) { size in Button { choose(size) } label: { Text(size.name); Text(size.line) }.tag(size) }
                        } label: { Text(name) } currentValueLabel: { Text(size.name) }
                        .pickerStyle(.menu)
                        """, stacks: []),
        MenuFixture(name: "the same as a button, and nothing names the closed value",
                    source: """
                        Picker(selection: $size) {
                            ForEach(sizes) { size in Button { choose(size) } label: { Text(size.name); Text(size.line) }.tag(size) }
                        } label: { Text(name) }
                        .disabled(isExporting)
                        .pickerStyle(.menu)
                        """, stacks: [], unnamed: 1),
        MenuFixture(name: "a picker of buttons inside a menu has no closed control",
                    source: """
                        Menu {
                            Picker(selection: $reading) {
                                ForEach(readings) { r in Button { read(r) } label: { Label(r.name, systemImage: r.image); Text(r.line) }.tag(r) }
                            } label: { Text(name) }
                            .pickerStyle(.inline)
                        } label: { Text(menuName) }
                        """, stacks: []),
        MenuFixture(name: "an item of a menu that is a button round a stack",
                    source: "Menu(name) { Button { save() } label: { VStack { Text(a); if late { Text(b) } } } }", stacks: [2]),
        MenuFixture(name: "a menu's own label may be a stack",
                    source: "Menu { Button(a) { save() } } label: { HStack { Text(b); Text(c) } }", stacks: []),
        MenuFixture(name: "a context menu's item, and not its preview",
                    source: "row.contextMenu { HStack { Text(a); Text(b) } } preview: { VStack { Text(c); Text(d) } }", stacks: [2]),
        MenuFixture(name: "a stack in a picker inside a menu is found once",
                    source: "Menu(name) { Picker(selection: $x) { VStack { Text(a); Text(b) }.tag(1) } label: { Text(c) } }",
                    stacks: [2]),
        MenuFixture(name: "a stack of one text and an image loses no text",
                    source: "Picker(selection: $x) { HStack { Image(systemName: a); Text(b) }.tag(1) } label: { Text(c) }", stacks: []),
        MenuFixture(name: "options given as an argument",
                    source: "Picker(selection: $x, content: { VStack { Text(a); Text(b) }.tag(1) }, label: { Text(c) })", stacks: [2]),
    ]

    /// A fixture: a menu's source, how many borderless labels the scan must read, and how many texts it must find in
    /// each that holds more than one.
    struct LabelFixture: Sendable, CustomTestStringConvertible {
        let name: String
        let source: String
        var read = 1
        let texts: [Int]
        var testDescription: String { name }
    }

    static let labelFixtures: [LabelFixture] = [
        LabelFixture(name: "the name and the value in a function of the file, as the two filters had them",
                     source: """
                         private func editor(_ token: Token) -> some View {
                             Menu { items(for: token) } label: { tokenBody(token) }
                             .menuStyle(.borderlessButton)
                             .menuIndicator(.hidden)
                         }
                         private func tokenBody(_ token: Token) -> some View {
                             HStack(spacing: 4) {
                                 Text(token.name).foregroundStyle(.secondary)
                                 Text(token.value)
                                 if opens { Image(systemName: "chevron.down") }
                             }
                         }
                         """, texts: [2]),
        LabelFixture(name: "the same as one text",
                     source: """
                         var editor: some View { Menu { items } label: { tokenBody }.menuStyle(.borderlessButton) }
                         var tokenBody: some View {
                             HStack { Text("\\(Text(token.name).foregroundStyle(.secondary)) \\(Text(token.value))"); Image(systemName: "chevron.down") }
                         }
                         """, texts: []),
        LabelFixture(name: "a stack in the label itself",
                     source: "Menu { items } label: { VStack { Text(a); Text(b) } }.fixedSize().menuStyle(.borderlessButton)", texts: [2]),
        LabelFixture(name: "a text beside a label",
                     source: "Menu { items } label: { Label(a, systemImage: b); Text(c) }.menuStyle(.borderlessButton)", texts: [2]),
        LabelFixture(name: "a label with an image, and a text with one",
                     source: """
                         Menu { items } label: { Label(a, systemImage: b) }.menuStyle(.borderlessButton)
                         Menu { items } label: { HStack { Image(systemName: a); Text(b) }.padding(9) }.menuStyle(.borderlessButton)
                         """, read: 2, texts: []),
        LabelFixture(name: "the style set where the property is used",
                     source: """
                         @State private var isOpen = false
                         private var adds: some View { Menu { items } label: { HStack { Text(a); Text(b) } } }
                         var body: some View { HStack { adds.menuStyle(.borderlessButton) } }
                         """, texts: [2]),
        LabelFixture(name: "another style draws its label whole",
                     source: "Menu { items } label: { HStack { Text(a); Text(b) } }.menuStyle(.button).buttonStyle(.plain)", read: 0, texts: []),
        LabelFixture(name: "a menu the Mac does not compile",
                     source: "#if os(iOS)\nMenu { items } label: { HStack { Text(a); Text(b) } }.menuStyle(.borderlessButton)\n#endif", read: 0, texts: []),
    ]

    @Test("The scan counts the texts a borderless menu's label holds", arguments: labelFixtures)
    func scanReadsBorderlessLabels(_ fixture: LabelFixture) {
        let found = Self.scanBorderlessLabels(fixture.source, path: "F.swift")
        #expect(found.read == fixture.read, "\(fixture.name): the scan read \(found.read) labels")
        #expect(found.findings.map(\.texts) == fixture.texts, "\(fixture.name): the scan found \(found.findings)")
    }

    @Test("The scan finds the stacks of texts in a menu, and the menu pickers whose closed value has no name",
          arguments: menuFixtures)
    func scanReadsMenus(_ fixture: MenuFixture) {
        let found = Self.scanMenus(fixture.source, path: "F.swift")
        #expect(found.read > 0, "\(fixture.name): the scan read no menu")
        #expect(found.stacks.map(\.texts) == fixture.stacks, "\(fixture.name): the scan found \(found.stacks)")
        #expect(found.unnamed.count == fixture.unnamed, "\(fixture.name): the scan found \(found.unnamed) unnamed")
    }

    @Test("The scan counts the texts a label's title draws at once", arguments: fixtures)
    func scanCountsTheTitlesTexts(_ fixture: Fixture) throws {
        let found = Self.scan(fixture.source, path: "F.swift")
        guard let texts = fixture.texts else {
            #expect(found.read == 0, "\(fixture.name): the scan read a title")
            return
        }
        #expect(found.read == 1, "\(fixture.name): the scan read \(found.read) titles")
        #expect(found.findings == (texts > 1 ? [Finding(path: "F.swift", line: 1, texts: texts)] : []),
                "\(fixture.name): the scan found \(found.findings)")
    }
}

extension MaskedSwift {

    /// The views that hold others as one, so that two texts in one are a single part of a label's title.
    private static let stackNames: Set<String> = ["VStack", "HStack", "ZStack", "LazyVStack", "LazyHStack", "Grid", "ViewThatFits"]

    /// Every stack written in `range`, at any depth: where each starts, and what it holds. `ViewThatFits` is left out,
    /// since it draws one of the views it holds.
    func stacks(in range: Range<Int>) -> [(start: Int, content: Range<Int>)] {
        Self.stackNames.subtracting(["ViewThatFits"]).flatMap { name in
            wordOffsets(name, in: range).compactMap { offset in
                call(named: name, at: offset)?.trailingClosure.map { (start: offset, content: $0) }
            }
        }
    }

    /// How many `Text`s the code in `range` can draw side by side. A stack is one view, so its texts are not counted; of
    /// an `if` and its `else`, the branch with more counts; and what a modifier holds is the modifier's.
    func textsSideBySide(in range: Range<Int>) -> Int {
        var count = 0
        var index = range.lowerBound
        while index < range.upperBound {
            if bytes[index] == ASCII.openBrace, let close = closing(index) {
                count += textsSideBySide(in: (index + 1)..<(close - 1))
                index = close
            } else if bytes[index] == ASCII.openParen, let close = closing(index) {
                index = close
            } else if bytes[index] == ASCII.dot, let name = identifier(at: index + 1, before: range.upperBound),
                      let modifier = call(named: text(name), at: name.lowerBound) {
                index = modifier.end
            } else if let word = identifier(at: index, before: range.upperBound) {
                switch text(word) {
                case "if":
                    let branches = branches(from: word.upperBound, before: range.upperBound)
                    count += branches.map { textsSideBySide(in: $0) }.max() ?? 0
                    index = branches.last?.upperBound ?? word.upperBound
                case let name where Self.stackNames.contains(name):
                    index = call(named: name, at: word.lowerBound)?.end ?? word.upperBound
                case "Text" where word.upperBound < bytes.count && bytes[word.upperBound] == ASCII.openParen:
                    count += 1
                    index = word.upperBound
                default:
                    index = word.upperBound
                }
            } else {
                index += 1
            }
        }
        return count
    }

    /// The file's properties and functions that give a view, by name, with their braces.
    private func viewDeclarations() -> [(name: String, body: Range<Int>)] {
        ["var", "func"].flatMap { keyword in
            wordOffsets(keyword).compactMap { offset -> (name: String, body: Range<Int>)? in
                guard let name = identifier(at: skipBlanks(from: offset + keyword.utf8.count), before: bytes.count) else { return nil }
                var brace = name.upperBound
                while brace < bytes.count, bytes[brace] != ASCII.openBrace {
                    if bytes[brace] == ASCII.openParen, let close = closing(brace) { brace = close } else { brace += 1 }
                }
                // A stored property has no braces, and the next ones are another declaration's.
                let type = name.upperBound..<brace
                guard brace < bytes.count, text(type).contains("some View"), wordOffsets("var", in: type).isEmpty,
                      wordOffsets("func", in: type).isEmpty, let close = closing(brace) else { return nil }
                return (text(name), brace..<close)
            }
        }
    }

    /// Whether `menu` is drawn in the borderless style, by a modifier of its own or by one on the property that holds it.
    func isBorderless(_ menu: Call) -> Bool {
        func isStyled(after end: Int) -> Bool {
            modifierChain(after: end).contains { $0.name == "menuStyle" && text($0.arguments ?? 0..<0).lowercased().contains("borderlessbutton") }
        }
        if isStyled(after: menu.end) { return true }
        return viewDeclarations().filter { $0.body.contains(menu.start) }.contains { holder in
            wordOffsets(holder.name).contains { !holder.body.contains($0) && isStyled(after: $0 + holder.name.utf8.count) }
        }
    }

    /// How many texts the code in `range` holds when nothing keeps a stack's together: a stack's own count, a `Label`
    /// given as words is one, and what a property or a function of this file adds counts where the code names it.
    func textsInAll(of range: Range<Int>, depth: Int = 0) -> Int {
        let stacked = stacks(in: range).map { textsSideBySide(in: $0.content) }.reduce(0, +)
        let labels = wordOffsets("Label", in: range).count { call(named: "Label", at: $0)?.trailingClosure == nil }
        guard depth < 3 else { return textsSideBySide(in: range) + stacked + labels }
        let named = viewDeclarations().filter { !$0.body.overlaps(range) && !wordOffsets($0.name, in: range).isEmpty }
        return textsSideBySide(in: range) + stacked + labels + named.map { textsInAll(of: $0.body, depth: depth + 1) }.reduce(0, +)
    }

    /// The blocks of an `if`, each `else if`'s and the `else`'s, braces included, from just past the `if`.
    private func branches(from offset: Int, before end: Int) -> [Range<Int>] {
        var blocks: [Range<Int>] = []
        var index = offset
        while index < end {
            // A condition runs to its block's brace, and a closure in it stands in parentheses.
            if bytes[index] == ASCII.openParen, let close = closing(index) { index = close; continue }
            guard bytes[index] == ASCII.openBrace else { index += 1; continue }
            guard let close = closing(index) else { break }
            blocks.append(index..<close)
            guard let word = identifier(at: skipBlanks(from: close), before: end), text(word) == "else" else { break }
            index = word.upperBound
        }
        return blocks
    }
}

// MARK: - MaskedSwift

/// The ASCII bytes the source scanners compare against.
private enum ASCII {
    static let newline = UInt8(ascii: "\n")
    static let space = UInt8(ascii: " ")
    static let tab = UInt8(ascii: "\t")
    static let carriageReturn = UInt8(ascii: "\r")
    static let slash = UInt8(ascii: "/")
    static let star = UInt8(ascii: "*")
    static let quote = UInt8(ascii: "\"")
    static let pound = UInt8(ascii: "#")
    static let backslash = UInt8(ascii: "\\")
    static let openParen = UInt8(ascii: "(")
    static let closeParen = UInt8(ascii: ")")
    static let openBrace = UInt8(ascii: "{")
    static let closeBrace = UInt8(ascii: "}")
    static let colon = UInt8(ascii: ":")
    static let dot = UInt8(ascii: ".")
    static let underscore = UInt8(ascii: "_")
}

/// Swift source with every comment and string literal (interpolations included) blanked to spaces,
/// newlines kept, plus the `#if` blanking (over ``CompilationBranches``, above) and the few parsing
/// primitives the segmented-picker audit needs. The Mac sheet audit's own primitives are in the
/// extension above.
///
/// Blanking first is what lets a balanced-parenthesis match survive a `defaultValue:` holding an
/// unmatched "(", and what keeps a comment that *mentions* `.pickerStyle(.segmented)` from counting
/// as one. Offsets and line numbers are the source's own, because only non-newline bytes change.
private struct MaskedSwift {

    /// The masked UTF-8 bytes.
    let bytes: [UInt8]

    /// Masks `source`.
    init(_ source: String) {
        var masker = Masker(Array(source.utf8))
        masker.code(masking: false, insideInterpolation: false)
        bytes = masker.out
    }

    /// Wraps bytes that are already masked.
    private init(masked: [UInt8]) {
        bytes = masked
    }

    // MARK: Compilation conditions

    /// The code `platform` compiles, and the offsets of the `#if` / `#elseif` / `#else` / `#endif`
    /// lines of every block whose branch it cannot decide.
    ///
    /// A branch the platform does not take is blanked, and so is every directive line, so what is
    /// left reads as one platform's source and a modifier chain never has to step over a directive.
    /// A branch whose condition is undecidable (`DEBUG`) is kept, because either build can ship it;
    /// its directive lines are returned so a caller can refuse to judge a construct that spans one.
    /// Blanking keeps newlines, so offsets and line numbers stay the source's own.
    ///
    /// Which lines a platform takes is ``CompilationBranches``' walk — the one the Mac tap-copy
    /// scan reads line by line — so the two cannot disagree about what a platform compiles.
    func compiled(for platform: SegmentedPickerAccessibilityAuditTests.Platform) -> (code: MaskedSwift, undecided: [Int]) {
        let branches = CompilationBranches(masked: bytes, platform: platform)
        var out = bytes
        for (line, range) in zip(branches.lines, branches.lineRanges)
        where line.isDirective || line.compiled == false {
            for offset in range { out[offset] = ASCII.space }
        }
        return (MaskedSwift(masked: out), branches.undecidedDirectives)
    }

    // MARK: Lexing

    /// The comment and string-literal lexer behind ``init(_:)``.
    private struct Masker {
        /// The unmasked bytes.
        let source: [UInt8]
        /// The masked copy being written.
        var out: [UInt8]
        /// The read position.
        var index = 0

        /// Starts a masker over `source`.
        init(_ source: [UInt8]) {
            self.source = source
            out = source
        }

        /// The byte at `offset`, or `nil` past the end.
        func byte(_ offset: Int) -> UInt8? { offset < source.count ? source[offset] : nil }

        /// Blanks one byte, keeping newlines so line numbers survive.
        mutating func blank(_ offset: Int) {
            if source[offset] != ASCII.newline { out[offset] = ASCII.space }
        }

        /// Whether `count` pound signs start at `offset`.
        func pounds(_ count: Int, at offset: Int) -> Bool {
            (0..<count).allSatisfy { byte(offset + $0) == ASCII.pound }
        }

        /// How many `#` open a raw string at `offset`, or `nil` when none does (`#if`, `#selector`).
        func rawStringPounds(at offset: Int) -> Int? {
            var count = 0
            while byte(offset + count) == ASCII.pound { count += 1 }
            return count > 0 && byte(offset + count) == ASCII.quote ? count : nil
        }

        /// Reads code to the end of the source or, inside an interpolation, through the `)` that
        /// closes it. `masking` blanks the code too (an interpolation is part of its string).
        mutating func code(masking: Bool, insideInterpolation: Bool) {
            var depth = 0
            while index < source.count {
                let current = source[index]
                if current == ASCII.slash, byte(index + 1) == ASCII.slash {
                    while index < source.count, source[index] != ASCII.newline { blank(index); index += 1 }
                    continue
                }
                if current == ASCII.slash, byte(index + 1) == ASCII.star {
                    blockComment()
                    continue
                }
                if current == ASCII.quote || (current == ASCII.pound && rawStringPounds(at: index) != nil) {
                    stringLiteral()
                    continue
                }
                if insideInterpolation {
                    if current == ASCII.openParen {
                        depth += 1
                    } else if current == ASCII.closeParen {
                        if depth == 0 {
                            if masking { blank(index) }
                            index += 1
                            return
                        }
                        depth -= 1
                    }
                }
                if masking { blank(index) }
                index += 1
            }
        }

        /// Blanks a `/* … */` comment, which Swift lets nest.
        mutating func blockComment() {
            var depth = 0
            while index < source.count {
                if source[index] == ASCII.slash, byte(index + 1) == ASCII.star {
                    depth += 1
                } else if source[index] == ASCII.star, byte(index + 1) == ASCII.slash {
                    depth -= 1
                } else {
                    blank(index)
                    index += 1
                    continue
                }
                blank(index)
                blank(index + 1)
                index += 2
                if depth == 0 { return }
            }
        }

        /// Blanks a string literal's contents — single-line, multi-line or raw, interpolations
        /// included — and leaves its delimiters.
        mutating func stringLiteral() {
            var poundCount = 0
            while byte(index) == ASCII.pound { poundCount += 1; index += 1 }
            let multiline = byte(index + 1) == ASCII.quote && byte(index + 2) == ASCII.quote
            index += multiline ? 3 : 1
            while index < source.count {
                let current = source[index]
                if current == ASCII.quote {
                    if multiline, byte(index + 1) == ASCII.quote, byte(index + 2) == ASCII.quote,
                       pounds(poundCount, at: index + 3) {
                        index += 3 + poundCount
                        return
                    }
                    if !multiline, pounds(poundCount, at: index + 1) {
                        index += 1 + poundCount
                        return
                    }
                }
                if current == ASCII.backslash, pounds(poundCount, at: index + 1) {
                    let escaped = index + 1 + poundCount
                    let isInterpolation = byte(escaped) == ASCII.openParen
                    for offset in index...min(escaped, source.count - 1) { blank(offset) }
                    index = escaped + 1
                    if isInterpolation { code(masking: true, insideInterpolation: true) }
                    continue
                }
                // An unterminated single-line literal ends at its line, as the compiler would report.
                if current == ASCII.newline, !multiline { return }
                blank(index)
                index += 1
            }
        }
    }

    // MARK: Primitives

    /// Whether `byte` can continue an identifier (non-ASCII bytes are taken to be identifier text).
    static func isIdentifier(_ byte: UInt8) -> Bool {
        (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
            || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z"))
            || (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
            || byte == ASCII.underscore || byte >= 0x80
    }

    /// Whether `byte` is a space, tab or line break.
    static func isBlank(_ byte: UInt8) -> Bool {
        byte == ASCII.space || byte == ASCII.tab || byte == ASCII.newline || byte == ASCII.carriageReturn
    }

    /// The text of `range`.
    func text(_ range: Range<Int>) -> String {
        String(decoding: bytes[range], as: UTF8.self)
    }

    /// The 1-based line holding `offset`.
    func line(at offset: Int) -> Int {
        bytes[..<offset].reduce(into: 1) { total, byte in if byte == ASCII.newline { total += 1 } }
    }

    /// Offsets of `word` as a whole identifier, inside `range` when one is given.
    func occurrences(of word: String, in range: Range<Int>? = nil) -> [Int] {
        let needle = Array(word.utf8)
        let bounds = range ?? 0..<bytes.count
        guard bounds.count >= needle.count else { return [] }
        var found: [Int] = []
        for start in bounds.lowerBound...(bounds.upperBound - needle.count)
        where bytes[start] == needle[0] && Array(bytes[start..<start + needle.count]) == needle {
            let before = start == 0 ? nil : bytes[start - 1]
            let after = start + needle.count < bytes.count ? bytes[start + needle.count] : nil
            if before.map(Self.isIdentifier) != true, after.map(Self.isIdentifier) != true {
                found.append(start)
            }
        }
        return found
    }

    /// The first offset at or after `offset` that is not a space or line break.
    func skipBlanks(from offset: Int) -> Int {
        var index = offset
        while index < bytes.count, Self.isBlank(bytes[index]) { index += 1 }
        return index
    }

    /// The offset just past the bracket that closes the one at `open` (`(` or `{`).
    func closing(_ open: Int) -> Int? {
        let opener = bytes[open]
        let closer = opener == ASCII.openParen ? ASCII.closeParen : ASCII.closeBrace
        var depth = 0
        for index in open..<bytes.count {
            if bytes[index] == opener { depth += 1 }
            if bytes[index] == closer {
                depth -= 1
                if depth == 0 { return index + 1 }
            }
        }
        return nil
    }

    // MARK: Calls

    /// A parsed call: `name(arguments) { trailing } label: { … }`.
    struct Call {
        /// Offset of the callee's name, or of the leading `.` for a modifier.
        let start: Int
        /// The argument list, parentheses included.
        let arguments: Range<Int>?
        /// The first, unlabelled trailing closure, braces included.
        let trailingClosure: Range<Int>?
        /// Labelled trailing closures (`label: { … }`), in order.
        let labelledClosures: [(label: String, range: Range<Int>)]
        /// Offset just past the call.
        let end: Int
        /// The callee's name.
        let name: String
    }

    /// Parses the call whose callee `name` starts at `offset`.
    func call(named name: String, at offset: Int) -> Call? {
        var end = offset + name.utf8.count
        var arguments: Range<Int>?
        var afterName = end
        while afterName < bytes.count, bytes[afterName] == ASCII.space || bytes[afterName] == ASCII.tab {
            afterName += 1
        }
        if afterName < bytes.count, bytes[afterName] == ASCII.openParen {
            guard let close = closing(afterName) else { return nil }
            arguments = afterName..<close
            end = close
        }
        var trailing: Range<Int>?
        var labelled: [(label: String, range: Range<Int>)] = []
        let brace = skipBlanks(from: end)
        if brace < bytes.count, bytes[brace] == ASCII.openBrace, let close = closing(brace) {
            trailing = brace..<close
            end = close
            while true {
                let labelStart = skipBlanks(from: end)
                var labelEnd = labelStart
                while labelEnd < bytes.count, Self.isIdentifier(bytes[labelEnd]) { labelEnd += 1 }
                let colon = skipBlanks(from: labelEnd)
                guard labelEnd > labelStart, colon < bytes.count, bytes[colon] == ASCII.colon else { break }
                let open = skipBlanks(from: colon + 1)
                guard open < bytes.count, bytes[open] == ASCII.openBrace, let close = closing(open) else { break }
                labelled.append((text(labelStart..<labelEnd), open..<close))
                end = close
            }
        }
        return Call(start: offset, arguments: arguments, trailingClosure: trailing,
                    labelledClosures: labelled, end: end, name: name)
    }

    /// The modifiers chained onto the expression that ends at `offset`, in order. Read on the code
    /// one platform compiles (``compiled(for:)``), a chain split by `#if` holds only that platform's
    /// modifiers, and the blanked directive lines are stepped over as blank lines.
    func modifierChain(after offset: Int) -> [Call] {
        var chain: [Call] = []
        var index = offset
        while true {
            let dot = skipBlanks(from: index)
            guard dot + 1 < bytes.count, bytes[dot] == ASCII.dot,
                  Self.isIdentifier(bytes[dot + 1]) else { break }
            var nameEnd = dot + 1
            while nameEnd < bytes.count, Self.isIdentifier(bytes[nameEnd]) { nameEnd += 1 }
            guard let modifier = call(named: text(dot + 1..<nameEnd), at: dot + 1) else { break }
            chain.append(Call(start: dot, arguments: modifier.arguments,
                              trailingClosure: modifier.trailingClosure,
                              labelledClosures: modifier.labelledClosures,
                              end: modifier.end, name: modifier.name))
            index = modifier.end
        }
        return chain
    }

    /// Whether `modifier` is `.pickerStyle(.segmented)` (or `SegmentedPickerStyle()`).
    func isSegmentedStyle(_ modifier: Call) -> Bool {
        guard modifier.name == "pickerStyle", let arguments = modifier.arguments else { return false }
        let value = text(arguments)
        return value.contains(".segmented") || value.contains("SegmentedPickerStyle")
    }

    /// Whether `modifier` is `.labelStyle(.titleAndIcon)` (or `TitleAndIconLabelStyle()`).
    func isTitleAndIconStyle(_ modifier: Call) -> Bool {
        guard modifier.name == "labelStyle", let arguments = modifier.arguments else { return false }
        let value = text(arguments)
        return value.contains(".titleAndIcon") || value.contains("TitleAndIconLabelStyle")
    }

    /// Whether the argument list `arguments` opens with the label `label:`.
    func opensWithLabel(_ label: String, _ arguments: Range<Int>) -> Bool {
        let start = skipBlanks(from: arguments.lowerBound + 1)
        let end = start + label.utf8.count
        guard end <= arguments.upperBound, text(start..<end) == label else { return false }
        let colon = skipBlanks(from: end)
        return colon < arguments.upperBound && bytes[colon] == ASCII.colon
    }

    /// Whether the argument list `arguments` passes `label:` anywhere at its top level or below.
    func passesLabel(_ label: String, _ arguments: Range<Int>) -> Bool {
        occurrences(of: label, in: arguments).contains { offset in
            let colon = skipBlanks(from: offset + label.utf8.count)
            return colon < arguments.upperBound && bytes[colon] == ASCII.colon
        }
    }

    /// Whether `range` holds an `Image(systemName:)` call.
    func holdsSymbolImage(_ range: Range<Int>) -> Bool {
        occurrences(of: "Image", in: range).contains { offset in
            call(named: "Image", at: offset)?.arguments.map { opensWithLabel("systemName", $0) } == true
        }
    }

    /// Whether `range` holds a `Text`, `Label` or `Image` call, the calls a segment is read from.
    func holdsSegmentCall(_ range: Range<Int>) -> Bool {
        ["Text", "Label", "Image"].contains { name in
            occurrences(of: name, in: range).contains { offset in
                call(named: name, at: offset).map { $0.arguments != nil || $0.trailingClosure != nil } == true
            }
        }
    }

    /// The segments drawn from an SF Symbol inside a picker's content closure, in source order.
    /// A `Label` is drawn from one when it passes `systemImage:` or when any of its closures, in
    /// its argument list or trailing, holds `Image(systemName:)`. An `Image` inside a `Label`
    /// belongs to that `Label`, not to a second segment.
    func iconSegments(in content: Range<Int>) -> [SegmentedPickerAccessibilityAuditTests.IconSegment] {
        typealias Kind = SegmentedPickerAccessibilityAuditTests.SegmentKind
        let candidates = (occurrences(of: "Label", in: content).map { ($0, Kind.label) }
                          + occurrences(of: "Image", in: content).map { ($0, Kind.image) })
            .sorted { $0.0 < $1.0 }
        var claimed: [Range<Int>] = []
        var segments: [SegmentedPickerAccessibilityAuditTests.IconSegment] = []
        for (offset, kind) in candidates where !claimed.contains(where: { $0.contains(offset) }) {
            guard let segment = call(named: kind == .label ? "Label" : "Image", at: offset) else { continue }
            let drawnFromSymbol: Bool
            switch kind {
            case .label:
                claimed.append(offset..<segment.end)
                drawnFromSymbol = segment.arguments.map { passesLabel("systemImage", $0) } == true
                    || holdsSymbolImage(offset..<segment.end)
            case .image:
                drawnFromSymbol = segment.arguments.map { opensWithLabel("systemName", $0) } ?? false
            }
            guard drawnFromSymbol else { continue }
            segments.append(.init(
                kind: kind,
                line: line(at: offset),
                hasAccessibilityLabel: modifierChain(after: segment.end).contains { $0.name == "accessibilityLabel" }))
        }
        return segments
    }

    // MARK: References

    /// Why a `.pickerStyle(.segmented)` reached no Picker.
    struct TraceFailure: Error {
        /// The explanation the audit prints.
        let reason: String
    }

    /// The pickers a bare `name.pickerStyle(…)` reaches: those declared inside `var name: some View`
    /// in the same file. `modifier` is the offset of the modifier's `.`.
    func pickersReferenced(beforeModifierAt modifier: Int, among pickers: [Call]) -> Result<[Call], TraceFailure> {
        var nameEnd = modifier
        while nameEnd > 0, Self.isBlank(bytes[nameEnd - 1]) { nameEnd -= 1 }
        var nameStart = nameEnd
        while nameStart > 0, Self.isIdentifier(bytes[nameStart - 1]) { nameStart -= 1 }
        guard nameStart < nameEnd else {
            return .failure(TraceFailure(reason:
                "the style is on neither a Picker's own chain nor a property reference"))
        }
        let name = text(nameStart..<nameEnd)
        for declaration in occurrences(of: "var") {
            let nameAt = skipBlanks(from: declaration + 3)
            let nameEnd = nameAt + name.utf8.count
            guard nameEnd < bytes.count, text(nameAt..<nameEnd) == name,
                  !Self.isIdentifier(bytes[nameEnd]) else { continue }
            let colon = skipBlanks(from: nameEnd)
            guard colon < bytes.count, bytes[colon] == ASCII.colon,
                  let open = bytes[colon...].firstIndex(of: ASCII.openBrace),
                  text(colon + 1..<open).split(whereSeparator: \.isWhitespace).map(String.init)
                    == ["some", "View"],
                  let close = closing(open) else { continue }
            let declared = pickers.filter { (open..<close).contains($0.start) }
            return declared.isEmpty
                ? .failure(TraceFailure(reason: "`\(name)` declares no Picker"))
                : .success(declared)
        }
        return .failure(TraceFailure(reason: "no `var \(name): some View` in this file declares its Picker"))
    }
}
