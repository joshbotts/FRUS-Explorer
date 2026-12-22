// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation

// MARK: - Copy scans (#1374, #1382, #1385)

/// Three scans over the app's user-facing string literals, designed together because two of them
/// hold opposite rules for the same shape of code.
///
/// - **Counts group and singularise** (#1374). A `%lld` or an interpolation placed before a
///   countable noun prints "1 volumes", and the `%lld` form prints "17606 docs" as well. Such a
///   literal must go through `CountCopy`, whose forms carry the count as a `%@`. On `v2` as last
///   merged (`a281f089`) the scan flags 380 entries (file plus string key; 383 literals) in 115
///   files. 75 were routed through `CountCopy` — the 43 that #1374, #1382 and #1422 name and the two
///   umbrella caveats beside them, 26 more in review, and the four Subseries-tile captions #1364
///   brought to the merge — two are not counts and are exempted with their reasons, and the other
///   303, in 99 files, were pinned in `countCopyBaseline`, which may only shrink. Later rows took it
///   to 240, in 92 files, and row L139 (#2229) gave each of those its singular through `CountCopy`,
///   which emptied it.
/// - **Years never group** (#1382). `String(localized:)` formats an interpolated `Int` for the
///   locale, so a bare year reads "1,940". A year must be wrapped in `String(_:)` or given a
///   `format:`. This scan has no allowlist: on `v2` it found exactly the five sites #1382 names.
/// - **A parenthesis hugs its text** (#1385): "(of 25+ )" shipped with a space before the `)`.
///
/// ## What each scan reads
/// Every Swift file under `FRUSExplorer/` and `FRUSCoreKit/`, through `LexedSource`, which records
/// each string literal with the call it sits in. A literal is in scope when it is a `defaultValue:` argument,
/// or when the innermost call around it is a SwiftUI initialiser or modifier that takes a
/// `LocalizedStringKey` — `Text`, `Label`, `Button`, `.help`, `.accessibilityLabel` and the rest of
/// `keyTakingViews` / `keyTakingModifiers`. That second half is what reaches #1374's bare
/// `Text("\(n) sections")`, which has no `defaultValue:` at all, and a ternary inside `Text`, whose
/// two branches are both the `Text`'s own literals. Measured on `v2` under the first rule,
/// `defaultValue:` alone gave 345 of the scan's 356 entries, bare `Text` ten more, and the other
/// key-taking calls one — an `.accessibilityLabel("\(notes.count) research notes from other
/// projects")` in `DocumentView`. All three shapes are in scope, so a new count literal in any of
/// them is read. A count built as a plain Swift `String` and handed to a view later is outside
/// every scan here: the Mac status bar's `"\(meta.totalDocuments) docs"` (`SupportingViews.swift`)
/// was one until #1478 moved its counts into `StatusBarCopy`, which `CountCopySiteTests` drives;
/// the next such string will be seen by review alone.
///
/// ## The count scan's rule, and what it deliberately does not see
/// A placeholder — `%lld`, `%N$lld` (or `%ld` / `%d`), or any interpolation — followed by one of:
/// - at most one lower-case word and then a noun from `countNouns`. The one-word window is what
///   reaches "59973 **source** notes", the site #1374 leads with; on `v2` it added 51 of the first
///   rule's 356 entries.
/// - at most one lower-case word and then any word hedged with `(s)` — "%lld document(s)",
///   "%lld cross-reference(s)". A hedge is a count's noun by construction, whatever the noun.
/// - a runtime noun, `%N$@` — "draw on %3$lld %4$@", where the noun is the unit lens's plural. The
///   first rule needed a literal noun, so it could not see this shape, which is how the umbrella
///   caveat #1374 named and the ranking caption above it were missed.
/// - `of them` — "%2$lld of them", a count whose noun is the sentence's subject.
///
/// The first rule was the first item alone. Review, round 1 added the other three and eight nouns
/// (`others` among them: "and 1 others" had shipped on every two-claimant class code); on the same
/// `v2` that added 22 entries and lost none.
///
/// What it still does not see:
/// - `%@` is not a placeholder: it is `CountCopy`'s own form, and measured over the tree it also
///   carries band titles and era labels ("the 1948–1960 volumes"), which are not counts. So a
///   hand-written `"%@ documents"` fed `n.formatted()` groups but does not singularise.
/// - An interpolation followed by another interpolation is not read as a count with a runtime noun:
///   all four such literals in the tree are prose — a prefix and a question, a concordance line, a
///   byte size — and none is a count.
/// - A count followed by a word that is not a noun — "%lld more", "%lld total in full corpus",
///   "%lld in scope" — reads right at one, so only its grouping can be wrong, and a noun list cannot
///   find it. The ones #1374 and #1422 name have emitter tests instead (`CountCopySiteTests`).
/// - A noun missing from `countNouns`. The list is a heuristic; `countScanRules` pins what it
///   reaches, not what it misses.
///
/// Version history:
///   1.0 — 2026-09-25: #1374, #1382 and #1385
///   1.1 — 2026-09-25: #1374 review, round 1 — the count rule reads `(s)` hedges, a runtime `%@`
///         noun and `of them`, and eight more nouns; the year scan's format fixture names a year
///   1.2 — 2026-09-25: #1380 — a fourth scan over the same literals, in its own section below:
///         no text the Mac compiles tells the reader to tap
///   1.3 — 2026-09-25: #1380 review, round 1 — the tap scan reads the Research Guide's prose, and
///         each of its exceptions carries a check that its reason still holds
///   1.4 — 2026-09-30: lane WB — the year scan's bare-path fixture (#1478), three baseline entries
///         gone (#1478, #1527), the graph's per-platform help as a Mac variant (#1481), one text
///         per split key (#1483), and "Untitled Collection" everywhere (#1464)
///   1.5 — 2026-09-30: lane WB review, round 1 — two more baseline entries gone (#1527), the
///         graph's touch text says "Tap", and a fifth scan: no text iOS compiles says click (#1481)
///   1.6 — 2026-09-30: the owner's close-out pass on lane WB — #1478's last three baseline entries
///         gone (the stop-lists, ranking Scope and timeline caveats), and the dock's orphaned reason
///         comment with them
///   1.7 — 2026-09-30: the owner's close-out pass on lane WB, #1483 — a sixth scan: every key
///         declared with a `defaultValue:` carries one text across the tree, read as a catalog would
///         hold it (`LexedSource.Literal.catalogText`); it replaces the four-key check, pins the
///         owner's texts for the ten keys #1483 settled, and lists the five iOS/Mac keys it found
///         still split, for the owner
///   1.8 — 2026-09-30: lane WB close-out review — the graph panel's close button is read for a
///         bare `.accessibilityLabel`, which declares no key and so no key scan sees (#1483)
///   1.9 — 2026-10-01: #1483's five further keys — `oneTextBaseline` and its ceiling are gone, so
///         the one-text gate admits no key; `settledKeys` pins the five and their four `.mac` keys,
///         naming the declaring files of the split ones; and `findMenuSearchItemsKeepTheirKeys`
///         places each Find menu's key inside its own menu
///   1.10 — 2026-10-01: lane GRAPH — the graph node menu's open item as a per-platform variant:
///         "View Document" on iOS, "Open in Main Window" kept on the Mac (#1481)
///   1.11 — 2026-10-01: lane GRAPH review round 1 — `macClickVariantsStayOffIOS` reads every file
///         for a Mac key compiled for iOS, where it read only each variant's own: the reference
///         list's row menu declared `graph.contextMenu.openDocument` unconditionally, so iPhone and
///         iPad still read "Open in Main Window" there; and
///         `referenceListOpenItemSharesTheNodeMenuName` (#1481)
///   1.12 — FRUSCoreKit, part 1: the scans read `FRUSCoreKit/` too, whose files both app targets
///         compile and whose strings the app shows; `lexedAppSources` names them `../FRUSCoreKit/…`
///   1.13 — 2026-10-12: #1643 — six baseline entries gone: the Archival network dock's partner
///         sentence and Browse ▸ Archives' five "docs" counts
///   1.14 — 2026-10-19: #1683 — two baseline entries gone: Collocates' caveats of what the scan
///         read and where it stopped, re-keyed `.v3` with their counts grouped, so the ceiling goes
///         280 → 278
///   1.15 — 2026-10-21: #1761 — five baseline entries gone: the excluded-references caption, the
///         Administrations row's volume and document counts and its VoiceOver label, and the working
///         corpus coverage line, so the ceiling goes 278 → 273
///   1.16 — 2026-10-25: FRUS Explorer Light's S17b — ten baseline entries re-pointed to the FRUSCoreKit
///         files their strings moved to (the method appendix's five, the scope signature's four and the
///         capture's truncation line), so the ceiling is unchanged
///   1.17 — 2026-11-10: FRUS Explorer Light's S23b — three baseline entries re-pointed to the FRUSCoreKit
///         file their strings moved to (the graph's cluster and date-cluster VoiceOver labels, now in
///         `CrossReferenceGraphDisplay.swift`), so the ceiling is unchanged
///   1.18 — 2026-11-10: FRUS Explorer Light's S22b — one baseline entry re-pointed to the FRUSCoreKit file
///         its string moved to (the unprinted pointer's repeat note, now in `SourceExplorerResolution.swift`
///         with `UnprintedPointer`), so the ceiling is unchanged
///   1.19 — 2026-11-11: FRUS Explorer Light's S24a — one baseline entry re-pointed to the FRUSCoreKit file its
///         string moved to (the About-the-Series corpus caveat, with `SeriesAnalyticsExport.swift`), so the
///         ceiling is unchanged
///   1.20 — 2026-11-12: FRUS Explorer Light's S24b — five baseline entries re-pointed to the FRUSCoreKit files
///         their strings moved to (the overflow and spanning chips' counts, now in `ChronologyGrouping.swift`,
///         and the co-mention graph's cap sentence, now in `PersonCoMentionNetwork.swift`), so the ceiling is
///         unchanged
///   1.21 — 2026-11-12: FRUS Explorer Light's S24c — ten baseline entries re-pointed to the FRUSCoreKit files
///         their strings moved to (the Network measure's two details, now in `ArchivalAnalyticsAxes.swift`,
///         the Flows remainder, now in `ArchivalFlowsData.swift`, and seven export caveats, now in
///         `ArchivalAnalyticsExport.swift`), so the ceiling is unchanged
///   1.22 — 2026-11-15: #1905 (L15) — the subject sheet's exemption quotes *All … subjects*; no entry moves
///   1.23 — 2026-11-24: FRUS Explorer Light's S27a — one baseline entry re-pointed to the FRUSCoreKit file its string
///         moved to (the Meaning strip's filters sentence, now in `SemanticSearchCopy.swift`), so the ceiling is
///         unchanged
///   1.24 — 2026-12-05: row L103 — one baseline entry gone: Browse ▸ Subseries' row's VoiceOver label, re-keyed
///         `.v2` with its count through `CountCopy`, so the ceiling goes 269 → 268
///   1.25 — 2026-12-05: row L110 — five baseline entries gone: the VoiceOver labels of a scope's row, a working
///         corpus's row, a person's mentions and Archival Neighbors, and the semantic map's region list, each re-keyed
///         with its counts through `CountCopy`, so the ceiling goes 268 → 263
///   1.26 — 2026-12-06: row L118 — five baseline entries gone: the Flows export's Coverage, Excluded and unprinted
///         Scope lines (the owner's answer 260), Your Library's Scope line and About the Series' corpus line (answers
///         261 and 263), each re-keyed with its counts through `CountCopy`, so the ceiling goes 263 → 258
///   1.27 — 2026-12-06: row Copy-2a — three baseline entries gone: the captions of a scope's row in My Scopes, with and
///         without the day it was edited, and of a working corpus's row (the owner's answer 259), which read "1
///         volumes" and "1 documents"; the dated one is re-keyed with its count through `CountCopy`, and the other two
///         are `CountCopy`'s phrase alone, so the ceiling goes 258 → 255
///   1.28 — 2026-12-06: row Copy-2a — `deviceCountLinesSayWhatTheyCount`: the audit's ten device-count lines that
///         claimed the whole series (the owner's answers 265 and 266), and the analytics scope bar's hosts
///   1.29 — 2026-12-07: row Copy-3 — three baseline entries gone: the semantic map's export says its corpus, its
///         regions' coverage and a frame's span with grouped counts under new keys, so the ceiling goes 255 → 252
///   1.30 — 2026-12-08: row Copy-4 — three more scans, in their own section below: no shown text names an internal, no
///         text writes an ungrouped `%lld`, and every prose string has an EditableContent block or a place in a proof,
///         each against a baseline that only shrinks (decisions 592 and 636)
///   1.31 — 2026-12-09: row Copy-6m — the main paths' sentences moved into FRUSCoreKit, so their entries name the kit's
///         files; then four entries gone, the Add Documents toast, the preview's cap notice, the concordance's count on a
///         page and a search's volume scope, re-keyed with their counts through `CountCopy` or grouped, so the ceiling
///         goes 252 → 248
///   1.32 — 2026-12-10: row 1.1's copy pass — Archival Analytics' unprinted pointers name their citations grouped, under
///         a key re-keyed for it (the owner's answer 399), so the ceiling goes 248 → 247
///   1.33 — 2026-12-10: row 1.1's copy pass, items 35 to 58 — the method appendix's Meaning caveat, the Meaning strip's
///         filters sentence and Collocates' note take their counts grouped through `CountCopy`, and Collocates' strings
///         move into `CollocationCaveatCopy` under new keys (the owner's answers 400, 414, 415 and 416), so the count
///         ceiling goes 247 → 243; and the false positives take `search.empty.everyMatchExcluded` (answer 405), 3 → 4
///   1.34 — 2026-12-10: row 1.1's copy pass, the owner's answers 451 and 452 — the Word Cloud's unpriced note and its
///         CSV's two keyness lines take their counts grouped, so the count ceiling goes 243 → 240
///   1.35 — L131 (#2235): the Copy-4 section's fourth check, for a count interpolated bare into `Text(verbatim:)`
///   1.36 — 2026-12-18 (row L139, #2229): all 240 baseline entries gone, each given its singular through
///         `CountCopy.phrase`, so the ceiling goes 240 → 0; the header says what the list held. The prose those forms
///         replaced had 15 entries in `coverageBaseline`, which the Copy-4 scans' history below records
///   1.37 — 2026-12-21 (row L169): two scans, each a section of its own at the end: a period or a comma goes inside a
///         closing quotation mark (the owner's answer 728), and the app's text is spelled the American way (answer 738).
///         The number scan's baseline drops the map's frame line, which groups its counts, so its ceiling goes 62 → 61.
///         The coverage scan's drops Facets' line under its name, which is five words now, and five that have a block: the
///         archival ranking's hint and button, and the Mac's Research Note window with no note. Its ceiling goes 579 → 573
extension CodingStandardsAuditTests {

    // MARK: - The tree

    /// `FRUSExplorer/`, from this file's location.
    static let copyScanSourceRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// Every Swift file under `FRUSExplorer/` and `FRUSCoreKit/`, lexed, keyed by its path relative
    /// to `FRUSExplorer/`: `Citation/CitationLookupView.swift`, and
    /// `../FRUSCoreKit/Citation/CitationFormatter.swift` for a file of the kit, which both app targets
    /// compile and whose strings the app shows.
    static func lexedAppSources() throws -> [(path: String, source: LexedSource)] {
        let kitRoot = copyScanSourceRoot.deletingLastPathComponent().appendingPathComponent("FRUSCoreKit")
        let app = try FileManager.default.subpathsOfDirectory(atPath: copyScanSourceRoot.path)
        let kit = try FileManager.default.subpathsOfDirectory(atPath: kitRoot.path).map { "../FRUSCoreKit/" + $0 }
        return try (app + kit)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
            .map { path in
                let text = try String(contentsOf: copyScanSourceRoot.appendingPathComponent(path),
                                      encoding: .utf8)
                return (path, LexedSource(text))
            }
    }

    // MARK: - Counts go through CountCopy

    /// Every literal the count rule matches is either routed through `CountCopy` or listed in
    /// `countCopyBaseline`, and the baseline lists nothing the tree no longer holds. That is every
    /// count literal the rule can see, not every count in the tree: the file header lists the
    /// shapes it cannot, and the fixed ones among them are held by `CountCopySiteTests` instead.
    ///
    /// Three ways to fail that matter, each naming what to do: a flagged literal that is not listed
    /// (a new count string — route it through `CountCopy`, never list it); a listed one no longer
    /// flagged (fixed, renamed or moved — delete its entry and lower the ceiling); and a baseline
    /// whose size is not `countCopyBaselineCeiling`, which is what makes an added entry a visible
    /// edit to two numbers rather than one quiet line. `baselineViolations` also reports a
    /// duplicate, an entry both listed and exempted, and the exemptions' own staleness and pinned
    /// count; `baselineComparisonRules` holds one fixture for each. Entries are keyed by file and
    /// string key, never by line, so an unrelated edit above a site does not move it.
    @Test("CodingStandardsAudit: every count before a noun goes through CountCopy, against a baseline that only shrinks")
    func countsGoThroughCountCopy() throws {
        let files = try Self.lexedAppSources()
        var inScope = 0
        var flagged: [String: [Int]] = [:]
        for (path, lexed) in files {
            for literal in lexed.literals where CopyScan.isInScope(literal) {
                inScope += 1
                guard CopyScan.countsBeforeANoun(literal) else { continue }
                flagged["\(path) | \(lexed.key(of: literal))", default: []].append(literal.line)
            }
        }

        // A moved root or a lexer that stopped recording literals would make every check below
        // vacuous. Measured when the scan was written: 483 Swift files, 23,033 string literals, and
        // 7,280 of them in scope (23,099 and 7,308 after review, round 1 and #1364's merge). The
        // floors sit below that so that ordinary churn does not trip them.
        #expect(files.count >= 450, "Read only \(files.count) Swift file(s): the scan is broken, not the tree clean.")
        #expect(inScope >= 6_500, "Only \(inScope) literal(s) in scope: the scan is broken, not the tree clean.")

        let violations = Self.baselineViolations(
            flagged: Set(flagged.keys), baseline: Self.countCopyBaseline,
            exempt: Self.countScanFalsePositives.keys.sorted(),
            ceiling: Self.countCopyBaselineCeiling, exemptionCeiling: Self.countScanFalsePositivesCeiling)
        #expect(violations.isEmpty, """
            \(violations.map { Self.describe($0, lines: flagged) }.joined(separator: "\n\n"))
            """)
    }

    /// One way the tree's count literals and the shrink-only baseline disagree.
    enum BaselineViolation: Equatable, Sendable {
        /// Listed twice in `countCopyBaseline`.
        case duplicate(String)
        /// Both baselined and exempted.
        case overlap(String)
        /// Flagged and listed nowhere: a new count string.
        case new(String)
        /// Baselined but no longer flagged: fixed, re-keyed or moved.
        case stale(String)
        /// Exempted but no longer flagged.
        case staleExemption(String)
        /// The baseline's size is not its pinned ceiling.
        case ceiling(count: Int, ceiling: Int)
        /// The exemptions' size is not their pinned ceiling.
        case exemptionCeiling(count: Int, ceiling: Int)
    }

    /// Every disagreement between what the scan `flagged` and what the baseline and exemptions
    /// list, in a fixed order: duplicates, overlaps, new, stale, stale exemptions, then the two
    /// ceilings. The tree test reports these; `baselineComparisonRules` pins each kind.
    ///
    /// - Parameters:
    ///   - flagged: The entries (file plus string key) the scan flagged.
    ///   - baseline: `countCopyBaseline`, as written, so a duplicate can be seen.
    ///   - exempt: The keys of `countScanFalsePositives`.
    ///   - ceiling: `countCopyBaselineCeiling`.
    ///   - exemptionCeiling: `countScanFalsePositivesCeiling`.
    /// - Returns: The violations; empty when the tree and the lists agree.
    static func baselineViolations(flagged: Set<String>, baseline: [String], exempt: [String],
                                   ceiling: Int, exemptionCeiling: Int) -> [BaselineViolation] {
        var result: [BaselineViolation] = []
        var seen = Set<String>()
        for entry in baseline where !seen.insert(entry).inserted { result.append(.duplicate(entry)) }
        let listed = Set(baseline), exempted = Set(exempt)
        result += listed.intersection(exempted).sorted().map(BaselineViolation.overlap)
        result += flagged.subtracting(listed).subtracting(exempted).sorted().map(BaselineViolation.new)
        result += listed.subtracting(flagged).sorted().map(BaselineViolation.stale)
        result += exempted.subtracting(flagged).sorted().map(BaselineViolation.staleExemption)
        if baseline.count != ceiling { result.append(.ceiling(count: baseline.count, ceiling: ceiling)) }
        if exempt.count != exemptionCeiling {
            result.append(.exemptionCeiling(count: exempt.count, ceiling: exemptionCeiling))
        }
        return result
    }

    /// `violation` as the tree test reports it, with what to do about it.
    static func describe(_ violation: BaselineViolation, lines: [String: [Int]]) -> String {
        switch violation {
        case .duplicate(let entry):
            return "countCopyBaseline lists \(entry) twice. Delete one and lower countCopyBaselineCeiling."
        case .overlap(let entry):
            return "\(entry) is both baselined and exempted. It is one or the other."
        case .new(let entry):
            let at = (lines[entry] ?? []).map(String.init).joined(separator: ", ")
            return """
                New count string — a number before a countable noun prints "1 volumes", and a \
                `%lld` prints "12067" ungrouped. Route it through `CountCopy.phrase(_:one:many:)` \
                (#1374); do not add it to countCopyBaseline, which may only shrink: \(entry) (line \(at))
                """
        case .stale(let entry):
            return """
                countCopyBaseline lists an entry the scan no longer flags — fixed, re-keyed or \
                moved. Delete it and lower countCopyBaselineCeiling to match: \(entry)
                """
        case .staleExemption(let entry):
            return "countScanFalsePositives lists an entry the scan no longer flags. Delete it: \(entry)"
        case .ceiling(let count, let ceiling):
            return """
                countCopyBaseline holds \(count) entries against a ceiling of \(ceiling). The baseline \
                only shrinks: after deleting fixed entries, lower the ceiling to the new count. \
                Raising it is adding a count string the scan refuses.
                """
        case .exemptionCeiling(let count, let ceiling):
            return """
                countScanFalsePositives holds \(count) entries against its pinned \(ceiling). A new \
                one needs the evidence the others carry — the interpolation is not a count — and \
                countScanFalsePositivesCeiling raised with it.
                """
        }
    }

    /// One fixture for the baseline comparison.
    struct BaselineFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// What the scan flagged.
        let flagged: Set<String>
        /// The baseline as written.
        let baseline: [String]
        /// The exemptions.
        let exempt: [String]
        /// The baseline's pinned size.
        let ceiling: Int
        /// The exemptions' pinned size.
        let exemptionCeiling: Int
        /// The violations the comparison must report, in its order.
        let expected: [BaselineViolation]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// One fixture per way the baseline can disagree with the tree, and one where it agrees.
    static let baselineFixtures: [BaselineFixture] = [
        BaselineFixture(name: "a tree matching its lists passes",
                        flagged: ["a", "b", "x"], baseline: ["a", "b"], exempt: ["x"],
                        ceiling: 2, exemptionCeiling: 1, expected: []),
        BaselineFixture(name: "a new count string is refused, not absorbed",
                        flagged: ["a", "b", "c", "x"], baseline: ["a", "b"], exempt: ["x"],
                        ceiling: 2, exemptionCeiling: 1, expected: [.new("c")]),
        BaselineFixture(name: "a new count string listed without raising the ceiling is over it",
                        flagged: ["a", "b", "c", "x"], baseline: ["a", "b", "c"], exempt: ["x"],
                        ceiling: 2, exemptionCeiling: 1, expected: [.ceiling(count: 3, ceiling: 2)]),
        BaselineFixture(name: "a fixed site left listed is stale",
                        flagged: ["a", "x"], baseline: ["a", "b"], exempt: ["x"],
                        ceiling: 2, exemptionCeiling: 1, expected: [.stale("b")]),
        BaselineFixture(name: "a deleted entry with the ceiling not lowered fails",
                        flagged: ["a", "x"], baseline: ["a"], exempt: ["x"],
                        ceiling: 2, exemptionCeiling: 1, expected: [.ceiling(count: 1, ceiling: 2)]),
        BaselineFixture(name: "an exemption the scan no longer flags is stale",
                        flagged: ["a", "b"], baseline: ["a", "b"], exempt: ["x"],
                        ceiling: 2, exemptionCeiling: 1, expected: [.staleExemption("x")]),
        BaselineFixture(name: "an entry listed twice is reported",
                        flagged: ["a", "b", "x"], baseline: ["a", "b", "a"], exempt: ["x"],
                        ceiling: 3, exemptionCeiling: 1, expected: [.duplicate("a")]),
        BaselineFixture(name: "an entry both baselined and exempted is reported",
                        flagged: ["a", "b", "x"], baseline: ["a", "b", "x"], exempt: ["x"],
                        ceiling: 3, exemptionCeiling: 1, expected: [.overlap("x")]),
        BaselineFixture(name: "a new exemption over its pinned count fails",
                        flagged: ["a", "b", "x", "y"], baseline: ["a", "b"], exempt: ["x", "y"],
                        ceiling: 2, exemptionCeiling: 1, expected: [.exemptionCeiling(count: 2, ceiling: 1)]),
    ]

    /// The comparison reports exactly what each fixture states.
    @Test("CodingStandardsAudit: the count baseline's comparison rules", arguments: baselineFixtures)
    func baselineComparisonRules(_ fixture: BaselineFixture) {
        #expect(Self.baselineViolations(flagged: fixture.flagged, baseline: fixture.baseline,
                                        exempt: fixture.exempt, ceiling: fixture.ceiling,
                                        exemptionCeiling: fixture.exemptionCeiling) == fixture.expected)
    }

    /// One fixture for the count scan: a snippet and the keys it must flag.
    struct CountScanFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// The string keys the scan must flag, in source order.
        let keys: [String]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The count scan's rules, one fixture each.
    static let countScanFixtures: [CountScanFixture] = [
        CountScanFixture(
            name: "a %lld before a noun in a defaultValue is flagged under its key",
            source: """
                String(format: String(localized: "k %lld", defaultValue: "%lld documents"), n)
                """,
            keys: ["k %lld"]),
        CountScanFixture(
            name: "a positional %2$lld before an abbreviated noun is flagged",
            source: """
                String(localized: "k2", defaultValue: "%1$lld docs · %2$lld vols")
                """,
            keys: ["k2"]),
        CountScanFixture(
            name: "an interpolation before a noun is flagged",
            source: """
                String(localized: "k3", defaultValue: "\\(n) volumes")
                """,
            keys: ["k3"]),
        CountScanFixture(
            name: "one word between the count and the noun is still a count",
            source: """
                String(localized: "k4", defaultValue: "%1$lld source notes in %2$@.")
                """,
            keys: ["k4"]),
        CountScanFixture(
            name: "two words between them are not",
            source: """
                String(localized: "k5", defaultValue: "%lld of the volumes")
                """,
            keys: []),
        CountScanFixture(
            name: "CountCopy's %@ forms pass",
            source: """
                CountCopy.phrase(n, one: String(localized: "k6.one", defaultValue: "%@ document"),
                                 many: String(localized: "k6.many", defaultValue: "%@ documents"))
                """,
            keys: []),
        CountScanFixture(
            name: "a count before something that is not a countable noun passes",
            source: """
                String(localized: "k7", defaultValue: "%lld more")
                """,
            keys: []),
        CountScanFixture(
            name: "a singular noun inflected by hand is not the plural the scan looks for",
            source: """
                String(localized: "k8", defaultValue: "\\(n) volume\\(n == 1 ? "" : "s")")
                """,
            keys: []),
        CountScanFixture(
            name: "a bare Text interpolation is flagged under its own text",
            source: """
                Text("\\(section.subsections.count) sections")
                """,
            keys: ["\\(section.subsections.count) sections"]),
        CountScanFixture(
            name: "both branches of a ternary inside Text are read, and only the counting one flagged",
            source: """
                Text(dl > 0 ? "\\(dl)/\\(vols.count) downloaded" : "\\(vols.count) volumes")
                """,
            keys: ["\\(vols.count) volumes"]),
        CountScanFixture(
            name: "Text(verbatim:) is read too",
            source: """
                Text(verbatim: "\\(model.placedCount) documents")
                """,
            keys: ["\\(model.placedCount) documents"]),
        CountScanFixture(
            name: "SwiftUI.Text and a key-taking modifier are read",
            source: """
                SwiftUI.Text("\\(a) docs").accessibilityLabel("\\(b) links")
                """,
            keys: ["\\(a) docs", "\\(b) links"]),
        CountScanFixture(
            name: "another view's initialiser is read",
            source: """
                Label("\\(n) volumes", systemImage: "books.vertical")
                """,
            keys: ["\\(n) volumes"]),
        CountScanFixture(
            name: "a free function named like a modifier is not a modifier",
            source: """
                help("\\(n) volumes")
                """,
            keys: []),
        CountScanFixture(
            name: "a view whose name only ends in Text is not Text",
            source: """
                RichText("\\(n) volumes")
                """,
            keys: []),
        CountScanFixture(
            name: "a log line is not user-facing copy",
            source: """
                print("[X] Loaded \\(n) documents")
                """,
            keys: []),
        CountScanFixture(
            name: "a defaultValue with no string key is keyed by its own text",
            source: """
                String(localized: keyName, defaultValue: "\\(n) docs")
                """,
            keys: ["\\(n) docs"]),
        CountScanFixture(
            name: "a raw string's interpolation is \\#( and its \\( is text",
            source: """
                String(localized: "k9", defaultValue: #"\\#(n) documents"#)
                String(localized: "k10", defaultValue: #"\\(n) documents"#)
                """,
            keys: ["k9"]),
        CountScanFixture(
            name: "a multi-line defaultValue is read whole",
            source: #"""
                String(localized: "k11", defaultValue: """
                    Across the era, \(n)
                    documents.
                    """)
                """#,
            keys: ["k11"]),
        CountScanFixture(
            name: "a count before others is flagged — the gloss's \"and 1 others\"",
            source: """
                String(localized: "k12 %lld", defaultValue: "and %lld others")
                """,
            keys: ["k12 %lld"]),
        CountScanFixture(
            name: "a (s)-hedged noun is flagged, after one word too",
            source: """
                String(localized: "k13", defaultValue: "the %lld document(s) in this scope")
                String(localized: "k14", defaultValue: "%lld cross-reference(s) are excluded")
                String(localized: "k15", defaultValue: "shorter than %lld long word(s)")
                """,
            keys: ["k13", "k14", "k15"]),
        CountScanFixture(
            name: "a count before a runtime %@ noun is flagged — the ranking caption",
            source: """
                String(localized: "k16", defaultValue: "draw on %3$lld %4$@.")
                """,
            keys: ["k16"]),
        CountScanFixture(
            name: "a count before of them is flagged",
            source: """
                String(localized: "k17", defaultValue: "Volumes covering %1$@ — %2$lld of them — draw")
                """,
            keys: ["k17"]),
        CountScanFixture(
            name: "an interpolation before another interpolation is prose, not a count",
            source: """
                Text("\\(prefix) \\(question)")
                """,
            keys: []),
    ]

    /// The count scan flags exactly what each fixture states, so a clean tree means a clean tree
    /// rather than a scan that stopped reading.
    @Test("CodingStandardsAudit: the count scan's rules", arguments: countScanFixtures)
    func countScanRules(_ fixture: CountScanFixture) {
        let lexed = LexedSource(fixture.source)
        let keys = lexed.literals
            .filter { CopyScan.isInScope($0) && CopyScan.countsBeforeANoun($0) }
            .map { lexed.key(of: $0) }
        #expect(keys == fixture.keys)
    }

    // MARK: - Years never group

    /// No `defaultValue:` or key-taking literal interpolates a bare year.
    ///
    /// Measured on `v2` before #1382 it found exactly its five sites — the Person Analytics caption
    /// (`yearRange.lowerBound`/`upperBound`), the two Series Production VoiceOver values
    /// (`point.coverageEndYear`, `point.printYear`, `step.year`) and the two `startYear`s that were
    /// already Strings — so it carries no allowlist: a String held under a year's name is wrapped
    /// too, because the scan reads the spelling and not the type. It cannot see a year held under
    /// another name, which is why `PersonAnalyticsCopy.rankingSubtitle` has an emitter test as well.
    @Test("CodingStandardsAudit: no user-facing literal interpolates a bare year")
    func yearsAreNeverGrouped() throws {
        let files = try Self.lexedAppSources()
        var interpolations = 0
        var sites: [String] = []
        for (path, lexed) in files {
            for literal in lexed.literals where CopyScan.isInScope(literal) {
                interpolations += literal.segments.filter {
                    if case .interpolation = $0 { return true } else { return false }
                }.count
                for code in CopyScan.bareYears(literal) {
                    sites.append("\(path):\(literal.line) \\(\(code))")
                }
            }
        }
        #expect(files.count >= 450, "Read only \(files.count) Swift file(s): the scan is broken, not the tree clean.")
        // 889 interpolations in scope when measured; the floor sits below it.
        #expect(interpolations >= 750, """
            Only \(interpolations) interpolation(s) in scope: the scan is broken, not the tree clean.
            """)
        #expect(sites.isEmpty, """
            A year interpolated bare into a localized string prints grouped ("1,940"). Wrap it in \
            String(_:) or give it a format (#1382):
            \(sites.joined(separator: "\n"))
            """)
    }

    /// One fixture for the year scan: a snippet and the interpolations it must flag.
    struct YearScanFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// The interpolated code the scan must flag, in source order.
        let flagged: [String]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The year scan's rules, one fixture each.
    static let yearScanFixtures: [YearScanFixture] = [
        YearScanFixture(
            name: "the Person Analytics caption as v2 wrote it",
            source: """
                Text(String(localized: "c", defaultValue: "…documents, \\(yearRange.lowerBound)–\\(yearRange.upperBound). Tap…"))
                """,
            flagged: ["yearRange.lowerBound", "yearRange.upperBound"]),
        YearScanFixture(
            name: "a member ending Year, and a bare year",
            source: """
                String(localized: "d", defaultValue: "Covers through \\(point.coverageEndYear), from \\(year)")
                """,
            flagged: ["point.coverageEndYear", "year"]),
        YearScanFixture(
            name: "an optional chain is still a bare path",
            source: """
                String(localized: "e", defaultValue: "From \\(step?.year)")
                """,
            flagged: ["step?.year"]),
        YearScanFixture(
            name: "a year wrapped in String(_:) passes",
            source: """
                String(localized: "f", defaultValue: "\\(String(startYear))–present")
                """,
            flagged: []),
        YearScanFixture(
            name: "a year given a format passes",
            source: """
                String(localized: "g", defaultValue: "From \\(startYear, format: plain) to \\(endYear.formatted(.number.grouping(.never)))")
                """,
            flagged: []),
        YearScanFixture(
            name: "a duration named for years is a count, not a year",
            source: """
                String(localized: "h", defaultValue: "lag \\(point.lagYears)")
                """,
            flagged: []),
        YearScanFixture(
            name: "a bare Text interpolation groups too",
            source: """
                Text("Since \\(year)")
                """,
            flagged: ["year"]),
        YearScanFixture(
            name: "Text(verbatim:) does not format, so it passes",
            source: """
                Text(verbatim: "\\(year)")
                """,
            flagged: []),
        YearScanFixture(
            name: "a plain Swift string does not format, so it passes",
            source: """
                let span = "\\(startYear)–\\(endYear)"
                """,
            flagged: []),
        // #1478 item 7: the `barePath` conjunct's own fixture. This interpolation's last `.`
        // component is `year`, so the year-name test alone would flag it; only the bare-path test
        // refuses it, because an expression's type cannot be read from its spelling (here the
        // branch it lands on is a String label, which does not group).
        YearScanFixture(
            name: "an expression that ends in a year's name is not a bare path",
            source: """
                String(localized: "j", defaultValue: "Filed \\(isDecade ? decadeLabel : entry.year)")
                """,
            flagged: []),
    ]

    /// The year scan flags exactly what each fixture states.
    @Test("CodingStandardsAudit: the year scan's rules", arguments: yearScanFixtures)
    func yearScanRules(_ fixture: YearScanFixture) {
        let lexed = LexedSource(fixture.source)
        let flagged = lexed.literals.flatMap { CopyScan.bareYears($0) }
        #expect(flagged == fixture.flagged)
    }

    // MARK: - Parentheses hug their text

    /// No `defaultValue:` or key-taking literal puts a space just inside a parenthesis.
    ///
    /// "(of 25+ )" shipped in the co-mention network's footer (#1385); A4 took the space out, so
    /// on `v2` this scan finds nothing and needs no allowlist. Only literal text is read: the
    /// parentheses of an interpolation are code.
    @Test("CodingStandardsAudit: no user-facing literal puts a space just inside a parenthesis")
    func parenthesesHugTheirText() throws {
        let files = try Self.lexedAppSources()
        var withParentheses = 0
        var sites: [String] = []
        for (path, lexed) in files {
            for literal in lexed.literals where CopyScan.isInScope(literal) {
                if literal.segments.contains(where: {
                    if case .text(let text) = $0 { return text.contains("(") } else { return false }
                }) { withParentheses += 1 }
                if CopyScan.spacedParentheses(literal) { sites.append("\(path):\(literal.line)") }
            }
        }
        // 209 in-scope literals with a parenthesis when measured; the floor sits below it.
        #expect(withParentheses >= 180, """
            Only \(withParentheses) in-scope literal(s) carry a parenthesis: the scan is broken, \
            not the tree clean.
            """)
        #expect(sites.isEmpty, """
            A space just inside a parenthesis — "(of 25+ )" (#1385): \(sites.joined(separator: ", "))
            """)
    }

    /// One fixture for the parenthesis scan.
    struct ParenthesisScanFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// Whether the scan must flag it.
        let flagged: Bool
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The parenthesis scan's rules, one fixture each.
    static let parenthesisScanFixtures: [ParenthesisScanFixture] = [
        ParenthesisScanFixture(
            name: "#1385's footer as it shipped",
            source: """
                String(localized: "p", defaultValue: "Showing the top \\(n) co-mentioned people (of \\(total)+ ) by shared-document count.")
                """,
            flagged: true),
        ParenthesisScanFixture(
            name: "#1385's footer as A4 fixed it",
            source: """
                String(localized: "p", defaultValue: "Showing the top \\(n) co-mentioned people (of \\(total)+) by shared-document count.")
                """,
            flagged: false),
        ParenthesisScanFixture(
            name: "a space after an opening parenthesis",
            source: """
                Text("Documents ( all)")
                """,
            flagged: true),
        ParenthesisScanFixture(
            name: "an interpolation's own parentheses are code, not text",
            source: """
                String(localized: "q", defaultValue: "\\(f( x )) documents")
                """,
            flagged: false),
        ParenthesisScanFixture(
            name: "a literal outside any user-facing call is not read",
            source: """
                print("[X] ( debug )")
                """,
            flagged: false),
    ]

    /// The parenthesis scan flags exactly what each fixture states.
    @Test("CodingStandardsAudit: the parenthesis scan's rules", arguments: parenthesisScanFixtures)
    func parenthesisScanRules(_ fixture: ParenthesisScanFixture) {
        let lexed = LexedSource(fixture.source)
        #expect(lexed.literals.contains { CopyScan.spacedParentheses($0) } == fixture.flagged)
    }

    // MARK: - The rules

    /// The three scans' rules over one lexed literal.
    enum CopyScan {

        /// SwiftUI initialisers whose string-literal argument is a `LocalizedStringKey`, which
        /// formats an interpolated number for the locale and never singularises the noun after it.
        static let keyTakingViews: Set<String> = [
            "Text", "Label", "Button", "Section", "Toggle", "LabeledContent", "Link", "Menu",
            "Picker", "NavigationLink",
        ]

        /// SwiftUI modifiers that take a `LocalizedStringKey` the same way.
        static let keyTakingModifiers: Set<String> = [
            "navigationTitle", "navigationSubtitle", "accessibilityLabel", "accessibilityValue",
            "accessibilityHint", "help",
        ]

        /// Plural nouns a count can stand before, each with a singular a count of one needs.
        /// Invariant nouns ("series", "subseries") are left out: they cannot disagree with one.
        static let countNouns: [String] = [
            "documents", "docs", "volumes", "vols", "notes", "references", "cross-references",
            "matches", "results", "collections", "tags", "terms", "summaries", "citations",
            "occurrences", "targets", "footnotes", "persons", "people", "mentions", "searches",
            "units", "scopes", "errors", "links", "records", "sessions", "lines", "rows",
            "regions", "repositories", "quotations", "pairs", "words", "entries", "highlights",
            "candidates", "neighbors", "topics", "lots", "sections", "items", "pages", "subjects",
            "files", "folders", "boxes", "excerpts", "headings", "projects", "visits", "plans",
            "chapters", "compilations", "editors", "clusters", "partners", "spellings", "values",
            "fields", "events", "days", "years", "times", "hours", "minutes", "seconds",
            "characters", "queries", "passages",
            // Review, round 1: each found a live count the first list passed — "and 1 others" on
            // every two-claimant class code, "1 other definitions", "all 1 destinations".
            "others", "places", "definitions", "images", "destinations", "origins", "nodes", "eras",
        ]

        /// Stands in for an interpolation when a literal is matched as text.
        static let interpolationMark = "\u{E000}"

        /// A count placeholder, then what makes it a count: at most one lower-case word and a
        /// countable noun or a `(s)`-hedged word; a runtime `%N$@` noun; or `of them`.
        static let countPattern: NSRegularExpression = {
            let nouns = countNouns.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
            return try! NSRegularExpression(pattern:
                #"(?:%(?:\d+\$)?(?:lld|ld|d)|\#(interpolationMark))"#
                + #"(?:(?:\s+[a-z][a-z-]*)?\s+(?:(?:\#(nouns))\b|[a-z][a-z-]*\(s\))"#
                + #"|\s+%(?:\d+\$)?@|\s+of\s+them\b)"#)
        }()

        /// An interpolation that is an identifier path and nothing else — `year`, `a.b?.year`.
        static let barePath: NSRegularExpression = {
            try! NSRegularExpression(pattern: #"^[A-Za-z_][A-Za-z0-9_]*(?:\??\.[A-Za-z_][A-Za-z0-9_]*)*$"#)
        }()

        /// A path component naming a year or a range's bound.
        static let yearName: NSRegularExpression = {
            try! NSRegularExpression(pattern: #"(?:year|Year|lowerBound|upperBound)$"#)
        }()

        /// A space or tab just inside a parenthesis.
        static let spacedParenthesis: NSRegularExpression = {
            try! NSRegularExpression(pattern: #"\([ \t]|[ \t]\)"#)
        }()

        /// Whether `callee` is a key-taking SwiftUI initialiser (`Text`, `SwiftUI.Text`) or modifier
        /// (`.help`, `x.accessibilityLabel`) — a modifier only as a member call, a view only by its
        /// own name.
        static func isKeyTakingCall(_ callee: String?) -> Bool {
            guard let callee, !callee.isEmpty else { return false }
            let parts = callee.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
            guard let name = parts.last else { return false }
            if keyTakingViews.contains(name) {
                return parts.count == 1 || (parts.count == 2 && parts[0] == "SwiftUI")
            }
            return parts.count >= 2 && keyTakingModifiers.contains(name)
        }

        /// Whether the scans read `literal` at all: a `defaultValue:`, or a key-taking call's own.
        static func isInScope(_ literal: LexedSource.Literal) -> Bool {
            literal.isDefaultValue || isKeyTakingCall(literal.callee)
        }

        /// `literal`'s text with every interpolation replaced by `interpolationMark`.
        static func placeholderText(_ literal: LexedSource.Literal) -> String {
            literal.segments.map { segment -> String in
                switch segment {
                case .text(let text): return text
                case .interpolation: return interpolationMark
                }
            }.joined()
        }

        /// Whether an in-scope `literal` places a count before a countable noun.
        static func countsBeforeANoun(_ literal: LexedSource.Literal) -> Bool {
            guard isInScope(literal) else { return false }
            let text = placeholderText(literal)
            return countPattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        }

        /// The bare year paths an in-scope `literal` interpolates. `Text(verbatim:)` is exempt:
        /// it does not format what it interpolates.
        static func bareYears(_ literal: LexedSource.Literal) -> [String] {
            guard literal.isDefaultValue
                    || (isKeyTakingCall(literal.callee) && !literal.calleeIsVerbatim) else { return [] }
            var found: [String] = []
            for case .interpolation(let raw) in literal.segments {
                let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard barePath.firstMatch(in: code, range: NSRange(code.startIndex..., in: code)) != nil,
                      let last = code.components(separatedBy: ".").last,
                      yearName.firstMatch(in: last, range: NSRange(last.startIndex..., in: last)) != nil
                else { continue }
                found.append(code)
            }
            return found
        }

        /// Whether an in-scope `literal`'s text puts a space just inside a parenthesis.
        static func spacedParentheses(_ literal: LexedSource.Literal) -> Bool {
            guard isInScope(literal) else { return false }
            return literal.segments.contains { segment in
                guard case .text(let text) = segment else { return false }
                return spacedParenthesis.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
            }
        }
    }

    // MARK: - The baseline

    /// Entries in `countCopyBaseline`. Equal to its size, so a PR that adds an entry must also
    /// raise this, in plain sight. Lower it with every entry deleted. Row L139 (#2229) emptied the
    /// list, so it is 0: a count the scan flags now fails at once.
    static let countCopyBaselineCeiling = 0

    /// Entries in `countScanFalsePositives`, pinned like the baseline's ceiling.
    static let countScanFalsePositivesCeiling = 5

    /// The five flagged literals whose interpolation is not a count, each with the reason.
    static let countScanFalsePositives: [String: String] = [
        "../FRUSCoreKit/Search/SearchScreenCopy.swift | search.empty.oneEmpty":
            #"the interpolation is a search term and "matches" is its verb: "\(text) matches no document""#,
        "../FRUSCoreKit/Search/SearchScreenCopy.swift | search.empty.onlyTerm":
            #"the interpolation is a search term and "matches" is its verb, oneEmpty's sentence without its second (L122)"#,
        "../FRUSCoreKit/Search/SearchScreenCopy.swift | search.empty.everyMatchExcluded":
            #"the interpolation is a search term and "matches" is its verb: "\(term) matches documents on its own" (1.1's copy pass)"#,
        "Browser/SubjectIndexView.swift | subjects.detail.browseArea":
            #"the interpolation is a subject area's name: "All \(subject.subcategory) subjects""#,
        "Browser/WhatsNewRow.swift | browser.whatsNew.chapters.published":
            #"the interpolation is the chapters' titles as a list: "the \(names) chapters", "the Argentina and Venezuela chapters" (L133)"#,
    ]

    /// Count literals the tree held when the scan was written, less the ones #1374, #1382 and
    /// #1422 name, which were routed through `CountCopy` in the same change. Keyed by file (under
    /// `FRUSExplorer/`, a kit file as `../FRUSCoreKit/…`) and string key — a bare `Text`'s key is its
    /// own text — never by line. An entry whose file moved keeps its string under the new path.
    ///
    /// **This list only shrinks.** Route an entry through `CountCopy`, delete it here and lower
    /// `countCopyBaselineCeiling`. Never add one for a new string. The one exception is the rule
    /// itself learning to see more: review, round 1 widened it and listed three literals it found
    /// that need new copy rather than a second form, each with its reason beside it, while fixing
    /// the other 19 it found and five listed entries — so the ceiling still went down, 311 to 309.
    /// Merging #1364 took it to 307: that change moved two listed Subseries-tile captions out of
    /// `CorpusView` and added two more, and all four were routed rather than re-listed. An iPad pass
    /// over the fixed screens took it to 303: the Archival all-units button and sheet header, and the
    /// Archives Visit coverage lines, sat beside strings the round had fixed. #1467 took it to 302:
    /// the Archival network's partner sentence was rewritten as four `CountCopy` sentences. Lane WB
    /// took it to 299: the network dock's summary went through `CountCopy` in the owner's wording
    /// (#1478), and the keyword fallback's two unscored sentences moved into `SemanticUnscoredCopy`
    /// beside the Meaning mode's, whose entries keep them listed (#1527). Its review round 1 took it
    /// to 297: those two kept sentences go through `CountCopy` too, as `.v2` keys in the owner's
    /// wording, because "1 possible matches in 1 volumes" was their most common case. The owner's
    /// close-out pass took it to 294 (#1478): the Word Cloud export's stop-lists sentence and the
    /// Archival ranking export's Scope sentence go through `CountCopy` in the owner's wording, and
    /// the Cited Over Time export's timeline sentence states no era count. #1506 took it to 293: the
    /// Citation Lookup Batch summary was rebuilt with a best-guess bucket (`BatchCitationOutcome.summary`),
    /// its citation and best-guess counts through `CountCopy`. Lane HYG took it to 291 by deleting two
    /// views nothing constructed, each with one listed string: `GlobalContextView`'s documents-accessed
    /// label and `PromptsListView`'s summary count (#1484). Related Documents took it to 290 and then
    /// 286: its pool-cut footer (#1586), and the four counts of its Beyond your library section, which
    /// go through `CountCopy` in `RelatedDocumentsCounts` (#1618). #1643 took it to 280: the Archival
    /// network dock's partner sentence, which sits beside the two that issue names and has their gap
    /// ("1 collections share"), and Browse ▸ Archives' five: the count beside a class row and the two
    /// accessories of each drill list, which `ArchivesAxis.volumeAccessory` writes now. #1683 took it
    /// to 278 (its caveats' entry in the version history). #1761 took it to 273: Cross-Reference
    /// Analytics' excluded-references caption ("1 unresolvable references are excluded"), the
    /// Administrations index row's two counts and its VoiceOver label ("1 vols"), and a working
    /// corpus's coverage line, which printed its counts ungrouped. #1756 took it to 272: the
    /// Administrations drill's caption, re-keyed when the drill was put in the order of its own
    /// counts, says its volume count through `CountCopy` ("1 volumes" on George H. W. Bush's drill).
    /// L94 took it from 270 to 269: the cross-reference graph's banner over the documents that cite one
    /// from volumes not on the device (#788's), "1 documents in 1 volumes" on the Mac sitting of
    /// 2026-12-03, says its counts through `CountCopy`. L103 took it from 269 to 268: Browse ▸ Subseries'
    /// row's VoiceOver label, "Subseries 1989-92, 1 volumes" on the 40 subseries of one volume, says its
    /// count through `CountCopy`, re-keyed `.v2`. L110 took it from 268 to 263: four more VoiceOver labels L103
    /// found by reading, a scope's row ("1 volumes"), a working corpus's ("1 documents"), a person's mentions
    /// ("1 mentions") and Archival Neighbors ("1 indexed documents"), and the semantic map's region list ("1
    /// regions covering 1 documents"), say their counts through `CountCopy`, each under a new key. L118 took it
    /// from 263 to 260: the Flows export's Coverage, Excluded and unprinted Scope lines, which counted "the volumes
    /// in the series" with no day (the owner's answer 260), count "the volumes counted" under new keys, the volumes
    /// through `CountCopy` and the other counts grouped; and from 260 to 258: Your Library's Scope line, which
    /// counted "volumes in the series", counts the volumes FRUS Explorer offers, and About the Series' corpus line,
    /// which counted "all N cataloged volumes of the series", says what each dashboard counts and when (answers 261
    /// and 263), each under new keys with its counts through `CountCopy`. Copy-3 took it from 255 to 252: the semantic
    /// map's export said "covering all 314616 documents", "140 regions cover 226557 documents" and "12000 × 9000 grid
    /// units in view" with no commas, and says them grouped under new keys, the documents through `CountCopy`.
    /// Copy-6m took it from 252 to 248: Add Documents' toast, the collection preview's cap notice, the concordance's
    /// count over a page and a search's volume scope wrote their counts ungrouped, and say them through `CountCopy`, or
    /// grouped, under new keys. 1.1's copy pass took it from 248 to 240 (its three entries in the version history). L139
    /// took it from 240 to 0 (#2229): every entry left had printed a plural at one, "1 volumes" or "1 documents", and each
    /// now has a singular through `CountCopy.phrase`, with a verb or pronoun the count governs agreeing with it and "all",
    /// "none" and "1 of them" giving way at one (the owner's answer 668), and four zeros said in sentences of their own
    /// (answer 669). Each re-keyed string's two forms are `.one` and `.many`, named from its old key without its
    /// format tokens, and a key that already named its plural form (`.many`, `.other`) keeps that name, without them,
    /// for its many form.
    static let countCopyBaseline: [String] = []
}

// MARK: - The Mac never says tap (#1380)

/// No text the Mac compiles tells the reader to tap (#1380).
///
/// On the Mac the reader clicks, but Archival, Person, Cross-Reference, Semantic and Corpus
/// Analytics, Chronology, Source Explorer, Saved Searches and the graph windows told them to "tap":
/// each was one `defaultValue` both platforms show, or — in two cases — a string only the Mac
/// compiles. A sentence that reads right on both platforms now says "select"; where a button is
/// named ("click Search", "click Show") the Mac branch has a key of its own, because two
/// `String(localized:)` calls sharing a key with different default values collide; and the
/// `hand.tap` glyph beside a chart's hint is `FRUSTheme.selectGlyph`, a clicking pointer on the Mac.
///
/// ## How it reads
/// Every Swift file under `FRUSExplorer/` and `FRUSCoreKit/`, through `LexedSource`, with each literal's line decided
/// by ``CompilationBranches`` as the Mac compiles it — the walk the segmented-picker and Mac sheet
/// audits read through `MaskedSwift.compiled(for:)`. `os(iOS)` and `canImport(UIKit)` are iOS-only;
/// `os(macOS)`, `!os(iOS)`, `canImport(AppKit)` and ungated code compile for the Mac; `#else`
/// flips; blocks nest; and a gate around a whole file, like `SupportingViews.swift`'s, counts. A
/// condition it cannot decide (`DEBUG`) is read as compiled, because a Mac build can ship it.
///
/// A literal is read when `CopyScan.isInScope` reads it — a `defaultValue:`, or a key-taking
/// SwiftUI call's own literal such as `Text("…")` or `.accessibilityHint("…")` — whether written
/// on one line or as a `"""` block, and it is matched whole, by the call's balanced parentheses,
/// never by a window of lines. An SF Symbol's name (`systemImage:`, `systemName:`) is not text. A
/// literal fails when its text says `tap`, `taps`, `tapped` or `tapping` as a word, in any case,
/// and no clause of it that says so also says "click": "Tap or click a bar" covers both platforms,
/// while "Tap to see details; right-click or long-press for actions" still told a Mac VoiceOver
/// user to tap for details, which is why the rule is the clause and not the literal #1380 first
/// proposed — that hint is one of the sites #1380 lists, and the literal rule passed it.
///
/// The Research Guide is read too, though none of it is in `CopyScan`'s scope: its prose is a table
/// of plain literals — a page's title and subtitle, a section's heading, paragraphs and bullets, all
/// arguments of `EducationPage(…)` or `EducationSection(…)` — which the Mac shows in its Help ▸ FRUS
/// Research Guide window. A literal whose innermost call is one of those two is read, except an
/// `id:`, which is a name and not text. Review, round 1 added this: the guide's "Most of those
/// become a filter with one tap" had passed a scan that could not see it.
///
/// Separately, no literal the Mac compiles names `hand.tap` or a variant of it, in scope or not:
/// `Image(systemName:)` is not a key-taking call, and the co-mention dock drew the glyph through it.
///
/// ## The exceptions, and why each holds
/// A string the Mac compiles but never shows says "tap" harmlessly, and ``macTapExceptions`` lists
/// each with its reason. Every reason is a fact the tree test checks (``MacTapGuard``), so wiring an
/// excused view into the Mac fails it rather than leaving the Mac showing "tap": no code the Mac
/// compiles constructs the view or tip, the text is drawn only inside `if <flag> {` whose Mac branch
/// is `false`, or each clause saying tap names the Mac's own gesture too.
///
/// ## What it cannot see
/// - A string built as a plain Swift `String` and handed to a view later, outside `defaultValue:`,
///   the key-taking calls and the guide's two initialisers — the same limit the count scan states
///   above.
/// - A view constructed other than by its name — `.init(…)` against an inferred type, or a factory
///   that returns it — which the construction check does not count.
/// - What a rendered Mac window says. This is a source scan, so it gives the same result on every
///   test destination, iPhone and iPad alike, and it fails when the SOURCE regains a Mac "tap";
///   the proof that a window reads "click" is the window opened on a Mac, the owner's check.
///
/// Version history:
///   1.0 — 2026-09-25: #1380
///   1.1 — 2026-09-25: #1380 review, round 1 — the scan reads the Research Guide's prose, and each
///         exception carries a ``MacTapGuard`` the tree test checks
extension CodingStandardsAuditTests {

    // MARK: Tree tests

    /// No literal the Mac compiles tells the reader to tap, and none names the `hand.tap` glyph,
    /// except the ones ``macTapExceptions`` lists, each of whose reasons is checked here.
    ///
    /// Measured on `v2` at `1a4506c9`, before the fix: 483 files, 6,710 in-scope literals of which
    /// 6,200 compile for the Mac, 30 flagged literals and three `hand.tap` glyphs. The 30 are the 22
    /// sites #1380 lists as wrong (the hint at the old `CrossReferenceGraphView.swift:742`
    /// included), the one it names as right for both platforms, and seven it did not find; the fix
    /// took 23 of them, and ``macTapExceptions`` holds the other seven. The Research Guide, read
    /// from review round 1, adds 105 literals, and flagged one more: the facet sentence.
    @Test("CodingStandardsAudit: no text the Mac compiles tells the reader to tap (#1380)")
    func macTextNeverSaysTap() throws {
        let files = try Self.lexedAppSources()
        var total = MacTapScan.FileResult()
        var flagged: [String: [String]] = [:]
        var sitesByKey: [String: [(path: String, site: MacTapScan.Site)]] = [:]
        var glyphs: [String] = []
        for (path, lexed) in files {
            let result = MacTapScan.scan(lexed)
            total.literalsRead += result.literalsRead
            total.literalsCompiled += result.literalsCompiled
            total.guideLiteralsRead += result.guideLiteralsRead
            total.literalEvents.merge(result.literalEvents, uniquingKeysWith: +)
            total.lineEvents.merge(result.lineEvents, uniquingKeysWith: +)
            for site in result.sites {
                flagged["\(path) | \(site.key)", default: []].append("\(path):\(site.line) — \(site.text)")
                sitesByKey["\(path) | \(site.key)", default: []].append((path, site))
            }
            glyphs += result.glyphs.map { "\(path):\($0)" }
        }

        // A moved root, a lexer that stopped recording literals, or a tracker that decided every
        // line one way would make the checks below vacuous. Measured when the scan was written:
        // 483 files, 6,710 literals read, 6,200 compiled for the Mac and 510 not; and, from review
        // round 1, 105 Research Guide literals.
        #expect(files.count >= 450, "Read only \(files.count) Swift file(s): the scan is broken, not the tree clean.")
        #expect(total.literalsRead >= 6_000, "Read only \(total.literalsRead) in-scope literal(s).")
        #expect(total.guideLiteralsRead >= 90, """
            Read only \(total.guideLiteralsRead) Research Guide literal(s): the scan has stopped \
            reading EducationPage and EducationSection, whose prose the Mac shows in its own window.
            """)
        #expect(total.literalsCompiled >= 5_500,
                "Only \(total.literalsCompiled) literal(s) compile for the Mac: the tracker is dropping code.")
        #expect(total.literalsRead - total.literalsCompiled >= 300, """
            Only \(total.literalsRead - total.literalsCompiled) literal(s) are iOS-only: the tracker \
            is keeping code the Mac does not compile.
            """)
        // Every gate kind, entered: a tracker that stopped recognising one reads its code as
        // `other` (or as ungated), and that kind's count falls to zero here rather than passing.
        for gate in MacTapScan.Gate.required {
            #expect(total.lineEvents[gate, default: 0] > 0, """
                No line of code under \(gate) was decided. Either the tracker stopped recognising \
                it, or the tree no longer holds such a gate — only then drop it from Gate.required.
                """)
        }
        // And every kind the tap decision turns on holds literals: read ungated and under a Mac
        // gate, skipped under an iOS one and under the `#else` of a Mac one, read inside a
        // file-wide gate. (`canImport(UIKit)` and `canImport(AppKit)` guard no in-scope literal
        // today, so they are held by their lines above and by `compilationBranchRules`.)
        for gate in [MacTapScan.Gate.ungated, .iOS, .macOS, .elseOfMacOS, .fileWide] {
            #expect(total.literalEvents[gate, default: 0] > 0, "No in-scope literal was read under \(gate).")
        }

        let exempt = Set(Self.macTapExceptions.keys)
        let new = Set(flagged.keys).subtracting(exempt).sorted()
        let stale = exempt.subtracting(flagged.keys).sorted()
        #expect(new.isEmpty, """
            Text the Mac compiles tells the reader to tap (#1380). Use one wording that reads on \
            both platforms ("Select a bar …"); where a control is named, branch with #if os(macOS) \
            and give the Mac text a key of its own (a shared key with two default values collides):
            \(new.flatMap { flagged[$0] ?? [] }.joined(separator: "\n"))
            """)
        #expect(stale.isEmpty, """
            macTapExceptions lists text the scan no longer flags — fixed, re-keyed or moved. \
            Delete it: \(stale.joined(separator: ", "))
            """)
        #expect(glyphs.isEmpty, """
            The Mac compiles the hand.tap glyph (#1380). Use FRUSTheme.selectGlyph, a clicking \
            pointer on the Mac: \(glyphs.joined(separator: ", "))
            """)

        // Each exception's reason, checked (review, round 1). An exception whose reason stopped
        // holding would excuse text the Mac now shows, so each is a failure naming the reason.
        let types = Set(Self.macTapExceptions.values.compactMap(\.holds.constructedType))
        let constructions = MacTapScan.constructionSites(of: types, in: files)
        let lexedByPath = Dictionary(files.map { ($0.path, $0.source) }, uniquingKeysWith: { first, _ in first })
        var checked = 0
        for key in Set(flagged.keys).intersection(exempt).sorted() {
            guard let exception = Self.macTapExceptions[key] else { continue }
            for (path, site) in sitesByKey[key] ?? [] {
                guard let lexed = lexedByPath[path] else { continue }
                checked += 1
                let failure = MacTapScan.failure(of: exception.holds, site: site, path: path,
                                                 in: lexed, constructions: constructions)
                #expect(failure == nil, """
                    macTapExceptions excuses "\(key)" because \(exception.reason) — which no longer \
                    holds, so the Mac may show it: \(failure ?? "")
                    """)
            }
        }
        // Each exception's check ran on at least one site, and the construction matcher found the
        // excused types where they are built: measured in review round 1, seven sites — CorpusView
        // four times in BrowserView, EdgeTapNavigationTip twice in DocumentView and once in the
        // registry's allTips, PromptsListView nowhere. Six since lane HYG (2026-10-01), which
        // deleted PromptsListView with its exception (#1484) and `BrowserView.splitLayout`, the
        // fourth CorpusView construction.
        #expect(checked >= Self.macTapExceptions.count,
                "Checked \(checked) exception site(s) for \(Self.macTapExceptions.count) exceptions.")
        #expect(constructions.values.joined().count > 0, """
            No construction of \(types.sorted().joined(separator: ", ")) was found anywhere: the \
            construction matcher is broken, not the tree clean.
            """)
    }

    /// Strings compiled for the Mac that say "tap" and are never shown there, each with the reason
    /// and the check that the reason still holds. Keyed by file (under `FRUSExplorer/`) and string
    /// key. An entry the scan stops flagging fails the tree test, so the list cannot outlive the
    /// strings it excuses, and an entry whose check fails fails it too, so it cannot outlive its
    /// reason.
    static let macTapExceptions: [String: MacTapException] = [
        "App/DiscoveryTips.swift | tip.edgeTap.title": MacTapException(
            reason: "no code the Mac compiles constructs EdgeTapNavigationTip but the registry's "
                + "allTips, which re-arms it and draws nothing — its one anchor is the iOS-only "
                + "DocumentView.swift — and an edge tap is a touch gesture",
            holds: .neverConstructedOnMac("EdgeTapNavigationTip", except: "App/DiscoveryTips.swift")),
        "App/DiscoveryTips.swift | tip.edgeTap.message": MacTapException(
            reason: "it is the same tip's message",
            holds: .neverConstructedOnMac("EdgeTapNavigationTip", except: "App/DiscoveryTips.swift")),
        "Browser/CorpusView.swift | browser.corpus.people.help": MacTapException(
            reason: "no code the Mac compiles constructs CorpusView — BrowserView, #if os(iOS) "
                + "whole, is its only constructor",
            holds: .neverConstructedOnMac("CorpusView")),
        "Browser/CorpusView.swift | browser.corpus.subjects.help": MacTapException(
            reason: "it is the same view's other tooltip",
            holds: .neverConstructedOnMac("CorpusView")),
        "Settings/SettingsView.swift | settings.display.reading.footer.iphone": MacTapException(
            reason: "it is drawn only inside `if isPhone {`, and isPhone's Mac branch is `false`",
            holds: .drawnOnlyWhen("isPhone")),
        "CrossReference/CrossReferenceGraphView.swift | graph.info.edges.body": MacTapException(
            reason: "\"Hover over or tap the middle of a line\" names the Mac's gesture beside the "
                + "touch one, so it reads right on both (#1380 says so)",
            holds: .namesMacGesture("hover")),
    ]

    /// One string the Mac compiles and never shows, and the fact that keeps it off the Mac.
    struct MacTapException: Sendable {
        /// Why the Mac never shows it, as the failure message quotes it.
        let reason: String
        /// The same reason, in a form the tree test checks.
        let holds: MacTapGuard
    }

    /// The facts an exception rests on, each checkable by a source scan.
    enum MacTapGuard: Sendable, Equatable {
        /// No line the Mac compiles constructs the type — its name directly followed by `(` in
        /// code — outside the named file, whose constructions are not displays.
        case neverConstructedOnMac(String, except: String? = nil)
        /// The literal's innermost block opens `if <flag> {`, and the flag, declared in the same
        /// file as `var <flag>: Bool { … }`, has `false` as its whole body on the Mac.
        case drawnOnlyWhen(String)
        /// Every clause of the literal that says tap also names this word, the Mac's own gesture.
        case namesMacGesture(String)

        /// The type a construction check reads, if this is one.
        var constructedType: String? {
            if case .neverConstructedOnMac(let type, _) = self { return type }
            return nil
        }
    }

    /// The Mac branches #1380 added where a control is named, each with the iOS text it must not
    /// change: the iOS key keeps its text on iOS, and on the Mac the Mac key compiles once and the
    /// iOS key not at all, in the variant's own file; and the Mac key compiles for iOS in NO file of
    /// the tree. That last read was the variant's own file alone until review round 1 of lane GRAPH,
    /// which found the graph's Mac key, "Open in Main Window", compiled for iOS one file over, in
    /// the reference list's row menu (`ReferenceListPanel.swift`).
    @Test("CodingStandardsAudit: #1380's Mac wording never reaches iOS, and iOS keeps its own")
    func macClickVariantsStayOffIOS() throws {
        var read = 0
        for variant in Self.macClickVariants {
            let url = Self.copyScanSourceRoot.appendingPathComponent(variant.file)
            let lexed = LexedSource(try String(contentsOf: url, encoding: .utf8))
            func compiled(_ key: String, on platform: CompilationBranches.Platform) -> [LexedSource.Literal] {
                let branches = CompilationBranches(masked: lexed.masked, platform: platform)
                return lexed.literals.filter {
                    $0.isDefaultValue && lexed.key(of: $0) == key && branches.line($0.line)?.compiled != false
                }
            }
            let iOSText = compiled(variant.iOSKey, on: .iOS)
            read += iOSText.count
            #expect(iOSText.map(\.sourceText) == [variant.iOSText],
                    "\(variant.file): iOS must keep \(variant.iOSKey) as it was, once")
            #expect(compiled(variant.macKey, on: .iOS).isEmpty,
                    "\(variant.file): \(variant.macKey) compiles for iOS — the Mac wording leaks")
            #expect(compiled(variant.macKey, on: .macOS).count == 1,
                    "\(variant.file): the Mac must compile \(variant.macKey) once")
            #expect(compiled(variant.iOSKey, on: .macOS).isEmpty,
                    "\(variant.file): the Mac still compiles \(variant.iOSKey), the iOS wording")
        }
        #expect(read == Self.macClickVariants.count, "Read \(read) iOS strings for \(Self.macClickVariants.count) variants.")
        // Every file, not only the variant's own: a Mac key declared anywhere iOS compiles shows
        // iPhone and iPad the Mac's wording (review round 1 of lane GRAPH).
        let macKeys = Set(Self.macClickVariants.map(\.macKey))
        var files = 0
        var leaks: [String] = []
        for (path, lexed) in try Self.lexedAppSources() {
            files += 1
            let iOS = CompilationBranches(masked: lexed.masked, platform: .iOS)
            for literal in lexed.literals where literal.isDefaultValue
                && macKeys.contains(lexed.key(of: literal)) && iOS.line(literal.line)?.compiled != false {
                leaks.append("\(path):\(literal.line) \(lexed.key(of: literal))")
            }
        }
        #expect(files >= 400, "Read only \(files) Swift file(s): the scan is broken, not the tree clean.")
        #expect(leaks.isEmpty, """
            A Mac key compiles for iOS, so iPhone and iPad show the Mac's wording; use the variant's \
            per-platform name: \(leaks.joined(separator: ", "))
            """)
    }

    /// The reference list's row menu names its open item as the graph's node menu does (#1481, the
    /// owner's decision D9). Both call the same `openDocument`, which opens the document in the
    /// main window on the Mac and pushes it inside the graph on iOS, so both take
    /// `CrossReferenceGraphView.openDocumentActionName`: "Open in Main Window" on the Mac, "View
    /// Document" on iPhone and iPad. The row read "Open in Main Window" on iOS too until review
    /// round 1 of lane GRAPH (measured on an iPhone 17 simulator, iOS 26.5, in the graph sheet's
    /// List mode).
    ///
    /// Version history:
    ///   1.0 — 2026-10-01: lane GRAPH review round 1 (#1481)
    @Test("CodingStandardsAudit: the reference list's open item takes the node menu's per-platform name (#1481)")
    func referenceListOpenItemSharesTheNodeMenuName() throws {
        /// The file's code, with its comments and string literals masked.
        func code(_ file: String) throws -> String {
            let url = Self.copyScanSourceRoot.appendingPathComponent(file)
            return String(decoding: LexedSource(try String(contentsOf: url, encoding: .utf8)).masked,
                          as: UTF8.self)
        }
        let list = try code("CrossReference/ReferenceListPanel.swift")
        #expect(list.ranges(of: "Label(CrossReferenceGraphView.openDocumentActionName").count == 1, """
            ReferenceListPanel's row menu does not label its open item \
            `CrossReferenceGraphView.openDocumentActionName` once (#1481)
            """)
        let graph = try code("CrossReference/CrossReferenceGraphView.swift")
        #expect(graph.ranges(of: "Label(Self.openDocumentActionName").count == 1, """
            the graph's node menu does not label its open item `Self.openDocumentActionName` once
            """)
    }

    /// One control-naming sentence with a Mac branch of its own.
    struct MacClickVariant: Sendable {
        /// The file, under `FRUSExplorer/`.
        let file: String
        /// The key iOS keeps.
        let iOSKey: String
        /// The Mac branch's own key.
        let macKey: String
        /// iOS's text, unchanged by #1380, as the source spells it.
        let iOSText: String
    }

    /// The sentences that name a control, and so read "tap" on iOS and "click" on the Mac.
    static let macClickVariants: [MacClickVariant] = [
        // Row Copy-2a (the owner's answer 266) re-keyed both pairs `.v2`, each platform's text as it was but for what it
        // counts: the volumes and the documents indexed on this device, where they read "across the FRUS corpus" and
        // "every corpus document" (`deviceCountLinesSayWhatTheyCount`).
        MacClickVariant(file: "Analytics/AnalyticsView.swift",
                        iOSKey: "analytics.prompt.detail.v2", macKey: "analytics.prompt.detail.mac.v2",
                        iOSText: "Type a keyword and tap Search to chart its frequency across the volumes you’ve indexed."),
        MacClickVariant(file: "Chronology/ChronologyView.swift",
                        iOSKey: "chronology.prompt.detail.v2", macKey: "chronology.prompt.detail.mac.v2",
                        iOSText: "Pick a start and end date, then tap Show to browse every indexed document from that period."),
        // Row L169 (the owner's answer 738): Search has no bookmark button on iPhone or iPad, so iOS's names the menu that
        // holds the command. The Mac's names its button, which is there.
        MacClickVariant(file: "Search/SavedSearchesView.swift",
                        iOSKey: "savedSearches.empty.detail", macKey: "savedSearches.empty.detail.mac",
                        iOSText: "After you run a search, open the More menu (•••) and tap Save this search. You can then run it again from here."),
        // #1481 (lane GRAPH, the owner's decision D9): the graph node menu's open item. Not a tap
        // and a click but the same split, for the same reason — each platform's text names what its
        // control does. The Mac's opens the document in the main window and keeps its key; iOS
        // pushes it inside the graph's own navigation stack, where the info panel's own button
        // already reads "View Document".
        MacClickVariant(file: "CrossReference/CrossReferenceGraphView.swift",
                        iOSKey: "graph.contextMenu.openDocument.ios", macKey: "graph.contextMenu.openDocument",
                        iOSText: "View Document"),
        // #1481 (lane WB): the graph's "Navigating the graph". Here the Mac keeps the key and the
        // touch text is the new one, as the owner's EditableContent pass placed them; its review
        // round 1 made the touch text say "Tap", which `iOSTextNeverSaysClick` now requires.
        // Decision 191 (L26, index version 76) named the Subject-Numeric file in its third
        // paragraph, whose citations the graph draws as class nodes from that version.
        MacClickVariant(file: "CrossReference/CrossReferenceGraphView.swift",
                        iOSKey: "graph.info.interact.body.ios", macKey: "graph.info.interact.body.v2",
                        iOSText: #"Tap a node to see its details. Long-press to recenter the graph on that document or open it. Use pinch-to-zoom and drag to pan.\n\nTeal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).\n\nThis graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess."#),
    ]

    /// #1464 (lane WB, the owner's option (a)): an unnamed collection reads "Untitled Collection"
    /// on every surface. Project Home's two rows were the only ones spelling it with a small c.
    @Test("CodingStandardsAudit: no surface calls an unnamed collection \"Untitled collection\" (#1464)")
    func untitledCollectionIsCapitalized() throws {
        let files = try Self.lexedAppSources()
        var lowerCase: [String] = []
        var capitalized = 0
        for (path, lexed) in files {
            for literal in lexed.literals where literal.isDefaultValue {
                if literal.sourceText.caseInsensitiveCompare("Untitled collection") == .orderedSame {
                    if literal.sourceText == "Untitled Collection" {
                        capitalized += 1
                    } else {
                        lowerCase.append("\(path):\(literal.line) \(lexed.key(of: literal))")
                    }
                }
            }
        }
        // A scan that found none would be reading nothing. Since #1464's code half (lane EXPORT) every
        // list row prints through `CollectionEditorNaming.listName`, so four defaults remain, each where
        // a collection is NAMED rather than listed: the title rule (FRUSCoreKit's
        // `CollectionEditorNaming.swift` since FRUS Explorer Light's S18a) and Duplicate's base name
        // (`Models/Collection.swift`), the name a kept new collection is saved under
        // (`CollectionEditorView.swift`) and the Mac name field's placeholder
        // (`MacCollectionManagerView.swift`). `CollectionListNameTests` pins those four sites by file.
        #expect(capitalized >= 4, "found only \(capitalized) \"Untitled Collection\" defaults")
        #expect(lowerCase.isEmpty, """
            An unnamed collection is "Untitled Collection" everywhere else (#1464):
            \(lowerCase.joined(separator: "\n"))
            """)
    }

    // MARK: Fixtures — the conditional-compilation tracker

    /// One fixture for ``CompilationBranches``: a snippet whose line holding `probe` is decided.
    struct CompilationFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source; exactly one line holds `probe`.
        let source: String
        /// Whether the Mac compiles the probe line (`nil`: undecidable, kept).
        let mac: Bool?
        /// Whether iOS compiles it.
        let iOS: Bool?
        /// The gate kinds the scan counts the line under, as the Mac reads it.
        let gates: [MacTapScan.Gate]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// One fixture per gate kind, and one per conjunct of a compound condition.
    static let compilationFixtures: [CompilationFixture] = [
        CompilationFixture(name: "ungated code compiles for both",
                           source: "let probe = 1", mac: true, iOS: true, gates: [.ungated]),
        CompilationFixture(name: "os(iOS) is iOS-only",
                           source: "let a = 0\n#if os(iOS)\nlet probe = 1\n#endif", mac: false, iOS: true, gates: [.iOS]),
        CompilationFixture(name: "canImport(UIKit) is iOS-only",
                           source: "let a = 0\n#if canImport(UIKit)\nlet probe = 1\n#endif", mac: false, iOS: true, gates: [.uiKit]),
        CompilationFixture(name: "os(macOS) is the Mac's",
                           source: "let a = 0\n#if os(macOS)\nlet probe = 1\n#endif", mac: true, iOS: false, gates: [.macOS]),
        CompilationFixture(name: "!os(iOS) is the Mac's",
                           source: "let a = 0\n#if !os(iOS)\nlet probe = 1\n#endif", mac: true, iOS: false, gates: [.notIOS]),
        CompilationFixture(name: "canImport(AppKit) is the Mac's",
                           source: "let a = 0\n#if canImport(AppKit)\nlet probe = 1\n#endif", mac: true, iOS: false, gates: [.appKit]),
        CompilationFixture(name: "#else flips an iOS branch to the Mac",
                           source: "let a = 0\n#if os(iOS)\nlet a = 1\n#else\nlet probe = 1\n#endif",
                           mac: true, iOS: false, gates: [.elseOfIOS]),
        CompilationFixture(name: "#else flips a Mac branch to iOS",
                           source: "let a = 0\n#if os(macOS)\nlet a = 1\n#else\nlet probe = 1\n#endif",
                           mac: false, iOS: true, gates: [.elseOfMacOS]),
        CompilationFixture(name: "#elseif canImport(AppKit) after canImport(UIKit) is the Mac's",
                           source: "let a = 0\n#if canImport(UIKit)\nlet a = 1\n#elseif canImport(AppKit)\nlet probe = 1\n#endif",
                           mac: true, iOS: false, gates: [.appKit]),
        CompilationFixture(name: "a Mac gate nested in an iOS one compiles nowhere",
                           source: "let a = 0\n#if os(iOS)\n    #if os(macOS)\n    let probe = 1\n    #endif\n#endif",
                           mac: false, iOS: false, gates: [.macOS, .nested]),
        CompilationFixture(name: "DEBUG nested in a Mac gate is undecided on the Mac, off on iOS",
                           source: "let a = 0\n#if os(macOS)\n#if DEBUG\nlet probe = 1\n#endif\n#endif",
                           mac: nil, iOS: false, gates: [.other, .nested]),
        CompilationFixture(name: "a gate around all but the imports is file-wide",
                           source: "import SwiftUI\n\n#if os(macOS)\nlet probe = 1\n#endif // os(macOS)\n",
                           mac: true, iOS: false, gates: [.macOS, .fileWide]),
        CompilationFixture(name: "a gate with code after it is not file-wide",
                           source: "import SwiftUI\n#if os(macOS)\nlet probe = 1\n#endif\nlet b = 2",
                           mac: true, iOS: false, gates: [.macOS]),
        CompilationFixture(name: "os(iOS) && DEBUG — the first conjunct decides the Mac",
                           source: "let a = 0\n#if os(iOS) && DEBUG\nlet probe = 1\n#endif", mac: false, iOS: nil, gates: [.other]),
        CompilationFixture(name: "DEBUG && os(iOS) — the second conjunct decides the Mac",
                           source: "let a = 0\n#if DEBUG && os(iOS)\nlet probe = 1\n#endif", mac: false, iOS: nil, gates: [.other]),
        CompilationFixture(name: "os(macOS) || DEBUG — one disjunct decides the Mac",
                           source: "let a = 0\n#if os(macOS) || DEBUG\nlet probe = 1\n#endif", mac: true, iOS: nil, gates: [.other]),
        CompilationFixture(name: "!os(macOS) is iOS's",
                           source: "let a = 0\n#if !os(macOS)\nlet probe = 1\n#endif", mac: false, iOS: true, gates: [.other]),
        CompilationFixture(name: "a #if in a comment or a string is not a directive",
                           source: "// #if os(iOS)\nlet s = \"\"\"\n#if os(iOS)\n\"\"\"\nlet probe = 1",
                           mac: true, iOS: true, gates: [.ungated]),
    ]

    /// ``CompilationBranches`` decides each fixture's probe line as stated, on both platforms, and
    /// the scan files it under the stated gate kinds.
    @Test("CodingStandardsAudit: the conditional-compilation tracker's rules", arguments: compilationFixtures)
    func compilationBranchRules(_ fixture: CompilationFixture) throws {
        let lexed = LexedSource(fixture.source)
        let probe = try #require(fixture.source.split(separator: "\n", omittingEmptySubsequences: false)
            .firstIndex { $0.contains("probe") }) + 1
        let mac = CompilationBranches(masked: lexed.masked, platform: .macOS)
        let iOS = CompilationBranches(masked: lexed.masked, platform: .iOS)
        let macLine = try #require(mac.line(probe))
        #expect(macLine.compiled == fixture.mac, "the Mac")
        #expect(try #require(iOS.line(probe)).compiled == fixture.iOS, "iOS")
        #expect(MacTapScan.gates(of: macLine.branches, fileWide: mac.fileWideBlock != nil) == fixture.gates)
    }

    // MARK: Fixtures — the tap rule

    /// One fixture for the tap rule: a snippet, the keys it must flag, and its `hand.tap` glyphs.
    struct MacTapFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// The string keys it must flag, in source order.
        let keys: [String]
        /// How many `hand.tap` literals the Mac compiles in it.
        var glyphs = 0
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The tap rule's conjuncts and forms, one fixture each.
    static let macTapFixtures: [MacTapFixture] = [
        MacTapFixture(name: "an ungated defaultValue saying tap is flagged",
                      source: #"String(localized: "k1", defaultValue: "Tap a bar to open it.")"#, keys: ["k1"]),
        MacTapFixture(name: "the same under os(iOS) is not — the Mac does not compile it",
                      source: "#if os(iOS)\n" + #"String(localized: "k2", defaultValue: "Tap a bar.")"# + "\n#endif",
                      keys: []),
        MacTapFixture(name: "under the #else of an iOS gate it is",
                      source: "#if os(iOS)\nlet a = 1\n#else\n" + #"String(localized: "k3", defaultValue: "Tap a bar.")"#
                        + "\n#endif", keys: ["k3"]),
        MacTapFixture(name: "under a condition it cannot decide it is read — a Mac debug build ships it",
                      source: "#if DEBUG\n" + #"String(localized: "k3a", defaultValue: "Tap a bar.")"# + "\n#endif",
                      keys: ["k3a"]),
        MacTapFixture(name: "text that does not say tap passes",
                      source: #"String(localized: "k4.tap.hint", defaultValue: "Select a bar to open it.")"#, keys: []),
        MacTapFixture(name: "tap and click in one clause cover both platforms",
                      source: #"String(localized: "k5", defaultValue: "Tap or click a bar to open it.")"#, keys: []),
        MacTapFixture(name: "a click in another clause does not excuse the tap — the graph node hint",
                      source: #"String(localized: "k6", defaultValue: "Tap to see details; right-click or long-press for actions")"#,
                      keys: ["k6"]),
        MacTapFixture(name: "every form of the word, in any case, is flagged",
                      source: #"""
                          String(localized: "k7", defaultValue: "Tapping a word")
                          String(localized: "k8", defaultValue: "Once tapped, it opens.")
                          String(localized: "k9", defaultValue: "Edge-Tap Page Turn")
                          """#, keys: ["k7", "k8", "k9"]),
        MacTapFixture(name: "a word that only contains tap is not the word",
                      source: #"String(localized: "k10", defaultValue: "An untapped tapestry of sources.")"#, keys: []),
        MacTapFixture(name: "a bare Text and an accessibility hint are read",
                      source: #"Text("Tap here").accessibilityHint("Tap to expand")"#, keys: ["Tap here", "Tap to expand"]),
        MacTapFixture(name: "a multi-line defaultValue is read whole",
                      source: #"""
                          String(localized: "k11", defaultValue: """
                              Every document placed by its language. \
                              Tap a document to open it.
                              """)
                          """#, keys: ["k11"]),
        MacTapFixture(name: "a log line is not user-facing copy",
                      source: #"print("[X] Cross-ref tap → \(id)")"#, keys: []),
        MacTapFixture(name: "tap inside an interpolation's code is not text",
                      source: #"String(localized: "k12", defaultValue: "\(tapCount) found")"#, keys: []),
        MacTapFixture(name: "a symbol name is a glyph, not text",
                      source: #"Label(String(localized: "k13", defaultValue: "Select a bar."), systemImage: "hand.tap")"#,
                      keys: [], glyphs: 1),
        MacTapFixture(name: "an Image(systemName:) glyph variant under a Mac gate is flagged",
                      source: "#if os(macOS)\n" + #"Image(systemName: "hand.tap.fill")"# + "\n#endif", keys: [], glyphs: 1),
        MacTapFixture(name: "the glyph under the #else of a Mac gate is iOS's",
                      source: "#if os(macOS)\n" + #"let g = "cursorarrow.click""# + "\n#else\n" + #"let g = "hand.tap""#
                        + "\n#endif", keys: [], glyphs: 0),
        MacTapFixture(name: "a Research Guide paragraph or bullet is read, though no key-taking call holds it",
                      source: #"""
                          EducationSection(heading: "Facets", paragraphs: ["Most become a filter with one tap."],
                                           bullets: ["Tapping a row narrows the search."])
                          """#, keys: ["Most become a filter with one tap.", "Tapping a row narrows the search."]),
        MacTapFixture(name: "a Research Guide page's title is read",
                      source: #"EducationPage(id: "p", title: "Tap to Begin", subtitle: nil, sections: [])"#,
                      keys: ["Tap to Begin"]),
        MacTapFixture(name: "a guide section's id is a name, not text",
                      source: #"EducationSection(id: "tap-targets", paragraphs: ["Select a facet."])"#, keys: []),
        MacTapFixture(name: "a plain array in any other call is still not read",
                      source: #"Checklist(items: ["Tap here first."])"#, keys: []),
    ]

    /// The tap rule flags exactly what each fixture states.
    @Test("CodingStandardsAudit: the Mac tap scan's rules", arguments: macTapFixtures)
    func macTapScanRules(_ fixture: MacTapFixture) {
        let lexed = LexedSource(fixture.source)
        let result = MacTapScan.scan(lexed)
        #expect(result.sites.map(\.key) == fixture.keys)
        #expect(result.glyphs.count == fixture.glyphs)
    }

    // MARK: Fixtures — the exceptions' checks

    /// One fixture for a ``MacTapGuard``: a file whose first flagged literal the guard is checked
    /// against, and whether it holds.
    struct MacTapGuardFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The file's path under `FRUSExplorer/`, which an `except:` names.
        var path = "Feature/Probe.swift"
        /// The Swift source; its first literal the tap rule flags is the excused one.
        let source: String
        /// The guard checked.
        let holds: MacTapGuard
        /// Whether it holds.
        let expected: Bool
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// A flag declared the way `SettingsView.isPhone` is, with `macValue` as its Mac branch.
    static func phoneFlag(macValue: String) -> String {
        """
        private var isPhone: Bool {
            #if os(iOS)
            UIDevice.current.userInterfaceIdiom == .phone
            #else
            \(macValue)
            #endif
        }
        """
    }

    /// One fixture per conjunct of each guard.
    static let macTapGuardFixtures: [MacTapGuardFixture] = [
        MacTapGuardFixture(name: "a construction the Mac compiles breaks neverConstructedOnMac",
                           source: "Text(\"Tap a name\")\nlet v = CorpusView(vm: vm)",
                           holds: .neverConstructedOnMac("CorpusView"), expected: false),
        MacTapGuardFixture(name: "a construction only iOS compiles keeps it",
                           source: "Text(\"Tap a name\")\n#if os(iOS)\nlet v = CorpusView(vm: vm)\n#endif",
                           holds: .neverConstructedOnMac("CorpusView"), expected: true),
        MacTapGuardFixture(name: "the name in a comment or a string is not a construction",
                           source: "Text(\"Tap a name\")\n// CorpusView(vm: vm)\nlet s = \"CorpusView(vm: vm)\"",
                           holds: .neverConstructedOnMac("CorpusView"), expected: true),
        MacTapGuardFixture(name: "a longer name is another type, and a declaration is not a construction",
                           source: "Text(\"Tap a name\")\nstruct CorpusView: View {}\nlet a = MyCorpusView()\nlet b = CorpusViewModel()",
                           holds: .neverConstructedOnMac("CorpusView"), expected: true),
        MacTapGuardFixture(name: "the excepted file may construct it",
                           path: "App/DiscoveryTips.swift",
                           source: "Text(\"Tap the edge\")\nlet t = EdgeTapNavigationTip()",
                           holds: .neverConstructedOnMac("EdgeTapNavigationTip", except: "App/DiscoveryTips.swift"),
                           expected: true),
        MacTapGuardFixture(name: "the exception covers only its own file",
                           source: "Text(\"Tap the edge\")\nlet t = EdgeTapNavigationTip()",
                           holds: .neverConstructedOnMac("EdgeTapNavigationTip", except: "App/DiscoveryTips.swift"),
                           expected: false),
        MacTapGuardFixture(name: "text inside if isPhone, whose Mac branch is false, holds",
                           source: phoneFlag(macValue: "false")
                            + "\nvar footer: some View {\n    if isPhone {\n        Text(\"Tap Research\")\n    }\n}",
                           holds: .drawnOnlyWhen("isPhone"), expected: true),
        MacTapGuardFixture(name: "text in the else of if isPhone is drawn on the Mac",
                           source: phoneFlag(macValue: "false")
                            + "\nvar footer: some View {\n    if isPhone {\n        Text(\"Select\")\n    } else {\n"
                            + "        Text(\"Tap Research\")\n    }\n}",
                           holds: .drawnOnlyWhen("isPhone"), expected: false),
        MacTapGuardFixture(name: "a flag the Mac reads as true does not hide it",
                           source: phoneFlag(macValue: "true")
                            + "\nvar footer: some View {\n    if isPhone {\n        Text(\"Tap Research\")\n    }\n}",
                           holds: .drawnOnlyWhen("isPhone"), expected: false),
        MacTapGuardFixture(name: "a flag the file does not declare does not hide it",
                           source: "var footer: some View {\n    if isPhone {\n        Text(\"Tap Research\")\n    }\n}",
                           holds: .drawnOnlyWhen("isPhone"), expected: false),
        MacTapGuardFixture(name: "a clause naming hover beside tap holds",
                           source: "Text(\"Hover over or tap the middle of a line to read it.\")",
                           holds: .namesMacGesture("hover"), expected: true),
        MacTapGuardFixture(name: "hover in another clause does not cover the tap",
                           source: "Text(\"Tap the middle of a line; hover to preview it.\")",
                           holds: .namesMacGesture("hover"), expected: false),
    ]

    /// Each guard holds or fails exactly as its fixture states.
    @Test("CodingStandardsAudit: the Mac tap exceptions' checks", arguments: macTapGuardFixtures)
    func macTapGuardRules(_ fixture: MacTapGuardFixture) throws {
        let lexed = LexedSource(fixture.source)
        let site = try #require(MacTapScan.scan(lexed).sites.first, "the fixture must hold a flagged literal")
        let constructions = MacTapScan.constructionSites(of: Set([fixture.holds.constructedType].compactMap { $0 }),
                                                         in: [(fixture.path, lexed)])
        let failure = MacTapScan.failure(of: fixture.holds, site: site, path: fixture.path, in: lexed,
                                         constructions: constructions)
        #expect((failure == nil) == fixture.expected, "\(failure ?? "held")")
    }

    // MARK: The rule

    /// The Mac tap-copy scan's rules over one lexed file.
    enum MacTapScan {

        /// "tap", "taps", "tapped" or "tapping", in any case, as a word — so "Edge-Tap" is one and
        /// "untapped" is not.
        static let tapWord: NSRegularExpression = {
            try! NSRegularExpression(pattern: #"\btap(?:s|ped|ping)?\b"#, options: [.caseInsensitive])
        }()

        /// "click" in any form — "click", "Clicking", "right-click".
        static let clickWord: NSRegularExpression = {
            try! NSRegularExpression(pattern: #"click"#, options: [.caseInsensitive])
        }()

        /// What ends a clause: a sentence stop, a semicolon, a dash or a line break, as the source
        /// spells them (`\u{2014}` and `\n` included).
        static let clauseBreak: NSRegularExpression = {
            try! NSRegularExpression(pattern: #"[.;!?—\n]|\\u\{2014\}|\\n"#)
        }()

        /// The argument labels whose literal is an SF Symbol's name, never text.
        static let symbolLabels = ["systemImage:", "systemName:"]

        /// The initialisers whose literals are the Research Guide's prose — a page's title and
        /// subtitle, a section's heading, paragraphs and bullets. Plain literals, so neither a
        /// `defaultValue:` nor a key-taking call marks them as text.
        static let guideInitialisers: Set<String> = ["EducationPage", "EducationSection"]

        /// The argument label whose literal, in a guide initialiser, is a name and not text.
        static let guideIdentifierLabels = ["id:"]

        /// The SF Symbol that drew a tapping hand beside a chart's hint.
        static let tapGlyph = "hand.tap"

        /// How a line is gated, as the Mac compiles it. A line counts toward every kind that
        /// describes it: its innermost branch's, and `nested` and `fileWide` besides.
        enum Gate: String, CaseIterable, Sendable, CustomStringConvertible {
            /// No `#if` encloses it: compiled for the Mac.
            case ungated
            /// Innermost branch `os(iOS)`: not compiled for the Mac.
            case iOS = "os(iOS)"
            /// Innermost branch `canImport(UIKit)`: not compiled for the Mac.
            case uiKit = "canImport(UIKit)"
            /// Innermost branch `os(macOS)`: compiled for the Mac.
            case macOS = "os(macOS)"
            /// Innermost branch `!os(iOS)`: compiled for the Mac.
            case notIOS = "!os(iOS)"
            /// Innermost branch `canImport(AppKit)`: compiled for the Mac.
            case appKit = "canImport(AppKit)"
            /// Innermost branch the `#else` of an iOS-only condition: compiled for the Mac.
            case elseOfIOS = "#else of an iOS-only branch"
            /// Innermost branch the `#else` of a Mac-only condition: not compiled for the Mac.
            case elseOfMacOS = "#else of a Mac-only branch"
            /// Two or more branches enclose it.
            case nested
            /// A block holding all of the file's code but its imports encloses it.
            case fileWide = "file-wide gate"
            /// Any other innermost condition — `DEBUG`, `canImport(Accessibility)`, `!os(macOS)`.
            case other

            /// The kind as the tree test names it.
            var description: String { rawValue }

            /// The kinds a tree scan must enter, or it has stopped reading one.
            static let required: [Gate] = allCases.filter { $0 != .other }
        }

        /// One literal the Mac compiles that tells the reader to tap.
        struct Site: Equatable, Sendable {
            /// The 1-based line the literal opens on.
            let line: Int
            /// Its string key (a bare `Text`'s key, or a guide literal's, is its own text).
            let key: String
            /// Its text as the source spells it.
            let text: String
            /// The byte offset of its opening delimiter, which a ``MacTapGuard/drawnOnlyWhen(_:)``
            /// check walks back from.
            var offset = 0
        }

        /// What one file's scan found.
        struct FileResult: Sendable {
            /// Literals the Mac compiles that say tap in a clause that does not say click.
            var sites: [Site] = []
            /// Lines of literals the Mac compiles that name the `hand.tap` symbol.
            var glyphs: [Int] = []
            /// In-scope text literals read, whether or not the Mac compiles them.
            var literalsRead = 0
            /// In-scope text literals the Mac compiles.
            var literalsCompiled = 0
            /// Research Guide literals read — outside `CopyScan`'s scope, so counted apart.
            var guideLiteralsRead = 0
            /// In-scope text literals read under each gate kind.
            var literalEvents: [Gate: Int] = [:]
            /// Non-blank code lines decided under each gate kind.
            var lineEvents: [Gate: Int] = [:]
        }

        /// The gate kinds that describe a line enclosed by `branches`, in a file whose code is all
        /// inside one gate when `fileWide`.
        static func gates(of branches: [CompilationBranches.Branch], fileWide: Bool) -> [Gate] {
            let iOSOnly: Set<String> = ["os(iOS)", "canImport(UIKit)"]
            let macOnly: Set<String> = ["os(macOS)", "canImport(AppKit)"]
            var kinds: [Gate] = []
            if let innermost = branches.last {
                if innermost.keyword == "else" {
                    if !innermost.earlier.isEmpty, innermost.earlier.allSatisfy(iOSOnly.contains) {
                        kinds.append(.elseOfIOS)
                    } else if !innermost.earlier.isEmpty, innermost.earlier.allSatisfy(macOnly.contains) {
                        kinds.append(.elseOfMacOS)
                    } else {
                        kinds.append(.other)
                    }
                } else {
                    switch innermost.condition {
                    case "os(iOS)": kinds.append(.iOS)
                    case "canImport(UIKit)": kinds.append(.uiKit)
                    case "os(macOS)": kinds.append(.macOS)
                    case "!os(iOS)": kinds.append(.notIOS)
                    case "canImport(AppKit)": kinds.append(.appKit)
                    default: kinds.append(.other)
                    }
                }
            } else {
                kinds.append(.ungated)
            }
            if branches.count >= 2 { kinds.append(.nested) }
            if fileWide { kinds.append(.fileWide) }
            return kinds
        }

        /// Whether `literal` is the argument of a label naming an SF Symbol (`systemImage:`).
        static func isSymbolName(_ literal: LexedSource.Literal, in lexed: LexedSource) -> Bool {
            isArgument(literal, labelledOneOf: symbolLabels, in: lexed)
        }

        /// Whether `literal` is Research Guide prose: a literal whose innermost call is a guide
        /// initialiser — directly, or as an element of one of its arrays — other than an `id:`.
        static func isGuideProse(_ literal: LexedSource.Literal, in lexed: LexedSource) -> Bool {
            guard let callee = literal.callee, guideInitialisers.contains(callee) else { return false }
            return !isArgument(literal, labelledOneOf: guideIdentifierLabels, in: lexed)
        }

        /// Whether the code right before `literal`, less whitespace, is one of `labels` as a whole
        /// word (`systemImage:`, but not `mySystemImage:`).
        static func isArgument(_ literal: LexedSource.Literal, labelledOneOf labels: [String],
                               in lexed: LexedSource) -> Bool {
            var end = literal.range.lowerBound - 1
            while end >= 0, [0x20, 0x09, 0x0A, 0x0D].contains(lexed.masked[end]) { end -= 1 }
            return labels.contains { label in
                let bytes = Array(label.utf8)
                let start = end - bytes.count + 1
                guard start >= 0, Array(lexed.masked[start...end]) == bytes else { return false }
                guard start > 0 else { return true }
                let before = lexed.masked[start - 1]
                let isName = (before >= 0x30 && before <= 0x39) || (before >= 0x41 && before <= 0x5A)
                    || (before >= 0x61 && before <= 0x7A) || before == 0x5F || before == 0x2E
                return !isName
            }
        }

        /// `literal`'s text with each interpolation's code left out, so "tap" in code is not text.
        static func text(of literal: LexedSource.Literal) -> String {
            literal.segments.map { segment -> String in
                switch segment {
                case .text(let text): return text
                case .interpolation: return " "
                }
            }.joined()
        }

        /// `text`'s clauses: split at each `clauseBreak`.
        static func clauses(of text: String) -> [String] {
            let whole = NSRange(text.startIndex..., in: text)
            var clauses: [String] = []
            var start = text.startIndex
            for stop in clauseBreak.matches(in: text, range: whole) {
                guard let range = Range(stop.range, in: text) else { continue }
                clauses.append(String(text[start..<range.lowerBound]))
                start = range.upperBound
            }
            clauses.append(String(text[start...]))
            return clauses
        }

        /// Whether `clause` says tap, in any of `tapWord`'s forms.
        static func saysTap(_ clause: String) -> Bool {
            tapWord.firstMatch(in: clause, range: NSRange(clause.startIndex..., in: clause)) != nil
        }

        /// Whether a clause of `text` says tap without saying click.
        static func saysTapNotClick(_ text: String) -> Bool {
            clauses(of: text).contains { clause in
                saysTap(clause)
                    && clickWord.firstMatch(in: clause, range: NSRange(clause.startIndex..., in: clause)) == nil
            }
        }

        /// Scans one lexed file as the Mac compiles it.
        static func scan(_ lexed: LexedSource) -> FileResult {
            let branches = CompilationBranches(masked: lexed.masked, platform: .macOS)
            let fileWide = branches.fileWideBlock != nil
            var result = FileResult()
            for (index, line) in branches.lines.enumerated() where !line.isDirective {
                let code = lexed.masked[branches.lineRanges[index]]
                guard code.contains(where: { $0 != 0x20 && $0 != 0x09 && $0 != 0x0D }) else { continue }
                for gate in gates(of: line.branches, fileWide: fileWide) {
                    result.lineEvents[gate, default: 0] += 1
                }
            }
            for literal in lexed.literals {
                let line = branches.line(literal.line)
                // `nil` is a condition this reading cannot decide, such as `DEBUG`: a Mac build can
                // ship it, so it is read as compiled.
                let compiled = line?.compiled != false
                let symbol = isSymbolName(literal, in: lexed)
                if compiled, literal.sourceText == tapGlyph || literal.sourceText.hasPrefix(tapGlyph + ".") {
                    result.glyphs.append(literal.line)
                }
                let inScope = CopyScan.isInScope(literal)
                let guide = !inScope && isGuideProse(literal, in: lexed)
                guard inScope || guide, !symbol else { continue }
                if guide {
                    result.guideLiteralsRead += 1
                } else {
                    result.literalsRead += 1
                    for gate in gates(of: line?.branches ?? [], fileWide: fileWide) {
                        result.literalEvents[gate, default: 0] += 1
                    }
                }
                guard compiled else { continue }
                if !guide { result.literalsCompiled += 1 }
                if saysTapNotClick(text(of: literal)) {
                    result.sites.append(Site(line: literal.line, key: lexed.key(of: literal),
                                             text: literal.sourceText, offset: literal.range.lowerBound))
                }
            }
            return result
        }

        // MARK: The exceptions' checks

        /// One place a type is constructed.
        struct ConstructionSite: Sendable {
            /// The file, under `FRUSExplorer/`.
            let path: String
            /// The 1-based line.
            let line: Int
            /// Whether the Mac compiles that line (`nil`: a condition it cannot decide).
            let compiledOnMac: Bool?
        }

        /// Every construction of each of `types` in `files`: the type's name, not preceded by an
        /// identifier character, followed by `(` on the same line of code — comments and strings
        /// blanked first, so a name in either is not one.
        static func constructionSites(of types: Set<String>,
                                      in files: [(path: String, source: LexedSource)]) -> [String: [ConstructionSite]] {
            let patterns = types.compactMap { type -> (String, NSRegularExpression)? in
                let escaped = NSRegularExpression.escapedPattern(for: type)
                guard let regex = try? NSRegularExpression(pattern: #"(?<![A-Za-z0-9_])"# + escaped + #"\s*\("#)
                else { return nil }
                return (type, regex)
            }
            var found: [String: [ConstructionSite]] = [:]
            for type in types { found[type] = [] }
            for (path, lexed) in files {
                let code = String(decoding: lexed.masked, as: UTF8.self)
                let candidates = patterns.filter { code.contains($0.0) }
                guard !candidates.isEmpty else { continue }
                let branches = CompilationBranches(masked: lexed.masked, platform: .macOS)
                for (index, line) in code.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                    let text = String(line)
                    for (type, regex) in candidates
                    where regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
                        found[type, default: []].append(ConstructionSite(
                            path: path, line: index + 1, compiledOnMac: branches.line(index + 1)?.compiled))
                    }
                }
            }
            return found
        }

        /// Why `holds` does not hold for `site` in the file `lexed` at `path`, or `nil` when it does.
        /// A construction check reads `constructions` (from ``constructionSites(of:in:)`` over the
        /// tree); the other two read the file and the site.
        static func failure(of holds: MacTapGuard, site: Site, path: String, in lexed: LexedSource,
                            constructions: [String: [ConstructionSite]]) -> String? {
            switch holds {
            case .neverConstructedOnMac(let type, let except):
                let onMac = (constructions[type] ?? []).filter { $0.path != except && $0.compiledOnMac != false }
                guard !onMac.isEmpty else { return nil }
                return "the Mac compiles a construction of \(type) at "
                    + onMac.map { "\($0.path):\($0.line)" }.joined(separator: ", ")
            case .drawnOnlyWhen(let flag):
                guard opensIf(flag, around: site.offset, in: lexed) else {
                    return "the literal at line \(site.line) is not directly inside `if \(flag) {`"
                }
                let value = macBody(ofFlag: flag, in: lexed)
                guard value == "false" else {
                    return "`\(flag)` reads \(value.map { "`\($0)`" } ?? "nothing this file declares") on the Mac, not `false`"
                }
                return nil
            case .namesMacGesture(let word):
                let tapping = clauses(of: site.text).filter(saysTap)
                guard !tapping.isEmpty, tapping.allSatisfy({ $0.lowercased().contains(word) }) else {
                    return "a clause says tap without naming \(word): \(tapping.joined(separator: " / "))"
                }
                return nil
            }
        }

        /// Whether the innermost `{` enclosing `offset` opens `if <flag> {`.
        static func opensIf(_ flag: String, around offset: Int, in lexed: LexedSource) -> Bool {
            let open = UInt8(ascii: "{"), close = UInt8(ascii: "}")
            var depth = 0, k = offset - 1
            while k >= 0 {
                if lexed.masked[k] == close {
                    depth += 1
                } else if lexed.masked[k] == open {
                    if depth == 0 { break }
                    depth -= 1
                }
                k -= 1
            }
            guard k >= 0 else { return false }
            let before = String(decoding: lexed.masked[..<k], as: UTF8.self)
            let pattern = #"(?:^|[^A-Za-z0-9_])if\s+"# + NSRegularExpression.escapedPattern(for: flag) + #"\s*$"#
            return before.range(of: pattern, options: .regularExpression) != nil
        }

        /// The code of `var <flag>: Bool { … }`'s body in `lexed` as the Mac compiles it, its lines
        /// trimmed and joined by spaces — `false` for `SettingsView.isPhone` — or `nil` when the
        /// file declares no such property.
        static func macBody(ofFlag flag: String, in lexed: LexedSource) -> String? {
            let code = String(decoding: lexed.masked, as: UTF8.self)
            let pattern = #"(?<![A-Za-z0-9_])var\s+"# + NSRegularExpression.escapedPattern(for: flag)
                + #"\s*:\s*Bool\s*\{"#
            guard let match = code.range(of: pattern, options: .regularExpression) else { return nil }
            // `masked` is `code`'s bytes, so a UTF-8 offset into one is an index into the other.
            let bodyStart = code.utf8.distance(from: code.startIndex, to: match.upperBound)
            var depth = 1, end = bodyStart
            while end < lexed.masked.count {
                if lexed.masked[end] == UInt8(ascii: "{") { depth += 1 }
                if lexed.masked[end] == UInt8(ascii: "}") {
                    depth -= 1
                    if depth == 0 { break }
                }
                end += 1
            }
            let branches = CompilationBranches(masked: lexed.masked, platform: .macOS)
            var parts: [String] = []
            for (index, range) in branches.lineRanges.enumerated() {
                let lower = max(range.lowerBound, bodyStart), upper = min(range.upperBound, end)
                guard lower < upper, !branches.lines[index].isDirective,
                      branches.lines[index].compiled != false else { continue }
                let part = String(decoding: lexed.masked[lower..<upper], as: UTF8.self)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !part.isEmpty { parts.append(part) }
            }
            return parts.joined(separator: " ")
        }
    }
}

// MARK: - iOS never says click (#1481)

/// No text iOS compiles tells the reader to click (#1481) — #1380's scan run the other way.
///
/// The Cross-Reference Graph's "Navigating the graph" was one key both platforms showed, so iPhone
/// and iPad readers were told to click and right-click. Lane WB split it, and its first build still
/// opened the touch text "Click a node…" — the gesture #1481 names first — while the fixture meant
/// to hold the split pinned that sentence as the text iOS must keep. This scan is #1481's step 3:
/// it reads every Swift file under `FRUSExplorer/` as iOS compiles it (``CompilationBranches`` with
/// `.iOS`, so an `os(macOS)` block and a file-wide Mac gate are skipped and their `#else` is read),
/// the same literals the tap scan reads — a `defaultValue:`, a key-taking call's own literal, the
/// Research Guide's prose — and flags a literal when a clause of it says "click", in any form, and
/// names no touch gesture: "tap", "long-press", "pinch" or "touch". "Right-click or long-press for
/// actions" names both, and "one click or tap" too; "Tap a node; click to recenter" does not.
///
/// ## The exceptions, and why each holds
/// ``iOSClickExceptions`` lists the texts iOS compiles that say click by right, each checked by
/// ``IOSClickGuard``: today, three `.help` tooltips, which iPadOS shows when a pointer hovers — and
/// a pointer clicks. Whether VoiceOver on iOS also reads a `.help` text as the view's hint has not
/// been measured; if it does, these three need touch wording too.
///
/// ## What it cannot see
/// The tap scan's limits, the other way round: a string built as a plain `String` and handed to a
/// view later; and what a rendered iPhone or iPad screen says, which is the owner's check.
///
/// Version history:
///   1.0 — 2026-09-30: #1481 review, round 1
extension CodingStandardsAuditTests {

    /// No literal iOS compiles tells the reader to click without naming a touch gesture, except the
    /// ones ``iOSClickExceptions`` lists, each of whose reasons is checked here.
    ///
    /// Measured when written, on the fixed tree: every Swift file under `FRUSExplorer/`, and the
    /// three `.help` tooltips its exceptions list. On lane WB's first build it also flagged
    /// `graph.info.interact.body.ios`, "Click a node to see its details".
    @Test("CodingStandardsAudit: no text iOS compiles tells the reader to click (#1481)")
    func iOSTextNeverSaysClick() throws {
        let files = try Self.lexedAppSources()
        var total = IOSClickScan.FileResult()
        var flagged: [String: [String]] = [:]
        var sitesByKey: [String: [(path: String, site: MacTapScan.Site)]] = [:]
        for (path, lexed) in files {
            let result = IOSClickScan.scan(lexed)
            total.literalsRead += result.literalsRead
            total.literalsCompiled += result.literalsCompiled
            total.guideLiteralsRead += result.guideLiteralsRead
            for site in result.sites {
                flagged["\(path) | \(site.key)", default: []].append("\(path):\(site.line) — \(site.text)")
                sitesByKey["\(path) | \(site.key)", default: []].append((path, site))
            }
        }

        // A moved root, a lexer that stopped recording literals, or a tracker that decided every
        // line one way would make the checks below vacuous — the tap scan's floors, read for iOS.
        #expect(files.count >= 450, "Read only \(files.count) Swift file(s): the scan is broken, not the tree clean.")
        #expect(total.literalsRead >= 6_000, "Read only \(total.literalsRead) in-scope literal(s).")
        #expect(total.guideLiteralsRead >= 90, """
            Read only \(total.guideLiteralsRead) Research Guide literal(s): the scan has stopped \
            reading EducationPage and EducationSection, whose prose iPhone and iPad show.
            """)
        #expect(total.literalsCompiled >= 5_500,
                "Only \(total.literalsCompiled) literal(s) compile for iOS: the tracker is dropping code.")
        #expect(total.literalsRead - total.literalsCompiled >= 300, """
            Only \(total.literalsRead - total.literalsCompiled) literal(s) are Mac-only: the \
            tracker is keeping code iOS does not compile.
            """)

        let exempt = Set(Self.iOSClickExceptions.keys)
        let new = Set(flagged.keys).subtracting(exempt).sorted()
        let stale = exempt.subtracting(flagged.keys).sorted()
        #expect(new.isEmpty, """
            Text iOS compiles tells the reader to click (#1481). Say "select", name the touch \
            gesture beside the click ("Tap or click", "right-click or long-press"), or branch with \
            #if os(macOS) and give the Mac text a key of its own:
            \(new.flatMap { flagged[$0] ?? [] }.joined(separator: "\n"))
            """)
        #expect(stale.isEmpty, """
            iOSClickExceptions lists text the scan no longer flags — fixed, re-keyed or moved. \
            Delete it: \(stale.joined(separator: ", "))
            """)

        let lexedByPath = Dictionary(files.map { ($0.path, $0.source) }, uniquingKeysWith: { first, _ in first })
        var checked = 0
        for key in Set(flagged.keys).intersection(exempt).sorted() {
            guard let exception = Self.iOSClickExceptions[key] else { continue }
            for (path, site) in sitesByKey[key] ?? [] {
                guard let lexed = lexedByPath[path] else { continue }
                checked += 1
                let failure = IOSClickScan.failure(of: exception.holds, site: site, in: lexed)
                #expect(failure == nil, """
                    iOSClickExceptions excuses "\(key)" because \(exception.reason) — which no \
                    longer holds, so iOS may show it: \(failure ?? "")
                    """)
            }
        }
        #expect(checked >= Self.iOSClickExceptions.count,
                "Checked \(checked) exception site(s) for \(Self.iOSClickExceptions.count) exceptions.")
    }

    /// Strings iOS compiles that say "click" by right, each with the reason and the check that the
    /// reason still holds. Keyed by file (under `FRUSExplorer/`) and string key.
    static let iOSClickExceptions: [String: IOSClickException] = [
        "CrossReference/VolumeConnectionGraphView.swift | volumeGraph.node.help": IOSClickException(
            reason: "it is a .help tooltip, which iPadOS shows to a pointer, and a pointer clicks",
            holds: .pointerTooltip),
        "Browser/PersonIndexView.swift | people.detail.subjectChip.help": IOSClickException(
            reason: "it is a .help tooltip, which iPadOS shows to a pointer, and a pointer clicks",
            holds: .pointerTooltip),
        "Analytics/PersonCoMentionGraphView.swift | personCoMention.node.help": IOSClickException(
            reason: "it is a .help tooltip, which iPadOS shows to a pointer, and a pointer clicks",
            holds: .pointerTooltip),
    ]

    /// One string iOS compiles that says click, and the fact that makes that right.
    struct IOSClickException: Sendable {
        /// Why "click" is right there, as the failure message quotes it.
        let reason: String
        /// The same reason, in a form the tree test checks.
        let holds: IOSClickGuard
    }

    /// The facts an iOS click exception rests on, each checkable by a source scan.
    enum IOSClickGuard: Sendable, Equatable {
        /// The literal is the text of a `.help(…)` modifier — its own argument, or the
        /// `defaultValue:` of the `String(localized:)` that is.
        case pointerTooltip
    }

    // MARK: Fixtures — the click rule

    /// One fixture for the click rule: a snippet and the keys it must flag.
    struct IOSClickFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// The string keys it must flag, in source order.
        let keys: [String]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The click rule's conjuncts and forms, one fixture each.
    static let iOSClickFixtures: [IOSClickFixture] = [
        IOSClickFixture(name: "an ungated defaultValue saying click is flagged — #1481's own sentence",
                        source: #"String(localized: "c1", defaultValue: "Click a node to see its details.")"#,
                        keys: ["c1"]),
        IOSClickFixture(name: "the same under os(macOS) is not — iOS does not compile it",
                        source: "#if os(macOS)\n" + #"String(localized: "c2", defaultValue: "Click a node.")"# + "\n#endif",
                        keys: []),
        IOSClickFixture(name: "under the #else of a Mac gate it is",
                        source: "#if os(macOS)\nlet a = 1\n#else\n"
                            + #"String(localized: "c3", defaultValue: "Click a node.")"# + "\n#endif",
                        keys: ["c3"]),
        IOSClickFixture(name: "text that does not say click passes",
                        source: #"String(localized: "c4.click.hint", defaultValue: "Select a node.")"#, keys: []),
        IOSClickFixture(name: "click and tap in one clause cover both platforms",
                        source: #"String(localized: "c5", defaultValue: "Tap or click a bar to open it.")"#, keys: []),
        IOSClickFixture(name: "a right-click beside a long-press covers both platforms",
                        source: #"String(localized: "c6", defaultValue: "Right-click or long-press for actions")"#,
                        keys: []),
        IOSClickFixture(name: "a touch word in another clause does not excuse the click",
                        source: #"String(localized: "c7", defaultValue: "Tap a node; click to recenter it.")"#,
                        keys: ["c7"]),
        IOSClickFixture(name: "every form of the word is flagged, right-click and double-click too",
                        source: #"""
                            String(localized: "c8", defaultValue: "Right-click to recenter.")
                            String(localized: "c9", defaultValue: "Double-clicking opens it.")
                            """#, keys: ["c8", "c9"]),
        IOSClickFixture(name: "a bare Text and an accessibility hint are read",
                        source: #"Text("Click here").accessibilityHint("Click to expand")"#,
                        keys: ["Click here", "Click to expand"]),
        IOSClickFixture(name: "the Research Guide's prose is read, its id is not",
                        source: #"EducationSection(id: "click-guide", heading: "Click the Search tab", paragraphs: [])"#,
                        keys: ["Click the Search tab"]),
        IOSClickFixture(name: "a symbol name is a glyph, not text",
                        source: #"Label(String(localized: "c10", defaultValue: "Select a bar."), systemImage: "cursorarrow.click")"#,
                        keys: []),
        IOSClickFixture(name: "a log line is not user-facing copy",
                        source: #"print("[X] click → \(id)")"#, keys: []),
    ]

    /// The click rule flags each fixture's keys exactly.
    @Test("CodingStandardsAudit: the iOS click rule", arguments: iOSClickFixtures)
    func iOSClickRules(_ fixture: IOSClickFixture) {
        let sites = IOSClickScan.scan(LexedSource(fixture.source)).sites
        #expect(sites.map(\.key) == fixture.keys)
    }

    /// One fixture for ``IOSClickGuard``: a snippet holding one flagged literal, and whether the
    /// guard holds for it.
    struct IOSClickGuardFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// Whether the guard holds.
        let expected: Bool
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// Each form the pointer-tooltip guard reads, and the near misses it must refuse.
    static let iOSClickGuardFixtures: [IOSClickGuardFixture] = [
        IOSClickGuardFixture(name: "a String(localized:) handed to .help is a tooltip",
                             source: #".help(String(localized: "g1", defaultValue: "Click for details"))"#,
                             expected: true),
        IOSClickGuardFixture(name: "the same across lines is a tooltip",
                             source: ".help(String(\n    localized: \"g2\",\n    defaultValue: \"Click for details\"\n))",
                             expected: true),
        IOSClickGuardFixture(name: "a literal handed to .help directly is a tooltip",
                             source: #"x.help("Click for details")"#, expected: true),
        IOSClickGuardFixture(name: "an accessibility hint is not a tooltip — VoiceOver reads it",
                             source: #".accessibilityHint(String(localized: "g3", defaultValue: "Click for details"))"#,
                             expected: false),
        IOSClickGuardFixture(name: "a bare String(localized:) is not a tooltip",
                             source: #"let s = String(localized: "g4", defaultValue: "Click for details")"#,
                             expected: false),
        IOSClickGuardFixture(name: "a function merely named like help is not the modifier",
                             source: #"showHelp(String(localized: "g5", defaultValue: "Click for details"))"#,
                             expected: false),
    ]

    /// Each guard holds or fails exactly as its fixture states.
    @Test("CodingStandardsAudit: the iOS click exceptions' check", arguments: iOSClickGuardFixtures)
    func iOSClickGuardRules(_ fixture: IOSClickGuardFixture) throws {
        let lexed = LexedSource(fixture.source)
        let site = try #require(IOSClickScan.scan(lexed).sites.first, "the fixture must hold a flagged literal")
        let failure = IOSClickScan.failure(of: .pointerTooltip, site: site, in: lexed)
        #expect((failure == nil) == fixture.expected, "\(failure ?? "held")")
    }

    // MARK: The rule

    /// The iOS click-copy scan's rules over one lexed file. It reads literals exactly as
    /// ``MacTapScan`` does, and uses its helpers, so the two scans cannot disagree about what text is.
    enum IOSClickScan {

        /// A touch gesture named beside a click: "tap", "long-press", "pinch" or "touch", in their
        /// forms and any case.
        static let touchWord: NSRegularExpression = {
            try! NSRegularExpression(
                pattern: #"\b(?:tap(?:s|ped|ping)?|long-press(?:es|ed|ing)?|pinch(?:es|ed|ing)?|touch(?:es|ed|ing)?)\b"#,
                options: [.caseInsensitive])
        }()

        /// What one file's scan found.
        struct FileResult: Sendable {
            /// Literals iOS compiles that say click in a clause that names no touch gesture.
            var sites: [MacTapScan.Site] = []
            /// In-scope text literals read, whether or not iOS compiles them.
            var literalsRead = 0
            /// In-scope text literals iOS compiles.
            var literalsCompiled = 0
            /// Research Guide literals read — outside `CopyScan`'s scope, so counted apart.
            var guideLiteralsRead = 0
        }

        /// Whether a clause of `text` says click without naming a touch gesture.
        static func saysClickNotTouch(_ text: String) -> Bool {
            MacTapScan.clauses(of: text).contains { clause in
                let whole = NSRange(clause.startIndex..., in: clause)
                return MacTapScan.clickWord.firstMatch(in: clause, range: whole) != nil
                    && touchWord.firstMatch(in: clause, range: whole) == nil
            }
        }

        /// Scans one lexed file as iOS compiles it.
        static func scan(_ lexed: LexedSource) -> FileResult {
            let branches = CompilationBranches(masked: lexed.masked, platform: .iOS)
            var result = FileResult()
            for literal in lexed.literals {
                let inScope = CopyScan.isInScope(literal)
                let guide = !inScope && MacTapScan.isGuideProse(literal, in: lexed)
                guard inScope || guide, !MacTapScan.isSymbolName(literal, in: lexed) else { continue }
                if guide { result.guideLiteralsRead += 1 } else { result.literalsRead += 1 }
                // `nil` is a condition this reading cannot decide, such as `DEBUG`: read as compiled.
                guard branches.line(literal.line)?.compiled != false else { continue }
                if !guide { result.literalsCompiled += 1 }
                if saysClickNotTouch(MacTapScan.text(of: literal)) {
                    result.sites.append(MacTapScan.Site(
                        line: literal.line, key: lexed.key(of: literal), text: literal.sourceText,
                        offset: literal.range.lowerBound))
                }
            }
            return result
        }

        /// The calls enclosing byte `offset`, innermost first, as many as `limit` — each named as
        /// spelled directly before its `(`, with a leading `.` for a member call (`.help`), and
        /// empty for a bare parenthesis.
        static func enclosingCalls(of offset: Int, in lexed: LexedSource, limit: Int) -> [String] {
            let masked = lexed.masked
            let space: Set<UInt8> = [0x20, 0x09, 0x0A, 0x0D]
            func isName(_ byte: UInt8) -> Bool {
                (byte >= 0x30 && byte <= 0x39) || (byte >= 0x41 && byte <= 0x5A)
                    || (byte >= 0x61 && byte <= 0x7A) || byte == 0x5F
            }
            var names: [String] = []
            var depth = 0
            var k = offset - 1
            while k >= 0, names.count < limit {
                if masked[k] == UInt8(ascii: ")") {
                    depth += 1
                } else if masked[k] == UInt8(ascii: "(") {
                    if depth > 0 {
                        depth -= 1
                    } else {
                        var end = k - 1
                        while end >= 0, space.contains(masked[end]) { end -= 1 }
                        var start = end
                        while start >= 0, isName(masked[start]) { start -= 1 }
                        var name = end > start ? String(decoding: masked[(start + 1)...end], as: UTF8.self) : ""
                        var before = start
                        while before >= 0, space.contains(masked[before]) { before -= 1 }
                        if !name.isEmpty, before >= 0, masked[before] == UInt8(ascii: ".") { name = "." + name }
                        names.append(name)
                    }
                }
                k -= 1
            }
            return names
        }

        /// Why `holds` does not hold for `site` in `lexed`, or `nil` when it does.
        static func failure(of holds: IOSClickGuard, site: MacTapScan.Site, in lexed: LexedSource) -> String? {
            switch holds {
            case .pointerTooltip:
                let calls = enclosingCalls(of: site.offset, in: lexed, limit: 2)
                if calls.first == ".help" { return nil }
                if calls == ["String", ".help"] { return nil }
                return "the literal at line \(site.line) is inside \(calls.joined(separator: " inside ")), not .help"
            }
        }
    }
}

// MARK: - One key, one text (#1483)

extension CodingStandardsAuditTests {

    /// Every text each key is declared with, as a catalog would hold it, and where.
    ///
    /// - Parameter files: The lexed tree, or a fixture.
    /// - Returns: For each key read before a `defaultValue:`, each of its texts
    ///   (``LexedSource/Literal/catalogText``) with the `path:line` of every declaration carrying it.
    static func declaredTexts(in files: [(path: String, source: LexedSource)]) -> [String: [String: [String]]] {
        var texts: [String: [String: [String]]] = [:]
        for (path, lexed) in files {
            for literal in lexed.literals where literal.isDefaultValue {
                texts[lexed.key(of: literal), default: [:]][literal.catalogText, default: []]
                    .append("\(path):\(literal.line)")
            }
        }
        return texts
    }

    /// Every key declared with a `defaultValue:` carries one text wherever it is declared (#1483).
    ///
    /// The app ships no localization, so today each call site shows its own `defaultValue:`. A
    /// strings catalog holds one value per key, so once one exists a key declared with two texts
    /// shows one of them at both sites and the other disappears without an error. #1483 found ten
    /// such keys and this gate's first run five more, each an iPhone/iPad text beside a Mac one; the
    /// owner gave each one text or split it into two keys (2026-09-30 and 2026-10-01), so the gate
    /// admits no exception. It reads the whole tree through the copy scans' own lexer, and compares
    /// texts as a catalog would read them (``LexedSource/Literal/catalogText``), so two spellings of
    /// one text are not a collision and two texts are, whichever platform compiles each.
    ///
    /// What it does not see: a key also used with no `defaultValue:` at all (`String(localized:
    /// "k")`, whose catalog value is the key itself), a key built at run time, and two interpolations
    /// of different types, which both read `%@` here.
    @Test("CodingStandardsAudit: every localized key carries one text wherever it is declared (#1483)")
    func everyKeyCarriesOneText() throws {
        let texts = Self.declaredTexts(in: try Self.lexedAppSources())
        #expect(texts.count > 3_000, "Read only \(texts.count) keys: the scan is broken, not the tree clean.")
        let split = texts.filter { $0.value.count > 1 }
        var report: [String] = []
        for key in split.keys.sorted() {
            report.append(key)
            for (text, sites) in split[key, default: [:]].sorted(by: { $0.key < $1.key }) {
                report.append("    \"\(text)\" at \(sites.joined(separator: ", "))")
            }
        }
        #expect(split.isEmpty, """
            Each of these keys is declared with more than one text, and a strings catalog keeps one \
            (#1483). Give it one text, or give each text a key of its own — #1483's Mac texts took \
            a `.mac` key beside the iPhone/iPad one:
            \(report.joined(separator: "\n"))
            """)
    }

    /// One key #1483 settled: the text the owner chose, how many declarations carry it, and — for a
    /// key split by platform — the files that declare it.
    struct SettledKey: Sendable {
        /// The key.
        let key: String
        /// Its one text, as ``LexedSource/Literal/catalogText`` reads it.
        let text: String
        /// How many `defaultValue:`s declare it across the tree.
        let declarations: Int
        /// The files, relative to `FRUSExplorer/` and sorted with one entry per declaration, that
        /// declare it; `nil` where the decision did not turn on the platform. A split key names its
        /// file so the iPhone/iPad text cannot trade places with the Mac's.
        var files: [String]? = nil
    }

    /// #1483's ten keys and the two it added, each with the owner's text (lane WB's close-out,
    /// 2026-09-30, "all A"), then the five this gate's first run found and the four `.mac` keys
    /// they added (2026-10-01, "all recommended"). The counts are part of the decision:
    /// `graph.panel.close.a11y` is three buttons with one name each, where the graph's panel had
    /// stacked a second, and `settings.hub.browse.corpus.detail` is one text on both hubs.
    static let settledKeys: [SettledKey] = [
        SettledKey(key: "source.explorer.unrecognized.explanation",
                   text: "The source note format was not recognized. Its raw text is shown under Source Note. Automated NARA Catalog resolution is unavailable for this entry.",
                   declarations: 2),
        SettledKey(key: "analytics.export.column.occurrences", text: "Occurrences (index stems)", declarations: 1),
        SettledKey(key: "analytics.export.column.wordcloud.occurrences", text: "Occurrences", declarations: 1),
        SettledKey(key: "archiveVisit.picker.new", text: "New Archives Visit", declarations: 2),
        SettledKey(key: "browser.volume.partial", text: "Partial", declarations: 1),
        SettledKey(key: "browser.volume.partial.label", text: "Partially Published", declarations: 1),
        SettledKey(key: "graph.panel.close.a11y", text: "Close details", declarations: 3),
        SettledKey(key: "series.geography.totals.title", text: "Overall regional emphasis", declarations: 3),
        SettledKey(key: "series.geography.trend.y", text: "Share of volumes", declarations: 3),
        SettledKey(key: "series.provenance.trend.y", text: "Share of source notes", declarations: 4),
        // Row Copy-2a (the owner's answer 266) re-keyed the cloud's corpus scope `.v2`, "All Indexed Volumes": the cloud
        // counts the volumes indexed on the device, and "Entire Corpus" read as the whole series. #1483's rule holds for
        // the new key: one text at its three declarations.
        SettledKey(key: "wordcloud.scope.corpus.v2", text: "All Indexed Volumes", declarations: 3),
        SettledKey(key: "graph.resetView.a11y", text: "Reset view", declarations: 1),
        // The five found after the ten. The cross-reference alert keeps its text on iOS, whose
        // alert has a View Connections button; the Mac's has none.
        SettledKey(key: "document.crossref.download.message %@",
                   text: "The linked document is in %@, which isn’t downloaded yet. Download the volume to open the document, or view how the two documents connect.",
                   declarations: 1, files: ["../FRUSCoreKit/DocumentView/ReaderCopy.swift"]),
        SettledKey(key: "document.crossref.download.message.mac %@",
                   text: "The linked document is in %@, which isn’t downloaded yet. Download the volume to open the document.",
                   declarations: 1, files: ["App/MacDocumentView.swift"]),
        // L20 (#1920, HCD-1, the owner's word of 2026-11-16, "7 GB, hub too"): the index measured
        // again in two full v74 libraries is 0.86 to 1.07 times the XML, not 2.8 times, so the
        // owner's text gives it as about as much again; the key and its two declarations stay.
        SettledKey(key: "settings.hub.browse.corpus.detail",
                   text: "%@ · %@ of XML, plus about as much again in search index. Downloads run in the background and resume across launches.",
                   declarations: 2,
                   files: ["Settings/MacVolumesStorageHub.swift", "Settings/VolumesStorageHubView.swift"]),
        SettledKey(key: "glossNotFound.dismiss", text: "Done", declarations: 1,
                   files: ["DocumentView/DocumentView.swift"]),
        SettledKey(key: "glossNotFound.dismiss.mac", text: "OK", declarations: 1,
                   files: ["App/MacDocumentView.swift"]),
        SettledKey(key: "personNotFound.dismiss", text: "Done", declarations: 1,
                   files: ["DocumentView/DocumentView.swift"]),
        SettledKey(key: "personNotFound.dismiss.mac", text: "OK", declarations: 1,
                   files: ["App/MacDocumentView.swift"]),
        // Both menus are in FRUSExplorerApp.swift: the iPad's switches to the Search tab, the
        // Mac's opens the Search window. Their texts tell them apart.
        SettledKey(key: "menu.find.search", text: "Search", declarations: 1),
        SettledKey(key: "menu.find.search.mac", text: "Search…", declarations: 1),
    ]

    /// Each key #1483 settled ships the owner's text at every declaration, and no more of them.
    /// One test over the list rather than one case per key, so the tree is lexed once.
    @Test("CodingStandardsAudit: #1483's keys ship the owner's texts")
    func settledKeysShipTheOwnersTexts() throws {
        let texts = Self.declaredTexts(in: try Self.lexedAppSources())
        for settled in Self.settledKeys {
            let found = texts[settled.key] ?? [:]
            #expect(Array(found.keys) == [settled.text],
                    "\(settled.key) is declared with \(found.keys.sorted()), not the owner's \"\(settled.text)\"")
            #expect(found.values.map(\.count).reduce(0, +) == settled.declarations,
                    "\(settled.key): \(found.values.flatMap { $0 }.sorted())")
            if let files = settled.files {
                // A site reads `path:line`; the path is everything before the last colon.
                let declaring = found.values.flatMap { $0 }
                    .map { String($0[..<($0.lastIndex(of: ":") ?? $0.endIndex)]) }
                    .sorted()
                #expect(declaring == files, "\(settled.key) is declared in \(declaring), not \(files)")
            }
        }
    }

    /// The graph panel's close button has one VoiceOver name, the one `.controlHelp` sets (#1483).
    ///
    /// `settledKeysShipTheOwnersTexts` sees a second label only when it declares the key with a
    /// `defaultValue:`. A bare `.accessibilityLabel("Close details panel")` declares no key, so no
    /// key scan reads it, and VoiceOver would read it in place of the `.controlHelp` name. This
    /// reads the button itself, with comments and strings masked, so only code counts.
    @Test("CodingStandardsAudit: the graph panel's close button names itself once (#1483)")
    func graphPanelCloseButtonHasOneName() throws {
        let source = try String(
            contentsOf: Self.copyScanSourceRoot.appendingPathComponent("CrossReference/CrossReferenceGraphView.swift"),
            encoding: .utf8)
        let button = try #require(
            Self.maskedDeclarationBody("private var panelCloseButton: some View {", in: source),
            "CrossReferenceGraphView.panelCloseButton is not declared exactly once — the scan would read nothing")
        #expect(button.ranges(of: ".accessibilityLabel").isEmpty,
                "the graph panel's close button sets an accessibility label beside its .controlHelp name")
        #expect(button.ranges(of: ".controlHelp(").count == 1,
                "the graph panel's close button does not take its one name from .controlHelp")
    }

    /// Each Find menu's Search item declares its own key inside its own menu (#1483).
    ///
    /// Both menus live in `FRUSExplorerApp.swift`, so `settledKeysShipTheOwnersTexts` cannot name a
    /// file to tell them apart, and it would pass with the two keys traded between the menus — the
    /// Mac's "Search…" under the iPad's key and the other way round. This places each key's
    /// declaration inside the struct of the menu it belongs to.
    @Test("CodingStandardsAudit: each Find menu's Search item carries its own key (#1483)")
    func findMenuSearchItemsKeepTheirKeys() throws {
        let path = "App/FRUSExplorerApp.swift"
        let text = try String(contentsOf: Self.copyScanSourceRoot.appendingPathComponent(path), encoding: .utf8)
        let lines = text.components(separatedBy: "\n")
        /// The 1-based lines of the top-level struct `header` opens, through its closing brace.
        func body(_ header: String) throws -> ClosedRange<Int> {
            let opens = lines.indices.filter { lines[$0] == header }
            try #require(opens.count == 1, "\(header) is not declared exactly once at the top level")
            let close = try #require(lines[opens[0]...].firstIndex(of: "}"), "\(header) never closes")
            return (opens[0] + 1)...(close + 1)
        }
        let texts = Self.declaredTexts(in: [(path, LexedSource(text))])
        /// The lines declaring `key`, read from each site's `path:line`.
        func sites(_ key: String) -> [Int] {
            (texts[key] ?? [:]).values.flatMap { $0 }.compactMap { $0.split(separator: ":").last.flatMap { Int($0) } }
        }
        let mac = try body("struct FindMenuContent: View {")
        let iPad = try body("struct IOSFindMenuContent: View {")
        let macSites = sites("menu.find.search.mac")
        let iPadSites = sites("menu.find.search")
        #expect(macSites.count == 1 && macSites.allSatisfy { mac.contains($0) },
                "menu.find.search.mac is declared at \(macSites), not once inside the Mac Find menu (\(mac))")
        #expect(iPadSites.count == 1 && iPadSites.allSatisfy { iPad.contains($0) },
                "menu.find.search is declared at \(iPadSites), not once inside the iPad Find menu (\(iPad))")
    }

    // MARK: Fixtures — one text per key

    /// The gate's reading of a fixture tree.
    /// - Parameter source: One file's Swift source.
    /// - Returns: The keys declared with more than one text.
    static func splitKeys(in source: String) -> [String] {
        declaredTexts(in: [("Fixture.swift", LexedSource(source))]).filter { $0.value.count > 1 }.keys.sorted()
    }

    /// Two texts under one key is what the gate exists to find, on one platform or across two.
    @Test("A key declared with two texts is split, wherever each is compiled")
    func twoTextsAreSplit() {
        #expect(Self.splitKeys(in: """
            Text(String(localized: "a.key", defaultValue: "Close details"))
            #if os(macOS)
            Text(String(localized: "a.key", defaultValue: "Close details panel"))
            #endif
            """) == ["a.key"])
        #expect(Self.splitKeys(in: """
            Text(String(localized: "a.key", defaultValue: "Partial"))
            Text(String(localized: "b.key", defaultValue: "Partially Published"))
            """).isEmpty, "two keys with a text each are not a collision")
    }

    /// Capitalisation is a second text: `wordcloud.scope.corpus` read "Entire corpus" in one file.
    @Test("Texts differing only in case are two texts")
    func caseIsAText() {
        #expect(Self.splitKeys(in: """
            Text(String(localized: "a.key", defaultValue: "Entire Corpus"))
            Text(String(localized: "a.key", defaultValue: "Entire corpus"))
            """) == ["a.key"])
    }

    /// One fixture per way two spellings in the source are one text in a catalog.
    struct CatalogSpelling: Sendable, CustomTestStringConvertible {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// A source declaring `a.key` twice.
        let source: String
        /// The one text both declarations read as.
        let text: String
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// Each rule of ``LexedSource/Literal/catalogText``, alone.
    static let catalogSpellings: [CatalogSpelling] = [
        CatalogSpelling(name: "an interpolation reads as a placeholder, whatever it names",
                        source: #"""
                            Text(String(localized: "a.key", defaultValue: "\(docs) docs"))
                            Text(String(localized: "a.key", defaultValue: "\(documents) docs"))
                            """#,
                        text: "%@ docs"),
        CatalogSpelling(name: "a \\u{…} escape is the character it names",
                        source: #"""
                            Text(String(localized: "a.key", defaultValue: "isn’t"))
                            Text(String(localized: "a.key", defaultValue: "isn\u{2019}t"))
                            """#,
                        text: "isn’t"),
        CatalogSpelling(name: "an escaped quotation mark is the mark",
                        source: #"""
                            Text(String(localized: "a.key", defaultValue: "say \"hi\""))
                            Text(String(localized: "a.key", defaultValue: #"say "hi""#))
                            """#,
                        text: #"say "hi""#),
        CatalogSpelling(name: "a raw literal's escape needs its #",
                        source: ##"""
                            Text(String(localized: "a.key", defaultValue: #"one\#ntwo"#))
                            Text(String(localized: "a.key", defaultValue: "one\ntwo"))
                            """##,
                        text: "one\ntwo"),
        CatalogSpelling(name: "a multi-line literal loses its indentation and delimiter breaks",
                        source: "Text(String(localized: \"a.key\", defaultValue: \"\"\"\n        one\n          two\n        \"\"\"))\nText(String(localized: \"a.key\", defaultValue: \"one\\n  two\"))",
                        text: "one\n  two"),
        CatalogSpelling(name: "a line continuation joins two lines, wherever it falls",
                        source: "Text(String(localized: \"a.key\", defaultValue: \"\"\"\n    so the \\\n    NARA Catalog\n    \"\"\"))\nText(String(localized: \"a.key\", defaultValue: \"\"\"\n        so \\\n        the NARA Catalog\n        \"\"\"))",
                        text: "so the NARA Catalog"),
    ]

    /// Two spellings of one text are one text, and the gate reads them as the text a reader sees.
    @Test("Two spellings of one text are not a collision", arguments: catalogSpellings)
    func spellingsAreOneText(_ fixture: CatalogSpelling) {
        let texts = Self.declaredTexts(in: [("Fixture.swift", LexedSource(fixture.source))])["a.key"] ?? [:]
        #expect(Array(texts.keys) == [fixture.text], "read \(texts.keys.sorted())")
        #expect(texts.values.map(\.count).reduce(0, +) == 2, "both declarations must be read")
    }

    /// An escaped backslash at a line's end is text, not a continuation.
    @Test("A doubled backslash at a line's end keeps the line break")
    func escapedBackslashIsNotAContinuation() {
        let source = "Text(String(localized: \"a.key\", defaultValue: \"\"\"\n    a\\\\\n    b\n    \"\"\"))"
        let texts = Self.declaredTexts(in: [("Fixture.swift", LexedSource(source))])["a.key"] ?? [:]
        #expect(Array(texts.keys) == ["a\\\nb"])
    }
}

// MARK: - LexedSource

extension CodingStandardsAuditTests {

    /// One Swift source file as the audit scans read it: every comment and string literal's
    /// contents blanked in `masked`, and every string literal recorded with the call it sits in.
    ///
    /// `maskedCode(_:)` is this type's `masked`. Before the two were one, the hover scan's lexer
    /// and this one were compared over the whole app tree — 479 files, byte-identical masks —
    /// so the hover scan's fixtures and its tree-wide balance check now pin both scans' reading
    /// of comments, strings, raw strings and interpolations.
    struct LexedSource {

        /// One piece of a string literal.
        enum Segment: Equatable {
            /// Literal text exactly as the source spells it, escapes included.
            case text(String)
            /// The code inside a `\( … )`.
            case interpolation(String)
        }

        /// One string literal and where it sits.
        struct Literal {
            /// From the opening delimiter's first byte (its `#`s included) to one past the closing one.
            var range: Range<Int>
            /// The 1-based line of the opening delimiter.
            var line: Int
            /// The literal's pieces, in order.
            var segments: [Segment]
            /// Whether the code before it, less whitespace, ends `defaultValue:`.
            var isDefaultValue: Bool
            /// The dotted name spelled directly before the innermost `(` enclosing the literal in
            /// its own code — `Text`, `String`, `CountCopy.phrase`, `.help` — or `nil` outside any
            /// call. Braces do not count, so a literal in a closure inside `Text(…)` is `Text`'s.
            var callee: String?
            /// Whether that call's argument list opens with `verbatim:`.
            var calleeIsVerbatim: Bool
            /// The index in `literals` of the first literal directly inside that call, when that is
            /// not this one — for a `defaultValue:`, its `String(localized:)` key.
            var keyIndex: Int?
            /// How many `#`s delimit it: 0 for a plain literal, 1 for `#"…"#`.
            var hashes: Int = 0
            /// Whether it is a `"""` literal.
            var isMultiline: Bool = false

            /// The literal's contents as the source spells them: text as written, each
            /// interpolation as `\(code)`.
            var sourceText: String {
                segments.map { segment -> String in
                    switch segment {
                    case .text(let text): return text
                    case .interpolation(let code): return "\\(" + code + ")"
                    }
                }.joined()
            }

            /// The literal's text as a strings catalog would hold it (#1483): escapes decoded, a
            /// multi-line literal's shared indentation, opening and closing line breaks and line
            /// continuations removed as the compiler removes them, and each interpolation as `%@`.
            ///
            /// Two declarations of one key are one text exactly when these agree, so the
            /// spelling of the source no longer counts: `\(docs)` and `\(documents)`, `’` and
            /// `\u{2019}`, or one sentence wrapped at different words in two `"""` literals.
            /// The cost is the placeholder's type, which only the compiler knows: an `Int` and a
            /// `String` interpolation both read `%@` here, where a catalog would hold `%lld` for
            /// one of them.
            var catalogText: String {
                let placeholder = "\u{FFFC}"
                var raw = segments.map { segment -> String in
                    switch segment {
                    case .text(let text): return text
                    case .interpolation: return placeholder
                    }
                }.joined()
                let escape = "\\" + String(repeating: "#", count: hashes)
                if isMultiline {
                    raw = Self.multilineBody(raw, escape: escape)
                }
                return Self.decodingEscapes(raw, escape: escape)
                    .replacingOccurrences(of: placeholder, with: "%@")
            }

            /// A `"""` literal's text without its delimiters' line breaks, its shared indentation
            /// (the whitespace before the closing delimiter) or its line continuations.
            /// - Parameters:
            ///   - raw: Everything between the delimiters, as the lexer collected it.
            ///   - escape: The literal's escape: a backslash and its delimiter's `#`s.
            /// - Returns: The body as the compiler builds it, escapes not yet decoded.
            static func multilineBody(_ raw: String, escape: String) -> String {
                var lines = raw.components(separatedBy: "\n")
                guard lines.count >= 2 else { return raw }
                lines.removeFirst()
                let indent = lines.removeLast()
                lines = lines.map { line in
                    if line.hasPrefix(indent) { return String(line.dropFirst(indent.count)) }
                    return line.allSatisfy { $0 == " " || $0 == "\t" } ? "" : line
                }
                var body = ""
                for (index, line) in lines.enumerated() {
                    let isLast = index == lines.count - 1
                    if !isLast, continues(line, escape: escape) {
                        body += line.dropLast(escape.count)
                    } else {
                        body += line
                        if !isLast { body += "\n" }
                    }
                }
                return body
            }

            /// Whether `line` ends in a line continuation: the escape, not itself escaped.
            /// - Parameters:
            ///   - line: One line of a `"""` literal's body.
            ///   - escape: The literal's escape.
            /// - Returns: `true` when the line break after it is not part of the text.
            static func continues(_ line: String, escape: String) -> Bool {
                guard line.hasSuffix(escape) else { return false }
                // In a plain literal `\\` is an escaped backslash, so only an odd run continues.
                guard escape == "\\" else { return true }
                return line.reversed().prefix { $0 == "\\" }.count % 2 == 1
            }

            /// `text` with each escape the literal's delimiter allows decoded: `\n`, `\t`, `\r`,
            /// `\0`, `\"`, `\'`, `\\` and `\u{…}` (each written `\#n` and so on in a `#"…"#`).
            /// - Parameters:
            ///   - text: The literal's text, escapes as the source spells them.
            ///   - escape: The literal's escape.
            /// - Returns: The text a reader sees.
            static func decodingEscapes(_ text: String, escape: String) -> String {
                var out = ""
                var rest = Substring(text)
                while let range = rest.range(of: escape) {
                    out += rest[..<range.lowerBound]
                    var after = rest[range.upperBound...]
                    guard let code = after.first else {
                        out += escape
                        rest = after
                        break
                    }
                    after = after.dropFirst()
                    switch code {
                    case "n": out += "\n"
                    case "t": out += "\t"
                    case "r": out += "\r"
                    case "0": out += "\0"
                    case "\"", "'", "\\": out.append(code)
                    case "u":
                        if after.first == "{", let close = after.firstIndex(of: "}"),
                           let value = UInt32(after[after.index(after: after.startIndex)..<close], radix: 16),
                           let scalar = Unicode.Scalar(value) {
                            out.unicodeScalars.append(scalar)
                            after = after[after.index(after: close)...]
                        } else {
                            out += escape + "u"
                        }
                    default:
                        out += escape
                        out.append(code)
                    }
                    rest = after
                }
                out += rest
                return out
            }
        }

        /// The file with every comment and string literal's contents replaced by spaces (newlines
        /// kept), and the `\(` and `)` around each interpolation blanked with them.
        let masked: [UInt8]
        /// Every string literal in the file, in the order they open.
        let literals: [Literal]

        /// The string key `literal` is filed under: its call's first literal when it is a
        /// `defaultValue:` with one, and otherwise its own text.
        func key(of literal: Literal) -> String {
            if literal.isDefaultValue, let index = literal.keyIndex {
                return literals[index].sourceText
            }
            return literal.sourceText
        }

        /// Lexes `source`.
        init(_ source: String) {
            enum Context {
                case code(frames: [Frame])
                case string(hashes: Int, multiline: Bool, literal: Int)
            }
            struct Frame {
                var callee: String?
                var verbatim: Bool
                var firstLiteral: Int?
            }
            let bytes = Array(source.utf8)
            var out = bytes
            var literals: [Literal] = []
            var lineStarts = [0]
            for (k, b) in bytes.enumerated() where b == 0x0A { lineStarts.append(k + 1) }
            func line(of offset: Int) -> Int {
                var lo = 0, hi = lineStarts.count - 1
                while lo < hi {
                    let mid = (lo + hi + 1) / 2
                    if lineStarts[mid] <= offset { lo = mid } else { hi = mid - 1 }
                }
                return lo + 1
            }
            var stack: [Context] = [.code(frames: [])]
            // Where each open interpolation's code began, innermost last.
            var interpolationStarts: [Int] = []
            // The text being collected for each open literal, innermost last.
            var pendingText: [[UInt8]] = []
            var i = 0
            func blank(_ range: Range<Int>) {
                for k in range where k < out.count && out[k] != 0x0A { out[k] = 0x20 }
            }
            func byte(_ k: Int) -> UInt8? { k < bytes.count ? bytes[k] : nil }
            func isNameByte(_ b: UInt8) -> Bool {
                (b >= 0x30 && b <= 0x39) || (b >= 0x41 && b <= 0x5A) || (b >= 0x61 && b <= 0x7A)
                    || b == 0x5F || b == 0x2E
            }
            func isSpace(_ b: UInt8) -> Bool { b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D }
            func flushText(into literal: Int) {
                guard let text = pendingText.last, !text.isEmpty else { return }
                literals[literal].segments.append(.text(String(decoding: text, as: UTF8.self)))
                pendingText[pendingText.count - 1] = []
            }
            let slash = UInt8(ascii: "/"), star = UInt8(ascii: "*"), quote = UInt8(ascii: "\"")
            let hash = UInt8(ascii: "#"), backslash = UInt8(ascii: "\\")
            let open = UInt8(ascii: "("), close = UInt8(ascii: ")")
            let defaultValueLabel = Array("defaultValue:".utf8), verbatimLabel = Array("verbatim:".utf8)
            while i < bytes.count {
                guard let context = stack.last else { break }
                switch context {
                case .code(var frames):
                    let c = bytes[i]
                    if c == slash, byte(i + 1) == slash {
                        var end = i
                        while end < bytes.count, bytes[end] != 0x0A { end += 1 }
                        blank(i..<end)
                        i = end
                    } else if c == slash, byte(i + 1) == star {
                        var depth = 0, end = i
                        while end < bytes.count {
                            if bytes[end] == slash, byte(end + 1) == star { depth += 1; end += 2 }
                            else if bytes[end] == star, byte(end + 1) == slash {
                                depth -= 1; end += 2
                                if depth == 0 { break }
                            } else { end += 1 }
                        }
                        blank(i..<end)
                        i = end
                    } else if c == hash || c == quote {
                        var j = i, hashes = 0
                        while byte(j) == hash { hashes += 1; j += 1 }
                        guard byte(j) == quote else { i = j; continue }   // `#if`, `#available`
                        let multiline = byte(j + 1) == quote && byte(j + 2) == quote
                        // What sits before the literal: the label it answers.
                        var p = i - 1
                        while p >= 0, isSpace(bytes[p]) { p -= 1 }
                        let labelStart = p - defaultValueLabel.count + 1
                        let isDefault = labelStart >= 0
                            && Array(bytes[labelStart...p]) == defaultValueLabel
                            && (labelStart == 0 || !isNameByte(bytes[labelStart - 1]))
                        let index = literals.count
                        literals.append(Literal(range: i..<i, line: line(of: i), segments: [],
                                                isDefaultValue: isDefault,
                                                callee: frames.last?.callee,
                                                calleeIsVerbatim: frames.last?.verbatim ?? false,
                                                keyIndex: frames.last?.firstLiteral,
                                                hashes: hashes, isMultiline: multiline))
                        if !frames.isEmpty, frames[frames.count - 1].firstLiteral == nil {
                            frames[frames.count - 1].firstLiteral = index
                            stack[stack.count - 1] = .code(frames: frames)
                        }
                        pendingText.append([])
                        i = j + (multiline ? 3 : 1)
                        stack.append(.string(hashes: hashes, multiline: multiline, literal: index))
                    } else if c == open {
                        // The call this parenthesis opens: the dotted name spelled right before it.
                        var n = i
                        while n > 0, isNameByte(bytes[n - 1]) { n -= 1 }
                        var a = i + 1
                        while a < bytes.count, isSpace(bytes[a]) { a += 1 }
                        let verbatim = a + verbatimLabel.count <= bytes.count
                            && Array(bytes[a..<a + verbatimLabel.count]) == verbatimLabel
                        frames.append(Frame(callee: n < i ? String(decoding: bytes[n..<i], as: UTF8.self) : nil,
                                            verbatim: verbatim, firstLiteral: nil))
                        stack[stack.count - 1] = .code(frames: frames)
                        i += 1
                    } else if c == close {
                        if frames.isEmpty, stack.count > 1 {
                            // The `)` that closes an interpolation: blanked with its `\(`, so the
                            // masked copy's parentheses stay balanced.
                            blank(i..<i + 1)
                            stack.removeLast()
                            let start = interpolationStarts.removeLast()
                            if case .string(_, _, let literal) = stack.last {
                                literals[literal].segments.append(
                                    .interpolation(String(decoding: bytes[start..<i], as: UTF8.self)))
                            }
                        } else {
                            if !frames.isEmpty { frames.removeLast() }
                            stack[stack.count - 1] = .code(frames: frames)
                        }
                        i += 1
                    } else {
                        i += 1
                    }
                case .string(let hashes, let multiline, let literal):
                    let c = bytes[i]
                    if c == backslash {
                        var j = i + 1, seen = 0
                        while seen < hashes, byte(j) == hash { seen += 1; j += 1 }
                        if seen == hashes, byte(j) == open {
                            blank(i..<j + 1)
                            flushText(into: literal)
                            i = j + 1
                            interpolationStarts.append(i)
                            stack.append(.code(frames: []))
                        } else if hashes == 0 {
                            blank(i..<i + 2)   // an escape: `\"` must not close the string
                            pendingText[pendingText.count - 1] += bytes[i..<min(i + 2, bytes.count)]
                            i += 2
                        } else {
                            blank(i..<i + 1)
                            pendingText[pendingText.count - 1].append(c)
                            i += 1
                        }
                    } else if c == quote,
                              !multiline || (byte(i + 1) == quote && byte(i + 2) == quote) {
                        let quoteEnd = i + (multiline ? 3 : 1)
                        var j = quoteEnd, seen = 0
                        while seen < hashes, byte(j) == hash { seen += 1; j += 1 }
                        if seen == hashes {
                            flushText(into: literal)
                            pendingText.removeLast()
                            literals[literal].range = literals[literal].range.lowerBound..<j
                            stack.removeLast()
                            i = j
                        } else {
                            blank(i..<i + 1)
                            pendingText[pendingText.count - 1].append(c)
                            i += 1
                        }
                    } else {
                        blank(i..<i + 1)
                        pendingText[pendingText.count - 1].append(c)
                        i += 1
                    }
                }
            }
            self.masked = out
            self.literals = literals
        }
    }
}

// MARK: - Device-count lines say what they count (row Copy-2a)

extension CodingStandardsAuditTests {

    /// One line on a screen that counts the reader's own downloads and index, which said, or let a reader take it, that
    /// it covered the whole series (the owner's answers 265 and 266; decision 566): its row in the audit,
    /// `Planning/app-copy-strategy/Whole-series-lines-2026-12-06.md`, the key it shipped under, and the key and text it
    /// ships under now.
    struct DeviceCountLine: Sendable {
        /// The audit's row, 1 to 10.
        let row: Int
        /// The key the claim shipped under, which no declaration carries now; `nil` where the key stays, for the screens
        /// that count data bundled with the app.
        let retired: String?
        /// The key the line ships under now.
        let key: String
        /// Its one text, as ``LexedSource/Literal/catalogText`` reads it.
        let text: String
        /// How many `defaultValue:`s declare it.
        let declarations: Int
    }

    /// The audit's ten rows as row Copy-2a rewrote them, most with the words "indexed" or "downloaded"; row 10, whose
    /// comparison really is with the series, says what it compares with what. Each text is a language pin (decision 9
    /// of the plan of record from 2026-10-14): a good reason to reword one is enough, with its entry brought to the new
    /// text in the same change. What the entries hold is decision 566's rule: the old key does not come back.
    static let deviceCountLines: [DeviceCountLine] = [
        DeviceCountLine(row: 1, retired: "search.prompt", key: "search.prompt.v2",
                        text: "Enter keywords to search the volumes you’ve downloaded.", declarations: 1),
        DeviceCountLine(row: 2, retired: "search.prompt.meaning", key: "search.prompt.meaning.v2",
                        text: "Ask a question to search by meaning in the volumes you’ve downloaded.", declarations: 1),
        DeviceCountLine(row: 3, retired: "analytics.prompt.detail", key: "analytics.prompt.detail.v2",
                        text: "Type a keyword and tap Search to chart its frequency across the volumes you’ve indexed.",
                        declarations: 1),
        DeviceCountLine(row: 3, retired: "analytics.prompt.detail.mac", key: "analytics.prompt.detail.mac.v2",
                        text: "Type a keyword and click Search to chart its frequency across the volumes you’ve indexed.",
                        declarations: 1),
        DeviceCountLine(row: 4, retired: "chronology.prompt.detail", key: "chronology.prompt.detail.v2",
                        text: "Pick a start and end date, then tap Show to browse every indexed document from that period.",
                        declarations: 1),
        DeviceCountLine(row: 4, retired: "chronology.prompt.detail.mac", key: "chronology.prompt.detail.mac.v2",
                        text: "Pick a start and end date, then click Show to browse every indexed document from that period.",
                        declarations: 1),
        DeviceCountLine(row: 5, retired: "wordcloud.scope.corpus", key: "wordcloud.scope.corpus.v2",
                        text: "All Indexed Volumes", declarations: 3),
        DeviceCountLine(row: 6, retired: nil, key: "analytics.scope.indexed",
                        text: "All indexed volumes", declarations: 1),
        DeviceCountLine(row: 7, retired: nil, key: "analytics.scope.menu.help.indexed",
                        text: "Restrict the analysis to a subseries or a single volume, or chart all the volumes you’ve indexed.",
                        declarations: 1),
        DeviceCountLine(row: 8, retired: "wordcloud.info.tap.detail", key: "wordcloud.info.tap.detail.v2",
                        text: "Charts how often that term appears across all the volumes you’ve indexed, in Corpus Analytics; the word’s menu also offers a scoped chart and a direct Search.",
                        declarations: 1),
        DeviceCountLine(row: 9, retired: "wordcloud.info.shows.detail.v2", key: "wordcloud.info.shows.detail.v3",
                        text: "The meaningful terms in the chosen scope — a document, volume, subseries, collection, tag, saved search, custom volume scope, working corpus, or all the volumes you’ve indexed. “Size words by” chooses what the sizes mean.",
                        declarations: 1),
        DeviceCountLine(row: 9, retired: "wordcloud.window.empty.detail", key: "wordcloud.window.empty.detail.v2",
                        text: "Pick a scope above, or open a word cloud from a document, volume, collection, tag, saved search, volume scope, working corpus, or all the volumes you’ve indexed.",
                        declarations: 1),
        DeviceCountLine(row: 10, retired: "wordcloud.keyness.unavailable.nothingDistinctive",
                        key: "wordcloud.keyness.unavailable.nothingDistinctive.v2",
                        text: "Compared with the whole series, no word is used more often in this scope. Its vocabulary is typical of the series.",
                        declarations: 1),
        DeviceCountLine(row: 10, retired: "search.collocation.unavailable.nothingDistinctive",
                        key: "search.collocation.unavailable.nothingDistinctive.v2",
                        text: "Compared with the whole series, no word is used more often near your matches. That is a real result, not an error: this query sits in ordinary FRUS prose.",
                        declarations: 1),
    ]

    /// Each screen that hosts `AnalyticsScopeBar`, with what its whole scope counts (rows 6 and 7). The bar names that
    /// scope for its host: "All indexed volumes" where the host counts the device's index, and "Whole corpus", as it
    /// read, where it counts the series from data bundled with the app (decision 566 lets a line over bundled data
    /// stand). The audit read the bar as Corpus Analytics' alone; Archival Analytics and the semantic map scope over the
    /// series.
    static let scopeBarHosts: [String: String] = [
        "Analytics/AnalyticsView.swift": ".indexed",
        "Analytics/PersonAnalyticsView.swift": ".indexed",
        "Analytics/CrossReferenceAnalyticsView.swift": ".indexed",
        "Analytics/ArchivalAnalyticsView.swift": ".series",
        "Semantic/Map/SemanticMapSpikeView.swift": ".series",
    ]

    /// The audit's ten device-count lines say what they count (the owner's answer 266, row Copy-2a): none of the keys
    /// they shipped under is declared, each ships its new text, and each host of the analytics scope bar names what its
    /// whole scope counts.
    @Test("CodingStandardsAudit: the audit's device-count lines say what they count (answer 266)")
    func deviceCountLinesSayWhatTheyCount() throws {
        let lexed = try Self.lexedAppSources()
        let texts = Self.declaredTexts(in: lexed)
        for line in Self.deviceCountLines {
            if let retired = line.retired {
                #expect(texts[retired] == nil, """
                    row \(line.row): \(retired) still ships \(texts[retired]?.keys.sorted() ?? []) \
                    at \(texts[retired]?.values.flatMap { $0 }.sorted() ?? [])
                    """)
            }
            let found = texts[line.key] ?? [:]
            #expect(Array(found.keys) == [line.text],
                    "row \(line.row): \(line.key) ships \(found.keys.sorted()), not \"\(line.text)\"")
            #expect(found.values.map(\.count).reduce(0, +) == line.declarations,
                    "row \(line.row): \(line.key) is declared at \(found.values.flatMap { $0 }.sorted())")
        }
        // The bar's hosts, read with comments and strings blanked, so only code counts.
        var hosts: [String: String] = [:]
        for (path, source) in lexed {
            let code = String(decoding: source.masked, as: UTF8.self)
            let constructions = code.components(separatedBy: "AnalyticsScopeBar(").count - 1
            guard constructions > 0 else { continue }
            #expect(constructions == 1, "\(path) constructs the scope bar \(constructions) times")
            let names = [".indexed", ".series"].filter { code.contains("wholeScope: \($0)") }
            hosts[path] = names.count == 1 ? names[0] : "\(names)"
        }
        #expect(hosts == Self.scopeBarHosts, "the scope bar's hosts name \(hosts.sorted { $0.key < $1.key })")
    }
}

// MARK: - Internal names, numbers and coverage (row Copy-4)

/// The copy strategy's three checks (`Planning/App-Copy-Strategy-2026-12-04.md` §3.4), as the owner set them: the
/// internal-name scan and the widened count scan fail (decision 592, answer 285), and so does the coverage scan
/// (decision 636, answer 314). Each keeps the tree's entries of the day it was written as a baseline that can only
/// shrink, held like `countCopyBaseline`: a new entry fails at once, a fixed one left listed fails as stale, and each
/// list's size is pinned by a ceiling, so listing an entry is a visible edit to two numbers. The readability report
/// beside them fails nothing (`Planning/app-copy-strategy/proof_metrics.py`).
///
/// All three read the literals the other copy scans read, through `lexedAppSources()`: every Swift file under
/// `FRUSExplorer/` and `FRUSCoreKit/`. The widgets' strings are outside them, as they are outside the other copy scans.
///
/// ## Internal names (`stringsNameNoInternals`)
/// The text a reader is shown: a `defaultValue:`, or the first string of a key-taking SwiftUI call (`Text`, `.help`,
/// the rest of `CopyScan.isKeyTakingCall`) — the first, so a `Label`'s `systemImage:` name is not read. Its text is read
/// as a catalog holds it (`LexedSource.Literal.catalogText`), so an escape such as `\n` is not read as a letter and an
/// interpolation is `%@`. It flags, in `CopyChecks.internalNames(in:)`:
/// - a file path: a run of names joined by `/` that starts `~/`, `./`, `../` or `/`, or in which a name holds a capital
///   after a lower-case letter, an underscore or a file extension. "day/month/year" and "1961/63" are prose; a run whose
///   first name holds a dot (`github.com/…`) is a web address, which the reader can follow, and is not flagged;
/// - a file name with a code or data file's extension (`.swift`, `.json`, `.sqlite` and the others in `fileExtensions`);
/// - a `frus:` attribute; a hexadecimal digest of seven characters or more, with a letter and a digit in it;
/// - an issue number, `#` and two to five digits;
/// - a `camelCase` or `snake_case` identifier, less the product names in `productNames` (`iCloud`, `macOS`).
///
/// ## Numbers (`numbersInProseAreGrouped`)
/// The count scan's rule widened to any `%lld` (or `%ld`, `%d`, `%N$lld`) in the text itself, whatever word follows
/// it: a specifier written in the text is filled by `String(format:)`, which prints "12067" ungrouped. An interpolated
/// number is not read here: `String(localized:)` formats it for the locale (the year scan's own finding). A literal the
/// count scan already flags is left to it: its entry in `countCopyBaseline` is the debt, and `CountCopy`'s `%@` forms
/// group as they singularise. A number that is not a quantity, or that cannot pass 999 — a year, a page, a status
/// code, a format version, a percentage, a step or a small setting — is listed in `numberScanExemptions` with its kind,
/// which is the reason: a year or a page is never grouped, and a row must not "fix" one.
///
/// ## Counts in `Text(verbatim:)` (`verbatimTextGroupsItsCounts`, L131)
/// The one interpolation nothing formats: `Text(verbatim:)` prints what it interpolates as Swift describes it, so a
/// count reads "79227" where the reader's format reads "79,227" (#2235). The check reads every literal of a
/// `Text(verbatim:)` and flags an interpolation that is a bare path (`CopyScan.barePath`) whose last name says it is a
/// count: `count` or `total`, or a name ending `Count` or `Total` (`CopyChecks.countName`). A count formatted where it
/// is interpolated (`\(n.formatted())`, `\(n, format: .number)`) is not a bare path and is not read. Nor is a number
/// named otherwise: a year, a document's number and a rank stay ungrouped, and are not counts by these names. A
/// literal the count scan flags is left to it, as the number scan leaves it: its entry in `countCopyBaseline` is the
/// debt, and `CountCopy` groups as it singularises. It holds no baseline. When it was written it read 59 such literals
/// and found 14 counts in 13 of them: Chronology's five and Corpus Analytics' four, which #2235 names, and five more in
/// four other views; L131 grouped all of them. What it cannot see: a count under another name, a count passed through a
/// call, and a count interpolated into a plain `String` that a `Text` shows later.
///
/// ## Coverage (`proseHasABlockOrAProof`)
/// **Prose length**, which the strategy leaves undefined: a `defaultValue:` whose text, its placeholders taken out, holds
/// six words or more, a word being a run of letters with any apostrophe or hyphen inside it (`CopyChecks.isProse`).
/// Triple-quoted texts count like any other. The orchestrator's proxy at `030d40d8` used the same threshold over
/// single-line texts alone (705 of 2,270 prose strings with neither). A key is covered when a SOURCE annotation in an
/// EditableContent area file names it (`EditableContentKeyTests.blocks(in:)`, which drops a wildcard), or when a proof
/// under `Docs/EditableContent/Proofs/` names it in backticks. Entries are keys alone, not files: a block covers its key
/// wherever it is declared.
///
/// ## When a scan fails
/// - **A new entry.** Fix the text: name the thing as the reader knows it; group the number (a `%@` fed
///   `n.formatted()`, or `CountCopy`); or give the prose a block — its key and its text in the area file that holds its
///   neighbours, with no `lines:` range needed. Never list it. A number that is not a quantity goes in
///   `numberScanExemptions` with its kind, and its ceiling goes up in plain sight.
/// - **A stale entry.** Fixed, re-keyed or moved: delete it and lower the ceiling.
/// - **After a merge,** the two sides' fixes show as stale entries: delete them. To re-take a list whole after a rule is
///   widened, run the scan with `TEST_RUNNER_COPY_SCAN_DUMP=<folder>`, and each scan writes its entries there as
///   Swift lines (`dumpIfAsked`).
///
/// Version history:
///   1.0 — 2026-12-08: row Copy-4 — the internal-name, number and coverage scans, with their baselines
///   1.1 — 2026-12-09: row Copy-6m — the coverage scan reads the screens' proofs, `Proofs/Screens/`, with the export
///         proofs, which place 24 more keys; with the two Copy-5's export proofs place, the coverage ceiling goes
///         625 → 599. Eight `numberBaseline` entries gone, re-keyed with their counts grouped, so its ceiling goes 78 → 70
///   1.2 — 2026-12-10: row 1.1's copy pass — the chronology's dating line names no attribute (the owner's answer 388), so
///         `internalNameBaseline`'s ceiling goes 3 → 2, and About the Series' administration line none either (answer
///         398), 2 → 1; the semantic map's method line is sentences with grouped figures under new keys (answer 386), and
///         About the Series' source-note unit and the Word Cloud's keyness candidates group theirs (answers 398 and 399),
///         so `numberBaseline`'s goes 70 → 67
///   1.3 — 2026-12-10: row 1.1's copy pass — Collocates' rows group their counts, under new keys in the kit (the owner's
///         answers 414 and 415), so `numberBaseline`'s ceiling goes 67 → 65, and their unpriced row, which now has a
///         block, leaves `coverageBaseline`, 599 → 598; the Word Cloud's rows group theirs too (answer 451), 65 → 63
///   1.4 — 2026-12-10: row 1.1's copy pass — the keyword fallback's sentence on filters, whose words the owner chose
///         (answer 464), now has a block, so it leaves `coverageBaseline`, 598 → 597
///   1.5 — L131 (#2235): a fourth check, `verbatimTextGroupsItsCounts`, for a count interpolated bare into
///         `Text(verbatim:)`, with no baseline; and the Word Cloud's *Distinctive* note groups its candidates under a new
///         key, so `numberBaseline`'s ceiling goes 63 → 62, and with a block for the new key, `coverageBaseline`'s 596 → 595
///   1.6 — L136 (#2259): the iCloud line for an account the app couldn't check is under a new key with a block, so
///         `coverageBaseline` loses `cloudkit.account.couldNotDetermine`, and its ceiling goes 595 → 594
///   1.7 — 2026-12-18: row L139 (#2229) — 15 strings of prose that the count list held are re-keyed `.one` and
///         `.many`, each pair with a block, so `coverageBaseline` loses their old keys, and its ceiling goes 594 → 579
///   1.8 — L162 (the owner's answer 790): an empty subseries's sentence is one of two, under new keys with blocks, so
///         `coverageBaseline` loses `browser.subseries.emptyState`, and its ceiling goes 579 → 578
extension CodingStandardsAuditTests {

    // MARK: The tree tests

    /// No text the app shows names a file, an attribute, a digest, an issue or an identifier, beyond
    /// `internalNameBaseline`.
    @Test("CodingStandardsAudit: no text the app shows names its internals, against a baseline that only shrinks (Copy-4)")
    func stringsNameNoInternals() throws {
        let files = try Self.lexedAppSources()
        var shown = 0
        var flagged: [String: [String]] = [:]
        for (path, lexed) in files {
            for literal in lexed.literals where CopyChecks.isShownText(literal) {
                shown += 1
                let names = CopyChecks.internalNames(in: literal.catalogText)
                guard !names.isEmpty else { continue }
                flagged["\(path) | \(lexed.key(of: literal))", default: []]
                    .append("line \(literal.line): \(names.joined(separator: ", "))")
            }
        }
        // 7,280 literals were in the count scan's scope when it was written; this scope is narrower by the
        // non-first strings of key-taking calls. A floor well under that catches a lexer that stopped reading.
        #expect(shown >= 6_000, "Only \(shown) shown text(s) read: the scan is broken, not the tree clean.")
        Self.dumpIfAsked(flagged.keys, as: "internalNameBaseline")
        let violations = Self.baselineViolations(
            flagged: Set(flagged.keys), baseline: Self.internalNameBaseline, exempt: [],
            ceiling: Self.internalNameBaselineCeiling, exemptionCeiling: 0)
        #expect(violations.isEmpty, """
            \(violations.map { Self.describe($0, of: .internalNames, at: flagged) }.joined(separator: "\n\n"))
            """)
    }

    /// No text writes a `%lld` the count scan does not already list, beyond `numberBaseline` and the non-quantities
    /// in `numberScanExemptions`.
    @Test("CodingStandardsAudit: no text writes an ungrouped number, against a baseline that only shrinks (Copy-4)")
    func numbersInProseAreGrouped() throws {
        let files = try Self.lexedAppSources()
        var flagged: [String: [String]] = [:]
        for (path, lexed) in files {
            for literal in lexed.literals where CopyScan.isInScope(literal) {
                guard CopyChecks.writesAnIntegerSpecifier(literal), !CopyScan.countsBeforeANoun(literal) else { continue }
                flagged["\(path) | \(lexed.key(of: literal))", default: []].append("line \(literal.line)")
            }
        }
        // 109 such literals at cd21091f, read by a script before this scan existed.
        #expect(flagged.count >= 80, "Only \(flagged.count) entr(ies) flagged: the scan is broken, not the tree clean.")
        Self.dumpIfAsked(flagged.keys, as: "numberBaseline")
        let violations = Self.baselineViolations(
            flagged: Set(flagged.keys), baseline: Self.numberBaseline,
            exempt: Self.numberScanExemptions.keys.sorted(),
            ceiling: Self.numberBaselineCeiling, exemptionCeiling: Self.numberScanExemptionsCeiling)
        #expect(violations.isEmpty, """
            \(violations.map { Self.describe($0, of: .numbers, at: flagged) }.joined(separator: "\n\n"))
            """)
    }

    /// No `Text(verbatim:)` interpolates a count bare, which it would print ungrouped (L131, #2235).
    @Test("CodingStandardsAudit: no Text(verbatim:) prints a count ungrouped (L131, #2235)")
    func verbatimTextGroupsItsCounts() throws {
        let files = try Self.lexedAppSources()
        var verbatim = 0
        var flagged: [String] = []
        for (path, lexed) in files {
            for literal in lexed.literals where CopyChecks.isVerbatimText(literal) {
                verbatim += 1
                guard !CopyScan.countsBeforeANoun(literal) else { continue }
                for count in CopyChecks.bareCounts(literal) {
                    flagged.append("\(path) line \(literal.line): \\(\(count)) in “\(literal.sourceText)”")
                }
            }
        }
        // A floor well under the 59 literals read when the check was written (L131) catches a lexer that stopped reading them.
        #expect(verbatim >= 40, "Only \(verbatim) Text(verbatim:) literal(s) read: the check is broken, not the tree clean.")
        #expect(flagged.isEmpty, """
            Of the \(verbatim) Text(verbatim:) literals read, \(flagged.count) interpolate a count bare, which prints \
            ungrouped: “79227” where the reader's format reads “79,227” (#2235). Interpolate each as \\(n.formatted()), \
            or pass it through CountCopy where a noun follows it: \(flagged.joined(separator: "; "))
            """)
    }

    /// Every key of prose length has an EditableContent block or a place in a proof, beyond `coverageBaseline`.
    @Test("CodingStandardsAudit: every prose string has an EditableContent block or a place in a proof, against a baseline that only shrinks (Copy-4)")
    func proseHasABlockOrAProof() throws {
        let files = try Self.lexedAppSources()
        var prose: [String: [String]] = [:]
        for (path, lexed) in files {
            for literal in lexed.literals where literal.isDefaultValue && literal.keyIndex != nil {
                guard CopyChecks.isProse(literal.catalogText) else { continue }
                prose[lexed.key(of: literal), default: []].append("\(path) line \(literal.line)")
            }
        }
        let blocks = try Self.blockKeys(), proofs = try Self.proofKeys()
        // At cd21091f: 2,182 prose keys, 1,544 of them with a block, 13 more in a proof alone and 625 with neither
        // (the dump's totals). Floors well under these catch a reader that stopped reading.
        #expect(prose.count >= 2_000, "Only \(prose.count) prose key(s) read: the scan is broken, not the tree clean.")
        #expect(blocks.count >= 1_500, "Only \(blocks.count) block key(s) read from EditableContent.")
        #expect(proofs.count >= 200, "Only \(proofs.count) key(s) read from the proofs.")
        let flagged = Set(prose.keys).subtracting(blocks).subtracting(proofs)
        Self.dumpIfAsked(flagged, as: "coverageBaseline")
        Self.dumpLineIfAsked("""
            \(prose.count) prose keys: \(prose.keys.filter { blocks.contains($0) }.count) with a block, \
            \(prose.keys.filter { !blocks.contains($0) && proofs.contains($0) }.count) in a proof alone, \
            \(flagged.count) with neither
            """, as: "coverageTotals")
        let violations = Self.baselineViolations(
            flagged: flagged, baseline: Self.coverageBaseline, exempt: [],
            ceiling: Self.coverageBaselineCeiling, exemptionCeiling: 0)
        #expect(violations.isEmpty, """
            \(violations.map { Self.describe($0, of: .coverage, at: prose) }.joined(separator: "\n\n"))
            """)
    }

    // MARK: What covers a key

    /// Every key a SOURCE annotation names in the EditableContent area files, wildcards dropped.
    static func blockKeys() throws -> Set<String> {
        Set(try EditableContentKeyTests.editableContentFiles()
            .flatMap { EditableContentKeyTests.blocks(in: $0.text) }
            .flatMap(\.keys))
    }

    /// Every string the proofs under `Docs/EditableContent/Proofs/` write in backticks: each paragraph's keys, and the
    /// CSV lines' keys, as `ExportProofTests` writes them, and each quotation's keys in `Screens/`, as
    /// `ScreenProofTests` writes them (row Copy-6m).
    static func proofKeys() throws -> Set<String> {
        let folder = copyScanSourceRoot.deletingLastPathComponent().appendingPathComponent("Docs/EditableContent/Proofs")
        let names = (FileManager.default.enumerator(atPath: folder.path)?.allObjects as? [String] ?? [])
            .filter { $0.hasSuffix(".md") }
        let ticked = try NSRegularExpression(pattern: "`([^`\n]+)`")
        var keys = Set<String>()
        for name in names {
            let text = try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
            for match in ticked.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                if let range = Range(match.range(at: 1), in: text) { keys.insert(String(text[range])) }
            }
        }
        return keys
    }

    // MARK: Reporting

    /// The names one shrink-only list goes by in its failure messages, and what to do with a new entry.
    struct ShrinkOnlyList: Sendable {
        /// The baseline's name.
        let list: String
        /// Its ceiling's name.
        let ceiling: String
        /// The exemptions' name, where the scan has them.
        let exemptions: String?
        /// What a new entry is, and what to do instead of listing it.
        let newEntry: String

        /// `internalNameBaseline`'s names.
        static let internalNames = ShrinkOnlyList(
            list: "internalNameBaseline", ceiling: "internalNameBaselineCeiling", exemptions: nil,
            newEntry: """
                New internal name in text the reader is shown — a file path, a `frus:` attribute, a digest, an issue \
                number or a code identifier. Say what it is in the reader's words, as `.claude/rules/copy.md` asks
                """)
        /// `numberBaseline`'s names.
        static let numbers = ShrinkOnlyList(
            list: "numberBaseline", ceiling: "numberBaselineCeiling", exemptions: "numberScanExemptions",
            newEntry: """
                New ungrouped number — a `%lld` written in the text is filled by String(format:), which prints \
                "12067". Pass the number as a `%@` fed `n.formatted()`, or through `CountCopy` before a noun. A \
                number that is not a quantity (a year, a page) goes in numberScanExemptions with its kind, and \
                numberScanExemptionsCeiling goes up with it
                """)
        /// `coverageBaseline`'s names.
        static let coverage = ShrinkOnlyList(
            list: "coverageBaseline", ceiling: "coverageBaselineCeiling", exemptions: nil,
            newEntry: """
                New prose string with no EditableContent block and no place in a proof. Give it a block in the area \
                file under Docs/EditableContent/ that holds its neighbours: a SOURCE annotation naming its file and \
                its key, and its text. A block with the key and its text is enough: no `lines:` range is needed
                """)
    }

    /// `violation` as a tree test reports it, with what to do; `sites` gives each entry's places.
    static func describe(_ violation: BaselineViolation, of names: ShrinkOnlyList,
                         at sites: [String: [String]]) -> String {
        switch violation {
        case .duplicate(let entry):
            return "\(names.list) lists \(entry) twice. Delete one and lower \(names.ceiling)."
        case .overlap(let entry):
            return "\(entry) is both in \(names.list) and in \(names.exemptions ?? "the exemptions"). It is one or the other."
        case .new(let entry):
            let at = (sites[entry] ?? []).joined(separator: "; ")
            return "\(names.newEntry). Do not add it to \(names.list), which may only shrink: \(entry) (\(at))"
        case .stale(let entry):
            return "\(names.list) lists an entry the scan no longer flags — fixed, re-keyed or moved. Delete it and lower \(names.ceiling) to match: \(entry)"
        case .staleExemption(let entry):
            return "\(names.exemptions ?? "The exemptions") list an entry the scan no longer flags. Delete it: \(entry)"
        case .ceiling(let count, let ceiling):
            return """
                \(names.list) holds \(count) entries against a ceiling of \(ceiling). The list only shrinks: after \
                deleting fixed entries, lower \(names.ceiling) to the new count. Raising it lists what the scan refuses.
                """
        case .exemptionCeiling(let count, let ceiling):
            return """
                \(names.exemptions ?? "The exemptions") hold \(count) entries against a pinned \(ceiling). A new one \
                needs its kind, and the ceiling raised with it.
                """
        }
    }

    /// Writes `entries`, sorted, one Swift line each, to `<folder>/<name>.txt` when the test runner's environment
    /// names a folder in `COPY_SCAN_DUMP` (xcodebuild passes `TEST_RUNNER_COPY_SCAN_DUMP` through): what a row pastes
    /// when it re-takes a list after widening a rule. Does nothing otherwise.
    static func dumpIfAsked(_ entries: some Sequence<String>, as name: String) {
        guard let folder = ProcessInfo.processInfo.environment["COPY_SCAN_DUMP"], !folder.isEmpty else { return }
        let lines = entries.sorted().map { "        #\"" + $0 + "\"#," }
        try? (lines.joined(separator: "\n") + "\n")
            .write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
    }

    /// Writes `line` to `<folder>/<name>.txt` when `COPY_SCAN_DUMP` names a folder, as `dumpIfAsked` does: the counts a
    /// row's record states beside a re-taken list.
    static func dumpLineIfAsked(_ line: String, as name: String) {
        guard let folder = ProcessInfo.processInfo.environment["COPY_SCAN_DUMP"], !folder.isEmpty else { return }
        try? (line + "\n")
            .write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
    }

    // MARK: The rules

    /// The three scans' rules over one literal's text.
    enum CopyChecks {

        /// Product names spelled in `camelCase`, which are the reader's words.
        static let productNames: Set<String> = [
            "iCloud", "iPhone", "iPad", "iPadOS", "iOS", "macOS", "watchOS", "tvOS", "visionOS", "iTunes", "BibTeX",
        ]

        /// The extensions of code and data files, which a reader is never handed by name.
        static let fileExtensions = [
            "swift", "json", "jsonl", "py", "sh", "zsh", "sqlite", "db", "plist", "bin", "xcframework", "xcresult",
            "gguf", "yml", "yaml",
        ]

        /// A run of names joined by `/`, with an optional `~/`, `./`, `../` or `/` before it.
        static let slashRun = try! NSRegularExpression(
            pattern: #"(?<![\w./:-])(?:~/|\.{1,2}/|/)?[\w.-]+(?:/[\w.-]+)+/?"#)
        /// A file name with one of `fileExtensions`.
        static let fileName = try! NSRegularExpression(
            pattern: #"\b[\w-]+(?:\.[\w-]+)*\.(?:"# + fileExtensions.joined(separator: "|") + #")\b"#)
        /// The other internal names, each with its kind.
        static let others: [(kind: String, pattern: NSRegularExpression)] = [
            ("frus: attribute", try! NSRegularExpression(pattern: #"\bfrus:[\w-]+"#)),
            ("digest", try! NSRegularExpression(pattern: #"\b(?=[0-9a-f]*[a-f])(?=[0-9a-f]*[0-9])[0-9a-f]{7,64}\b"#)),
            ("issue number", try! NSRegularExpression(pattern: #"(?<![\w&])#\d{2,5}\b"#)),
            ("identifier", try! NSRegularExpression(pattern: #"\b[a-z]+(?:[A-Z][a-z0-9]*)+\b"#)),
            ("identifier", try! NSRegularExpression(pattern: #"\b[a-z0-9]+(?:_[a-z0-9]+)+\b"#)),
        ]
        /// A `printf` specifier, which `isProse` takes out before it counts.
        static let specifier = try! NSRegularExpression(
            pattern: #"%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?(?:ll|l|h)?[@dDuUxXoOfeEgGcsSaA%]"#)
        /// An integer specifier, which `writesAnIntegerSpecifier` looks for.
        static let integerSpecifier = try! NSRegularExpression(pattern: #"%(?:\d+\$)?(?:lld|ld|d)\b"#)
        /// A word, as `proof_metrics.py` counts one.
        static let word = try! NSRegularExpression(pattern: #"[A-Za-z][A-Za-z’'-]*"#)

        /// Whether `literal` is text the reader is shown: a `defaultValue:`, or the first string of a key-taking call.
        static func isShownText(_ literal: LexedSource.Literal) -> Bool {
            literal.isDefaultValue || (CopyScan.isKeyTakingCall(literal.callee) && literal.keyIndex == nil)
        }

        /// The internal names in `text`, each as `kind: token`, in order of kind.
        static func internalNames(in text: String) -> [String] {
            let whole = NSRange(text.startIndex..., in: text)
            func tokens(_ pattern: NSRegularExpression) -> [String] {
                pattern.matches(in: text, range: whole).compactMap { Range($0.range, in: text).map { String(text[$0]) } }
            }
            let paths = tokens(slashRun).filter(isPath)
            var found = paths.map { "path: \($0)" }
            found += tokens(fileName).filter { name in !paths.contains { $0.contains(name) } }.map { "file: \($0)" }
            for (kind, pattern) in others {
                found += tokens(pattern).filter { !productNames.contains($0) }.map { "\(kind): \($0)" }
            }
            return found
        }

        /// Whether a run of names joined by `/` is a path and not prose or a web address.
        static func isPath(_ run: String) -> Bool {
            if run.hasPrefix("~/") || run.hasPrefix("./") || run.hasPrefix("../") || run.hasPrefix("/") { return true }
            let names = run.split(separator: "/").map(String.init)
            if let host = names.first, host.contains(".") { return false }
            return names.contains { name in
                (!productNames.contains(name) && name.range(of: #"[a-z][A-Z]|_"#, options: .regularExpression) != nil)
                    || fileExtensions.contains { name.hasSuffix("." + $0) }
            }
        }

        /// Whether `literal`'s own text writes an integer specifier: interpolations are formatted for the locale.
        static func writesAnIntegerSpecifier(_ literal: LexedSource.Literal) -> Bool {
            literal.segments.contains { segment in
                guard case .text(let text) = segment else { return false }
                return integerSpecifier.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
            }
        }

        /// A name that says its value is a count: `count` or `total`, or a name ending `Count` or `Total`
        /// (`volumeCount`, `engagedCount`).
        static let countName = try! NSRegularExpression(pattern: #"^(?:count|total)$|[a-z0-9](?:Count|Total)$"#)

        /// Whether `literal` is a `Text(verbatim:)`'s own, whose interpolations nothing formats.
        static func isVerbatimText(_ literal: LexedSource.Literal) -> Bool {
            literal.calleeIsVerbatim && (literal.callee == "Text" || literal.callee == "SwiftUI.Text")
        }

        /// The counts a `Text(verbatim:)` literal interpolates bare, in order: each interpolation that is a path and
        /// nothing else (`CopyScan.barePath`) and whose last name is a count's (`countName`). Empty for any other literal.
        static func bareCounts(_ literal: LexedSource.Literal) -> [String] {
            guard isVerbatimText(literal) else { return [] }
            return literal.segments.compactMap { segment -> String? in
                guard case .interpolation(let raw) = segment else { return nil }
                let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard CopyScan.barePath.firstMatch(in: code, range: NSRange(code.startIndex..., in: code)) != nil,
                      let last = code.components(separatedBy: ".").last,
                      countName.firstMatch(in: last, range: NSRange(last.startIndex..., in: last)) != nil
                else { return nil }
                return code
            }
        }

        /// Whether `text` is of prose length: six words or more once its specifiers are taken out.
        static func isProse(_ text: String) -> Bool {
            let bare = specifier.stringByReplacingMatches(
                in: text, range: NSRange(text.startIndex..., in: text), withTemplate: " ")
            return word.numberOfMatches(in: bare, range: NSRange(bare.startIndex..., in: bare)) >= 6
        }
    }

    // MARK: Fixtures

    /// One text and what each rule finds in it.
    struct CopyCheckFixture: CustomTestStringConvertible, Sendable {
        /// The text.
        let text: String
        /// The internal names `internalNames(in:)` must find, in its order.
        let names: [String]
        /// Whether `isProse` reads it as prose.
        let prose: Bool
        /// The case name Swift Testing shows.
        var testDescription: String { text }
    }

    /// The rules' edges, each from a string in the tree or one a row could write.
    static let copyCheckFixtures: [CopyCheckFixture] = [
        CopyCheckFixture(text: "Read from its frus:doc-dateTime-min and -max attributes.",
                         names: ["frus: attribute: frus:doc-dateTime-min", "identifier: dateTime"], prose: true),
        CopyCheckFixture(text: "Saved to ~/Library/Caches/FRUS-Explorer.", names: ["path: ~/Library/Caches/FRUS-Explorer."],
                         prose: false),
        CopyCheckFixture(text: "See Docs/EditableContent/Proofs for the plates.",
                         names: ["path: Docs/EditableContent/Proofs"], prose: true),
        CopyCheckFixture(text: "Read from semantic-map-index.json, bundled with the app.",
                         names: ["file: semantic-map-index.json"], prose: true),
        CopyCheckFixture(text: "Shown no more precisely than its source supports (day/month/year).", names: [], prose: true),
        CopyCheckFixture(text: "runs llama.cpp (github.com/ggml-org/llama.cpp) on the device", names: [], prose: true),
        CopyCheckFixture(text: "Volumes 1961/63 and 1964/68", names: [], prose: false),
        CopyCheckFixture(text: "Copy a formatted citation or export BibTeX/RIS", names: [], prose: true),
        CopyCheckFixture(text: "Built at 030d40d8 for #2191.", names: ["digest: 030d40d8", "issue number: #2191"], prose: false),
        CopyCheckFixture(text: "Sync with iCloud on your iPhone, iPad and Mac.", names: [], prose: true),
        CopyCheckFixture(text: "Set summarizationConcurrencyLimit or index_version.",
                         names: ["identifier: summarizationConcurrencyLimit", "identifier: index_version"], prose: false),
        CopyCheckFixture(text: "%1$@ of %2$lld documents are in %3$@ volumes", names: [], prose: false),
        CopyCheckFixture(text: "Each of these documents is drawn as a ringed marker.", names: [], prose: true),
        CopyCheckFixture(text: "Document 12, 1962", names: [], prose: false),
    ]

    /// Each rule finds what its fixture says.
    @Test("CodingStandardsAudit: the internal-name and prose rules (Copy-4)", arguments: copyCheckFixtures)
    func copyCheckRules(_ fixture: CopyCheckFixture) {
        #expect(CopyChecks.internalNames(in: fixture.text) == fixture.names)
        #expect(CopyChecks.isProse(fixture.text) == fixture.prose)
    }

    /// The number rule reads a specifier the text writes, and never an interpolation.
    @Test("CodingStandardsAudit: the number rule reads written specifiers alone (Copy-4)")
    func numberRuleReadsWrittenSpecifiers() throws {
        let source = #"""
            let a = String(localized: "a %lld", defaultValue: "%lld in family")
            let b = String(localized: "b %lld", defaultValue: "\(n) in family")
            let c = String(localized: "c %lld %lld", defaultValue: "Showing %1$lld of %2$lld")
            let d = String(localized: "d", defaultValue: "100%% done")
            """#
        let lexed = LexedSource(source)
        let flagged = lexed.literals.filter { CopyScan.isInScope($0) && CopyChecks.writesAnIntegerSpecifier($0) }
            .map { lexed.key(of: $0) }
        #expect(flagged == ["a %lld", "c %lld %lld"])
    }

    /// The verbatim count rule reads a `Text(verbatim:)`'s bare counts: not a count formatted where it is interpolated,
    /// a `Text` that takes a key, a number under another name, or an expression.
    @Test("CodingStandardsAudit: the verbatim count rule reads a Text(verbatim:)'s bare counts alone (L131)")
    func verbatimCountRuleReadsBareCounts() {
        let source = #"""
            let a = Text(verbatim: "\(series.total)")
            let b = Text(verbatim: "\(group.count) · \(entry.coverage.engagedCount)/\(entry.coverage.totalCount)")
            let c = Text(verbatim: "\(group.count.formatted())")
            let d = Text(verbatim: "\(count, format: .number)")
            let e = Text("\(group.count)")
            let f = Text(verbatim: "\(year)–\(range.upperBound)")
            let g = Text(verbatim: "\(number). \(index + 1)")
            let h = String(localized: "h", defaultValue: "\(total) in all")
            let i = row.accessibilityValue(Text(verbatim: "\(point?.count)"))
            let j = Text(verbatim: shown ? "\(model.placedCount) documents" : "none")
            let k = Text(verbatim: "\(account) \(discount) \(subtotal)")
            let l = SwiftUI.Text(verbatim: "\(total)")
            """#
        let found = LexedSource(source).literals.flatMap(CopyChecks.bareCounts)
        #expect(found == ["series.total", "group.count", "entry.coverage.engagedCount", "entry.coverage.totalCount",
                          "point?.count", "model.placedCount", "total"])
    }

    // MARK: - The baselines

    /// Entries in `internalNameBaseline`. Lower it with every entry deleted.
    static let internalNameBaselineCeiling = 1

    /// Shown texts that named an internal when the scan was written, keyed by file (a kit file as `../FRUSCoreKit/…`)
    /// and string key. **Only shrinks.**
    static let internalNameBaseline: [String] = [
        #"../FRUSCoreKit/Provenance/ProvenanceSource.swift | provenance.partner.ohPeople"#,
    ]

    /// Entries in `numberBaseline`. Lower it with every entry deleted.
    static let numberBaselineCeiling = 47

    /// Entries in `numberScanExemptions`, pinned like a ceiling.
    static let numberScanExemptionsCeiling = 26

    /// What a number the scan reads may be when it is not a quantity, or cannot pass 999: each is a reason.
    enum NumberKind: String, Sendable {
        case year = "a year, which is never grouped"
        case page = "a page or a part's number, which is never grouped"
        case statusCode = "an HTTP status code"
        case percentage = "a percentage, which stays under 1,000"
        case ordinal = "a step's, a tier's or a summary's place, which stays under 1,000"
        case smallSetting = "a setting's value, which its control keeps under 1,000"
    }

    /// The literals whose `%lld` is not a quantity, each with its kind. Keyed like `numberBaseline`.
    static let numberScanExemptions: [String: NumberKind] = [
        #"../FRUSCoreKit/TripPacket/ArchiveVisitOverlay.swift | archiveVisit.tier.unnamed %lld"#: .ordinal,
        #"App/SupportingViews.swift | summary.history.position %lld %lld"#: .ordinal,
        #"App/SupportingViews.swift | summary.history.position.a11y %lld %lld"#: .ordinal,
        #"Collections/CollectionCompositionRows.swift | collection.settings.step %lld %@"#: .ordinal,
        #"Collections/CollectionCompositionRows.swift | collection.settings.step.accessibility %lld %@"#: .ordinal,
        #"Summarization/SummarizationService.swift | bg.summarizer.step.chunk %lld %lld"#: .ordinal,
        #"TripPacket/ArchiveVisitEditorView.swift | archiveVisit.tier.unnamed %lld"#: .ordinal,
        #"../FRUSCoreKit/CrossReference/CrossReferenceStore.swift | graph.node.pageTitle %@ %lld"#: .page,
        #"../FRUSCoreKit/CrossReference/CrossReferenceStore.swift | graph.node.volumePart %@ %lld"#: .page,
        #"CrossReference/CrossReferenceGraphView.swift | graph.node.page %lld"#: .page,
        #"TEI/FRUSURLSchemeHandler.swift | browser.volume.followedPage %lld"#: .page,
        #"../FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | related.why.percent %lld"#: .percentage,
        #"../FRUSCoreKit/Search/SemanticSearchCopy.swift | search.semantic.row.score %lld"#: .percentage,
        #"../FRUSCoreKit/Search/SemanticSearchCopy.swift | search.semantic.row.score.a11y %lld"#: .percentage,
        #"Semantic/Map/SemanticMapSpikeView.swift | semanticMap.nearest.score %lld"#: .percentage,
        #"Settings/SettingsComponents.swift | settings.storage.compact.available %@ %lld"#: .percentage,
        #"Settings/SettingsView.swift | settings.display.chartColors.value.v2 %lld"#: .smallSetting,
        #"Settings/WordCloudSettingsView.swift | settings.wordcloud.minLength %lld"#: .smallSetting,
        #"../FRUSCoreKit/Zotero/ZoteroAPIModels.swift | zotero.error.http %lld"#: .statusCode,
        #"App/AppState.swift | settings.model.error.http %lld"#: .statusCode,
        #"Semantic/SemanticStorageReport.swift | settings.vectors.error.http.v2 %lld"#: .statusCode,
        #"../FRUSCoreKit/Analytics/Archival/ArchivalAnalyticsAxes.swift | archival.band.through %lld"#: .year,
        #"../FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift | analytics.export.range %lld %lld"#: .year,
        #"../FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | archival.export.caveat.flows.unprinted.era %lld %lld"#: .year,
        #"Analytics/AdministrationPresetMenu.swift | analytics.adminPreset.item %@ %lld %lld"#: .year,
        #"Analytics/ArchivalFlowsView.swift | archival.flows.caveats.unprinted.era %lld %lld"#: .year,
    ]

    /// Literals that wrote an ungrouped `%lld` when the scan was written, keyed by file and string key. **Only
    /// shrinks.**
    static let numberBaseline: [String] = [
        #"../FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift | graph.a11y.extended %@ %lld"#,
        #"../FRUSCoreKit/Models/NotesPaneSnapshot.swift | settings.notes.showing %lld %@"#,
        #"../FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | related.why.cited %lld"#,
        #"../FRUSCoreKit/Semantic/SemanticMapExport.swift | semanticMap.export.caveat.frame.labels %lld %lld"#,
        #"../FRUSCoreKit/Semantic/SemanticMapLens.swift | semanticMap.scope.summary.v3 %@ %lld %lld"#,
        #"../FRUSCoreKit/Semantic/SemanticMapSlice.swift | semanticMap.caveat.slice.position.v2 %@ %@ %lld"#,
        #"../FRUSCoreKit/SourceExplorer/LotClaimantsIndex.swift | source.explorer.dividedLot.rationale %lld"#,
        #"../FRUSCoreKit/Zotero/ZoteroAPIClient.swift | zotero.status.items %lld %lld"#,
        #"Analytics/AnalyticsChartChrome.swift | analytics.scope.customScope %@ %lld %lld"#,
        #"Analytics/AnalyticsChartChrome.swift | analytics.scope.subject.indexed %@ %lld %lld"#,
        #"Analytics/ArchivalAnalyticsView.swift | archival.families.count %lld"#,
        #"Analytics/WordCloud/WordCloudView.swift | analytics.scope.customScope %@ %lld %lld"#,
        #"App/MacCorpusBrowserWindow.swift | corpus.section.documents %lld"#,
        #"Browser/VolumeSourcesView.swift | browser.sources.lotFile.divided %lld"#,
        #"Collections/CollectionEntryRows.swift | collection.section.collapsedCount %lld"#,
        #"Collections/CollectionExportSheet.swift | export.zotero.result.failed %lld"#,
        #"CrossReference/ReferenceListPanel.swift | graph.list.refCount %lld"#,
        #"DocumentView/ResearchRailView.swift | panel.subjects.more %lld"#,
        #"Models/HistoryPaneSnapshot.swift | history.showing %lld %lld"#,
        #"RelatedDocuments/RelatedDocumentsView.swift | related.overflow %lld"#,
        #"Research/ResearchView.swift | research.row.moreHighlights %lld"#,
        #"Search/SearchFilterView.swift | search.scope.selectedCount %lld"#,
        #"Search/SearchView.swift | search.page.indicator %lld %lld"#,
        #"Semantic/Map/SemanticMapSpikeView.swift | semanticMap.lasso.truncated %lld %lld"#,
        #"Semantic/Map/SemanticMapSpikeView.swift | semanticMap.region.saved.truncated %lld %lld"#,
        #"Semantic/Map/SemanticMapSpikeView.swift | semanticMap.slice.gutter %lld"#,
        #"SeriesAnalytics/SourceProvenanceDashboard.swift | series.provenance.filter.a11y.count %lld %lld"#,
        #"SeriesAnalytics/SourceProvenanceDashboard.swift | series.provenance.filter.label.count %lld"#,
        #"SeriesAnalytics/TopCollectionsCard.swift | series.provenance.topCollections.umbrella.v2 %lld %lld"#,
        #"Settings/FRUSSettingsView.swift | settings.projects.related.scopes.unindexed %lld"#,
        #"Settings/SemanticStorageSection.swift | settings.vectors.download.progress %lld %lld"#,
        #"Settings/SemanticStorageSection.swift | settings.vectors.downloaded.value %lld %lld"#,
        #"Settings/SettingsComponents.swift | settings.hub.summary.downloaded %lld %lld"#,
        #"Settings/SettingsComponents.swift | settings.hub.summary.needsAttention %lld"#,
        #"Settings/SettingsComponents.swift | settings.hub.summary.removing %lld"#,
        #"Settings/SettingsComponents.swift | settings.hub.summary.someIndexed %lld"#,
        #"Settings/SettingsView.swift | settings.projects.related.scopes.unindexed %lld"#,
        #"Settings/WordCloudSettingsView.swift | settings.wordcloud.minCount %lld"#,
        #"SourceExplorer/ArchivalNeighborsSheet.swift | archivalNeighbors.addToVisit %lld"#,
        #"SourceExplorer/ArchivalNeighborsSheet.swift | archivalNeighbors.overflow %lld"#,
        #"SourceExplorer/CollectionDetailView.swift | collection.detail.aliases.more %lld"#,
        #"SourceExplorer/CollectionDetailView.swift | collection.detail.divided.intro %lld"#,
        #"SourceExplorer/MacSourceExplorerView.swift | source.explorer.addVisit.refs %lld"#,
        #"SourceExplorer/SourceExplorerView.swift | source.explorer.addVisit.refs %lld"#,
        #"Summarization/SummarizationService.swift | bg.summarizer.step.synthesizing %lld"#,
        #"TripPacket/ArchiveVisitEditorView.swift | archiveVisit.document.refs.counted %lld"#,
        #"TripPacket/ArchiveVisitEditorView.swift | archiveVisit.seedings.more %lld"#,
    ]

    /// Entries in `coverageBaseline`. Lower it with every entry deleted.
    static let coverageBaselineCeiling = 572

    /// Prose keys with neither an EditableContent block nor a place in a proof when the scan was written. Keys alone:
    /// a block covers its key wherever it is declared. **Only shrinks.**
    static let coverageBaseline: [String] = [
        #"about.legal.detail"#,
        #"about.nara.termsLink.a11y"#,
        #"about.openSource.appRepo.a11y"#,
        #"about.openSource.embeddingGemma.a11y"#,
        #"about.openSource.llamaCpp.a11y"#,
        #"about.openSource.teiPublisher.a11y"#,
        #"about.resources.historyAtState.a11y"#,
        #"about.resources.officeOfHistorian.a11y"#,
        #"analytics.adminPreset.a11y"#,
        #"analytics.adminPreset.help"#,
        #"analytics.colors.help.v2"#,
        #"analytics.day.empty.detail"#,
        #"analytics.drillIn.hint"#,
        #"analytics.empty.detail.compare"#,
        #"analytics.export.error.encode"#,
        #"analytics.export.error.render"#,
        #"analytics.export.menu.help"#,
        #"analytics.export.section.help"#,
        #"analytics.fitLine.help"#,
        #"analytics.landscapeHint"#,
        #"analytics.month.empty.detail"#,
        #"analytics.occurrences.unavailable.noPositive"#,
        #"analytics.options.help"#,
        #"analytics.saved.menu.help"#,
        #"analytics.saved.star.help"#,
        #"analytics.scope.menu.help"#,
        #"analytics.unavailable.detail"#,
        #"analytics.viewMode.picker.help"#,
        #"analytics.yearRange.categoricalNote"#,
        #"analytics.yearRange.reset.help"#,
        #"archival.allUnits.footer %@ %@"#,
        #"archival.flows.block.hint.remainder"#,
        #"archival.network.group.caption"#,
        #"archival.network.none.lower"#,
        #"archival.network.sector.hint"#,
        #"archivalNeighbors.addToVisit %lld"#,
        #"archivalNeighbors.overflow %lld"#,
        #"archivalNeighbors.window.empty.detail"#,
        #"archiveVisit.document.noRefs"#,
        #"archiveVisit.document.noSource"#,
        #"archiveVisit.editor.noMatches"#,
        #"archiveVisit.seedings.more %lld"#,
        #"background.summarizer.notification.body.allSkipped"#,
        #"bg.summarizer.blocked.model"#,
        #"bg.summarizer.blocked.noPrompts"#,
        #"bg.summarizer.blocked.notReady"#,
        #"bg.summarizer.blocked.promptMissing"#,
        #"bg.summarizer.blocked.scope.customScope"#,
        #"bg.summarizer.blocked.scope.dateRange"#,
        #"bg.summarizer.blocked.scope.savedSearch"#,
        #"bg.summarizer.blocked.scope.userTag"#,
        #"bg.summarizer.blocked.scope.workingCorpus"#,
        #"bg.summarizer.progress.allSkipped"#,
        #"bg.summarizer.prompt.empty"#,
        #"bg.summarizer.scope.customScope.empty"#,
        #"bg.summarizer.scope.customScope.noneDownloaded"#,
        #"bg.summarizer.scope.savedSearch.empty"#,
        #"bg.summarizer.scope.userTag.empty"#,
        #"bg.summarizer.scope.workingCorpus.downloaded.one %@ %@"#,
        #"boot.preparingIndex.a11y"#,
        #"browser.administrations.none"#,
        #"browser.administrations.row.help"#,
        #"browser.administrations.unavailable.detail"#,
        #"browser.archives.classes.empty"#,
        #"browser.archives.collection.unavailable.detail"#,
        #"browser.archives.door.help"#,
        #"browser.archives.unavailable.detail"#,
        #"browser.clusters.download.help"#,
        #"browser.clusters.drill.unavailable"#,
        #"browser.clusters.index.help"#,
        #"browser.clusters.missing"#,
        #"browser.clusters.row.help"#,
        #"browser.compilation.indexRequired.detail"#,
        #"browser.compilation.ownText.footer"#,
        #"browser.compilation.readSection.footer"#,
        #"browser.corpora.download.help"#,
        #"browser.corpora.index.help"#,
        #"browser.corpora.row.help"#,
        #"browser.corpora.truncated.noTotal"#,
        #"browser.corpora.unavailable.detail"#,
        #"browser.corpus.people.a11y"#,
        #"browser.corpus.scopes.help"#,
        #"browser.corpus.search.emptyDetail"#,
        #"browser.corpus.subjects.a11y"#,
        #"browser.corpus.subseries.help"#,
        #"browser.corpus.tile.administrations.help"#,
        #"browser.corpus.tile.editors.help"#,
        #"browser.corpus.tile.subseries.caption.scopeUnavailable"#,
        #"browser.corpus.tile.subseries.caption.scopedEmpty"#,
        #"browser.corpus.tile.subseries.help"#,
        #"browser.detail.empty.detail"#,
        #"browser.editors.row.help"#,
        #"browser.filter.clearAll.help"#,
        #"browser.filter.off.help"#,
        #"browser.filter.on.help"#,
        #"browser.persons.empty.detail"#,
        #"browser.persons.empty.stillSearchable"#,
        #"browser.scopeEditor.addVolumes.help"#,
        #"browser.scopeEditor.footer"#,
        #"browser.scopeEditor.unavailable.detail"#,
        #"browser.scopes.banner.empty"#,
        #"browser.scopes.banner.unavailable"#,
        #"browser.scopes.capture.detail"#,
        #"browser.scopes.capture.help"#,
        #"browser.scopes.drill.missing"#,
        #"browser.scopes.edit.help"#,
        #"browser.scopes.new.help"#,
        #"browser.scopes.row.filterActive"#,
        #"browser.sources.archivalNeighbors.help"#,
        #"browser.sources.catalog.help"#,
        #"browser.sources.crossVolume.hint"#,
        #"browser.sources.crossVolume.row.hint"#,
        #"browser.sources.crossVolume.window.empty.detail"#,
        #"browser.sources.empty.detail"#,
        #"browser.subseries.wordCloud.help"#,
        #"browser.volume.connectionGraph.notIndexed.a11y"#,
        #"browser.volume.downloadRequired.detail"#,
        #"browser.volume.downloading"#,
        #"browser.volume.emptyStructure"#,
        #"browser.volume.filterChip.help"#,
        #"browser.volume.subjectChip.help"#,
        #"browser.volume.subjectChip.hint"#,
        #"browser.volume.subjectVolumes.empty.message.membership"#,
        #"browser.volume.subjectVolumes.empty.message.none"#,
        #"browser.volume.subjectVolumes.explore.button"#,
        #"browser.volume.subjectVolumes.row.hint"#,
        #"centralFiles.rationale.consular"#,
        #"centralFiles.rationale.despatch"#,
        #"centralFiles.rationale.noteFrom"#,
        #"chronology.chart.legend.hint"#,
        #"chronology.chart.toggle.help"#,
        #"chronology.colors.help.v2"#,
        #"chronology.summary.capped"#,
        #"chronology.unavailable.detail"#,
        #"chronology.undated.note"#,
        #"chronology.wordcloud.help"#,
        #"citation.batch.empty.detail"#,
        #"citation.error.noEngine"#,
        #"citation.fields.footer"#,
        #"citation.lookup.button.help"#,
        #"citation.match.manifestOnly"#,
        #"citation.match.pageBegins"#,
        #"citation.match.pageBeginsOnePage"#,
        #"citation.match.pageRange"#,
        #"citation.match.pageRangeOnePage"#,
        #"citation.match.perDocumentPageOne"#,
        #"citation.match.sharedPageBegins"#,
        #"citation.match.sharedPagePrinted"#,
        #"citation.popover.copyCitation.help"#,
        #"citation.popover.copyURL.help"#,
        #"citation.result.download.help"#,
        #"cloudkit.account.restricted"#,
        #"cloudkit.account.temporarilyUnavailable"#,
        #"cloudkit.initError.skipped"#,
        #"collection.addDocs.browse.filter"#,
        #"collection.addDocs.browse.notDownloaded"#,
        #"collection.addDocs.citations.empty"#,
        #"collection.addDocs.citations.noMatch"#,
        #"collection.addDocs.citations.noVolumeIdentity"#,
        #"collection.addDocs.citations.placeholder"#,
        #"collection.addDocs.citations.unparseable"#,
        #"collection.addDocs.search.hint"#,
        #"collection.addDocs.search.noResults"#,
        #"collection.addDocs.snippet.help"#,
        #"collection.addDocs.tags.none"#,
        #"collection.addHighlights.empty.detail"#,
        #"collection.browser.empty.detail"#,
        #"collection.detail.catalog.naid %@"#,
        #"collection.detail.divided.intro %lld"#,
        #"collection.detail.neighbors.hint"#,
        #"collection.detail.related.empty"#,
        #"collection.detail.related.loading"#,
        #"collection.detail.timeline.caption %@"#,
        #"collection.detail.timeline.viewTable.a11y"#,
        #"collection.detail.unprinted.row.hint"#,
        #"collection.detail.volumes.row.hint"#,
        #"collection.editor.docs.empty"#,
        #"collection.editor.smart.explanation"#,
        #"collection.editor.smart.picker.empty"#,
        #"collection.entry.delete.help"#,
        #"collection.entry.delete.help.excerpt"#,
        #"collection.entry.delete.help.generated"#,
        #"collection.entry.delete.help.heading"#,
        #"collection.entry.delete.help.prose"#,
        #"collection.entry.generated.caption"#,
        #"collection.entry.generated.unsupported.detail"#,
        #"collection.entry.openExternal.help"#,
        #"collection.entry.openInApp.help"#,
        #"collection.entry.unrecognized.detail"#,
        #"collection.export.summary.lead.full"#,
        #"collection.export.summary.lead.passages"#,
        #"collection.export.summary.lead.summary"#,
        #"collection.frontmatter.methodAppendix.subtitle"#,
        #"collection.import.error.notACollection"#,
        #"collection.inspector.dateLine.placeholder"#,
        #"collection.inspector.excerpt.noText"#,
        #"collection.inspector.headnote.regen.empty"#,
        #"collection.inspector.headnote.regen.needsVolume"#,
        #"collection.inspector.headnote.regen.noText"#,
        #"collection.inspector.headnote.regen.unavailable"#,
        #"collection.picker.empty.detail"#,
        #"collection.picker.empty.hint"#,
        #"collection.preview.fidelityNote"#,
        #"collection.preview.summaryPlaceholder"#,
        #"collection.ribbon.add.help"#,
        #"collection.richtext.link.help"#,
        #"collection.section.inspect.help"#,
        #"collection.sort.date.scope.sections.help"#,
        #"collection.sort.date.scope.whole.help"#,
        #"collection.toolbar.settings.help"#,
        #"collections.empty.description"#,
        #"collections.empty.description.picker"#,
        #"corpora.wordCloud.help"#,
        #"corpus.detail.empty.detail"#,
        #"corpus.save.duplicate"#,
        #"corpus.section.needsIndex.detail"#,
        #"corpus.section.proseSection.detail"#,
        #"crossRefAnalytics.landmarks.empty"#,
        #"crossRefAnalytics.matrix.table.help"#,
        #"crossRefAnalytics.ranking.subtitle"#,
        #"crossRefAnalytics.row.notDownloaded"#,
        #"deepLink.unknownVolume %@"#,
        #"document.crossProject.detail"#,
        #"document.crossProject.promote.a11y"#,
        #"document.nav.next.hint"#,
        #"document.nav.previous.hint"#,
        #"document.notDownloaded.detail"#,
        #"document.persons.findAll.a11y"#,
        #"document.preparing.detail"#,
        #"document.summarize.picker.empty.detail"#,
        #"document.toolbar.find.hint"#,
        #"documentWindow.empty.detail"#,
        #"education.series.administrations.page.subtitle"#,
        #"education.series.geography.page.subtitle"#,
        #"education.series.production.page.subtitle"#,
        #"education.series.sourcing.page.subtitle"#,
        #"export.database.error.source"#,
        #"export.error.rendering"#,
        #"export.footer.note"#,
        #"export.native.smartUnsupported"#,
        #"export.smart.missingSearch"#,
        #"export.zotero.empty"#,
        #"export.zotero.send.caption.connected"#,
        #"facets.failure"#,
        #"facets.provenance.openProfile"#,
        #"facets.provenance.openProfile.preparing"#,
        #"facets.row.hint.cycle"#,
        #"facets.selection.apply.hint"#,
        #"facets.selection.clear.hint"#,
        #"glossary.unavailable.detail"#,
        #"graph.a11y.unit %@"#,
        #"graph.banner.undownloaded"#,
        #"graph.breadcrumb.back.help"#,
        #"graph.brush.a11y.hint"#,
        #"graph.brush.clear.help"#,
        #"graph.degree.1.help"#,
        #"graph.degree.2.help"#,
        #"graph.degree.3.help"#,
        #"graph.degree.picker.help"#,
        #"graph.detail.placeholder"#,
        #"graph.empty.detail"#,
        #"graph.info.help"#,
        #"graph.list.row.hint"#,
        #"graph.list.toggle.help"#,
        #"graph.node.downloadQueued.detail"#,
        #"graph.node.downloadVolume.help"#,
        #"graph.node.hint"#,
        #"graph.node.unit.hint"#,
        #"graph.resetView.help"#,
        #"graphSheet.preparing.detail"#,
        #"graphWindow.empty.detail"#,
        #"graphWindow.preparing.detail"#,
        #"highlight.delete.message"#,
        #"history.documents.empty.detail"#,
        #"history.exports.empty.detail"#,
        #"history.filtered.empty.detail"#,
        #"history.scope.help"#,
        #"history.searches.empty.detail"#,
        #"indexHealth.researchState.a11y"#,
        #"indexing.learnWhileWaiting"#,
        #"indexing.queue.mac.expand.expand.help"#,
        #"mainwindow.placeholder.hint"#,
        #"mainwindow.tools.browse.help"#,
        #"mainwindow.tools.search.help"#,
        #"nara.error.decoding"#,
        #"nara.error.keyRejected"#,
        #"nara.error.network"#,
        #"nara.error.response"#,
        #"nara.lookup.detected.resolved %@"#,
        #"nara.lookup.detected.tapHint"#,
        #"nara.lookup.queryField.hint"#,
        #"nara.lookup.queryField.placeholder"#,
        #"nara.lookup.results.empty"#,
        #"nara.lookup.strategy.centralURL"#,
        #"note.editor.userTags.empty"#,
        #"panel.subjects.chip.hint"#,
        #"people.corrections.footer"#,
        #"people.corrections.toolbar.help"#,
        #"people.detail.career.source"#,
        #"people.detail.findMentions.help"#,
        #"people.detail.mergeManual.help"#,
        #"people.detail.possiblySame.footer"#,
        #"people.detail.reconciled.help"#,
        #"people.detail.records.footer"#,
        #"people.detail.subjectChip.help"#,
        #"people.detail.viaf.help"#,
        #"people.empty.detail"#,
        #"people.mergePicker.row.hint"#,
        #"people.row.candidate.help"#,
        #"personAnalytics.comparison.noData.detail"#,
        #"personAnalytics.decade.help"#,
        #"personAnalytics.export.relationship.help"#,
        #"personAnalytics.relationship.empty.detail"#,
        #"personAnalytics.unavailable.detail"#,
        #"personCoMention.dock.empty"#,
        #"personCoMention.node.help"#,
        #"project.collections.manage.allAttached"#,
        #"project.collections.manage.empty.detail"#,
        #"project.focus.unavailable.detail"#,
        #"project.focusTags.footer"#,
        #"project.focusTags.missing.detail"#,
        #"project.home.collections.empty"#,
        #"project.home.focus.empty"#,
        #"project.home.focusTags.empty"#,
        #"project.home.leads.tune.detail"#,
        #"project.home.missing.detail"#,
        #"project.home.question.placeholder"#,
        #"prompt.editor.promptText.hint"#,
        #"related.empty.detail.scoped"#,
        #"related.overflow %lld"#,
        #"related.weights.axis.unavailable"#,
        #"related.window.empty.detail"#,
        #"research.empty.noDocs.highlight"#,
        #"research.empty.noDocs.tag"#,
        #"research.sidebar.archiveVisits.caption"#,
        #"research.sidebar.guide.caption"#,
        #"research.sidebar.quickStart.caption"#,
        #"researchRail.openInNewWindow.a11y"#,
        #"search.analytics.help"#,
        #"search.checklist.allReviewed.detail"#,
        #"search.checklist.off.help"#,
        #"search.checklist.on.help"#,
        #"search.citationLookup.help"#,
        #"search.collocation.loading"#,
        #"search.collocation.unavailable.scanFailed"#,
        #"search.corpus.save.help"#,
        #"search.corpusScope.clear.help"#,
        #"search.docType.both.help"#,
        #"search.docType.documents.help"#,
        #"search.docType.editorialNotes.help"#,
        #"search.filter.resultPreview.footer"#,
        #"search.filters.preparing"#,
        #"search.filters.toggle.help"#,
        #"search.meaning.placeholder"#,
        #"search.pageSize.help"#,
        #"search.personref.help"#,
        #"search.preparing.detail"#,
        #"search.projectscope.focus.subjects.one"#,
        #"search.projectscope.focus.subjects.other"#,
        #"search.projectscope.footer.focus.onlynew"#,
        #"search.prompt.scoped"#,
        #"search.saveSearch.help"#,
        #"search.savedSearches.help"#,
        #"search.scope.custom.hint"#,
        #"search.scope.custom.noneIndexed %@"#,
        #"search.scope.documentText.help"#,
        #"search.scope.documents.help"#,
        #"search.scope.notes.help"#,
        #"search.scope.summaries.help"#,
        #"search.selection.undo.hint.add"#,
        #"search.selection.undo.hint.mark"#,
        #"search.selection.undo.hint.tag"#,
        #"search.semantic.error.empty"#,
        #"search.semantic.error.failed"#,
        #"search.semantic.error.failed.mac"#,
        #"search.semantic.error.tooLong"#,
        #"search.semantic.error.tooLong.mac"#,
        #"search.semantic.error.unavailable"#,
        #"search.semantic.error.unavailable.mac"#,
        #"search.semantic.failed"#,
        #"search.semantic.row.notDownloaded"#,
        #"search.semantic.tooLong"#,
        #"search.sort.dateAsc.help"#,
        #"search.sort.dateDesc.help"#,
        #"search.sort.relevance.help"#,
        #"search.subject.facet.row.hint"#,
        #"search.token.add.help"#,
        #"search.token.atRest.none"#,
        #"search.token.editor.advanced.help"#,
        #"search.token.editor.elsewhere.help"#,
        #"search.token.editor.facets.help"#,
        #"search.token.editor.facets.subject.help"#,
        #"search.unavailable.detail"#,
        #"search.usertags.countFooter"#,
        #"semanticAnalytics.about.collapsed"#,
        #"semanticMap.a11y.region.hint"#,
        #"semanticMap.axis.clear"#,
        #"semanticMap.malformed"#,
        #"semanticMap.mismatch"#,
        #"semanticMap.noArtifact"#,
        #"semanticMap.noMetal"#,
        #"semanticMap.region.eraCaveat"#,
        #"semanticMap.scope.empty"#,
        #"semanticMap.scope.notApplied"#,
        #"semanticMap.scope.summary.v3 %@ %lld %lld"#,
        #"semanticMap.selection.notDownloaded"#,
        #"series.admin.empty.message"#,
        #"series.empty.message"#,
        #"series.geography.empty.message"#,
        #"series.provenance.empty.message"#,
        #"series.scope.reset.a11y"#,
        #"seriesMaps.header.language.restore"#,
        #"sessionLog.oldestPartial"#,
        #"settings.connections.nara.getKey"#,
        #"settings.connections.nara.on"#,
        #"settings.connections.nara.status.footer"#,
        #"settings.connections.nara.usage.footer.remove"#,
        #"settings.connections.zotero.account.footer.on"#,
        #"settings.connections.zotero.off"#,
        #"settings.connections.zotero.on"#,
        #"settings.connections.zotero.status.footer"#,
        #"settings.dataRecovery.erase.detail.trail"#,
        #"settings.dataRecovery.fixSync.detail"#,
        #"settings.dataRecovery.reports.brokenRefs.detail"#,
        #"settings.dataRecovery.resetDevice.detail"#,
        #"settings.dataRecovery.resetDevice.title"#,
        #"settings.dataRecovery.schema.copy.footer"#,
        #"settings.dataRecovery.schema.detail.current"#,
        #"settings.dataRecovery.schema.detail.pending"#,
        #"settings.dataRecovery.schema.detail.pending.one"#,
        #"settings.dataRecovery.semanticFeedback.detail"#,
        #"settings.display.citationStyle.footer"#,
        #"settings.display.textSize.footer"#,
        #"settings.erase.footer"#,
        #"settings.export.appendix.action"#,
        #"settings.export.database.includeWriting"#,
        #"settings.hub.allVolumes.filter"#,
        #"settings.hub.allVolumes.none.detail"#,
        #"settings.hub.browse.filter"#,
        #"settings.hub.browse.subseries.detail"#,
        #"settings.hub.browse.subtitle"#,
        #"settings.hub.browse.volumes.detail"#,
        #"settings.hub.concurrency.detail"#,
        #"settings.hub.corrections.a11y"#,
        #"settings.hub.corrections.upToDate"#,
        #"settings.hub.corrections.upToDate.detail"#,
        #"settings.hub.download.detail"#,
        #"settings.hub.freeUp.detail.none"#,
        #"settings.hub.freeUp.selectPrompt"#,
        #"settings.hub.indexFailures.detail"#,
        #"settings.hub.indexFailures.detail.iOS"#,
        #"settings.hub.interrupted.row"#,
        #"settings.hub.offline"#,
        #"settings.hub.rebuild.a11y"#,
        #"settings.hub.rebuild.detail"#,
        #"settings.hub.rebuild.title"#,
        #"settings.hub.sideload.detail"#,
        #"settings.hub.spotlight.detail"#,
        #"settings.hub.spotlight.ok.detail"#,
        #"settings.model.download.detail"#,
        #"settings.model.error.digest"#,
        #"settings.model.error.http %lld"#,
        #"settings.model.error.transport"#,
        #"settings.model.present.detail %@"#,
        #"settings.model.unavailable.detail"#,
        #"settings.notes.delete.message"#,
        #"settings.notes.empty"#,
        #"settings.notes.none.filtered"#,
        #"settings.projects.delete.message"#,
        #"settings.scopes.delete.message"#,
        #"settings.scopes.facet.add.hint"#,
        #"settings.scopes.facet.coverage.invalid"#,
        #"settings.scopes.facet.coverage.partialRange"#,
        #"settings.scopes.facet.coverage.title"#,
        #"settings.scopes.facet.menu.hint"#,
        #"settings.scopes.row.wordCloud.help"#,
        #"settings.search.scope.documents.a11y"#,
        #"settings.search.scope.notes.a11y"#,
        #"settings.search.scope.notes.detail"#,
        #"settings.search.scope.summaries.a11y"#,
        #"settings.search.scope.summaries.detail"#,
        #"settings.semanticFeedback.clear.confirm"#,
        #"settings.storage.integrity.a11y"#,
        #"settings.storage.integrity.suggestion"#,
        #"settings.storage.liveActivity.a11y"#,
        #"settings.summarization.availability.ready"#,
        #"settings.summarization.generate.footer"#,
        #"settings.summarization.generate.footer.mac"#,
        #"settings.summarization.lastRun.allSkipped"#,
        #"settings.summarization.useAsTemplate.a11y"#,
        #"settings.tags.list.footer.grammar"#,
        #"settings.vectors.download.failed.v2 %lld"#,
        #"settings.vectors.error.http.v2 %lld"#,
        #"settings.vectors.problems.some.v2 %lld"#,
        #"settings.vectors.refused.malformed"#,
        #"settings.volumes.allowCellular.a11y"#,
        #"sideload.error.duplicate"#,
        #"sideload.error.notFRUS"#,
        #"sideload.error.notXML"#,
        #"source.explorer.addVisit.help"#,
        #"source.explorer.cfpf.typeValue"#,
        #"source.explorer.cia.crestLink"#,
        #"source.explorer.cia.naraNote"#,
        #"source.explorer.collection.footer"#,
        #"source.explorer.countrySeries.header.v2"#,
        #"source.explorer.curatedLot.seeAll"#,
        #"source.explorer.decimalPeriod.link"#,
        #"source.explorer.decimalPeriod.manualLink"#,
        #"source.explorer.decimalPeriod.noYear"#,
        #"source.explorer.lotFile.typeValueRG84"#,
        #"source.explorer.nara.noResult"#,
        #"source.explorer.nara.viewRecord.help"#,
        #"source.explorer.numericalFile.cardIndex"#,
        #"source.explorer.stateRecords.link"#,
        #"source.explorer.toolbar.export.tooltip"#,
        #"source.explorer.toolbar.refresh.tooltip"#,
        #"sourceExplorerWindow.empty.detail"#,
        #"splash.accessibility"#,
        #"splash.caption"#,
        #"statusBar.sync.enabled.help"#,
        #"statusBar.sync.syncing.help"#,
        #"statusbar.learn.help"#,
        #"storeSchema.alert.title"#,
        #"subjects.detail.preparing"#,
        #"subjects.detail.volumeRow.hint"#,
        #"subjects.detail.volumes.footer"#,
        #"summ.error.answerOverran"#,
        #"summ.error.empty"#,
        #"summ.error.refused"#,
        #"summ.error.refused.structured"#,
        #"summ.error.unavailable"#,
        #"sync.banner.localOnly.detail"#,
        #"tag.editor.delete.message"#,
        #"tag.editor.delete.message.unused"#,
        #"tags.picker.empty.fieldAbove"#,
        #"timeline.empty.detail"#,
        #"timeline.undated"#,
        #"volumeGraph.back.help"#,
        #"volumeGraph.exploreConnections.help"#,
        #"volumeGraph.resetView.help"#,
        #"wordCloudWindow.empty.detail"#,
        #"wordcloud.keyness.mismatch.boilerplate"#,
        #"wordcloud.keyness.mismatch.length"#,
        #"wordcloud.keyness.mismatch.payload"#,
        #"wordcloud.keyness.mismatch.tokenizer"#,
        #"wordcloud.loading.subseries"#,
        #"wordcloud.loading.workingCorpus"#,
        #"wordcloud.tap.hint"#,
        #"wordcloud.unavailable.detail"#,
        #"wordcloud.word.hide.global"#,
        #"wordcloud.word.hide.lens"#,
        #"workingCorpus.coverage.one %@ %@"#,
        #"xref.picker.browseDocuments.footer"#,
        #"xref.picker.browseDocuments.help"#,
        #"xref.picker.browseDocuments.hint"#,
        #"xref.picker.noDocs.detail"#,
        #"xref.picker.noStore.detail"#,
        #"xref.picker.noVolumes.detail"#,
        #"xref.picker.volumeGraph.help"#,
        #"xref.picker.volumeGraph.hint"#,
        #"zotero.error.decoding"#,
        #"zotero.error.http %lld"#,
        #"zotero.error.invalidKey"#,
        #"zotero.error.missingCredentials"#,
        #"zotero.error.network"#,
    ]
}

// MARK: - Closing quotation marks (row L169)

/// A period or a comma goes inside a closing quotation mark, as American usage sets it: “Follow,” and not “Follow”, — on
/// screen since row L169 (the owner's answer 728), as in the exports since 1.1 (answer 307, decision 622). A semicolon, a
/// colon, and a question mark that isn't the quotation's own stay outside.
///
/// ## What the scan reads
/// Every string literal under `FRUSExplorer/` and `FRUSCoreKit/`, as a catalog holds it (`Literal.catalogText`), so a mark
/// spelled `\u{201D}` is read as one and an interpolation is `%@`. It takes all of them, and not only the text a reader is
/// shown, because the Research Guide's paragraphs are plain literals, and a curly mark has no other use in the app's
/// code. A straight mark has many, such as JSON and markup, so it is read in shown text alone
/// (`CopyChecks.isShownText`), where every second one closes a quotation.
///
/// **A name the reader gave is quoted through `SemanticMapPlateScope.insideQuotes(_:)`,** because its literal can't say
/// where the mark goes: it moves inside “Berlin,” and is dropped after “Who Lost China?”. The literal in that call keeps the
/// mark outside, and the scan passes over it. The call sets the sentence's last closing mark and no other, so an earlier
/// one in the same literal is still flagged. A mark typed inside instead, “%@.”, gives “Relations with the U.S.S.R..” for a
/// name that ends in one, as five exported figures did, so the scan flags that too: `closingMarkAppNames` lists the
/// sentences whose name is the app's own.
///
/// ## What it can't see
/// A sentence joined in code from pieces, such as a list of names, each in its quotation marks, with commas between them:
/// no literal holds the mark and the comma together. `SemanticMapPlateScope.quotedList(_:locale:)` joins the app's.
///
/// ## When it fails
/// - **A new entry.** Put the mark inside where the app's own words are quoted, and pass the sentence through
///   `insideQuotes` where a name the reader gave is. Never list it.
/// - **A stale exception.** Its text was changed: delete the entry.
///
/// Version history:
///   1.0 — 2026-12-21: row L169. On `bb54ab91` it flagged 43 of the 203 literals that hold a closing curly mark, or a
///         straight one in shown text: the 36 that row changed, and the seven in `closingMarkExceptions`
///   1.1 — 2026-12-21: row L169 (the owner's answer 738) — a mark typed inside beside a name, which five plates did
extension CodingStandardsAuditTests {

    /// Entries in `closingMarkExceptions`. Lower it with every entry deleted.
    static let closingMarkExceptionsCeiling = 7

    /// The literals that keep a period or a comma outside a closing quotation mark, by file and string key, each with what
    /// it quotes. Row L169 left them for the rows that reach their screens: what each quotes ends in a mark or a bracket of
    /// its own, so moving a second one inside would change what the volumes print. **Only shrinks.**
    static let closingMarkExceptions: [String: String] = [
        "Analytics/ArchivalFlowsView.swift | archival.flows.caveats.unprinted.ibid.v2 %@": "“Ibid.”",
        "../FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift | archival.export.caveat.flows.unprinted.ibid %@": "“Ibid.”",
        "../FRUSCoreKit/Provenance/ProvenanceStatement.swift | provenance.collection.compilersLines": "“As published:”",
        "Browser/AnnotationsAxis.swift | browser.annotations.rule.editorialOmissions": "“[Omitted here is …]”",
        "Browser/AnnotationsAxis.swift | browser.annotations.practice.excisions": "“[… not declassified]”",
        "Browser/AnnotationsAxis.swift | browser.annotations.practice.despatch": "“No. 74.”",
        "Browser/AnnotationsAxis.swift | browser.annotations.practice.numbered": "“12. Telegram From …”",
    ]

    /// The literals that type the mark inside beside a name, because the app gives the name and it never ends in a mark.
    static let closingMarkAppNames: Set<String> = [
        // The folder an export is saved to: a name the app gives it, with a number after it at most.
        "Export/ResearchDataExportView.swift | settings.export.saved.folder.one %@",
        "Export/ResearchDataExportView.swift | settings.export.saved.folder.many %@",
    ]

    /// No text sets a period or a comma outside a closing quotation mark, beyond `closingMarkExceptions`, or types one
    /// inside beside a name a reader gave.
    @Test("CodingStandardsAudit: a period or a comma goes inside the closing quotation mark (row L169)")
    func marksGoInsideClosingQuotationMarks() throws {
        let files = try Self.lexedAppSources()
        var quoting = 0
        var flagged: [String: [String]] = [:]
        var typedInside: [String: Int] = [:]
        for (path, lexed) in files {
            for literal in lexed.literals {
                if literal.catalogText.contains("”") { quoting += 1 }
                if ClosingMarkScan.typesMarkInsideBesideName(literal, in: lexed) {
                    typedInside["\(path) | \(lexed.key(of: literal))"] = literal.line
                }
                let outside = ClosingMarkScan.marksOutside(literal, in: lexed)
                guard !outside.isEmpty else { continue }
                flagged["\(path) | \(lexed.key(of: literal))", default: []]
                    .append("line \(literal.line): \(outside.joined(separator: ", "))")
            }
        }
        // A floor under the 203 literals that held a closing curly mark when it was written.
        #expect(quoting >= 150, "Only \(quoting) literal(s) hold a closing quotation mark: the scan is broken, not the tree clean.")
        let listed = Set(Self.closingMarkExceptions.keys)
        let new = Set(flagged.keys).subtracting(listed).sorted()
        #expect(new.isEmpty, """
            \(new.count) text(s) set a period or a comma outside a closing quotation mark. Put it inside, or pass the \
            sentence through SemanticMapPlateScope.insideQuotes(_:) where a name the reader gave is quoted:
            \(new.map { "\($0) (\((flagged[$0] ?? []).joined(separator: "; ")))" }.joined(separator: "\n"))
            """)
        let stale = listed.subtracting(flagged.keys).sorted()
        #expect(stale.isEmpty, "closingMarkExceptions lists what the scan no longer flags. Delete: \(stale.joined(separator: "; "))")
        let inside = Set(typedInside.keys)
        #expect(inside == Self.closingMarkAppNames, """
            A mark typed inside beside a name is doubled when the name ends in one: “…the U.S.S.R..” Put it outside, and pass \
            the sentence through SemanticMapPlateScope.insideQuotes(_:), which sets it:
            \(inside.subtracting(Self.closingMarkAppNames).sorted().map { "\($0) (line \(typedInside[$0] ?? 0))" }
                .joined(separator: "\n"))
            closingMarkAppNames lists what the scan no longer finds: \
            \(Self.closingMarkAppNames.subtracting(inside).sorted().joined(separator: "; "))
            """)
        #expect(listed.count == Self.closingMarkExceptionsCeiling, """
            closingMarkExceptions holds \(listed.count) entries against a pinned \(Self.closingMarkExceptionsCeiling). It \
            only shrinks: lower the ceiling with every entry deleted.
            """)
    }

    /// The closing-mark scan's rule over one lexed literal.
    enum ClosingMarkScan {

        /// A curly closing quotation mark with a period or a comma right after it.
        static let curly = try! NSRegularExpression(pattern: #"”[.,]"#)

        /// Each closing quotation mark in `literal` with a period or a comma right after it, with the text that leads to it.
        static func marksOutside(_ literal: LexedSource.Literal, in lexed: LexedSource) -> [String] {
            let text = literal.catalogText
            var closing = curly.matches(in: text, range: NSRange(text.startIndex..., in: text))
                .compactMap { Range($0.range, in: text)?.lowerBound }
            if let last = closing.last, last == text.lastIndex(of: "”"), isSetByTheHelper(literal, in: lexed) {
                closing.removeLast()
            }
            if CopyChecks.isShownText(literal) {
                let straight = text.indices.filter { text[$0] == "\"" }
                closing += straight.enumerated()
                    .filter { place, index in
                        let after = text.index(after: index)
                        return !place.isMultiple(of: 2) && after < text.endIndex && ".,".contains(text[after])
                    }
                    .map(\.element)
            }
            return closing.sorted().map { index in
                let start = text.index(index, offsetBy: -20, limitedBy: text.startIndex) ?? text.startIndex
                return String(text[start...text.index(after: index)])
            }
        }

        /// A period or a comma between a placeholder and the closing mark after it.
        static let besideName = try! NSRegularExpression(pattern: #"%(?:\d\$)?@[.,]”"#)

        /// Whether `literal` types a period or a comma inside a closing quotation mark right after a name given to it, where
        /// `insideQuotes(_:)` doesn't set it.
        static func typesMarkInsideBesideName(_ literal: LexedSource.Literal, in lexed: LexedSource) -> Bool {
            let text = literal.catalogText
            return besideName.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
                && !isSetByTheHelper(literal, in: lexed)
        }

        /// Whether the sentence `literal` writes is given to `SemanticMapPlateScope.insideQuotes(_:)`, directly or through
        /// the calls that fill and count it: `insideQuotes(CountCopy.phrase(…, one: String(localized: …)))`.
        static func isSetByTheHelper(_ literal: LexedSource.Literal, in lexed: LexedSource) -> Bool {
            IOSClickScan.enclosingCalls(of: literal.range.lowerBound, in: lexed, limit: 5)
                .contains { $0.hasSuffix("insideQuotes") }
        }
    }

    // MARK: Fixtures

    /// One fixture for the closing-mark scan.
    struct ClosingMarkFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// How many marks it must flag.
        let marks: Int
        /// Whether it must flag a mark typed inside beside a name.
        var typesOneInside = false
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The closing-mark scan's rules, one fixture each.
    static let closingMarkFixtures: [ClosingMarkFixture] = [
        ClosingMarkFixture(name: "a period and a comma outside, as the app's screens had them until row L169",
                           source: #"let a = String(localized: "a", defaultValue: "A setting on “Follow” stays “Follow”, so it reads “Priority 1”.")"#,
                           marks: 2),
        ClosingMarkFixture(name: "both inside",
                           source: #"let a = String(localized: "a", defaultValue: "A setting on “Follow” stays “Follow,” so it reads “Priority 1.”")"#,
                           marks: 0),
        ClosingMarkFixture(name: "an escaped mark is a mark",
                           source: #"let a = String(localized: "a", defaultValue: "choose \u{201C}…to here\u{201D}. The map")"#,
                           marks: 1),
        ClosingMarkFixture(name: "a semicolon, a colon and a question mark stay outside",
                           source: #"let a = "“One”; “two”: “three”? “four” – “five”)""#,
                           marks: 0),
        ClosingMarkFixture(name: "a plain literal is read, as the Research Guide's paragraphs are",
                           source: #"let page = EducationSection(heading: "h", paragraphs: ["classification markings — “Secret; Nodis”, or none"])"#,
                           marks: 1),
        ClosingMarkFixture(name: "a name given to a literal with no helper",
                           source: #"let a = String(localized: "a", defaultValue: "Saved “\(name)”.")"#,
                           marks: 1),
        ClosingMarkFixture(name: "a mark typed inside beside a name",
                           source: #"let a = String(localized: "a", defaultValue: "This figure only counts the documents in “%1$@.”")"#,
                           marks: 0, typesOneInside: true),
        ClosingMarkFixture(name: "the same, interpolated",
                           source: #"let a = String(localized: "a", defaultValue: "Not in “\(name),” so far")"#,
                           marks: 0, typesOneInside: true),
        ClosingMarkFixture(name: "a mark typed inside after a word of the app's",
                           source: #"let a = String(localized: "a", defaultValue: "Named “\(name) copy.”")"#,
                           marks: 0),
        ClosingMarkFixture(name: "a name the helper sets",
                           source: #"let a = SemanticMapPlateScope.insideQuotes(String(localized: "a", defaultValue: "Saved “\(name)”."))"#,
                           marks: 0),
        ClosingMarkFixture(name: "a name the helper sets, through a count's two forms",
                           source: #"""
                               let a = SemanticMapPlateScope.insideQuotes(CountCopy.phrase(
                                   n,
                                   one: String(localized: "a.one %@ %@", defaultValue: "Showing “%2$@”. %1$@ other is hidden."),
                                   many: String(localized: "a.many %@ %@", defaultValue: "Showing “%2$@”. %1$@ others are hidden."),
                                   then: [name], locale: locale))
                               """#,
                           marks: 0),
        ClosingMarkFixture(name: "the helper sets the sentence's last closing mark alone",
                           source: #"let a = SemanticMapPlateScope.insideQuotes(String(localized: "a", defaultValue: "Not “%@”, but “%@”."))"#,
                           marks: 1),
        ClosingMarkFixture(name: "a literal beside the helper's call isn't in it",
                           source: #"let a = [SemanticMapPlateScope.insideQuotes(b), String(localized: "a", defaultValue: "Saved “%@”.")]"#,
                           marks: 1),
        ClosingMarkFixture(name: "a straight mark that closes a quotation in shown text",
                           source: #"let a = String(localized: "a", defaultValue: "it cannot tell \"containment\" from \"container\". Remove the =")"#,
                           marks: 1),
        ClosingMarkFixture(name: "a straight mark that opens one",
                           source: #"let a = String(localized: "a", defaultValue: "one, \"two\" and three")"#,
                           marks: 0),
        ClosingMarkFixture(name: "straight marks in a literal nobody is shown",
                           source: #"let json = "{\"a\":\"b\",\"c\":1}""#,
                           marks: 0),
        ClosingMarkFixture(name: "a comment is not text",
                           source: "// “Follow”, as it was\nlet a = 1",
                           marks: 0),
    ]

    /// The closing-mark scan flags exactly what each fixture states.
    @Test("CodingStandardsAudit: the closing-mark scan's rules (row L169)", arguments: closingMarkFixtures)
    func closingMarkScanRules(_ fixture: ClosingMarkFixture) {
        let lexed = LexedSource(fixture.source)
        #expect(lexed.literals.flatMap { ClosingMarkScan.marksOutside($0, in: lexed) }.count == fixture.marks)
        #expect(lexed.literals.contains { ClosingMarkScan.typesMarkInsideBesideName($0, in: lexed) } == fixture.typesOneInside)
    }
}

// MARK: - American spelling (row L169)

/// The app's text is spelled as American usage spells it (decision 502): *catalog*, *neighbor*, *judgment*, *Canceled*.
/// `ArchivalCopyRulesTests` holds the archival screens to it by a list of files; this scan reads every file. Row L169
/// changed the seventeen words the owner had seen in British spelling (answer 738), and two this scan found.
///
/// ## What the scan reads
/// Every string literal under `FRUSExplorer/` and `FRUSCoreKit/` that holds two words or more, and a single word in text a
/// reader is shown (`CopyChecks.isShownText`). It reads more than shown text because the kit's notes on an archive, and the
/// labels of a visit's packet, are plain literals. It passes over what no reader is shown: a string key, a log line, and
/// code in a string, such as the reader's style sheet, its scripts and the map's shaders.
///
/// ## What it can't see
/// A British word its list lacks (`SpellingScan.british`), and one the volumes or a catalog bring to the screen, which
/// stays as they print it.
///
/// ## When it fails
/// - **A new entry.** Spell the word the American way. List it only where it's part of a name, or no reader is shown it.
/// - **A stale exception.** Its text was changed: delete the entry and lower the ceiling.
///
/// Version history:
///   1.0 — 2026-12-21: row L169 (the owner's answer 738). On `bb54ab91` it flagged 20 literals: the nineteen that row
///         changed, and the one in `britishSpellingExceptions`
///   1.1 — 2026-12-22: row L174 (the owner's answer 779). It reads the two manuals, the two quick starts, the Support page,
///         the Privacy Policy and the README too, and found 30 words in the manuals and the policy
extension CodingStandardsAuditTests {

    /// Entries in `britishSpellingExceptions`. Lower it with every entry deleted.
    static let britishSpellingExceptionsCeiling = 1

    /// The literals that keep a British spelling, by file and by string key or text, each with its reason. **Only shrinks.**
    static let britishSpellingExceptions: [String: String] = [
        "Provenance/BundledArtifactProvenance.swift | series-maps-index.json's reason":
            "no reader is shown it: the provenance table's reason, which `BundledArtifactProvenanceTests` reads",
    ]

    /// No text is spelled the British way, beyond `britishSpellingExceptions`.
    @Test("CodingStandardsAudit: the app's text is spelled the American way (row L169)")
    func textIsSpelledTheAmericanWay() throws {
        var read = 0
        var flagged: [String: [String]] = [:]
        for (path, lexed) in try Self.lexedAppSources() {
            for literal in SpellingScan.texts(in: lexed) {
                read += 1
                let words = SpellingScan.britishWords(in: literal.catalogText)
                guard !words.isEmpty else { continue }
                // The one long reason is named, not quoted, so that rewording it elsewhere does not re-key it.
                let key = path == "Provenance/BundledArtifactProvenance.swift" ? "series-maps-index.json's reason"
                    : lexed.key(of: literal)
                flagged["\(path) | \(key)", default: []].append("line \(literal.line): \(words.joined(separator: ", "))")
            }
        }
        Self.dumpLineIfAsked("\(read) literals read", as: "spelling-read")
        // A floor under what it read when it was written.
        #expect(read >= 9_000, "Only \(read) literal(s) are text: the scan is broken, not the tree clean.")
        let listed = Set(Self.britishSpellingExceptions.keys)
        let new = Set(flagged.keys).subtracting(listed).sorted()
        #expect(new.isEmpty, """
            \(new.count) text(s) are spelled the British way. Spell them the American way:
            \(new.map { "\($0) (\((flagged[$0] ?? []).joined(separator: "; ")))" }.joined(separator: "\n"))
            """)
        let stale = listed.subtracting(flagged.keys).sorted()
        #expect(stale.isEmpty, "britishSpellingExceptions lists what the scan no longer flags. Delete: \(stale.joined(separator: "; "))")
        #expect(listed.count == Self.britishSpellingExceptionsCeiling, """
            britishSpellingExceptions holds \(listed.count) entries against a pinned \(Self.britishSpellingExceptionsCeiling). \
            It only shrinks: lower the ceiling with every entry deleted.
            """)
    }

    /// The documents a reader opens from the app, from its website or on GitHub (row L174, the owner's answer 779).
    static let spelledDocuments = ["Docs/iOS-User-Manual.md", "Docs/macOS-User-Manual.md", "Docs/iOS-Quick-Start.md",
                                   "Docs/macOS-Quick-Start.md", "Docs/Support.md", "Docs/Privacy-Policy.md", "README.md"]

    /// No document a reader opens is spelled the British way. A word quoted from the volumes, or in another body's title,
    /// would keep its spelling. None of the seven has one, so there is no list of exceptions; the first to need one starts it.
    @Test("CodingStandardsAudit: the manuals and the public pages are spelled the American way (row L174)",
          arguments: spelledDocuments)
    func documentIsSpelledTheAmericanWay(_ path: String) throws {
        let text = try String(contentsOf: Self.copyScanSourceRoot.deletingLastPathComponent().appendingPathComponent(path), encoding: .utf8)
        #expect(text.count >= 2_000, "\(path) holds \(text.count) characters: the wrong file was read, not a clean one.")
        let words = SpellingScan.prose(ofMarkdown: text).components(separatedBy: "\n").enumerated().flatMap { index, line in
            SpellingScan.britishWords(in: line).map { "\(path):\(index + 1): \($0)" }
        }
        #expect(words.isEmpty, "\(words.count) word(s) are spelled the British way. Spell them the American way:\n\(words.joined(separator: "\n"))")
    }

    /// The spelling scan's rules.
    enum SpellingScan {

        /// The words American usage spells another way, most of them by their stems. *Analyses* is left out, the plural of
        /// *analysis*, and so are *towards* and *afterwards*, which American usage has too.
        static let british = try! NSRegularExpression(pattern: #"""
            \b(?:
                (?:dis|multi|re|un)?(?:behaviour|colour|favour|flavour|harbour|honour|humour|labour|neighbour|rumour)\w*
              | (?:re|un)?(?:anonym|author|capital|categor|central|character|critic|custom|digit|emphas|familiar|final|general|
                harmon|initial|item|local|material|maxim|memor|minim|modern|normal|optim|organ|penal|prior|random|real|
                recogn|regular|serial|special|stabil|standard|summar|symbol|synchron|synthes|token|util|visual)
                (?:it)?is(?:e|ed|er|ers|es|ing|ation|ations)
              | (?:re)?(?:analys|catalys|paralys)(?:e|ed|er|ers|ing)
              | (?:un)?catalogu\w*
              | (?:mis|re|un)?(?:cancell|channell|fuell|labell|levell|modell|signall|totall|travell)(?:ed|er|ers|ing)
              | (?:epi|re)?centr(?:e|ed|es|ing) | (?:centi|kilo|milli)?metres? | (?:calib|fib|lit|lust|theat)res?
              | (?:mis)?judgements? | (?:def|off|pret)ences? | licences? | practis(?:e|ed|es|ing) | programmes?
              | cheques? | (?:enrol|fulfil|instal)(?:s|ments?)? | (?:skil|wil)ful(?:ly|ness)? | artefacts? | manoeuvr\w*
              | sceptic\w* | mould\w* | storeys? | ageing | whilst | amongst | learnt | spelt | (?-i:grey)\w*
            )\b
            """#, options: [.caseInsensitive, .allowCommentsAndWhitespace])

        /// The literals of `lexed` that are text: two words or more, or one word a reader is shown, less its string keys, its
        /// log lines and the code it holds in strings.
        static func texts(in lexed: LexedSource) -> [LexedSource.Literal] {
            let keys = Set(lexed.literals.filter(\.isDefaultValue).compactMap(\.keyIndex))
            return lexed.literals.enumerated().compactMap { index, literal in
                let text = literal.catalogText
                let isWords = text.trimmingCharacters(in: .whitespacesAndNewlines).contains(" ")
                guard !keys.contains(index), isWords || CopyChecks.isShownText(literal) else { return nil }
                return isLogLine(literal) || isCode(text) ? nil : literal
            }
        }

        /// Whether `literal` is written to a log: an argument of `print`, or of a `Logger`'s call.
        static func isLogLine(_ literal: LexedSource.Literal) -> Bool {
            guard let callee = literal.callee?.lowercased() else { return false }
            return callee == "print" || callee.split(separator: ".").contains("logger")
        }

        /// Whether `text` is code of its own: a style sheet, a script or a shader, which has braces and semicolons.
        static func isCode(_ text: String) -> Bool {
            text.contains("{") && text.contains("}") && text.contains(";")
        }

        /// `markdown` less its code, the addresses of its links and images, and its bare addresses, line for line.
        static func prose(ofMarkdown markdown: String) -> String {
            markdown.replacingOccurrences(of: #"`[^`\n]*`|\]\([^)\n]*\)|https?://\S+"#, with: " ", options: .regularExpression)
        }

        /// The British spellings in `text`, in order.
        static func britishWords(in text: String) -> [String] {
            british.matches(in: text, range: NSRange(text.startIndex..., in: text))
                .compactMap { Range($0.range, in: text).map { String(text[$0]) } }
        }
    }

    // MARK: Fixtures

    /// One fixture for the spelling scan.
    struct SpellingFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// The words it must flag, in order.
        let words: [String]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The spelling scan's rules, one fixture each.
    static let spellingFixtures: [SpellingFixture] = [
        SpellingFixture(name: "the words row L169 changed",
                        source: #"let a = String(localized: "a", defaultValue: "judgement, visualisation, coloured, Visualise, neighbours and catalogue")"#,
                        words: ["judgement", "visualisation", "coloured", "Visualise", "neighbours", "catalogue"]),
        SpellingFixture(name: "the same, the American way",
                        source: #"let a = String(localized: "a", defaultValue: "judgment, visualization, colored, Visualize, neighbors and catalog")"#,
                        words: []),
        SpellingFixture(name: "one word a reader is shown",
                        source: #"let a = String(localized: "bg.cancelled", defaultValue: "Cancelled")"#, words: ["Cancelled"]),
        SpellingFixture(name: "a string key, one with a placeholder included, and a lone identifier are not text",
                        source: #"let a = [String(localized: "run.cancelled %@", defaultValue: "Stopped — %@"), "catalogue", " labelled"]"#,
                        words: []),
        SpellingFixture(name: "a plain literal with a space in it is read",
                        source: #"case .digitizedRange: return "Digitised file range""#, words: ["Digitised"]),
        SpellingFixture(name: "a log line is not",
                        source: "print(\"[DownloadManager] Cancelled all\"); logger.info(\"Initialised read-only\"); Self.logger.error(\"left unlabelled there\")",
                        words: []),
        SpellingFixture(name: "code in a string is not",
                        source: #"let css = "/* a labelled list, centred */ li.labelled { color: red; }""#, words: []),
        SpellingFixture(name: "words both usages share",
                        source: #"let a = "Three analyses of a promise, revised: emphasis, criticism and cancellation; synthesis, premises, totally fulfilled""#,
                        words: []),
        SpellingFixture(name: "a surname is not a color",
                        source: #"let a = "Sir Edward Grey on a grey map""#, words: ["grey"]),
        SpellingFixture(name: "a comment is not text",
                        source: "// the catalogue, as it was\nlet a = 1", words: []),
    ]

    /// The spelling scan flags exactly the words each fixture states.
    @Test("CodingStandardsAudit: the spelling scan's rules (row L169)", arguments: spellingFixtures)
    func spellingScanRules(_ fixture: SpellingFixture) {
        let found = SpellingScan.texts(in: LexedSource(fixture.source))
            .flatMap { SpellingScan.britishWords(in: $0.catalogText) }
        #expect(found == fixture.words)
    }

    /// A document's words are read, and its code and addresses aren't.
    @Test("CodingStandardsAudit: the spelling scan reads a document's words, not its code or its links (row L174)")
    func spellingScanReadsProse() {
        let markdown = "The *catalogue* is grey ([labelled](https://example.org/catalogue#colour)).\n"
            + "Run `git log --grey`, or see https://example.org/behaviour for a judgement."
        #expect(SpellingScan.prose(ofMarkdown: markdown).components(separatedBy: "\n").map(SpellingScan.britishWords(in:))
                == [["catalogue", "grey", "labelled"], ["judgement"]])
    }
}
