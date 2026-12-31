// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation

// MARK: - CodingStandardsAuditTests

/// Automated enforcement of the coding standards checklist from Session 31.
///
/// These tests read the source tree to verify structural compliance with the
/// standards defined in `FRUS-Explorer-Specification.md` §22:
/// - All Swift source files carry the Apache 2.0 license header
/// - No `nullable: true` in the OpenAPI document (3.0 syntax forbidden)
/// - Key source files declare a version history comment block
/// - No hardcoded English strings in SwiftUI views that bypass localization
///   (spot-check of known patterns)
/// - `FRUS-API.openapi.yaml` declares OpenAPI 3.1.0
///
/// Version history:
///   1.0 — Session 31: initial coding standards audit suite
///   1.1 — FRUSCoreKit, part 1: `CitationParser.swift` is read at `FRUSCoreKit/Citation/`, in the
///          version-history allowlist and the debug-logging check
///   1.2 — 2026-11-26: `CLAUDE.md`'s budget and the rules files' limit (#2014's hand-off note,
///          step 5, on the owner's word)
struct CodingStandardsAuditTests {

    // MARK: - File URL Helpers

    private static let projectRoot: URL = {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }()

    private static let sourceRoot: URL =
        projectRoot.appendingPathComponent("FRUSExplorer")

    private static let testsRoot: URL =
        projectRoot.appendingPathComponent("FRUSExplorerTests")

    private static let uiTestsRoot: URL =
        projectRoot.appendingPathComponent("FRUSExplorerUITests")

    private static let openAPIURL: URL =
        projectRoot.appendingPathComponent("FRUS-API.openapi.yaml")

    // MARK: - Release Surfaces

    /// `README.md`'s stated build and version match `project.yml`.
    ///
    /// The README is the project's public front door and the only page linking the agentic-analysis
    /// guide, and it sat at build 37 while the tree was at 44. Seven builds, because nothing
    /// checked: `CLAUDE.md`'s bump procedure names two files — `project.yml` and `project.pbxproj`
    /// — and the README is a third place the number lives. A step nothing enforces is a step that
    /// gets skipped, so this is the enforcement rather than a fourth line of procedure.
    @Test("CodingStandardsAudit: README states the current build and version")
    func readmeStatesCurrentBuild() throws {
        let project = try String(
            contentsOf: Self.projectRoot.appendingPathComponent("project.yml"), encoding: .utf8)
        let readme = try String(
            contentsOf: Self.projectRoot.appendingPathComponent("README.md"), encoding: .utf8)

        func firstMatch(_ pattern: String, in text: String) throws -> [String] {
            let regex = try NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])
            let range = NSRange(text.startIndex..., in: text)
            guard let match = regex.firstMatch(in: text, range: range) else { return [] }
            return (1..<match.numberOfRanges).compactMap {
                Range(match.range(at: $0), in: text).map { r in String(text[r]) }
            }
        }

        let build = try firstMatch(#"CURRENT_PROJECT_VERSION:\s*(\d+)"#, in: project)
        let marketing = try firstMatch(#"MARKETING_VERSION:\s*"([^"]+)""#, in: project)
        #expect(build.count == 1, "project.yml must state CURRENT_PROJECT_VERSION")
        #expect(marketing.count == 1, "project.yml must state MARKETING_VERSION")

        let stated = try firstMatch(#"Current build:\s*\*\*(\d+)\*\*\s*\(version ([0-9.]+)\)"#,
                                    in: readme)
        #expect(stated.count == 2,
                "README.md must carry a line of the form: Current build: **N** (version X.Y).")
        guard stated.count == 2, let expectedBuild = build.first,
              let expectedVersion = marketing.first else { return }

        #expect(stated[0] == expectedBuild,
                """
                README.md says build \(stated[0]) but project.yml says \(expectedBuild). \
                Update the "Current build:" line in README.md to **\(expectedBuild)** \
                (version \(expectedVersion)).
                """)
        #expect(stated[1] == expectedVersion,
                """
                README.md says version \(stated[1]) but project.yml says \(expectedVersion). \
                Update the "Current build:" line in README.md.
                """)
    }

    /// The Plan of Record's claim about which visual-marketing steps are done matches the plan.
    ///
    /// **This exists because the drift already happened.** The Plan of Record is the document
    /// someone reads to decide what to work on next, and it described five closed export gaps, four
    /// shipped motion items and a drafted store listing as all still open — for a day, across
    /// fourteen merged PRs. Separately, a strike in the plan itself was silently *lost* when a
    /// script wrote the file twice from one unmodified string, so a finished row read as startable.
    ///
    /// Neither failure is visible by reading: both documents were internally plausible. What makes
    /// them checkable is that the Plan of Record states a set and the plan holds the truth, so the
    /// two can be compared. Strike a row without updating the Plan of Record — or lose a strike —
    /// and this fails with both sets printed.
    ///
    /// It deliberately does NOT try to decide whether a row *should* be struck. That needs to know
    /// what shipped, which no test can. It pins the far narrower and still useful property: the two
    /// documents agree.
    /// **The record half is found, not named** (2026-09-06). This test used to open
    /// `Plan-Of-Record-2026-08-28.md` by literal path, and that document has since been superseded
    /// — its own header now reads *"do NOT read its row states as current"*. So the check against
    /// two documents drifting apart had itself drifted onto a frozen file, and would have gone on
    /// passing against a snapshot forever. It now selects the one plan of record NOT marked
    /// `Status: SUPERSEDED`, and fails when there is not exactly one — zero live plans or two live
    /// plans is a real problem, not a test bug.
    @Test("CodingStandardsAudit: the Plan of Record's struck-step list matches the plan")
    func planOfRecordMatchesTheVisualMarketingPlan() throws {
        let planURL = Self.projectRoot
            .appendingPathComponent("Planning/Visual-Marketing-Plan.md")
        let planningDirectory = Self.projectRoot.appendingPathComponent("Planning")
        let candidates = try FileManager.default
            .contentsOfDirectory(at: planningDirectory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("Plan-Of-Record-") && $0.pathExtension == "md" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        let live = try candidates.filter {
            try !String(contentsOf: $0, encoding: .utf8).contains("Status: SUPERSEDED")
        }
        #expect(live.count == 1, """
            Expected exactly one live plan of record in Planning/ — found \(live.count) of \
            \(candidates.count): \(live.map(\.lastPathComponent).sorted()). A superseded plan must \
            say "Status: SUPERSEDED" in its header; the current one must not.
            """)
        let recordURL = try #require(live.first)
        let plan = try String(contentsOf: planURL, encoding: .utf8)
        let record = try String(contentsOf: recordURL, encoding: .utf8)

        // What the plan actually says: numbered rows inside its §7 Sequence, struck or not.
        var struckInPlan: Set<Int> = []
        var sawSequence = false
        var rowsSeen = 0
        for line in plan.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.hasPrefix("## 7. Sequence") { sawSequence = true; continue }
            if sawSequence, line.hasPrefix("## 8.") { break }
            guard sawSequence else { continue }
            guard let match = line.firstMatch(of: /^(\d+)\. (~~)?/) else { continue }
            guard let number = Int(match.1) else { continue }
            rowsSeen += 1
            if match.2 != nil { struckInPlan.insert(number) }
        }
        #expect(rowsSeen > 10, """
            Parsed only \(rowsSeen) numbered rows from the plan's §7 Sequence. The section headings \
            or the row format changed, and this check is now blind rather than passing.
            """)

        // What the Plan of Record claims.
        let claim = try #require(record.firstMatch(of: /§7 struck: ([0-9, ]+)\./),
                                 "the Plan of Record must carry a line of the form: §7 struck: 0, 1, 2.")
        let claimed = Set(claim.1.split(separator: ",").compactMap {
            Int($0.trimmingCharacters(in: .whitespaces))
        })

        #expect(claimed == struckInPlan, """
            The Plan of Record and Visual-Marketing-Plan disagree about which §7 steps are done.
              Plan of Record claims: \(claimed.sorted())
              The plan itself shows: \(struckInPlan.sorted())
            Update the "§7 struck:" line in \(recordURL.lastPathComponent), or restore the strike \
            that went missing from Visual-Marketing-Plan.md.
            """)
    }

    // MARK: - The guide's budget (#2014)

    /// `CLAUDE.md` goes into every request of every session and every lane's agent, so each of its
    /// characters is paid for many times over. It went from 226,886 characters to 54,241 on
    /// 2026-10-09, was back at 131,937 by 2026-11-26, and went to 57,022 that day, when #2014 moved
    /// six sections to `.claude/rules/`, loaded by path, and the `FRUSCoreKit` entry to a runbook.
    /// This test holds what #2014 won, on the owner's word of 2026-11-26 (step 5 of the hand-off
    /// note, `Planning/Completed/Context-Streamlining-Mac-Handoff-2026-11-26.md`):
    /// - `CLAUDE.md` under 60,000 characters;
    /// - no line of it over 4,000, since the entry that grew to 48,003 characters was one line;
    /// - each file under `.claude/rules/` under the 40,000 characters Claude Code reads of it.
    ///
    /// A character is a Unicode scalar, as Python's `len()` counts one, the measure those figures
    /// were taken in; the files hold none outside the Basic Multilingual Plane, so a count in UTF-16
    /// units is the same. When it fails, move detail out rather than raise the budget: to a rules
    /// file under a `paths:` list, or to a runbook under `Planning/`, leaving a paragraph in
    /// `CLAUDE.md` that names it, as #2014 did.
    @Test("CodingStandardsAudit: CLAUDE.md stays under its budget, and each rules file under what Claude Code reads")
    func guideStaysUnderItsBudget() throws {
        let guideBudget = 60_000
        let lineBudget = 4_000
        let rulesLimit = 40_000
        let guide = try String(
            contentsOf: Self.projectRoot.appendingPathComponent("CLAUDE.md"), encoding: .utf8)
        let length = guide.unicodeScalars.count
        #expect(length > 10_000, """
            CLAUDE.md read as \(length) characters, too few to be the guide: the read went wrong, \
            and this check would be passing blind.
            """)
        #expect(length < guideBudget, """
            CLAUDE.md is \(length) characters, over its budget of \(guideBudget), and every \
            session and every lane's agent pays for each one. Move detail out rather than raise \
            the budget: to a file under .claude/rules/ with a `paths:` list, or to a runbook under \
            Planning/, leaving a paragraph in CLAUDE.md that names it, as #2014 did on 2026-11-26.
            """)

        let longLines = guide.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .filter { $0.element.unicodeScalars.count > lineBudget }
            .map { "line \($0.offset + 1), \($0.element.unicodeScalars.count) characters" }
        #expect(longLines.isEmpty, """
            CLAUDE.md has a line over \(lineBudget) characters: \(longLines). A line that long is an \
            entry that grows by appending, as the FRUSCoreKit entry did to 48,003 characters before \
            #2014 moved it to Planning/FRUSCoreKit-Runbook.md: split it, or move it out.
            """)

        let rules = try FileManager.default
            .contentsOfDirectory(
                at: Self.projectRoot.appendingPathComponent(".claude/rules"),
                includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "md" }
        #expect(!rules.isEmpty, """
            Found no .md file in .claude/rules/, which held six on 2026-11-26: the folder moved or \
            the read went wrong, and this check would be passing blind.
            """)
        for rule in rules {
            let ruleLength = try String(contentsOf: rule, encoding: .utf8).unicodeScalars.count
            #expect(ruleLength < rulesLimit, """
                .claude/rules/\(rule.lastPathComponent) is \(ruleLength) characters. Claude Code \
                reads only the first \(rulesLimit) of a rules file, so the rest never reaches a \
                session: move detail to the runbook it indexes.
                """)
        }
    }

    // MARK: - OpenAPI Compliance

    @Test("CodingStandardsAudit: FRUS-API.openapi.yaml declares OpenAPI 3.1.0")
    func openAPIVersionDeclaration() throws {
        let content = try String(contentsOf: Self.openAPIURL, encoding: .utf8)
        #expect(content.contains("openapi: 3.1.0"),
                "OpenAPI document must declare version 3.1.0")
    }

    @Test("CodingStandardsAudit: FRUS-API.openapi.yaml contains no deprecated nullable: true syntax")
    func noDeprecatedNullableSyntax() throws {
        let content = try String(contentsOf: Self.openAPIURL, encoding: .utf8)
        #expect(!content.contains("nullable: true"),
                "Found 'nullable: true' — use 'type: [\"...\", \"null\"]' in OpenAPI 3.1")
    }

    @Test("CodingStandardsAudit: /citation-lookup endpoint is defined in OpenAPI spec")
    func citationLookupEndpointDefined() throws {
        let content = try String(contentsOf: Self.openAPIURL, encoding: .utf8)
        #expect(content.contains("/citation-lookup:"),
                "OpenAPI spec must define /citation-lookup (added in Session 30)")
    }

    @Test("CodingStandardsAudit: CitationMatch schema is defined in OpenAPI components")
    func citationMatchSchemaDefined() throws {
        let content = try String(contentsOf: Self.openAPIURL, encoding: .utf8)
        #expect(content.contains("CitationMatch:"),
                "CitationMatch schema must be defined in components/schemas")
    }

    // MARK: - License Header Compliance

    /// What a license-header scan of one directory read and found.
    struct LicenseHeaderScan: Equatable {
        /// How many `.swift` files the scan read.
        var read = 0
        /// The files without the header, by path relative to the scanned directory, sorted.
        var missing: [String] = []
    }

    /// How many lines, from the top of a file, the header must sit within.
    static let licenseHeaderLines = 20

    /// Whether `source` opens with the Apache 2.0 header: the "Licensed under" line AND the
    /// license's URL, both within the first ``licenseHeaderLines`` lines.
    ///
    /// Both, and at the top: a header cut short keeps its first line and loses what follows (#1279
    /// recorded three UI-test files with "a truncated header", since repaired), and notice text
    /// quoted further down a file is not a header. Until lane HYG the check was `contains` on the
    /// "Licensed under" line alone, anywhere in the file, which a header missing its URL passes.
    static func carriesLicenseHeader(_ source: String) -> Bool {
        let head = source.split(separator: "\n", maxSplits: licenseHeaderLines,
                                omittingEmptySubsequences: false)
            .prefix(licenseHeaderLines).joined(separator: "\n")
        return head.contains("Licensed under the Apache License, Version 2.0")
            && head.contains("http://www.apache.org/licenses/LICENSE-2.0")
    }

    /// Reads every `.swift` file under `root`, at any depth.
    static func licenseHeaderScan(under root: URL) throws -> LicenseHeaderScan {
        var scan = LicenseHeaderScan()
        for path in try FileManager.default.subpathsOfDirectory(atPath: root.path).sorted()
        where path.hasSuffix(".swift") {
            scan.read += 1
            let source = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            if !carriesLicenseHeader(source) { scan.missing.append(path) }
        }
        return scan
    }

    /// Every directory of Swift the repository builds, with the fewest files a working scan of it
    /// reads. Measured 2026-10-01: the app 480, the unit tests 339, the UI tests 21, the widgets 2.
    ///
    /// The UI tests and the widgets joined this list with lane HYG. Until then `uiTestsRoot` was
    /// read by the CloudKit scan below and by no license scan, so the three truncated headers
    /// #1279 recorded in `FRUSExplorerUITests` were found by reading, and nothing would have
    /// caught a fourth.
    static let licensedXcodeRoots: [(directory: String, atLeast: Int)] = [
        ("FRUSExplorer", 400),
        ("FRUSExplorerTests", 300),
        ("FRUSExplorerUITests", 15),
        ("FRUSExplorerWidgets", 1),
    ]

    @Test("CodingStandardsAudit: every Swift file of the app, its two test targets and its widgets carries the Apache 2.0 header",
          arguments: licensedXcodeRoots.map(\.directory))
    func xcodeTargetFilesHaveLicenseHeader(_ directory: String) throws {
        let floor = try #require(Self.licensedXcodeRoots.first { $0.directory == directory }?.atLeast)
        let scan = try Self.licenseHeaderScan(under: Self.projectRoot.appendingPathComponent(directory))
        // A moved or emptied directory reads no files and finds none missing.
        #expect(scan.read >= floor, "Read only \(scan.read) Swift file(s) under \(directory)/, expected ≥ \(floor)")
        #expect(scan.missing.isEmpty,
                "Missing or truncated Apache 2.0 header in \(directory)/: \(scan.missing.joined(separator: ", "))")
    }

    /// The package's own sources: `Package.swift`, and every directory a target names as its
    /// `path:`. Read from the manifest rather than listed here, so a new generator is covered the
    /// day it is added.
    ///
    /// Measured 2026-10-01: 106 target directories and 332 Swift files, all with the header. The
    /// app, its tests and its widgets are not in `Package.swift` and have the test above.
    @Test("CodingStandardsAudit: Package.swift and every package target's sources carry the Apache 2.0 header")
    func packageTargetFilesHaveLicenseHeader() throws {
        let manifestURL = Self.projectRoot.appendingPathComponent("Package.swift")
        let manifest = try String(contentsOf: manifestURL, encoding: .utf8)
        #expect(Self.carriesLicenseHeader(manifest), "Package.swift has no Apache 2.0 header")

        let directories = Self.packageTargetPaths(in: manifest)
        #expect(directories.count >= 90, """
            Read only \(directories.count) `path:` entries from Package.swift: the manifest's shape \
            changed and this scan is reading fewer targets than the package builds.
            """)
        var read = 0
        var missing: [String] = []
        for directory in directories {
            let scan = try Self.licenseHeaderScan(under: Self.projectRoot.appendingPathComponent(directory))
            #expect(scan.read > 0, "Package target directory \(directory)/ holds no Swift file")
            read += scan.read
            missing += scan.missing.map { "\(directory)/\($0)" }
        }
        #expect(read >= 300, "Read only \(read) Swift file(s) across \(directories.count) package targets")
        #expect(missing.isEmpty, "Missing or truncated Apache 2.0 header in: \(missing.joined(separator: ", "))")
    }

    /// The distinct `path: "…"` values in a package manifest, sorted. A commented-out line is
    /// skipped, so a target that is not built is not required to exist.
    static func packageTargetPaths(in manifest: String) -> [String] {
        var paths = Set<String>()
        for line in manifest.split(separator: "\n") {
            let code = line.trimmingCharacters(in: .whitespaces)
            guard !code.hasPrefix("//"), let label = code.range(of: "path: \"") else { continue }
            let rest = code[label.upperBound...]
            guard let close = rest.firstIndex(of: "\"") else { continue }
            paths.insert(String(rest[..<close]))
        }
        return paths.sorted()
    }

    /// The header rule, one fixture per way a file can fail it and the two ways it can pass.
    @Test("CodingStandardsAudit: the license check wants the whole header, at the top")
    func licenseHeaderRule() {
        let header = """
            // Copyright 2026 The FRUS Explorer Contributors
            //
            // Licensed under the Apache License, Version 2.0 (the "License");
            // you may not use this file except in compliance with the License.
            // You may obtain a copy of the License at
            //
            //     http://www.apache.org/licenses/LICENSE-2.0
            """
        #expect(Self.carriesLicenseHeader(header + "\n\nimport XCTest\n"))
        // The long form, with the warranty paragraph, as the package sources carry it.
        #expect(Self.carriesLicenseHeader(header + "\n//\n// Unless required by applicable law…\n\nimport Foundation\n"))
        // No header at all.
        #expect(!Self.carriesLicenseHeader("import XCTest\n\nfinal class T: XCTestCase {}\n"))
        // Cut short before the URL: the first line is there and the license's address is not.
        let truncated = header.split(separator: "\n").prefix(4).joined(separator: "\n")
        #expect(!Self.carriesLicenseHeader(truncated + "\n\nimport XCTest\n"))
        // The URL without the "Licensed under" line.
        #expect(!Self.carriesLicenseHeader("// See http://www.apache.org/licenses/LICENSE-2.0\nimport XCTest\n"))
        // The whole notice quoted far below the top is not a header.
        let padding = String(repeating: "let x = 1\n", count: Self.licenseHeaderLines)
        #expect(!Self.carriesLicenseHeader("import XCTest\n" + padding + header + "\n"))
    }

    /// The directory scan, driven over a directory of its own: it reads `.swift` files at any
    /// depth, counts them, names the ones without the header by relative path, and reads nothing
    /// else. This is what stands in for deleting a real file's header to see the tree test fail.
    @Test("CodingStandardsAudit: the license scan reads every Swift file under a directory and names the bare ones")
    func licenseHeaderScanReadsADirectory() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-license-scan-\(UUID().uuidString)")
        let nested = root.appendingPathComponent("Nested")
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let header = """
            // Licensed under the Apache License, Version 2.0 (the "License");
            //     http://www.apache.org/licenses/LICENSE-2.0

            """
        try (header + "import XCTest\n").write(to: root.appendingPathComponent("Good.swift"),
                                                atomically: true, encoding: .utf8)
        try "import XCTest\n".write(to: root.appendingPathComponent("Bare.swift"), atomically: true, encoding: .utf8)
        try "import XCTest\n".write(to: nested.appendingPathComponent("AlsoBare.swift"),
                                    atomically: true, encoding: .utf8)
        try "no header, and not Swift".write(to: root.appendingPathComponent("notes.md"),
                                             atomically: true, encoding: .utf8)

        #expect(try Self.licenseHeaderScan(under: root)
                == LicenseHeaderScan(read: 3, missing: ["Bare.swift", "Nested/AlsoBare.swift"]))
        #expect(Self.packageTargetPaths(in: """
                .target(name: "A", path: "A"),
                // .target(name: "Gone", path: "Gone"),
                .testTarget(name: "ATests", dependencies: ["A"], path: "ATests"),
                .executableTarget(name: "A", path: "A"),
            """) == ["A", "ATests"])
    }

    // MARK: - Harness templates

    /// A workflow script under `Planning/` whose prompts tell an agent to run `sqlite3 … -uri`
    /// says, at its head, that the command does not work.
    ///
    /// sqlite3 has no `-uri` option. The C-0 falsifier's runner prompts printed it
    /// (`sqlite3 "file:…?mode=ro" -uri`), every C-0 and C-2 run spent its first query on it, and
    /// it was copied from there into a later run's prompts before anyone ran it
    /// (`Planning/Agentic-Harness-Runbook.md` §5). The two scripts are experiment records, so
    /// their prompts are not rewritten; lane HYG (2026-10-01) put a `BROKEN INVOCATION` banner
    /// before each one's prompts instead. This holds the banner there, and asks it of any script
    /// that prints the command again — a copy of either file is the likeliest way that happens.
    ///
    /// The command is recognised by its escaped form, `mode=ro\" -uri`, as a prompt inside a
    /// JavaScript string writes it; a sentence warning against the flag does not match, which is
    /// why `c0b-falsifier/workflow.mjs`, whose prompts say "Do NOT pass `-uri`", needs no banner.
    @Test("CodingStandardsAudit: a Planning workflow that prints `sqlite3 … -uri` is marked broken at its head")
    func brokenSqliteInvocationsAreMarked() throws {
        let planning = Self.projectRoot.appendingPathComponent("Planning")
        let scripts = try FileManager.default.subpathsOfDirectory(atPath: planning.path)
            .filter { $0.hasSuffix(".mjs") || $0.hasSuffix(".js") }
            .sorted()
        var printing: [String] = []
        for path in scripts {
            let text = try String(contentsOf: planning.appendingPathComponent(path), encoding: .utf8)
            guard Self.printsTheBrokenSqliteCommand(text) else { continue }
            printing.append(path)
            #expect(Self.marksTheBrokenSqliteCommand(text), """
                Planning/\(path) tells an agent to run `sqlite3 "file:…?mode=ro" -uri`, and sqlite3 \
                has no -uri option. If it is a record of a run, say so in a comment before its \
                prompts that contains "BROKEN INVOCATION" and names the working forms; if it is a \
                new harness, fix the prompt (Planning/c0b-falsifier/workflow.mjs has the form).
                """)
        }
        // The two records. If either stops printing the command its prompts were rewritten,
        // which changes what C-0 or C-2 measured; and a third is a copy that needs its own answer.
        #expect(scripts.count >= 3, "Read only \(scripts.count) workflow script(s) under Planning/")
        #expect(printing == ["c0-falsifier/workflow.mjs", "c2-long-session/workflow.mjs"])
    }

    /// Whether a script's text holds the command as a prompt writes it: escaped inside a string.
    static func printsTheBrokenSqliteCommand(_ script: String) -> Bool {
        script.contains(#"mode=ro\" -uri"#)
    }

    /// Whether a script says the command is broken before its first prompt: a `BROKEN INVOCATION`
    /// comment ahead of the first occurrence of the command.
    static func marksTheBrokenSqliteCommand(_ script: String) -> Bool {
        guard let command = script.range(of: #"mode=ro\" -uri"#),
              let banner = script.range(of: "BROKEN INVOCATION") else { return false }
        return banner.upperBound <= command.lowerBound
    }

    /// The two readers above, one fixture per answer.
    @Test("CodingStandardsAudit: the broken-sqlite readers tell a printed command from a warning, and a banner from its absence")
    func brokenSqliteReaders() {
        let prompt = #"const RUNNERS = { "a1": "Open it READ-ONLY (`sqlite3 \"file:/x.db?mode=ro\" -uri`)." }"#
        let warning = #"const RUNNERS = { "b1": "Do NOT pass `-uri`: use `sqlite3 \"file:/x.db?mode=ro\"`." }"#
        #expect(Self.printsTheBrokenSqliteCommand(prompt))
        #expect(!Self.printsTheBrokenSqliteCommand(warning))
        // An unescaped mention in a comment is prose about the command, not a prompt printing it.
        #expect(!Self.printsTheBrokenSqliteCommand(#"// sqlite3 "file:/x.db?mode=ro" -uri is rejected"#))
        #expect(!Self.marksTheBrokenSqliteCommand(prompt))
        #expect(Self.marksTheBrokenSqliteCommand("// ⚠ BROKEN INVOCATION — a record\n" + prompt))
        // A banner after the prompts is one a reader copying the prompts never reaches.
        #expect(!Self.marksTheBrokenSqliteCommand(prompt + "\n// BROKEN INVOCATION"))
    }

    // MARK: - Version History Comments

    @Test("CodingStandardsAudit: key session output files declare version history")
    func keyFilesHaveVersionHistory() throws {
        let keyFiles: [String] = [
            "FRUSExplorer/App/FRUSExplorerApp.swift",
            "FRUSExplorer/App/AppState.swift",
            "FRUSCoreKit/Search/SearchService.swift",
            "FRUSExplorer/CrossReference/CrossReferenceGraphView.swift",
            "FRUSCoreKit/Citation/CitationParser.swift",
            "FRUSCoreKit/Citation/PageRangeStore.swift",
            "FRUSCoreKit/Citation/CitationMatchingEngine.swift",
        ]

        var missing: [String] = []
        for relativePath in keyFiles {
            let url = Self.projectRoot.appendingPathComponent(relativePath)
            let content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            if !content.contains("Version history:") {
                missing.append(relativePath)
            }
        }

        #expect(missing.isEmpty,
                "Missing 'Version history:' block in: \(missing.joined(separator: ", "))")
    }

    // MARK: - Localization

    @Test("CodingStandardsAudit: key view files use String(localized:) not bare string literals in Text()")
    func keyViewsUseLocalization() throws {
        // Spot-check: these views must not contain plain Text("...") with 4+ char strings
        // that bypass localization. We check a pattern of bareText("...") vs Text(String(localized:...)).
        // Note: this is a heuristic; some Text() with dynamic content is acceptable.
        let viewFiles = [
            "FRUSExplorer/Citation/CitationLookupView.swift",
            "FRUSExplorer/CrossReference/CrossReferenceGraphView.swift",
            "FRUSExplorer/Settings/AboutView.swift",
        ]

        for relativePath in viewFiles {
            let url = Self.projectRoot.appendingPathComponent(relativePath)
            let content = try String(contentsOf: url, encoding: .utf8)
            // Verify file uses String(localized:) — if it doesn't at all, that's a red flag
            #expect(content.contains("String(localized:") || content.contains("localized:"),
                    "\(relativePath) appears to use no localization at all")
        }
    }

    // MARK: - Debug Telemetry

    @Test("CodingStandardsAudit: CitationParser uses #if DEBUG telemetry logging")
    func citationParserHasDebugLogging() throws {
        let url = Self.projectRoot.appendingPathComponent("FRUSCoreKit/Citation/CitationParser.swift")
        let content = try String(contentsOf: url, encoding: .utf8)
        #expect(content.contains("#if DEBUG"), "CitationParser must use #if DEBUG logging")
        #expect(content.contains("[CitationParser]"), "CitationParser must use [CitationParser] log prefix")
    }

    @Test("CodingStandardsAudit: CitationMatchingEngine uses #if DEBUG telemetry logging")
    func citationMatchingEngineHasDebugLogging() throws {
        let url = Self.projectRoot.appendingPathComponent("FRUSCoreKit/Citation/CitationMatchingEngine.swift")
        let content = try String(contentsOf: url, encoding: .utf8)
        #expect(content.contains("#if DEBUG"), "CitationMatchingEngine must use #if DEBUG logging")
        #expect(content.contains("[CitationMatcher]"), "CitationMatchingEngine must use [CitationMatcher] log prefix")
    }

    @Test("CodingStandardsAudit: PageRangeStore uses #if DEBUG telemetry logging")
    func pageRangeStoreHasDebugLogging() throws {
        let url = Self.projectRoot.appendingPathComponent("FRUSCoreKit/Citation/PageRangeStore.swift")
        let content = try String(contentsOf: url, encoding: .utf8)
        #expect(content.contains("#if DEBUG"), "PageRangeStore must use #if DEBUG logging")
        #expect(content.contains("[PageRangeStore]"), "PageRangeStore must use [PageRangeStore] log prefix")
    }

    // MARK: - Architecture
    //
    // SparkleUpdater (and its "guarded by DIRECT_DISTRIBUTION compiler flag" audit
    // test) was removed in Session 2026-06-07 — Apple rejects App Store/TestFlight
    // submissions that bundle Sparkle.framework, since Xcode links package
    // dependencies per-target rather than per-config (see project.yml `configs:`
    // comment for the full rationale).

    @Test("CodingStandardsAudit: project.yml declares Manual signing for DirectDistribution")
    func projectYMLManualSigning() throws {
        let url = Self.projectRoot.appendingPathComponent("project.yml")
        let content = try String(contentsOf: url, encoding: .utf8)
        #expect(content.contains("CODE_SIGN_STYLE: Manual"),
                "DirectDistribution config must use CODE_SIGN_STYLE: Manual")
    }

    // MARK: - Cross-Reference Graph

    /// VoiceOver has the graph's documents as a list (Q3), which stands in place of the canvas. On an iPhone the card of the
    /// document chosen floats over the canvas, in one stack with it. With the list in place of the stack, VoiceOver couldn't
    /// reach the card's *Recenter* and *View Document* (L217).
    @Test("CodingStandardsAudit: VoiceOver's list of a graph's documents stands in place of the canvas alone, not of the card over it")
    func graphViewUsesAccessibilityRepresentation() throws {
        let url = Self.projectRoot.appendingPathComponent("FRUSExplorer/CrossReference/CrossReferenceGraphView.swift")
        let code = MaskedSwift(try String(contentsOf: url, encoding: .utf8)).compiled(for: .iOS).code
        let replaced = ["GeometryReader", "ZStack"].map { name in
            code.wordOffsets(name).compactMap { code.call(named: name, at: $0) }
                .filter { code.modifierChain(after: $0.end).contains { $0.name == "accessibilityRepresentation" } }.count
        }
        #expect(replaced == [1, 0], "the list stands in place of \(replaced[0]) canvases and \(replaced[1]) stacks")
    }

    @Test("CodingStandardsAudit: CrossReferenceGraphView handles reduceMotion for animations")
    func graphViewHandlesReduceMotion() throws {
        let url = Self.projectRoot.appendingPathComponent("FRUSExplorer/CrossReference/CrossReferenceGraphView.swift")
        let content = try String(contentsOf: url, encoding: .utf8)
        #expect(content.contains("reduceMotion"),
                "CrossReferenceGraphView must respect accessibilityReduceMotion (Q4)")
    }

    // MARK: - File Count Sanity

    @Test("CodingStandardsAudit: source tree contains expected minimum number of Swift files")
    func sourceTreeSize() throws {
        let fm = FileManager.default
        let sourceCount = (try? fm.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }.count) ?? 0
        let testCount = (try? fm.subpathsOfDirectory(atPath: Self.testsRoot.path)
            .filter { $0.hasSuffix(".swift") }.count) ?? 0

        // 31 sessions × ~3 files average = ~90 source files minimum
        #expect(sourceCount >= 50,
                "Expected ≥50 Swift source files, found \(sourceCount)")
        // 31 sessions × ~1 test file = ~31 test files minimum
        #expect(testCount >= 25,
                "Expected ≥25 test files, found \(testCount)")
    }

    // MARK: - Test Container Hermeticity

    /// Every `ModelConfiguration` in the two test trees opts out of CloudKit.
    ///
    /// `cloudKitDatabase` defaults to `.automatic`, which adopts the *test host app's* iCloud
    /// entitlement. The host is entitled, so an in-memory test store built without the explicit
    /// `.none` gets a real `NSCloudKitMirroringDelegate` whose setup runs asynchronously and
    /// outlives the test that created it. Measured on `v2` @ `9078fe61` (iPhone 17e, iOS 27.0),
    /// nine such calls crashed the host five times with `NSInternalInconsistencyException:
    /// 'No eligible connection available'` and the target ended `** TEST EXECUTE FAILED **`,
    /// while the log's own last line said the run had passed.
    ///
    /// The scan walks each call's balanced parentheses, so a call split across lines is read
    /// whole — `CaptureStateSeederTests.swift:30-31` is one, and it passes. It does NOT skip
    /// comments or string literals: nothing in either tree defeats it today, and a doc comment
    /// that quotes `ModelConfiguration(` would go red falsely.
    ///
    /// Scoped to the TEST trees on purpose. The app tree holds two calls this rule must not
    /// touch, for two different reasons: `ModelContainer+FRUS.swift:239` is explicitly
    /// `.private("iCloud.bottsywattsy.FRUS-Explorer")`, and `:203` is deliberately bare — it
    /// leans on `.automatic` to yield the mirrored store's `url` and, as its own comment at
    /// `:200-202` says, never builds a container. This file is skipped BY NAME because it
    /// necessarily contains the search string itself; renaming it would make it scan itself
    /// and move `scanned`.
    ///
    /// Version history:
    ///   1.0 — 2026-09-19: #1325, the test-host crash
    @Test("CodingStandardsAudit: every test ModelConfiguration opts out of CloudKit")
    func testModelConfigurationsOptOutOfCloudKit() throws {
        let needle = "ModelConfiguration("
        let fm = FileManager.default

        func swiftFiles(under root: URL) throws -> [URL] {
            try fm.subpathsOfDirectory(atPath: root.path)
                .filter { $0.hasSuffix(".swift") }
                .filter { ($0 as NSString).lastPathComponent != "CodingStandardsAuditTests.swift" }
                .map { root.appendingPathComponent($0) }
        }

        let testURLs = try swiftFiles(under: Self.testsRoot) + swiftFiles(under: Self.uiTestsRoot)

        var scanned = 0
        var violations: [String] = []

        for url in testURLs {
            let content = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            var cursor = content.startIndex
            while let match = content.range(of: needle, range: cursor..<content.endIndex) {
                // `match.upperBound` is one past the "("; step back onto it and walk to its
                // partner, so a call broken across lines is read as one call.
                var depth = 0
                var index = content.index(before: match.upperBound)
                var close = content.index(before: content.endIndex)
                while index < content.endIndex {
                    if content[index] == "(" {
                        depth += 1
                    } else if content[index] == ")" {
                        depth -= 1
                        if depth == 0 {
                            close = index
                            break
                        }
                    }
                    index = content.index(after: index)
                }

                scanned += 1
                if !content[match.lowerBound...close].contains("cloudKitDatabase") {
                    let line = content[content.startIndex..<match.lowerBound]
                        .reduce(into: 1) { total, character in
                            if character == "\n" { total += 1 }
                        }
                    violations.append("\(url.lastPathComponent):\(line)")
                }
                cursor = content.index(after: close)
            }
        }

        // A renamed initialiser, a moved root or a filter typo would make the sweep vacuously
        // green. The floor sits just under the 39 calls the trees hold today, because the
        // population this test protects is exactly the one a collapse would hide.
        #expect(scanned >= 35, """
            Scanned only \(scanned) ModelConfiguration call(s): the sweep is broken, not the \
            tree clean.
            """)

        #expect(violations.isEmpty, """
            Test ModelConfiguration(s) without cloudKitDatabase: .none — the default .automatic \
            adopts the test host's iCloud entitlement and crashes the host: \
            \(violations.sorted().joined(separator: ", "))
            """)
    }

    // MARK: - Collection Document Counts

    /// No Collections or Project surface counts a collection's entries as its documents.
    ///
    /// `Collection.documentEntries` holds every entry of every kind — headings, prose blocks,
    /// excerpts, generated apparatus blocks and unknown kinds as well as documents — so its
    /// `count` labelled a collection of six documents under two headings and one prose block
    /// "9 documents" on the Collections tab, and printed the same wrong number at three sites in
    /// the macOS manager (#1358). `Collection.documentCount` is the rule; this refuses the raw
    /// count in both spellings, `documentEntries?.count` and `(… documentEntries ?? []).count`.
    ///
    /// Any `(` or `{` after `.count` is taken for a FILTERED count (`.count(where:)`,
    /// `.count { … }`) and let through, which is coarser than it sounds in both directions. A raw
    /// count heading an `if let` or `switch` body (`switch c.documentEntries?.count {`) passes; a
    /// call that WRAPS the array and has its result counted
    /// (`distinctDocumentKeys(in: c.documentEntries ?? []).count`) is refused. Neither shape occurs
    /// in these two directories today. And a filtered count passes whatever it filters for:
    /// Project Home's collections sheet (`ProjectCollectionsEditor.collectionInfo`, in
    /// `ProjectContext/`) counts DISTINCT `.document` keys on purpose, to match what seeds the
    /// project's leads, so it reads one less than `documentCount` for a document added twice.
    ///
    /// Scoped to the two directories #1358 names. Widened to the whole tree it would find four
    /// more matches, none a size label: three raw counts that count entries on purpose (a debug
    /// print in `Collection.duplicate`, and the entry-count tie-break in `DuplicateRecordCleanup`
    /// that keeps the richer of two duplicate records) and the Research sidebar's wrapped call
    /// above, its deliberate distinct-document rule. The scan does not skip comments, so a comment
    /// in these directories must not spell the pattern either.
    ///
    /// Version history:
    ///   1.0 — 2026-09-23: #1358
    ///   1.1 — 2026-09-23: #1358 review — the doc states what the pattern actually lets through
    ///         and refuses, and names Project Home's distinct count as a filtered count it passes
    @Test("CodingStandardsAudit: Collections and ProjectContext count documents, not entries")
    func collectionCountsReadDocumentCount() throws {
        let raw = try NSRegularExpression(pattern: #"""
            documentEntries\s*\?\s*\.count\b(?!\s*[({])|documentEntries\s*\?\?\s*\[\]\s*\)\s*\.count\b(?!\s*[({])
            """#)
        let fm = FileManager.default
        var violations: [String] = []

        for directory in ["Collections", "ProjectContext"] {
            let root = Self.sourceRoot.appendingPathComponent(directory)
            let paths = try fm.subpathsOfDirectory(atPath: root.path).filter { $0.hasSuffix(".swift") }
            // A moved or renamed directory would make the scan vacuously green. Today the two
            // hold 25 and 16 Swift files.
            #expect(paths.count >= 10, """
                Read only \(paths.count) Swift file(s) under FRUSExplorer/\(directory): the scan is \
                broken, not the tree clean.
                """)
            for path in paths {
                // The whole file, not line by line: `\s` spans newlines, so
                // `(c.documentEntries ?? [])` with `.count` on the next line is still one match.
                let content = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
                for match in raw.matches(in: content, range: NSRange(content.startIndex..., in: content)) {
                    guard let range = Range(match.range, in: content) else {
                        Issue.record("Unmappable match range in \(directory)/\(path)")
                        continue
                    }
                    let line = content[..<range.lowerBound].reduce(into: 1) { total, character in
                        if character == "\n" { total += 1 }
                    }
                    violations.append("\(directory)/\(path):\(line)")
                }
            }
        }

        #expect(violations.isEmpty, """
            A collection's raw entry count shown as its size — it counts headings, prose, excerpts \
            and generated blocks as documents; read Collection.documentCount: \
            \(violations.sorted().joined(separator: ", "))
            """)
    }

    // MARK: - Hover Never Selects

    /// No hover closure in the app writes a selection.
    ///
    /// Two graphs' node hit areas once wrote the pointer's hover into the property the
    /// click writes and the info panel reads (#1383): `.onHover { … vm.selectedPartnerId = … }` in
    /// `PersonCoMentionGraphView` and `VolumeConnectionGraphView`. So on macOS every node the
    /// pointer crossed became the selection, leaving it did not undo that, and a click on a node the
    /// pointer had just entered — the toggle's second write — cleared it. The fix keeps hover in
    /// `hoveredPartnerId` and lets only `toggleSelection(_:)` write the selection; this keeps the
    /// shape from coming back anywhere, the way `CrossReferenceGraphView` split it in Session 161.
    ///
    /// A closure fails when it assigns an identifier beginning `selected` (`vm.selectedPartnerId =`,
    /// not `==`) or calls `toggleSelection(`, which writes the selection by another name. It is
    /// read as the modifier's own argument — balanced parentheses, then a balanced trailing
    /// closure — over a copy of the file with comments and string literals blanked, so a brace in
    /// a string cannot end it early and a comment quoting the pattern cannot fail it. Regex
    /// literals are read as code. Because a closure's end is only as good as that masking, the
    /// test also requires every file's masked copy to balance its braces and parentheses — all
    /// 479 do today — so a literal the lexer misreads fails here by name instead of silently
    /// cutting a closure short.
    ///
    /// Scoped to the whole app tree, where #1383 named `Analytics/` and `CrossReference/`: the
    /// other hover closures (the document margin chevrons in `MacDocumentView` and
    /// `DocumentView`, the cross-reference graph's two, and Chronology's, a `PointerTrackingArea`
    /// call on the Mac since L148, where it had been an `.onContinuousHover`) write hover state
    /// only, so the wider scope costs nothing and covers a third graph.
    ///
    /// Version history:
    ///   1.0 — 2026-09-23: #1383
    ///   1.1 — 2026-09-24: #1383 review — the closure finder split out as `hoverClosureRanges(in:)`,
    ///          and its `.onHoverX` identifier check dropped: it was dead, since the rule that a
    ///          `(` or `{` must follow the name already passes over `.onHoverChanged`
    ///   1.2 — L148: a `PointerTrackingArea` call's trailing closure is read as a hover closure,
    ///          since Chronology's chart follows the pointer with one in place of `.onContinuousHover`
    @Test("CodingStandardsAudit: no hover closure writes a selection")
    func hoverClosuresNeverWriteASelection() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
        var closures = 0
        var violations: [String] = []
        var misread: [String] = []
        for path in paths {
            let content = try String(contentsOf: Self.sourceRoot.appendingPathComponent(path),
                                     encoding: .utf8)
            let scan = try Self.hoverSelectionWrites(in: content)
            closures += scan.closures
            violations += scan.writeLines.map { "\(path):\($0)" }
            // The closure boundaries are only as good as the masking: a string or comment the
            // lexer misreads leaves a stray brace or parenthesis behind, and then a closure can
            // end early and hide a write. Every file in the tree balances today.
            let masked = Self.maskedCode(content)
            let braces = masked.reduce(0) { $0 + ($1 == 0x7B ? 1 : $1 == 0x7D ? -1 : 0) }
            let parens = masked.reduce(0) { $0 + ($1 == 0x28 ? 1 : $1 == 0x29 ? -1 : 0) }
            if braces != 0 || parens != 0 { misread.append(path) }
        }

        // A moved root or a renamed modifier would make the sweep vacuously green. The tree holds
        // 479 Swift files and seven hover closures today; the floors sit just under both.
        #expect(paths.count >= 400, """
            Read only \(paths.count) Swift file(s) under FRUSExplorer/: the scan is broken, not the \
            tree clean.
            """)
        #expect(closures >= 6, """
            Found only \(closures) hover closure(s): the scan is broken, not the tree clean.
            """)
        #expect(misread.isEmpty, """
            The scan's lexer left unbalanced braces or parentheses in \(misread.sorted()) — it \
            misreads a string, comment or literal there, so it cannot vouch for their hover closures.
            """)
        #expect(violations.isEmpty, """
            A hover closure writes a selection — hover must set hover state only, and only a click \
            may select (#1383): \(violations.sorted().joined(separator: ", "))
            """)
    }

    /// One fixture for the hover scan: a source snippet and what the scan must report for it.
    struct HoverScanFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the test case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// How many hover closures the scan must find.
        let closures: Int
        /// The 1-based lines the scan must flag.
        let writeLines: [Int]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The scan's rules, one fixture each. The two type cases are #1383's own sites as `v2`
    /// wrote them; each exclusion has a snippet that would fail if that exclusion stopped holding.
    /// The fourth from last pins a rule of the closure finder, not the lexer: a name that only
    /// begins `.onHover` is another identifier and opens no closure, because `(` or `{` must follow
    /// the modifier's name. The last three pin the lexer rules the tree-wide balance check guards
    /// only indirectly — a misread that happens to stay balanced passes it — each by a literal whose
    /// misreading would close the closure before a write it holds: a `#`-delimited raw string, an
    /// escaped quote and a nested comment.
    static let hoverScanFixtures: [HoverScanFixture] = [
        HoverScanFixture(
            name: "the co-mention graph's one-line handler is flagged",
            source: """
                .onHover { hovering in if hovering { vm.selectedPartnerId = node.rollupId } }
                """,
            closures: 1, writeLines: [1]),
        HoverScanFixture(
            name: "the volume graph's handler is flagged, and not the button action before it",
            source: """
                Button {
                    vm.selectedPartnerId = (vm.selectedPartnerId == id) ? nil : id
                } label: { EmptyView() }
                .onHover { hovering in
                    if hovering { vm.selectedPartnerId = id }
                }
                """,
            closures: 1, writeLines: [5]),
        HoverScanFixture(
            name: "a selection written after the closure's closing brace is not the closure's",
            source: """
                .onHover { hovering in vm.hoverChanged(id, hovering: hovering) }
                .contextMenu { Button { vm.selectedPartnerId = id } label: { EmptyView() } }
                """,
            closures: 1, writeLines: []),
        HoverScanFixture(
            name: "a comparison with a selection is not a write",
            source: """
                .onHover { hovering in
                    if hovering, vm.selectedPartnerId == id { vm.hoveredPartnerId = id }
                }
                """,
            closures: 1, writeLines: []),
        HoverScanFixture(
            name: "a comment quoting the pattern is not a write",
            source: """
                .onHover { hovering in
                    // never vm.selectedPartnerId = id here
                    vm.hoverChanged(id, hovering: hovering)
                }
                """,
            closures: 1, writeLines: []),
        HoverScanFixture(
            name: "a brace inside an interpolated string does not end the closure early",
            source: """
                .onHover { h in label = "\\(h ? "{" : "")" }
                .contextMenu { Button { vm.selectedPartnerId = id } label: { EmptyView() } }
                """,
            closures: 1, writeLines: []),
        HoverScanFixture(
            name: "a call to toggleSelection is a write by another name",
            source: """
                .onHover { hovering in if hovering { vm.toggleSelection(id) } }
                """,
            closures: 1, writeLines: [1]),
        HoverScanFixture(
            name: "a closure passed in parentheses is read",
            source: """
                .onHover(perform: { hovering in vm.selectedNodeKey = hovering ? id : nil })
                """,
            closures: 1, writeLines: [1]),
        HoverScanFixture(
            name: "an interpolation inside a parenthesized closure does not end it early",
            source: """
                .onHover(perform: { h in label = "\\(h)"; vm.selectedNodeKey = h ? id : nil })
                """,
            closures: 1, writeLines: [1]),
        HoverScanFixture(
            name: "onContinuousHover's trailing closure after its arguments is read",
            source: """
                .onContinuousHover(coordinateSpace: .local) { phase in
                    selectedBucketKey = nil
                }
                """,
            closures: 1, writeLines: [2]),
        HoverScanFixture(
            name: "a name that only begins .onHover is another identifier, not the modifier",
            source: """
                .onHoverChanged { vm.selectedPartnerId = id }
                """,
            closures: 0, writeLines: []),
        HoverScanFixture(
            name: "a quote and a brace inside a raw string do not end the closure early",
            source: ##"""
                .onHover { h in label = #"a"}"#; vm.selectedNodeKey = nil }
                """##,
            closures: 1, writeLines: [1]),
        HoverScanFixture(
            name: "an escaped quote does not end the string, so the brace after it is not code",
            source: #"""
                .onHover { h in label = "\"}"; vm.selectedNodeKey = nil }
                """#,
            closures: 1, writeLines: [1]),
        HoverScanFixture(
            name: "a nested comment runs to its own close, so the brace inside it is not code",
            source: """
                .onHover { h in /* a /* b */ } */ vm.selectedNodeKey = nil }
                """,
            closures: 1, writeLines: [1]),
        HoverScanFixture(
            name: "a PointerTrackingArea call's trailing closure, Chronology's hover on the Mac since L148, is read",
            source: """
                PointerTrackingArea { location in
                    selectedBucketKey = location.map { _ in key }
                }
                """,
            closures: 1, writeLines: [2]),
        HoverScanFixture(
            name: "PointerTrackingArea's own declaration is not a hover closure",
            source: """
                private struct PointerTrackingArea: NSViewRepresentable { let onChange: (CGPoint?) -> Void }
                """,
            closures: 0, writeLines: []),
    ]

    /// The hover scan reports exactly what each fixture states, so a pass over the tree means the
    /// tree is clean rather than that the scan read nothing.
    @Test("CodingStandardsAudit: the hover scan's rules", arguments: hoverScanFixtures)
    func hoverScanRules(_ fixture: HoverScanFixture) throws {
        let scan = try Self.hoverSelectionWrites(in: fixture.source)
        #expect(scan.closures == fixture.closures)
        #expect(scan.writeLines == fixture.writeLines)
    }

    // MARK: - Hover Wiring

    /// One place a graph view reads #1383's hover rules: a declaration, and the call it must make.
    struct HoverWiringClaim: CustomTestStringConvertible, Sendable {
        /// What the claim pins, shown as the test case's name.
        let name: String
        /// The view's file, relative to `FRUSExplorer/`.
        let file: String
        /// The declaration's header through its opening brace, which must occur once in the file.
        let declaration: String
        /// A regular expression over the declaration's masked body that must match exactly once.
        let pattern: String
        /// The edit that must fail the claim — the reason it exists.
        let mutant: String
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The graph views' side of #1383, which the view-model suites cannot see: they drive
    /// `displayedPartnerId` and `isPreviewingHover`, and nothing there fails if a view stops
    /// reading them. On iOS `hoveredPartnerId` is never set, so `displayedPartnerId` IS the
    /// selection there and a revert changes nothing on the platform the tests run on; and the
    /// `.onHover` closures are `#if os(macOS)`, which the iOS test target never compiles. Each
    /// pattern is the call itself, read inside its own declaration over the comment- and
    /// string-masked copy the hover scan uses. The patterns pin each call's exact spelling on
    /// purpose, so a harmless rewording — a renamed closure parameter, a wrapper around the dock's
    /// `ScrollView` — fails its claim too; the failure message says which field to update.
    static let hoverWiringClaims: [HoverWiringClaim] = [
        HoverWiringClaim(
            name: "the co-mention canvas emphasises the displayed partner",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+isEmphasized\s*=\s*vm\.displayedPartnerId\s*==\s*node\.rollupId\b"#,
            mutant: "isEmphasized reads vm.selectedPartnerId"),
        HoverWiringClaim(
            name: "the co-mention dock shows the displayed partner",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var infoDock: some View {",
            pattern: #"if\s+let\s+sel\s*=\s*vm\.displayedPartnerId\s*\{[^{}]*ScrollView\s*\{\s*dockedInfoPanel\(for:\s*sel\)\s*\}"#,
            mutant: "the dock binds vm.selectedPartnerId"),
        HoverWiringClaim(
            name: "a co-mention node's click toggles its selection",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var nodeHitAreas: some View {",
            pattern: #"Button\s*\{\s*vm\.toggleSelection\(node\.rollupId\)\s*\}\s*label:"#,
            mutant: "the hit area's Button calls something other than toggleSelection"),
        HoverWiringClaim(
            name: "a co-mention node's hover closure passes the pointer's state through",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var nodeHitAreas: some View {",
            pattern: #"\.onHover\s*\{\s*hovering\s+in\s+vm\.hoverChanged\(node\.rollupId,\s*hovering:\s*hovering\)\s*\}"#,
            mutant: "the closure passes hovering: !hovering"),
        HoverWiringClaim(
            name: "the volume canvas emphasises the displayed volume",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+isEmphasized\s*=\s*vm\.displayedPartnerId\s*==\s*id\b"#,
            mutant: "isEmphasized reads vm.selectedPartnerId"),
        HoverWiringClaim(
            name: "the volume panel shows the displayed volume, and a preview does not take the pointer",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var overlayControls: some View {",
            // `[^{}]*` keeps the gate inside the `if let` that shows the panel, so it can only
            // be a modifier of `infoPanel(for: sel)`.
            pattern: #"if\s+let\s+sel\s*=\s*vm\.displayedPartnerId\s*\{\s*infoPanel\(for:\s*sel\)[^{}]*\.allowsHitTesting\(!vm\.isPreviewingHover\)[^{}]*\}"#,
            mutant: "the panel binds vm.selectedPartnerId, or the gate is deleted, or its ! is dropped"),
        HoverWiringClaim(
            name: "a volume node's click toggles its selection",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var nodeHitAreas: some View {",
            pattern: #"Button\s*\{\s*vm\.toggleSelection\(id\)\s*\}\s*label:"#,
            mutant: "the hit area's Button calls something other than toggleSelection"),
        HoverWiringClaim(
            name: "a volume node's hover closure passes the pointer's state through",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var nodeHitAreas: some View {",
            pattern: #"\.onHover\s*\{\s*hovering\s+in\s+vm\.hoverChanged\(id,\s*hovering:\s*hovering\)\s*\}"#,
            mutant: "the closure passes hovering: !hovering"),
    ]

    /// Each graph view makes the call its claim names, inside the declaration that owns it (#1383).
    ///
    /// Version history:
    ///   1.0 — 2026-09-24: #1383 review
    ///   1.1 — 2026-09-24: #1383 review, round 2: both failure messages name the field to update
    ///          when a refactor rewords a call or a declaration without changing what it does
    @Test("CodingStandardsAudit: the graph views read the hover rules", arguments: hoverWiringClaims)
    func graphViewsReadTheHoverRules(_ claim: HoverWiringClaim) throws {
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(claim.file),
                                encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody(claim.declaration, in: source), """
            \(claim.file) must declare `\(claim.declaration)` exactly once. If a refactor renamed \
            or re-typed that declaration, update this claim's `declaration` in \
            `CodingStandardsAuditTests.hoverWiringClaims` to the header that now holds the call; \
            if the header now occurs more than once, choose one that occurs once (#1383).
            """)
        let regex = try NSRegularExpression(pattern: claim.pattern)
        let matches = regex.numberOfMatches(in: body, range: NSRange(body.startIndex..., in: body))
        #expect(matches == 1, """
            \(claim.file), `\(claim.declaration)`: expected the call once, found it \(matches) \
            time(s). The mutant this guards against: \(claim.mutant) (#1383). The pattern pins \
            the call's exact spelling on purpose. If a refactor reworded the call without changing \
            what it reads or calls — a renamed closure parameter, a wrapper around the dock's \
            ScrollView — update this claim's `pattern` in \
            `CodingStandardsAuditTests.hoverWiringClaims` to the new spelling, and check that the \
            mutant above still fails it; if it moved the call into another declaration, update the \
            claim's `declaration` instead. If the view now does what the mutant does, it has lost \
            the hover rule: fix the view, not the claim.
            """)
    }

    // MARK: - Pointer Regions (#1471)

    /// The modifiers whose pointer region is the frame of the view they modify: `.onHover` and
    /// `.onContinuousHover` (whose documentation says "the view's frame"), and `.help`, whose
    /// tooltip this rule treats the same way — unmeasured, since the probe below cannot read a
    /// tooltip, so the rule errs toward the disc. `.controlHelp(_:detail:systemImage:)` is the
    /// app's own spelling of a `.help`: on macOS its modifier applies `.help(detail)` to the view it
    /// is written on (`ControlHelp.swift`), and it is the spelling the app prefers for a control's
    /// help text (32 calls in 11 files today), so it is one of these too (review round 1).
    ///
    /// `.position(_:)` returns a view that fills its parent, so one of these written after it
    /// answers the pointer over the whole canvas, not over the disc it was meant for. Measured on
    /// macOS 27 by `tools/hover-region-probe/HoverRegionProbe.swift`, which hosts the volume
    /// graph's hit-area shape in an `NSHostingView` and feeds it the pointer events AppKit would.
    /// Its two orders carry the same `.onHover` and `.help` and differ only in where
    /// `.position(pos)` sits: with `.position(pos).onHover { … }.help(…)`, `v2`'s shape, the pointer
    /// ENTERING the canvas over empty space reported a hover on the last hit area — the topmost —
    /// and moving onto another disc reported nothing, so the preview stuck on the last-sorted
    /// partner (`frus1961-63v25` in #1471's check); with `.onHover { … }.help(…).position(pos)` the
    /// same events reported nothing over empty canvas, an entry over the disc, and an exit off it.
    /// `.contextMenu` is NOT one of these: the same probe asked the hosting view for its menu at an
    /// empty point and got none with either order, because a context menu is found by hit-testing,
    /// which `.position` does not widen. It has a sweep of its own, for an iOS reason
    /// (`contextMenusPrecedeTheirPosition`, #1518).
    static let pointerModifiers: Set<String> = ["onHover", "onContinuousHover", "help", "controlHelp"]

    /// The context-menu modifiers (#1518). A long press finds the menu by hit-testing, as on the
    /// Mac, but iOS then lifts the view the menu is written on as the menu's preview and anchors the
    /// menu to that view's frame. Written after `.position(_:)`, that view is the whole canvas.
    /// Measured on an iPad Pro 13-inch (M5) simulator, iOS 27.0, on `v2` @ `284f52c8`: a long press
    /// on a document-graph node dimmed the whole canvas and opened the menu at the canvas's top-left
    /// corner, a long press on an archival-network node opened it at the canvas's top-right corner,
    /// and a long press on a word-cloud word lifted that word drawn some 120 pt to the left of where
    /// it sat. Written before `.position(_:)`, measured on the same iPad, each menu opens beside the
    /// node or word that was pressed, and the word cloud lifts the word itself. The co-mention
    /// graph's node, the fourth site, was measured in review round 1 on an iPhone 17 simulator, iOS
    /// 26.5: on `v2` a long press on a partner opened the menu under the canvas's bottom-left
    /// corner, and written before `.position(_:)` beside the partner.
    static let contextMenuModifiers: Set<String> = ["contextMenu"]

    /// A pointer modifier that follows a `.position(` in its modifier chain.
    struct PointerAfterPosition: Equatable, Sendable, CustomStringConvertible {
        /// The 1-based line the modifier's name is on.
        let line: Int
        /// The modifier's name, one of `pointerModifiers`.
        let modifier: String
        /// `line N: .name`, for failure messages.
        var description: String { "line \(line): .\(modifier)" }
    }

    /// What `pointerModifiersAfterPosition(in:)` found in one source.
    struct PointerScan: Equatable, Sendable {
        /// How many `.position(` calls were read.
        var positions = 0
        /// The pointer modifiers found in those calls' chains, in source order.
        var found: [PointerAfterPosition] = []
    }

    /// Every pointer modifier (`pointerModifiers`) that follows a `.position(` in the same
    /// modifier chain in `source`, read over `maskedCode(_:)` so neither a comment nor a string
    /// can end a chain or hold a modifier.
    ///
    /// A chain is walked from the `.position(`'s balanced close. Whitespace, a `#if`, `#elseif`,
    /// `#else` or `#endif` line, and each `.name` with its balanced argument list and its trailing
    /// closures (a labelled one included) belong to it; anything else — a closing brace, a new
    /// statement — ends it. So a modifier inside a closure the chain passes, such as a `.help` on a
    /// context menu's button, is not the chain's, and a modifier on an enclosing view after its
    /// closing brace is not either.
    ///
    /// The scan reads the chain a `.position(` is written in, so it cannot follow one into a
    /// `ViewModifier`: `FloatingSelectionBarPositioner`, the one in the tree today, ends its body in
    /// `.position(`, where the scan reads it and finds nothing after it, and a pointer modifier a
    /// caller wrote after `.modifier(FloatingSelectionBarPositioner(…))` would not be reported.
    /// Its one caller since #1540, `MacDocumentView`, writes none; a new caller, or a new modifier
    /// that ends in `.position(`, must be checked by hand.
    /// - Parameter source: The Swift source to read.
    /// - Returns: How many `.position(` calls were read, and what followed them.
    static func pointerModifiersAfterPosition(in source: String) -> PointerScan {
        modifiers(pointerModifiers, afterPositionIn: source)
    }

    /// Every modifier named in `names` that follows a `.position(` in the same modifier chain in
    /// `source` — the walk `pointerModifiersAfterPosition(in:)` describes, for any set of names.
    /// The context-menu sweep (#1518) runs it with `contextMenuModifiers`.
    /// - Parameters:
    ///   - names: The modifier names to report.
    ///   - source: The Swift source to read.
    /// - Returns: How many `.position(` calls were read, and which of `names` followed them.
    static func modifiers(_ names: Set<String>, afterPositionIn source: String) -> PointerScan {
        let code = maskedCode(source)
        let token = Array(".position".utf8)
        var scan = PointerScan()
        var cursor = 0
        while let start = firstIndex(of: token, in: code, from: cursor) {
            cursor = start + token.count
            let open = skipSpace(code, from: cursor)
            guard open < code.count, code[open] == UInt8(ascii: "(") else { continue }
            scan.positions += 1
            var i = balancedEnd(code, from: open, open: "(", close: ")")
            cursor = i
            chain: while true {
                i = skipSpace(code, from: i)
                guard i < code.count else { break }
                if code[i] == UInt8(ascii: "#") {
                    let directive = identifier(in: code, from: i + 1)
                    guard ["if", "elseif", "else", "endif"].contains(directive.name) else { break }
                    while i < code.count, code[i] != 0x0A { i += 1 }
                    continue chain
                }
                guard code[i] == UInt8(ascii: ".") else { break }
                let member = identifier(in: code, from: i + 1)
                guard !member.name.isEmpty else { break }
                if names.contains(member.name) {
                    let line = code[..<i].reduce(into: 1) { if $1 == 0x0A { $0 += 1 } }
                    scan.found.append(PointerAfterPosition(line: line, modifier: member.name))
                }
                i = member.end
                let argument = skipSpace(code, from: i)
                if argument < code.count, code[argument] == UInt8(ascii: "(") {
                    i = balancedEnd(code, from: argument, open: "(", close: ")")
                }
                // Trailing closures: `{ … }`, then any `label: { … }` after it.
                var closure = skipSpace(code, from: i)
                while closure < code.count, code[closure] == UInt8(ascii: "{") {
                    i = balancedEnd(code, from: closure, open: "{", close: "}")
                    let label = identifier(in: code, from: skipSpace(code, from: i))
                    let colon = skipSpace(code, from: label.end)
                    guard !label.name.isEmpty, colon < code.count, code[colon] == UInt8(ascii: ":")
                    else { break }
                    closure = skipSpace(code, from: colon + 1)
                }
            }
        }
        return scan
    }

    /// The Swift identifier starting at `from` in `code`, and the index just past it; an empty
    /// name when none starts there.
    private static func identifier(in code: [UInt8], from: Int) -> (name: String, end: Int) {
        var end = from
        while end < code.count {
            let byte = code[end]
            let isLetter = (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x61 && byte <= 0x7A) || byte == 0x5F
            let isDigit = byte >= 0x30 && byte <= 0x39
            guard isLetter || (isDigit && end > from) else { break }
            end += 1
        }
        return (String(decoding: code[from..<end], as: UTF8.self), end)
    }

    /// One fixture for the pointer scan: a source snippet and what the scan must report for it.
    struct PointerScanFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the test case's name.
        let name: String
        /// The Swift source the scan reads.
        let source: String
        /// How many `.position(` calls the scan must read.
        let positions: Int
        /// The pointer modifiers it must report, as `line N: .name`.
        let found: [String]
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The pointer scan's rules, one fixture each: the defect's own shape and its fix, the app's
    /// own `.controlHelp`, then one fixture per way a chain is walked (through `#if`, into an
    /// `#elseif` branch and into an `#else` one, past another modifier's argument list and closure,
    /// past a labelled trailing closure, past a comment) and per way it ends or is not entered (a
    /// closing brace, a closure's own modifiers, a longer name, a string). Each of the two branch
    /// fixtures holds one directive, so a walker that forgot either fails its own case.
    static let pointerScanFixtures: [PointerScanFixture] = [
        PointerScanFixture(
            name: "a hover written after the position is in its chain",
            source: "Circle().position(pos).onHover { hovering in }",
            positions: 1, found: ["line 1: .onHover"]),
        PointerScanFixture(
            name: "a hover written before the position is not",
            source: "Circle().onHover { hovering in }.help(\"h\").position(pos)",
            positions: 1, found: []),
        PointerScanFixture(
            name: "the app's controlHelp written after the position is a help in its chain",
            source: #"Circle().position(pos).controlHelp("Name", detail: "What it does")"#,
            positions: 1, found: ["line 1: .controlHelp"]),
        PointerScanFixture(
            name: "the chain runs through an #if block",
            source: """
                Circle()
                    .position(pos)
                    #if os(macOS)
                    .onHover { hovering in }
                    #endif
                """,
            positions: 1, found: ["line 4: .onHover"]),
        PointerScanFixture(
            name: "the chain runs into an #elseif branch",
            source: """
                Circle()
                    .position(pos)
                    #if os(iOS)
                    .opacity(1)
                    #elseif os(macOS)
                    .help("h")
                    #endif
                """,
            positions: 1, found: ["line 6: .help"]),
        PointerScanFixture(
            name: "the chain runs into an #else branch",
            source: """
                Circle()
                    .position(pos)
                    #if os(iOS)
                    .opacity(1)
                    #else
                    .onHover { hovering in }
                    #endif
                """,
            positions: 1, found: ["line 6: .onHover"]),
        PointerScanFixture(
            name: "the chain runs past another modifier's arguments and closure",
            source: """
                Circle()
                    .position(pos)
                    .contextMenu { Button("a") { } }
                    .accessibilityLabel(Text("x"))
                    .help("y")
                """,
            positions: 1, found: ["line 5: .help"]),
        PointerScanFixture(
            name: "the chain runs past a labelled trailing closure",
            source: """
                Circle()
                    .position(pos)
                    .contextMenu { Button("a") { } } preview: { Text("p") }
                    .onContinuousHover { phase in }
                """,
            positions: 1, found: ["line 4: .onContinuousHover"]),
        PointerScanFixture(
            name: "a comment between two modifiers does not end the chain",
            source: """
                Circle()
                    .position(pos)
                    // The pointer's preview (#1383).
                    .onHover { hovering in }
                """,
            positions: 1, found: ["line 4: .onHover"]),
        PointerScanFixture(
            name: "a closing brace ends the chain, so a modifier on the enclosing view is not its",
            source: """
                Group {
                    Circle().position(pos)
                }
                .onHover { hovering in }
                """,
            positions: 1, found: []),
        PointerScanFixture(
            name: "a modifier inside a closure the chain passes is the closure's, not the chain's",
            source: """
                Circle()
                    .position(pos)
                    .contextMenu { Button("a") { }.help("h") }
                """,
            positions: 1, found: []),
        PointerScanFixture(
            name: "a name that only begins a pointer modifier's is another modifier",
            source: "Circle().position(pos).helpTag(1).onHoverChanged { }",
            positions: 1, found: []),
        PointerScanFixture(
            name: "a pointer modifier's name inside a string is not code",
            source: #"Circle().position(pos).accessibilityLabel(".onHover { } .help(")"#,
            positions: 1, found: []),
    ]

    /// The scan reports exactly what each fixture states, so a pass over the tree means the tree is
    /// clean rather than that the scan read nothing.
    ///
    /// Version history:
    ///   1.0 — 2026-09-26: #1471
    ///   1.1 — 2026-09-26: review round 1 — three fixtures more: the app's `.controlHelp`, and the
    ///          chain walked into an `#elseif` branch and into an `#else` one
    @Test("CodingStandardsAudit: the pointer scan's rules", arguments: pointerScanFixtures)
    func pointerScanRules(_ fixture: PointerScanFixture) {
        let scan = Self.pointerModifiersAfterPosition(in: fixture.source)
        #expect(scan.positions == fixture.positions)
        #expect(scan.found.map(\.description) == fixture.found)
    }

    /// No hover or help in the app tree answers the pointer over a whole canvas (#1471).
    ///
    /// Four graph hit areas — the volume graph's node, the co-mention graph's node, and the
    /// document graph's edge and node — were `Button { … }.buttonStyle(.plain).position(pos)`
    /// followed by their `.onHover`, and three of them by a `.help`, so each hover region was the
    /// canvas and the topmost hit area took every hover: after the volume graph's Explore
    /// connections or Back rebuilt its hit areas under a resting pointer, the panel previewed the
    /// last-sorted partner, which no click had chosen and which no pointer movement could clear.
    /// The four now write their pointer modifiers before `.position(pos)`. (The archival network's
    /// hit area has no hover.) The scan is tree-wide, since the fault is a modifier order and any
    /// view can write it; it reads every `.position(` chain in `FRUSExplorer/`, and
    /// `pointerScanFixtures` pin how a chain is walked. A `.controlHelp` counts as a help, since on
    /// macOS it is one (review round 1); none follows a `.position(` in the tree today.
    ///
    /// The four sites are also read one by one, in `graphHitAreasTakeThePointerAtTheirDisc`, which
    /// requires their pointer modifiers to be there, before the position: this sweep only says
    /// nothing follows one, which a hit area that had lost its hover would pass.
    ///
    /// The fault is macOS-only (the `.onHover`s are `#if os(macOS)`), and this reads source, so it
    /// fails the same way on any destination.
    ///
    /// Version history:
    ///   1.0 — 2026-09-26: #1471
    ///   1.1 — 2026-09-26: review round 1 — a `.controlHelp` after a `.position(` counts as a help
    @Test("CodingStandardsAudit: no hover or help follows a .position( in its modifier chain")
    func pointerModifiersPrecedeTheirPosition() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
        var positions = 0
        var violations: [String] = []
        for path in paths {
            let content = try String(contentsOf: Self.sourceRoot.appendingPathComponent(path),
                                     encoding: .utf8)
            let scan = Self.pointerModifiersAfterPosition(in: content)
            positions += scan.positions
            violations += scan.found.map { "\(path):\($0.line) .\($0.modifier)" }
        }
        // A moved root or a renamed token would make the sweep vacuously green. The tree holds 483
        // Swift files and 22 `.position(` calls today — two of them Swift Charts'
        // `.position(by:)` and one a chart proxy's `position(forX:)`, each read like any other,
        // since its chain ends where the next statement begins; the floors sit under both.
        #expect(paths.count >= 400, """
            Read only \(paths.count) Swift file(s) under FRUSExplorer/: the scan is broken, not the \
            tree clean.
            """)
        #expect(positions >= 18, """
            Read only \(positions) .position( call(s): the scan is broken, not the tree clean.
            """)
        #expect(violations.isEmpty, """
            A pointer modifier follows a `.position(` in its chain, so its region is the whole \
            canvas rather than the view it was written for (#1471). Write it before \
            `.position(`: \(violations.sorted().joined(separator: ", ")) (read \(paths.count) \
            files and \(positions) `.position(` calls)
            """)
    }

    /// The context-menu sweep's own two rules: a menu after the position is in its chain, and one
    /// before it is not. Every other way a chain is walked is `pointerScanFixtures`', since both
    /// sweeps walk it with `modifiers(_:afterPositionIn:)`.
    ///
    /// Version history:
    ///   1.0 — 2026-10-01: #1518
    @Test("CodingStandardsAudit: the context-menu scan reads a menu after the position, and not one before it")
    func contextMenuScanRules() {
        let after = Self.modifiers(Self.contextMenuModifiers,
                                   afterPositionIn: "Circle().position(pos).contextMenu { Button(\"a\") { } }")
        #expect(after.positions == 1)
        #expect(after.found.map(\.description) == ["line 1: .contextMenu"])
        let before = Self.modifiers(Self.contextMenuModifiers,
                                    afterPositionIn: "Circle().contextMenu { Button(\"a\") { } }.position(pos)")
        #expect(before.positions == 1)
        #expect(before.found.isEmpty)
        // A hover is not a context menu, and a context menu is not a pointer modifier.
        #expect(Self.modifiers(Self.contextMenuModifiers,
                               afterPositionIn: "Circle().position(pos).onHover { hovering in }").found.isEmpty)
        #expect(Self.pointerModifiersAfterPosition(in: "Circle().position(pos).contextMenu { }").found.isEmpty)
    }

    /// A word-cloud word's context menu is written after the word's rotation, and previews the word
    /// drawn level (#1518). Both halves were measured on the iPad Pro 13-inch (M5) simulator, iOS
    /// 27.0: with the menu before `.rotationEffect`, a long press on a vertical word away from its
    /// centre found nothing, since the hit region was the unrotated box; with it after and no
    /// preview, iOS lifted the vertical word cut to that unrotated box. Reads source, so it fails
    /// the same way on any destination.
    ///
    /// Version history:
    ///   1.0 — 2026-10-01: #1518
    ///   1.1 — 2026-10-01: review round 1 of lane GRAPH — nothing in the preview rotates. The first
    ///          pattern read only the preview's first call, so a preview that went on to rotate the
    ///          word passed it and drew the cut-off vertical word again
    @Test("CodingStandardsAudit: a word-cloud word's menu follows its rotation and previews it level (#1518)")
    func wordCloudMenuFollowsRotationAndPreviewsLevel() throws {
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(
            "Analytics/WordCloud/WordCloudView.swift"), encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody("private var cloudCanvas: some View {", in: source),
                                "WordCloudView.swift must declare `private var cloudCanvas: some View {` once")
        #expect(body.count > 1_000, "read only \(body.count) characters of cloudCanvas")
        let pattern = #"cloudWord\(word\)\s*\.rotationEffect\(\.degrees\(word\.rotationDegrees\)\)\s*\.contextMenu\s*\{[\s\S]*?\}\s*preview:\s*\{\s*cloudWord\(word\)"#
        let regex = try NSRegularExpression(pattern: pattern)
        #expect(regex.numberOfMatches(in: body, range: NSRange(body.startIndex..., in: body)) == 1, """
            cloudCanvas does not write the word, then its rotation, then a context menu whose preview \
            is the word drawn level (`cloudWord(word)`) (#1518)
            """)
        // The whole preview, up to the `.position(word.center)` that follows it: the word, drawn
        // level, with nothing rotating it after `cloudWord(word)` (review round 1).
        let previewRegex = try NSRegularExpression(
            pattern: #"preview:\s*\{([\s\S]*?)\}\s*\.position\(word\.center\)"#)
        let previews = previewRegex.matches(in: body, range: NSRange(body.startIndex..., in: body))
        try #require(previews.count == 1, """
            cloudCanvas has \(previews.count) context-menu preview(s) closing just before \
            `.position(word.center)`, not one (#1518)
            """)
        let previewRange = try #require(Range(previews[0].range(at: 1), in: body))
        let preview = body[previewRange]
        #expect(preview.contains("cloudWord(word)"), "the preview does not draw the word: \(preview)")
        #expect(!preview.contains("rotationEffect"), """
            the word's context-menu preview rotates the word, so iOS lifts a vertical word cut to \
            its unrotated frame (#1518): \(preview)
            """)
    }

    /// No context menu in the app tree is written after a `.position(` in its modifier chain
    /// (#1518), so on iOS no long press lifts a whole canvas as its preview or opens its menu at the
    /// canvas's corner (`contextMenuModifiers` gives the measurement). The four menus #1518 found
    /// there — the archival network's node, the co-mention graph's node, the document graph's node
    /// and a word-cloud word — are now written before their position. The scan reads source, so it
    /// fails the same way on any destination; what the lifted preview looks like is the iPad check.
    ///
    /// Version history:
    ///   1.0 — 2026-10-01: #1518
    @Test("CodingStandardsAudit: no context menu follows a .position( in its modifier chain (#1518)")
    func contextMenusPrecedeTheirPosition() throws {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: Self.sourceRoot.path)
            .filter { $0.hasSuffix(".swift") }
        var positions = 0
        var menus = 0
        var violations: [String] = []
        for path in paths {
            let content = try String(contentsOf: Self.sourceRoot.appendingPathComponent(path),
                                     encoding: .utf8)
            let scan = Self.modifiers(Self.contextMenuModifiers, afterPositionIn: content)
            positions += scan.positions
            let code = Self.maskedCode(content)
            var cursor = 0
            while let at = Self.firstIndex(of: Array(".contextMenu".utf8), in: code, from: cursor) {
                menus += 1
                cursor = at + 1
            }
            violations += scan.found.map { "\(path):\($0.line) .\($0.modifier)" }
        }
        // The floors the pointer sweep keeps, and a third: the tree must still hold context menus
        // for the sweep to have anything to find.
        #expect(paths.count >= 400, "Read only \(paths.count) Swift file(s): the scan is broken, not the tree clean.")
        #expect(positions >= 18, "Read only \(positions) .position( call(s): the scan is broken, not the tree clean.")
        #expect(menus >= 40, "Found only \(menus) .contextMenu call(s): the scan is broken, not the tree clean.")
        #expect(violations.isEmpty, """
            A context menu follows a `.position(` in its chain, so on iOS a long press lifts the \
            whole canvas as its preview and opens the menu at the canvas's corner (#1518). Write it \
            before `.position(`: \(violations.sorted().joined(separator: ", ")) (read \(paths.count) \
            files and \(positions) `.position(` calls)
            """)
    }

    /// One hit area over a canvas whose pointer modifiers (#1471) or context menu (#1518) must
    /// precede its `.position(`: a graph's node or edge, or a word-cloud word, the one context menu
    /// over a canvas that is not a graph's.
    struct HitAreaPointerClaim: CustomTestStringConvertible, Sendable {
        /// The hit area, shown as the test case's name.
        let name: String
        /// The view's file, relative to `FRUSExplorer/`.
        let file: String
        /// The hit area's declaration header through its opening brace; it must occur once.
        let declaration: String
        /// The pointer modifiers the hit area writes, and its `.contextMenu` (#1518), each of which
        /// must come before `.position(`.
        let modifiers: [String]
        /// Modifiers that stay after `.position(`, where `v2` wrote them, each once: moving the
        /// pointer modifiers must not carry them across. The document graph node's double-click
        /// (`.simultaneousGesture`) is the one (review round 1): a gesture is presumably found by
        /// hit-testing, like a context menu, but that is unmeasured — the probe hosts no
        /// `.simultaneousGesture` — so it stays where it was rather than moving on that guess, and
        /// its place after `.position(pos)` is the one the app has shipped.
        var staysAfter: [String] = []
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The four graph hit areas #1471 found writing their pointer modifiers after `.position(pos)` —
    /// the volume graph's and the co-mention graph's nodes, and the document graph's edges and
    /// nodes — and the four context menus #1518 found there: two of those hit areas' (the co-mention
    /// and document graph nodes'), an archival network node's and a word-cloud word's. The volume
    /// graph's node and the document graph's edge carry no context menu.
    static let hitAreaPointerClaims: [HitAreaPointerClaim] = [
        HitAreaPointerClaim(
            name: "a volume graph node",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var nodeHitAreas: some View {",
            modifiers: ["onHover", "help"]),
        HitAreaPointerClaim(
            name: "a co-mention graph node",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var nodeHitAreas: some View {",
            modifiers: ["onHover", "help", "contextMenu"]),
        HitAreaPointerClaim(
            name: "a document graph edge",
            file: "CrossReference/CrossReferenceGraphView.swift",
            declaration: "private func edgeHitArea(edge: DisplayEdge, at pos: CGPoint) -> some View {",
            modifiers: ["onHover", "help"]),
        HitAreaPointerClaim(
            name: "a document graph node",
            file: "CrossReference/CrossReferenceGraphView.swift",
            declaration: "private func nodeHitArea(node: DisplayNode, at pos: CGPoint) -> some View {",
            modifiers: ["onHover", "contextMenu"], staysAfter: ["simultaneousGesture"]),
        HitAreaPointerClaim(
            name: "an archival network node",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func hitAreas(_ graph: ArchivalNetworkGraph,\n                          layout: ArchivalNetworkLayout) -> some View {",
            modifiers: ["contextMenu"]),
        HitAreaPointerClaim(
            name: "a word-cloud word",
            file: "Analytics/WordCloud/WordCloudView.swift",
            declaration: "private var cloudCanvas: some View {",
            modifiers: ["contextMenu"], staysAfter: ["onTapGesture"]),
    ]

    /// Each graph hit area writes its pointer modifiers, and writes them before its one
    /// `.position(` (#1471) — the half of the rule the tree-wide sweep cannot see, since a hit area
    /// that had lost its `.onHover` would pass it — and keeps after it what `v2` wrote after it
    /// (`HitAreaPointerClaim.staysAfter`).
    ///
    /// Version history:
    ///   1.0 — 2026-09-26: #1471
    ///   1.1 — 2026-09-26: review round 1 — `staysAfter`, for the document graph node's double-click
    ///   1.2 — 2026-10-01: #1518 — each context menu over a canvas comes before `.position(` too: the
    ///          co-mention and document graph nodes', an archival network node's and a word's, whose
    ///          tap stays after it
    ///   1.3 — 2026-10-01: review round 1 of lane GRAPH — a context menu out of place is reported
    ///          with #1518's reason, iOS's lifted preview, rather than #1471's pointer region
    @Test("CodingStandardsAudit: each graph hit area takes the pointer at its disc",
          arguments: hitAreaPointerClaims)
    func graphHitAreasTakeThePointerAtTheirDisc(_ claim: HitAreaPointerClaim) throws {
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(claim.file),
                                encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody(claim.declaration, in: source), """
            \(claim.file) must declare `\(claim.declaration)` exactly once; if a refactor renamed \
            it, update this claim in `CodingStandardsAuditTests.hitAreaPointerClaims` (#1471).
            """)
        let positions = body.ranges(of: ".position(")
        try #require(positions.count == 1, """
            \(claim.file), `\(claim.declaration)`: expected one `.position(`, found \
            \(positions.count).
            """)
        /// How many times `.name` occurs in `text` as a whole name — `.help` is not read inside
        /// `.helpTag`, since the next character ends the name.
        func occurrences(of name: String, in text: Substring) -> Int {
            text.ranges(of: ".\(name)").filter { range in
                guard let next = text[range.upperBound...].first else { return true }
                return !(next.isLetter || next.isNumber || next == "_")
            }.count
        }
        let before = body[..<positions[0].lowerBound]
        for modifier in claim.modifiers {
            let count = occurrences(of: modifier, in: before)
            // A context menu is not a pointer modifier: the Mac finds it by hit-testing, which
            // `.position` does not widen (#1471 measured it unaffected). Its place is iOS's reason.
            let reason = Self.contextMenuModifiers.contains(modifier)
                ? "On iOS a long press lifts the view the menu is written on and opens the menu "
                    + "beside that view's frame; written after `.position(pos)`, that view is the "
                    + "whole canvas, so `.\(modifier)` comes before it (#1518)."
                : "The hit area must answer the pointer at its disc, so its `.\(modifier)` comes "
                    + "before `.position(pos)` (#1471)."
            #expect(count == 1, """
                \(claim.file), `\(claim.declaration)`: `.\(modifier)` occurs \(count) time(s) \
                before `.position(`, not once. \(reason)
                """)
        }
        let after = body[positions[0].upperBound...]
        for modifier in claim.staysAfter {
            let count = occurrences(of: modifier, in: after)
            #expect(count == 1, """
                \(claim.file), `\(claim.declaration)`: `.\(modifier)` occurs \(count) time(s) \
                after `.position(`, not once. It stays where `v2` wrote it, after `.position(pos)`: \
                #1471 moved the pointer modifiers and nothing else.
                """)
        }
    }

    // MARK: - Empty Canvas (#1517)

    /// One graph canvas whose empty space must take hits, so its pan and reset gestures can start
    /// there (#1517).
    struct EmptyCanvasClaim: CustomTestStringConvertible, Sendable {
        /// The graph, shown as the test case's name.
        let name: String
        /// The view's file, relative to `FRUSExplorer/`.
        let file: String
        /// The declaration that lays the canvas out, through its opening brace; it must occur once.
        let declaration: String
        /// A regular expression over that declaration's masked body: the pan offset, then the empty
        /// canvas as a background, then the first gesture — with nothing between, so no `#if` gates
        /// it to one platform.
        let pattern: String
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The four graphs that pan and zoom. Each drew a canvas that takes no hits
    /// (`.allowsHitTesting(false)`) under 48 pt node hit areas, with its drag, pinch and double-tap
    /// on the stack above them, so a gesture could start only on a node (or, in the archival
    /// network, a sector wedge, which leaves the canvas's corners outside the outer ring). Measured
    /// on an iPad Pro 13-inch (M5) simulator, iOS 27.0, on `v2` @ `284f52c8`: a drag across empty
    /// canvas moved neither the document graph nor the volume graph, and the same drag started on a
    /// node panned both. On the Mac `tools/hover-region-probe` measured the same construction
    /// unanswered (#1471), and the volume graph's Mac-only `emptyCanvas` was #1471's fix there.
    static let emptyCanvasClaims: [EmptyCanvasClaim] = [
        EmptyCanvasClaim(
            name: "the document graph",
            file: "CrossReference/CrossReferenceGraphView.swift",
            declaration: "private func graphContentArea(room: CGSize) -> some View {",
            pattern: #"\.offset\(vm\.panOffset\)\s*\.background\s*\{\s*GraphEmptyCanvas\(\)\s*\}\s*\.gesture\(magnificationGesture\)"#),
        EmptyCanvasClaim(
            name: "the co-mention graph",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphRegion: some View {",
            pattern: #"\.offset\(vm\.panOffset\)\s*\.background\s*\{\s*GraphEmptyCanvas\(\)\s*\}\s*\.gesture\(magnificationGesture\)"#),
        EmptyCanvasClaim(
            name: "the volume graph",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphContent: some View {",
            pattern: #"\.offset\(vm\.panOffset\)\s*\.background\s*\{\s*emptyCanvas\s*\}\s*\.gesture\(magnificationGesture\)"#),
        EmptyCanvasClaim(
            name: "the archival network",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func graphRegion(_ graph: ArchivalNetworkGraph) -> some View {",
            pattern: #"\.offset\(panOffset\)\s*\.background\s*\{\s*GraphEmptyCanvas\(\)\s*\}\s*\.gesture\(MagnificationGesture\(\)"#),
    ]

    /// Each graph that pans lays a hit-testable empty canvas behind its graph, after the pan offset
    /// — so it covers the canvas however far the graph is panned — and before its gestures, on both
    /// platforms (#1517). It reads source, so it fails the same way on any destination; that a drag
    /// on empty canvas pans is the by-eye check, on the Mac and an iPad.
    ///
    /// Version history:
    ///   1.0 — 2026-10-01: #1517
    @Test("CodingStandardsAudit: each graph that pans takes a drag on its empty canvas (#1517)",
          arguments: emptyCanvasClaims)
    func graphsTakeGesturesOnEmptyCanvas(_ claim: EmptyCanvasClaim) throws {
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(claim.file),
                                encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody(claim.declaration, in: source), """
            \(claim.file) must declare `\(claim.declaration)` exactly once; if a refactor renamed it, \
            update this claim in `CodingStandardsAuditTests.emptyCanvasClaims` (#1517).
            """)
        #expect(body.count > 300, "\(claim.file): read only \(body.count) characters of `\(claim.declaration)`")
        let regex = try NSRegularExpression(pattern: claim.pattern)
        let matches = regex.numberOfMatches(in: body, range: NSRange(body.startIndex..., in: body))
        #expect(matches == 1, """
            \(claim.file), `\(claim.declaration)`: the graph does not lay its empty canvas behind it \
            between the pan offset and the first gesture, on both platforms, so a drag, pinch or \
            double-tap on empty canvas starts nothing (#1517).
            """)
    }

    /// The empty canvas the graphs share takes hits and does nothing with them, so a click or tap on
    /// it clears nothing — the owner's decision D8 for the document graph, kept for every graph that
    /// shares it (the volume graph's Mac canvas adds its own clearing click, #1471).
    ///
    /// Version history:
    ///   1.0 — 2026-10-01: #1517
    @Test("CodingStandardsAudit: the shared empty canvas takes hits and acts on none (#1517)")
    func theSharedEmptyCanvasTakesHitsAndActsOnNone() throws {
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(
            "CrossReference/CrossReferenceGraphView.swift"), encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody("struct GraphEmptyCanvas: View {", in: source),
                                "CrossReferenceGraphView.swift must declare `struct GraphEmptyCanvas: View {` once")
        let regex = try NSRegularExpression(pattern: #"Color\.clear\s*\.contentShape\(Rectangle\(\)\)\s*\.accessibilityHidden\(true\)"#)
        #expect(regex.numberOfMatches(in: body, range: NSRange(body.startIndex..., in: body)) == 1,
                "GraphEmptyCanvas is not Color.clear.contentShape(Rectangle()).accessibilityHidden(true)")
        for forbidden in ["allowsHitTesting", "onTapGesture", "gesture", "Button"] {
            #expect(body.ranges(of: forbidden).isEmpty,
                    "GraphEmptyCanvas carries `\(forbidden)`: it must take hits and act on none (D8)")
        }
    }

    // MARK: - The graph's viewport (R6a, F5)

    /// Each graph that zooms keeps its canvas inside its frame: the `GeometryReader` holding the
    /// scaled canvas ends in `graphViewportClip()`, which clips its drawing and its taps (R6a, F5).
    ///
    /// In R6's pass Person Analytics' co-mention network, zoomed in, drew over its window's own header
    /// and past the window's edges, on the iPad and on the iPhone (PD7, PH11): the four graphs scale
    /// and offset a canvas, and none clipped it. It reads source, so it fails the same way on any
    /// destination; that a zoomed graph stays inside its frame is the by-eye check.
    ///
    /// Version history:
    ///   1.0 — R6a (F5): initial implementation
    @Test("CodingStandardsAudit: each graph that zooms keeps its canvas inside its frame (R6a, F5)",
          arguments: emptyCanvasClaims)
    func graphsClipTheirZoomedCanvas(_ claim: EmptyCanvasClaim) throws {
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(claim.file),
                                encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody(claim.declaration, in: source), """
            \(claim.file) must declare `\(claim.declaration)` exactly once; if a refactor renamed it, \
            update this claim in `CodingStandardsAuditTests.emptyCanvasClaims`.
            """)
        let regex = try NSRegularExpression(pattern: #"\}\s*\.graphViewportClip\(\)"#)
        #expect(regex.numberOfMatches(in: body, range: NSRange(body.startIndex..., in: body)) == 1, """
            \(claim.file), `\(claim.declaration)`: the GeometryReader holding the zoomed canvas is not \
            followed by `.graphViewportClip()`, so the graph zoomed in draws over its window's header and \
            past its edges, and a node scaled there takes the taps meant for the controls (R6a, F5).
            """)
    }

    /// No view in the app zooms and pans a canvas without clipping it (R6a, F5): a file holding a
    /// `.scaleEffect(…)` followed by `.offset(…)` clips at least as many viewports, so a fifth graph
    /// cannot ship the overflow the four had. And the clip is the drawing's and the taps' both.
    ///
    /// Version history:
    ///   1.0 — R6a (F5): initial implementation
    @Test("CodingStandardsAudit: every canvas that zooms and pans is clipped to its frame (R6a, F5)")
    func everyZoomedCanvasIsClipped() throws {
        let zoomAndPan = try NSRegularExpression(pattern: #"\.scaleEffect\([^\n]*\)\s*\.offset\("#)
        let clip = try NSRegularExpression(pattern: #"\.graphViewportClip\(\)"#)
        var zooming = 0
        for file in AppSourceTree.swiftFiles(in: Self.projectRoot) {
            let code = String(decoding: Self.maskedCode(try String(contentsOf: file, encoding: .utf8)),
                              as: UTF8.self)
            let whole = NSRange(code.startIndex..., in: code)
            let canvases = zoomAndPan.numberOfMatches(in: code, range: whole)
            guard canvases > 0 else { continue }
            zooming += canvases
            let clips = clip.numberOfMatches(in: code, range: whole)
            #expect(clips >= canvases, """
                \(file.lastPathComponent): \(canvases) canvas(es) zoom and pan, and \(clips) viewport(s) are \
                clipped with `.graphViewportClip()` (R6a, F5).
                """)
        }
        #expect(zooming >= 4, "Read \(zooming) canvases that zoom and pan; the four network graphs do")

        let shared = try String(contentsOf: Self.sourceRoot.appendingPathComponent(
            "CrossReference/CrossReferenceGraphView.swift"), encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody("func graphViewportClip() -> some View {", in: shared),
                                "CrossReferenceGraphView.swift must declare `graphViewportClip()` once")
        #expect(body.contains("clipped()") && body.contains("contentShape(Rectangle())"),
                "graphViewportClip() must clip the drawing (`clipped()`) and the taps (`contentShape(Rectangle())`)")
    }

    // MARK: - Destructive swipe buttons (R6a, F10)

    /// Every swipe button that carries `role: .destructive`, by repository path, with what each does. The role animates
    /// its row out as if deleted, and a dialog the row itself carries goes with it: on the Collections list the swipe's
    /// question closed as it opened (R6a, F10), as a collection's entries had (L19, `CollectionRowDeleteTests`). So a
    /// swipe whose row raises its own question is red by `.tint(.red)` with no role. The role stays where the button
    /// deletes at once, and where the question hangs on the list: the Archives Visits list and the priority tiers hang
    /// theirs that way, as Volume Scopes did until L174, whose question and row both stayed (`VolumeScopeSwipeDeleteTests`).
    /// Settings' lists share one swipe without the role, `swipesToDelete(_:)`, whose rows carry their questions (L174).
    static let destructiveSwipeButtons: [String: Int] = [
        "FRUSExplorer/Browser/ResumeReadingRow.swift": 1,         // Dismiss, at once
        "FRUSExplorer/Browser/WhatsNewRow.swift": 1,              // Dismiss, at once (L133)
        "FRUSExplorer/History/HistoryView.swift": 3,              // a visit, a search, an export, at once
        "FRUSExplorer/ProjectContext/ProjectHomeView.swift": 1,   // a collection out of the project, at once
        "FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift": 1 // a document, at once
    ]

    /// Every `.swipeActions` button with `role: .destructive` is one of `destructiveSwipeButtons`, so a new one is read
    /// for where its question hangs before it ships (R6a, F10). It reads source, so it fails the same way on any
    /// destination; that a question raised by a swipe stays up is `CollectionListSwipeDeleteTests`' to show.
    /// `.onDelete`, whose swipe button is destructive too, is out of its reach.
    ///
    /// Version history:
    ///   1.0 — R6a (F10): initial implementation
    ///   1.1 — L174: reads `swipeActions` with no dot before it too, as a `View` extension calls it
    ///   1.2 — L175: an Archives Visit's plans and tiers ask from their rows, by the same extension
    @Test("CodingStandardsAudit: each destructive swipe button deletes at once or asks from its list, not its row (R6a, F10)")
    func everyDestructiveSwipeButtonIsListed() throws {
        let swipe = Array("swipeActions".utf8)
        let role = try NSRegularExpression(pattern: #"role:\s*\.destructive"#)
        var found: [String: Int] = [:]
        var blocks = 0
        for file in AppSourceTree.swiftFiles(in: Self.projectRoot) {
            let code = Self.maskedCode(try String(contentsOf: file, encoding: .utf8))
            let path = String(file.standardizedFileURL.path.dropFirst(Self.projectRoot.standardizedFileURL.path.count + 1))
            var from = 0
            while let at = Self.firstIndex(of: swipe, in: code, from: from) {
                var next = Self.skipSpace(code, from: at + swipe.count)
                if next < code.count, code[next] == UInt8(ascii: "(") {
                    next = Self.skipSpace(code, from: Self.balancedEnd(code, from: next, open: "(", close: ")"))
                }
                guard next < code.count, code[next] == UInt8(ascii: "{") else { from = at + swipe.count; continue }
                let end = Self.balancedEnd(code, from: next, open: "{", close: "}")
                let block = String(decoding: code[next..<end], as: UTF8.self)
                blocks += 1
                let destructive = role.numberOfMatches(in: block, range: NSRange(block.startIndex..., in: block))
                if destructive > 0 { found[path, default: 0] += destructive }
                from = end
            }
        }
        #expect(blocks >= 16, "Read \(blocks) `.swipeActions` blocks; the app had 16 when an Archives Visit's lists came to share Settings' one")
        #expect(found == Self.destructiveSwipeButtons, """
            The swipe buttons with `role: .destructive` are \(found.sorted { $0.key < $1.key }), not \
            `destructiveSwipeButtons`. A swipe button whose row carries the question it raises must be red by \
            `.tint(.red)` with no role: the role animates the row out as if deleted and takes the row's question with \
            it (R6a, F10). One that deletes at once, or asks from a dialog on its list, may keep the role: add it to \
            the table with what it does.
            """)
    }

    // MARK: - Label Wiring

    /// One place a graph canvas draws its labels through #1384's placement: a declaration, a pattern
    /// over its masked body, and how many times the pattern must match there.
    struct LabelWiringClaim: CustomTestStringConvertible, Sendable {
        /// What the claim pins, shown as the test case's name.
        let name: String
        /// The view's file, relative to `FRUSExplorer/`.
        let file: String
        /// The declaration's header through its opening brace, which must occur once in the file.
        let declaration: String
        /// A regular expression over the declaration's masked body.
        let pattern: String
        /// How many times `pattern` must match: 1 for a call the canvas must make, 0 for a shape it
        /// must no longer have.
        let expected: Int
        /// The edit that must fail the claim — the reason it exists.
        let mutant: String
        /// The fewest characters the masked body may have, so a zero-match claim cannot pass on a
        /// body that has lost its drawing: 1,000 for a whole canvas, less for a short helper.
        var minimumBody: Int = 1_000
        /// The case name Swift Testing shows.
        var testDescription: String { name }
    }

    /// The only `context.draw(` calls a co-mention or volume canvas may make: its focus or central
    /// node's icon, and a placed label at its placed rect, or a line of one in it (row L176). Any other — a `Text`, a `labelText(…)`,
    /// a resolved label or a `context.resolve(…)` drawn under a node beside the placement loop —
    /// matches, so the claim that expects none of them fails (#1384 review: the first version of
    /// these claims matched only the `context.draw(Text(` spelling #1384 replaced).
    static let anyOtherDraw = #"context\.draw\((?!Image\(systemName:|text,\s*at:\s*CGPoint\(x:\s*rect\.midX,\s*y:\s*rect\.midY\)|line,\s*at:\s*CGPoint\(x:\s*rect\.midX,\s*y:\s*top\))"#

    /// The canvases' side of #1384, which the placement fixtures cannot see. `GraphNodeLabelTests`
    /// and the graphs' label suites drive `GraphNodeLabels.place(_:)` and the request builders, and
    /// nothing there fails if a canvas goes back to drawing every label under its node, measures a
    /// different text from the one it draws, draws a disc at a radius of its own that the
    /// placement does not keep clear of, or draws a plate behind any label but the centre's. Each
    /// claim reads the canvas's own code over the masked copy the hover claims use, and pins the
    /// spelling on purpose.
    static let labelWiringClaims: [LabelWiringClaim] = [
        LabelWiringClaim(
            name: "the co-mention canvas draws the labels the placement keeps, where it put them",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+requests\s*=\s*vm\.labelRequests\(sizes:\s*sizes\)\s*let\s+placed\s*=\s*GraphNodeLabels\.place\(requests,\s*settling:\s*settling\)\s*if\s+let\s+plate\s*=\s*GraphNodeLabels\.plate\(for:\s*requests,\s*placed:\s*placed\)\s*\{\s*GraphNodeLabels\.drawPlate\(&context,\s*in:\s*plate\)\s*\}\s*for\s*\(id,\s*rect\)\s*in\s*placed\s*\{\s*if\s+let\s+text\s*=\s*resolved\[id\]\s*\{\s*context\.draw\(text,\s*at:\s*CGPoint\(x:\s*rect\.midX,\s*y:\s*rect\.midY\),\s*anchor:\s*\.center\)\s*\}\s*\}"#,
            expected: 1,
            mutant: "the canvas draws every label again, draws a placed label somewhere other than its rect, draws the centre's label without its plate, or places the partner labels while the layout animates (#1434)"),
        LabelWiringClaim(
            name: "the co-mention canvas reads whether the layout is settling in body, where Observation sees it (#1434)",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"^\{\s*let\s+settling\s*=\s*vm\.isLayoutSettling\s*return\s+Canvas\s*\{"#,
            expected: 1,
            mutant: "the flag read only inside the Canvas closure, which runs at render time where Observation registers nothing, so a flag that changed alone would not redraw the labels"),
        LabelWiringClaim(
            name: "the co-mention canvas measures the text it draws",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"for\s+id\s+in\s+vm\.labelPriority\s*\{\s*let\s+text\s*=\s*context\.resolve\(labelText\(for:\s*id,\s*isFocus:\s*id\s*==\s*focusId\)\)\s*resolved\[id\]\s*=\s*text\s*sizes\[id\]\s*=\s*text\.measure\(in:"#,
            expected: 1,
            mutant: "a label's size estimated, or measured from a text other than the one drawn"),
        LabelWiringClaim(
            name: "the co-mention canvas draws one plate, the centre's",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"GraphNodeLabels\.drawPlate\("#,
            expected: 1,
            mutant: "a plate drawn behind every label, or behind a partner's"),
        LabelWiringClaim(
            name: "the co-mention canvas fills only its discs",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"context\.fill\("#,
            expected: 2,
            mutant: "a plate of the canvas's own filled behind a label, where `GraphNodeLabels.drawPlate(_:in:)` draws the centre's alone"),
        LabelWiringClaim(
            name: "no co-mention label is drawn outside the placement",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: anyOtherDraw,
            expected: 0,
            mutant: "the per-node `context.draw(Text(shortLabel(…)))` #1384 replaced, or a per-node draw of `labelText(…)`, of `resolved[id]` or of `context.resolve(…)` beside the placement loop"),
        LabelWiringClaim(
            name: "the co-mention canvas draws a partner's disc at the radius the placement keeps clear of",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+r\s*=\s*vm\.nodeRadius\(for:\s*node\.rollupId\)"#,
            expected: 1,
            mutant: "the canvas computes a partner's radius itself, as it did before #1384"),
        LabelWiringClaim(
            name: "the co-mention canvas draws the focus's disc at the radius the placement keeps clear of",
            file: "Analytics/PersonCoMentionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+cr\s*=\s*vm\.nodeRadius\(for:\s*focusId\)"#,
            expected: 1,
            mutant: "the canvas draws the focus at a literal radius, as it did before #1384"),
        LabelWiringClaim(
            name: "the volume canvas draws the labels the placement keeps, where it put them",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+requests\s*=\s*vm\.labelRequests\(sizes:\s*sizes\)\s*let\s+placed\s*=\s*GraphNodeLabels\.place\(requests,\s*settling:\s*settling,\s*within:\s*CGRect\(origin:\s*\.zero,\s*size:\s*size\)\)\s*if\s+let\s+plate\s*=\s*GraphNodeLabels\.plate\(for:\s*requests,\s*placed:\s*placed\)\s*\{\s*GraphNodeLabels\.drawPlate\(&context,\s*in:\s*plate\)\s*\}\s*for\s*\(id,\s*rect\)\s*in\s*placed\s*\{\s*var\s+top\s*=\s*rect\.minY\s*for\s*\(line,\s*lineSize\)\s*in\s*resolved\[id\]\s*\?\?\s*\[\]\s*\{\s*context\.draw\(line,\s*at:\s*CGPoint\(x:\s*rect\.midX,\s*y:\s*top\),\s*anchor:\s*\.top\)\s*top\s*\+=\s*lineSize\.height\s*\}\s*\}"#,
            expected: 1,
            mutant: "the canvas draws every label again, draws a placed label somewhere other than its rect, draws the centre's label without its plate, draws a name's second line over its first, places a label past the canvas's side (row L176), or places the partner labels while the layout animates (#1434)"),
        LabelWiringClaim(
            name: "the volume canvas reads whether the layout is settling in body, where Observation sees it (#1434)",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"^\{\s*let\s+settling\s*=\s*vm\.isLayoutSettling\s*return\s+Canvas\s*\{"#,
            expected: 1,
            mutant: "the flag read only inside the Canvas closure, which runs at render time where Observation registers nothing, so a flag that changed alone would not redraw the labels"),
        LabelWiringClaim(
            name: "the volume canvas measures the text it draws",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"for\s+id\s+in\s+vm\.labelPriority\s*\{\s*let\s+lines\s*=\s*vm\.labelLines\(for:\s*id\)\.map\s*\{\s*let\s+line\s*=\s*context\.resolve\(labelText\(\$0,\s*isCentral:\s*id\s*==\s*centralId\)\)\s*return\s*\(line:\s*line,\s*size:\s*line\.measure\(in:\s*unbounded\)\)\s*\}\s*resolved\[id\]\s*=\s*lines\s*sizes\[id\]\s*=\s*CGSize\(width:\s*lines\.map\(\\\.size\.width\)\.max\(\)\s*\?\?\s*0,\s*height:\s*lines\.map\(\\\.size\.height\)\.reduce\(0,\s*\+\)\)"#,
            expected: 1,
            mutant: "a label's size estimated, or measured from a text other than the one drawn"),
        LabelWiringClaim(
            name: "the volume canvas draws one plate, the centre's",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"GraphNodeLabels\.drawPlate\("#,
            expected: 1,
            mutant: "a plate drawn behind every label, or behind a partner's"),
        // Four since row L190: a partner's disc whole, the two halves of one that cites the central volume and is cited by it,
        // and the central disc.
        LabelWiringClaim(
            name: "the volume canvas fills only its discs",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"context\.fill\("#,
            expected: 4,
            mutant: "a plate of the canvas's own filled behind a label, where `GraphNodeLabels.drawPlate(_:in:)` draws the centre's alone"),
        LabelWiringClaim(
            name: "no volume label is drawn outside the placement",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: anyOtherDraw,
            expected: 0,
            mutant: "the per-node `context.draw(Text(String(id.prefix(10))))` #1384 replaced, or a per-node draw of `labelText(…)`, of `resolved[id]` or of `context.resolve(…)` beside the placement loop"),
        LabelWiringClaim(
            name: "the volume canvas draws a partner's disc at the radius the placement keeps clear of",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+r\s*=\s*vm\.nodeRadius\(for:\s*id\)"#,
            expected: 1,
            mutant: "the canvas computes a partner's radius itself, as it did before #1384"),
        LabelWiringClaim(
            name: "the volume canvas draws the central disc at the radius the placement keeps clear of",
            file: "CrossReference/VolumeConnectionGraphView.swift",
            declaration: "private var graphCanvas: some View {",
            pattern: #"let\s+cr\s*=\s*vm\.nodeRadius\(for:\s*centralId\)"#,
            expected: 1,
            mutant: "the canvas draws the central volume at a literal radius, as it did before #1384"),
        LabelWiringClaim(
            name: "no name of a document's graph stands on its timeline's axis",
            file: "CrossReference/CrossReferenceGraphView.swift",
            declaration: "private func drawLabels(_ snapshot: GraphRenderSnapshot, in context: inout GraphicsContext, size: CGSize) {",
            pattern: #"let\s+axis\s*=\s*snapshot\.isTimeline\s*\?\s*\[CGRect\(x:\s*0,\s*y:\s*snapshot\.axisY\s*-\s*5,\s*width:\s*size\.width,\s*height:\s*24\)\]\s*:\s*\[\]\s*let\s+placed\s*=\s*GraphNodeLabels\.place\(requests,\s*avoiding:\s*axis,\s*settling:\s*snapshot\.isSettling,"#,
            expected: 1,
            mutant: "a group's name drawn over the years under it, as at an iPhone's largest text size (row L190)",
            minimumBody: 600),
        LabelWiringClaim(
            name: "the archival canvas draws its labels last, after the nodes and the focus",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func canvas(_ graph: ArchivalNetworkGraph,\n                        layout: ArchivalNetworkLayout) -> some View {",
            pattern: #"drawNodes\(&context,\s*graph:\s*graph,\s*layout:\s*layout\)\s*drawFocus\(&context,\s*graph:\s*graph,\s*layout:\s*layout\)\s*drawLabels\(&context,\s*graph:\s*graph,\s*layout:\s*layout\)\s*\}"#,
            expected: 1,
            mutant: "the labels not drawn, or drawn before the nodes, which then paint over them",
            minimumBody: 300),
        LabelWiringClaim(
            name: "the archival canvas draws the labels the placement keeps, where it put them",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawLabels(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                            layout: ArchivalNetworkLayout) {",
            pattern: #"let\s+requests\s*=\s*ArchivalNetworkBuilder\.labelRequests\(graph,\s*layout:\s*layout,\s*selectedNodeId:\s*selectedNodeId,\s*sizes:\s*sizes\)\s*let\s+placed\s*=\s*GraphNodeLabels\.place\(requests,\s*avoiding:\s*ArchivalNetworkBuilder\.labelObstacles\(layout\)\)\s*if\s+let\s+plate\s*=\s*GraphNodeLabels\.plate\(for:\s*requests,\s*placed:\s*placed\)\s*\{\s*GraphNodeLabels\.drawPlate\(&context,\s*in:\s*plate\)\s*\}\s*for\s*\(id,\s*rect\)\s*in\s*placed\s*\{\s*if\s+let\s+text\s*=\s*resolved\[id\]\s*\{\s*context\.draw\(text,\s*at:\s*CGPoint\(x:\s*rect\.midX,\s*y:\s*rect\.midY\),\s*anchor:\s*\.center\)\s*\}\s*\}"#,
            expected: 1,
            mutant: "the canvas draws every label again, draws a placed label somewhere other than its rect, draws the focus's label without its plate, or places the labels without the captions and the class box's border as obstacles (#1438)",
            minimumBody: 600),
        LabelWiringClaim(
            name: "the archival canvas measures the text it draws",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawLabels(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                            layout: ArchivalNetworkLayout) {",
            pattern: #"let\s+drawn\s*=\s*ArchivalNetworkBuilder\.drawnLabels\(in:\s*graph\)\s*for\s+id\s+in\s+ArchivalNetworkBuilder\.labelPriority\(graph,\s*selectedNodeId:\s*selectedNodeId\)\s*\{\s*let\s+text\s*=\s*context\.resolve\(labelText\(drawn\[id\]\s*\?\?\s*"",\s*isFocus:\s*id\s*==\s*graph\.focus\.id\)\)\s*resolved\[id\]\s*=\s*text\s*sizes\[id\]\s*=\s*text\.measure\(in:"#,
            expected: 1,
            mutant: "a label's size estimated, or measured from a text other than the one drawn, or a node's label drawn without the graph's other labels to tell it from (#1437)",
            minimumBody: 600),
        LabelWiringClaim(
            name: "the archival label pass draws one plate, the focus's",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawLabels(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                            layout: ArchivalNetworkLayout) {",
            pattern: #"GraphNodeLabels\.drawPlate\("#,
            expected: 1,
            mutant: "a plate drawn behind every label, or behind a node's",
            minimumBody: 600),
        LabelWiringClaim(
            name: "the archival label pass fills nothing of its own",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawLabels(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                            layout: ArchivalNetworkLayout) {",
            pattern: #"context\.fill\("#,
            expected: 0,
            mutant: "a plate of the pass's own filled behind a label, where `GraphNodeLabels.drawPlate(_:in:)` draws the focus's alone",
            minimumBody: 600),
        LabelWiringClaim(
            name: "the archival label pass draws nothing but placed labels",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawLabels(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                            layout: ArchivalNetworkLayout) {",
            pattern: #"context\.draw\((?!text,\s*at:\s*CGPoint\(x:\s*rect\.midX,\s*y:\s*rect\.midY\))"#,
            expected: 0,
            mutant: "a label drawn under its node beside the placement loop",
            minimumBody: 600),
        LabelWiringClaim(
            name: "no archival label is drawn under a node",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawNodes(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                           layout: ArchivalNetworkLayout) {",
            pattern: #"context\.draw\("#,
            expected: 0,
            mutant: "the per-node `context.draw(Text(shortLabel(node.label)))` #1384 replaced, or any label drawn with its node",
            minimumBody: 600),
        LabelWiringClaim(
            name: "the archival canvas draws a node at the radius the placement keeps clear of",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawNodes(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                           layout: ArchivalNetworkLayout) {",
            pattern: #"let\s+radius\s*=\s*ArchivalNetworkBuilder\.drawnRadius\(for:\s*node,\s*isSelected:\s*isSelected\)"#,
            expected: 1,
            mutant: "the canvas computes a node's radius itself, as it did before #1384",
            minimumBody: 600),
        LabelWiringClaim(
            name: "no archival focus label is drawn beside the focus's disc",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawFocus(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                           layout: ArchivalNetworkLayout) {",
            pattern: #"context\.draw\((?!Image\(systemName:)"#,
            expected: 0,
            mutant: "the focus's `context.draw(Text(shortLabel(graph.focus.name)))` #1384 replaced",
            minimumBody: 300),
        LabelWiringClaim(
            name: "the archival canvas draws the focus at the radius the placement keeps clear of",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawFocus(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                           layout: ArchivalNetworkLayout) {",
            pattern: #"let\s+radius\s*=\s*ArchivalNetworkBuilder\.focusRadius\b"#,
            expected: 1,
            mutant: "the canvas draws the focus at a literal radius, as it did before #1384",
            minimumBody: 300),
        // The captions' side of #1470 and #1438. `ArchivalNetworkCaptionTests` sweeps the layout's
        // reserved rects and the labels kept off them, and nothing there fails if the canvas draws
        // a caption somewhere else, in a font other than the one `measuredCaptionSize(_:)` measures,
        // or leaves it out of its wedge's tap target.
        LabelWiringClaim(
            name: "the archival canvas draws each custodian's caption in its reserved rect, in the measured font",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawSectorLabel(_ context: inout GraphicsContext,\n                                 category: ArchivalRepositoryCategory,\n                                 layout: ArchivalNetworkLayout) {",
            pattern: #"guard\s+let\s+caption\s*=\s*layout\.captions\[category\]\s+else\s*\{\s*return\s*\}\s*let\s+text\s*=\s*Text\(verbatim:\s*caption\.text\)\s*\.font\(ArchivalNetworkBuilder\.captionFont\)\s*\.foregroundStyle\([^\n]*\)\s*context\.draw\(context\.resolve\(text\),\s*at:\s*CGPoint\(x:\s*caption\.rect\.midX,\s*y:\s*caption\.rect\.midY\),\s*anchor:\s*\.center\)"#,
            expected: 1,
            mutant: "the caption drawn where #1470 found it, 45° into its wedge at 0.93 × the outer radius, or in a font of the canvas's own (`.system(size: 10, …)`), so the labels keep clear of a rect nothing is drawn in",
            minimumBody: 250),
        LabelWiringClaim(
            name: "the archival custodian caption pass draws nothing but the reserved caption",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawSectorLabel(_ context: inout GraphicsContext,\n                                 category: ArchivalRepositoryCategory,\n                                 layout: ArchivalNetworkLayout) {",
            pattern: #"context\.draw\((?!context\.resolve\(text\),\s*at:\s*CGPoint\(x:\s*caption\.rect\.midX,\s*y:\s*caption\.rect\.midY\))"#,
            expected: 0,
            mutant: "a second caption drawn beside the reserved one, at the old point",
            minimumBody: 250),
        LabelWiringClaim(
            name: "the archival canvas draws the class box's caption in its reserved rect, in the measured font",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawHull(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                          layout: ArchivalNetworkLayout) {",
            pattern: #"guard\s+let\s+caption\s*=\s*layout\.hullCaption\s+else\s*\{\s*return\s*\}\s*context\.draw\(\s*Text\(verbatim:\s*caption\.text\)\s*\.font\(ArchivalNetworkBuilder\.captionFont\)\s*\.foregroundStyle\([^\n]*\),\s*at:\s*CGPoint\(x:\s*caption\.rect\.midX,\s*y:\s*caption\.rect\.midY\),\s*anchor:\s*\.center\)"#,
            expected: 1,
            mutant: "the box's caption drawn 8 pt above the box's centre as before #1438, or in a font of the canvas's own",
            minimumBody: 400),
        LabelWiringClaim(
            name: "the archival class box draws one caption",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func drawHull(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,\n                          layout: ArchivalNetworkLayout) {",
            pattern: #"context\.draw\("#,
            expected: 1,
            mutant: "a second caption drawn by the box, outside its reserved rect",
            minimumBody: 400),
        LabelWiringClaim(
            name: "a tap on a custodian's caption selects its wedge",
            file: "Analytics/ArchivalNetworkView.swift",
            declaration: "private func sectorZones(_ layout: ArchivalNetworkLayout, size: CGSize) -> some View {",
            pattern: #"\.contentShape\(Path\s*\{\s*path\s+in[^}]*if\s+let\s+caption\s*=\s*layout\.captions\[category\]\s*\{\s*path\.addRect\(caption\.rect\)\s*\}\s*\}\)"#,
            expected: 1,
            mutant: "the caption left out of the wedge's hit shape, so a tap on the name the manual says selects the wedge does nothing",
            minimumBody: 600),
    ]

    /// Each graph canvas draws its labels through the placement, as its claim states (#1384).
    ///
    /// Version history:
    ///   1.0 — 2026-09-24: #1384
    ///   1.1 — 2026-09-24: #1384 review — the archival network's canvas, a zero claim that forbids
    ///          every other `context.draw(` rather than one spelling, and no plate
    ///   1.2 — 2026-09-24: #1384 review round 2 — the centre's plate, by the owner's decision: each
    ///          draw loop starts with it, each canvas draws exactly one, and none fills a plate of
    ///          its own
    ///   1.3 — 2026-10-01: #1434 — the co-mention and volume canvases place through
    ///          `place(_:settling:)` with the flag they read in body
    ///   1.4 — 2026-10-01: #1470/#1438 review round 1 — the archival canvas draws its captions in
    ///          the rects the layout reserves, in the font it measures, and taps them as its wedges
    ///   1.5 — row L190 — the volume canvas fills four times, since a disc that cites both ways has two halves; and a document's
    ///          graph keeps its names off its timeline's axis
    @Test("CodingStandardsAudit: the graph canvases draw only placed labels", arguments: labelWiringClaims)
    func graphCanvasesDrawOnlyPlacedLabels(_ claim: LabelWiringClaim) throws {
        let source = try String(contentsOf: Self.sourceRoot.appendingPathComponent(claim.file),
                                encoding: .utf8)
        let body = try #require(Self.maskedDeclarationBody(claim.declaration, in: source), """
            \(claim.file) must declare `\(claim.declaration)` exactly once. If a refactor renamed \
            or re-typed that declaration, update this claim's `declaration` in \
            `CodingStandardsAuditTests.labelWiringClaims` (#1384).
            """)
        // Not vacuous: a body this short has lost the canvas, not the defect.
        #expect(body.count > claim.minimumBody,
                "\(claim.file): read only \(body.count) characters of `\(claim.declaration)`")
        let regex = try NSRegularExpression(pattern: claim.pattern)
        let matches = regex.numberOfMatches(in: body, range: NSRange(body.startIndex..., in: body))
        #expect(matches == claim.expected, """
            \(claim.file), `\(claim.declaration)`: expected \(claim.expected) match(es), found \
            \(matches). The mutant this guards against: \(claim.mutant) (#1384). The pattern pins \
            the exact spelling on purpose: if a refactor reworded the code without changing what \
            it draws, update this claim's `pattern` in `CodingStandardsAuditTests.labelWiringClaims` \
            and check that the mutant above still fails it. If the canvas now does what the mutant \
            does, it has lost the placement: fix the view, not the claim.
            """)
    }

    /// The masked body of the declaration in `source` whose header is `declaration` (ending in
    /// `{`), from that brace through its balanced close — or `nil` unless the header occurs
    /// exactly once, so a claim can never read the wrong one of two.
    static func maskedDeclarationBody(_ declaration: String, in source: String) -> String? {
        let code = maskedCode(source)
        let header = Array(declaration.utf8)
        guard header.last == UInt8(ascii: "{"),
              let start = firstIndex(of: header, in: code, from: 0),
              firstIndex(of: header, in: code, from: start + 1) == nil else { return nil }
        let brace = start + header.count - 1
        return String(decoding: code[brace..<balancedEnd(code, from: brace, open: "{", close: "}")],
                      as: UTF8.self)
    }

    /// What `hoverSelectionWrites(in:)` found in one file.
    struct HoverScan {
        /// Hover closures read (`.onHover`, `.onContinuousHover` and `PointerTrackingArea`).
        var closures = 0
        /// The 1-based lines inside them that write a selection.
        var writeLines: [Int] = []
    }

    /// Reads every `.onHover` / `.onContinuousHover` / `PointerTrackingArea` argument in `source`
    /// and reports the lines inside one that assign a `selected…` identifier or call
    /// `toggleSelection(`.
    static func hoverSelectionWrites(in source: String) throws -> HoverScan {
        let code = maskedCode(source)
        let write = try NSRegularExpression(
            pattern: #"\bselected[A-Za-z0-9_]*\s*=(?!=)|\btoggleSelection\s*\("#)
        var scan = HoverScan()
        for closure in hoverClosureRanges(in: code) {
            scan.closures += 1
            let region = String(decoding: code[closure], as: UTF8.self)
            let lineBefore = code[..<closure.lowerBound].reduce(into: 1) { if $1 == 0x0A { $0 += 1 } }
            for match in write.matches(in: region, range: NSRange(region.startIndex..., in: region)) {
                guard let range = Range(match.range, in: region) else { continue }
                let line = lineBefore + region[..<range.lowerBound].filter { $0 == "\n" }.count
                scan.writeLines.append(line)
            }
        }
        scan.writeLines.sort()
        return scan
    }

    /// Where each `.onHover` / `.onContinuousHover` argument lies in `code`, a `maskedCode(_:)`
    /// copy: from just past the modifier's name through its balanced parentheses and then its
    /// balanced trailing closure. A name that only begins `.onHover` (`.onHoverChanged`) is another
    /// identifier, and is passed over because neither `(` nor `{` follows the matched prefix. A
    /// `PointerTrackingArea` call, Chronology's hover on the Mac since L148, is read the same way, and
    /// its declaration is passed over for the same reason: a `:` follows the name.
    static func hoverClosureRanges(in code: [UInt8]) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        for token in [Array(".onHover".utf8), Array(".onContinuousHover".utf8), Array("PointerTrackingArea".utf8)] {
            var i = 0
            while let start = firstIndex(of: token, in: code, from: i) {
                i = start + token.count
                var end = skipSpace(code, from: i)
                if end < code.count, code[end] == UInt8(ascii: "(") {
                    end = balancedEnd(code, from: end, open: "(", close: ")")
                    let next = skipSpace(code, from: end)
                    if next < code.count, code[next] == UInt8(ascii: "{") {
                        end = balancedEnd(code, from: next, open: "{", close: "}")
                    }
                } else if end < code.count, code[end] == UInt8(ascii: "{") {
                    end = balancedEnd(code, from: end, open: "{", close: "}")
                } else {
                    continue
                }
                ranges.append(i..<end)
                i = end
            }
        }
        return ranges
    }

    /// `source` as UTF-8 with the contents of every comment and string literal replaced by
    /// spaces (newlines kept, so offsets and line numbers still match the file). Handles `//` and
    /// nested `/* */` comments, `"…"` and `"""…"""` strings, `#`-delimited raw strings, and
    /// `\( … )` interpolations, whose code — and any string nested in it — is lexed in turn.
    ///
    /// The lexing is `LexedSource`'s, which the copy scans read for its string literals (#1374):
    /// one lexer for every scan in this suite, so the hover scan's fixtures pin both.
    static func maskedCode(_ source: String) -> [UInt8] {
        LexedSource(source).masked
    }

    /// The first index at or after `from` where `needle` occurs in `haystack`.
    private static func firstIndex(of needle: [UInt8], in haystack: [UInt8], from: Int) -> Int? {
        guard needle.count <= haystack.count else { return nil }
        var i = from
        search: while i + needle.count <= haystack.count {
            for k in 0..<needle.count where haystack[i + k] != needle[k] {
                i += 1
                continue search
            }
            return i
        }
        return nil
    }

    /// The first index at or after `from` that is not a space, tab or newline.
    private static func skipSpace(_ code: [UInt8], from: Int) -> Int {
        var i = from
        while i < code.count, [0x20, 0x09, 0x0A, 0x0D].contains(code[i]) { i += 1 }
        return i
    }

    /// One past the delimiter that closes the one at `from` (or the end of `code`).
    private static func balancedEnd(_ code: [UInt8], from: Int,
                                    open: Unicode.Scalar, close: Unicode.Scalar) -> Int {
        var depth = 0, i = from
        while i < code.count {
            if code[i] == UInt8(ascii: open) { depth += 1 }
            else if code[i] == UInt8(ascii: close) {
                depth -= 1
                if depth == 0 { return i + 1 }
            }
            i += 1
        }
        return code.count
    }
}

// MARK: - The Mac check copy's store switch (#1512)

/// `tools/mac-check-copy/` builds an isolated, ad-hoc-signed Mac copy of the app for by-eye checks.
/// With no iCloud entitlement CloudKit's setup traps at launch, so that copy must open the
/// local-only store — and the switch that makes it do so is compiled into the app's own source,
/// `ModelContainer+FRUS.swift`, behind `#if FRUS_MAC_CHECK`. The tool's `build.sh` defines the
/// condition on its xcodebuild command line. If a shipped configuration or a shipping script
/// ever defined it too, or the branch lost its `#if`, a release build would open a store that
/// never syncs, silently: the copy's `return` carries no error, so no "iCloud unavailable"
/// diagnostic would ever appear.
///
/// Version history:
///   1.0 — 2026-09-27: #1512 lane V, replacing the session script that patched the source at
///         extract time
///   1.1 — 2026-09-27: #1512 review round 1 — the scan also reads every script in `Scripts/`,
///         because `notarize.sh` passes its archive's build settings on xcodebuild's command line
///         exactly as `build.sh` does
extension CodingStandardsAuditTests {

    /// What ``macCheckStoreScan(source:)`` read in one Swift file.
    struct MacCheckStoreScan: Equatable {
        /// `return ( … )` statements read, each walked to its balanced close.
        var returnsRead = 0
        /// The 1-based lines of a ``macCheckLocalReturn`` compiled only under `#if FRUS_MAC_CHECK`.
        var guarded: [Int] = []
        /// The 1-based lines of a ``macCheckLocalReturn`` a build without `FRUS_MAC_CHECK` compiles.
        var unguarded: [Int] = []
        /// The 1-based lines of a directive naming `FRUS_MAC_CHECK` in any form other than exactly
        /// `#if FRUS_MAC_CHECK` — `#if FRUS_MAC_CHECK || DEBUG` would compile the branch in every
        /// Debug build, and `#if !FRUS_MAC_CHECK` everywhere else, so no other spelling is read as
        /// guarding anything.
        var looseConditions: [Int] = []
    }

    /// The Mac check branch's statement with its whitespace removed: the local-only store returned
    /// with NO error. The CloudKit fallback returns the same store WITH the error that caused it
    /// (`return (makeLocalContainer(), false, nsError, diagnostic)`), which is what surfaces the
    /// failure in Settings; a store returned without one turns sync off and says nothing.
    static let macCheckLocalReturn = "return(makeLocalContainer(),false,nil,nil)"

    /// Reads every `return ( … )` in `source` — comments and string literals blanked, each walked
    /// to its balanced close so a statement split across lines is read whole — and sorts each
    /// ``macCheckLocalReturn`` by whether only `#if FRUS_MAC_CHECK` compiles it; also lists every
    /// directive that names the condition in any other form.
    static func macCheckStoreScan(source: String) -> MacCheckStoreScan {
        let code = LexedSource(source).masked
        let branches = CompilationBranches(masked: code, platform: .macOS)
        var scan = MacCheckStoreScan()
        for (index, range) in branches.lineRanges.enumerated() where branches.lines[index].isDirective {
            let directive = String(decoding: code[range], as: UTF8.self)
                .split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if directive.contains("FRUS_MAC_CHECK"), directive != "#if FRUS_MAC_CHECK" {
                scan.looseConditions.append(index + 1)
            }
        }
        let keyword = Array("return".utf8)
        func isIdentifier(_ byte: UInt8) -> Bool {
            byte == UInt8(ascii: "_") || (byte >= 0x30 && byte <= 0x39)
                || (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x61 && byte <= 0x7A)
        }
        var i = 0
        while let start = firstIndex(of: keyword, in: code, from: i) {
            i = start + keyword.count
            guard start == 0 || !isIdentifier(code[start - 1]),
                  i < code.count, !isIdentifier(code[i]) else { continue }
            let open = skipSpace(code, from: i)
            guard open < code.count, code[open] == UInt8(ascii: "(") else { continue }
            let close = balancedEnd(code, from: open, open: "(", close: ")")
            scan.returnsRead += 1
            let statement = String(decoding: keyword + code[open..<close], as: UTF8.self)
                .filter { !$0.isWhitespace }
            guard statement == macCheckLocalReturn else { continue }
            let line = code[..<start].reduce(into: 1) { if $1 == 0x0A { $0 += 1 } }
            let guarded = branches.line(line)?.branches.contains {
                $0.keyword == "if" && $0.condition == "FRUS_MAC_CHECK"
            } ?? false
            if guarded { scan.guarded.append(line) } else { scan.unguarded.append(line) }
        }
        return scan
    }

    /// The 1-based lines of `text`, a build-settings file or a shipping script, that mention
    /// `FRUS_MAC_CHECK` at all. The shipped targets' build settings live in `project.yml`
    /// (xcodegen's source) and the project it generates, and the scripts in `Scripts/` build what
    /// ships; none has any reason to name the condition, so any mention is a definition or the
    /// start of one.
    static func macCheckConditionMentions(in text: String) -> [Int] {
        text.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
            .filter { $0.element.contains("FRUS_MAC_CHECK") }
            .map { $0.offset + 1 }
    }

    /// The Mac check copy's local store compiles only under `#if FRUS_MAC_CHECK`, no shipped build
    /// setting or shipping script defines that condition, and the tool's `build.sh` does.
    ///
    /// It fails on `v2` before #1512 (no guarded branch: the tool would build a copy that traps),
    /// on the branch without its `#if` or with a loosened condition, on the condition added to any
    /// configuration in `project.yml` or `project.pbxproj` or to any script in `Scripts/` — where
    /// `notarize.sh` builds the Direct Distribution DMG with settings on xcodebuild's command line,
    /// as `build.sh` does — and on either project file starting to take settings from an
    /// `.xcconfig` this scan does not read. Idiom-agnostic: it reads files, so it runs the same on
    /// any destination.
    @Test("CodingStandardsAudit: the Mac check copy's local store never ships (#1512)")
    func macCheckStoreSwitchNeverShips() throws {
        let containerURL = Self.sourceRoot.appendingPathComponent("Models/ModelContainer+FRUS.swift")
        let scan = Self.macCheckStoreScan(source: try String(contentsOf: containerURL, encoding: .utf8))
        // Not vacuous: the file returns a tuple from four places today (the test host, CloudKit,
        // the fallback, and the Mac check copy).
        #expect(scan.returnsRead >= 3, "Read only \(scan.returnsRead) `return (…)` statements: the scan is broken")
        #expect(scan.unguarded.isEmpty, """
            ModelContainer+FRUS.swift returns the local-only store with no error outside \
            `#if FRUS_MAC_CHECK` at line(s) \(scan.unguarded): a shipped build would turn iCloud sync \
            off without saying so. Put the branch back inside `#if FRUS_MAC_CHECK` (#1512).
            """)
        #expect(scan.guarded.count == 1, """
            ModelContainer+FRUS.swift must return `(makeLocalContainer(), false, nil, nil)` exactly \
            once inside `#if FRUS_MAC_CHECK`; found \(scan.guarded.count) at \(scan.guarded). Without \
            it, tools/mac-check-copy builds a copy that traps in CloudKit at launch (#1512).
            """)
        #expect(scan.looseConditions.isEmpty, """
            ModelContainer+FRUS.swift names FRUS_MAC_CHECK in a directive other than exactly \
            `#if FRUS_MAC_CHECK`, at line(s) \(scan.looseConditions) (#1512).
            """)

        // The shipped targets take their build settings from these two files alone: no
        // configuration names an .xcconfig. If one ever does, it is a third place the condition
        // could hide, and this scan must read it before it can pass again.
        var definitions: [String] = []
        for name in ["project.yml", "FRUSExplorer.xcodeproj/project.pbxproj"] {
            let text = try String(contentsOf: Self.projectRoot.appendingPathComponent(name), encoding: .utf8)
            #expect(text.contains("PRODUCT_BUNDLE_IDENTIFIER"), "\(name) read without its build settings")
            #expect(!text.contains(".xcconfig") && !text.contains("configFiles"), """
                \(name) now takes build settings from an .xcconfig. Add that file to this scan, so \
                FRUS_MAC_CHECK cannot be defined there unseen (#1512).
                """)
            definitions += Self.macCheckConditionMentions(in: text).map { "\(name):\($0)" }
        }
        // The shipping scripts can define it the way build.sh does, on xcodebuild's command line:
        // notarize.sh's `xcodebuild archive` already passes TEAM_ID and MARKETING_VERSION there.
        // tools/mac-check-copy/ lies outside Scripts/, so build.sh itself is not read here.
        let scriptsURL = Self.projectRoot.appendingPathComponent("Scripts")
        let scripts = try FileManager.default.contentsOfDirectory(atPath: scriptsURL.path)
            .filter { $0.hasSuffix(".sh") || $0.hasSuffix(".py") }.sorted()
        #expect(scripts.contains("notarize.sh"), "Scripts/ read without notarize.sh — read \(scripts)")
        for name in scripts {
            let text = try String(contentsOf: scriptsURL.appendingPathComponent(name), encoding: .utf8)
            definitions += Self.macCheckConditionMentions(in: text).map { "Scripts/\(name):\($0)" }
        }
        #expect(definitions.isEmpty, """
            A shipped build configuration or shipping script names FRUS_MAC_CHECK — \
            \(definitions.joined(separator: ", ")). That condition must come only from \
            tools/mac-check-copy/build.sh's command line: anything that ships and defines it ships \
            a build whose store never syncs (#1512).
            """)

        let buildScript = try String(
            contentsOf: Self.projectRoot.appendingPathComponent("tools/mac-check-copy/build.sh"), encoding: .utf8)
        #expect(buildScript.contains("SWIFT_ACTIVE_COMPILATION_CONDITIONS='$(inherited) FRUS_MAC_CHECK'"), """
            tools/mac-check-copy/build.sh no longer defines FRUS_MAC_CHECK, so the copy it builds \
            would try CloudKit without an entitlement and trap at launch (#1512).
            """)
    }

    /// One fixture for ``macCheckStoreScan(source:)``: a snippet and what the scan must find.
    struct MacCheckStoreFixture: CustomTestStringConvertible, Sendable {
        /// What the fixture proves, shown as the case's name.
        let name: String
        /// The Swift snippet.
        let source: String
        /// The lines of a guarded local return.
        let guarded: [Int]
        /// The lines of an unguarded one.
        let unguarded: [Int]
        /// The lines of a loose directive.
        let loose: [Int]
        /// The case's name in the test navigator.
        var testDescription: String { name }
    }

    /// One fixture per rule the scan applies: each way the branch can escape its guard, each thing
    /// that must not be mistaken for the branch, and the shape that passes.
    static let macCheckStoreFixtures: [MacCheckStoreFixture] = [
        .init(name: "v2 before #1512: no branch, so nothing is guarded",
              source: "func f() -> T {\n    return (makeLocalContainer(), false, nsError, diagnostic)\n}\n",
              guarded: [], unguarded: [], loose: []),
        .init(name: "the branch under exactly #if FRUS_MAC_CHECK is guarded",
              source: "func f() -> T {\n    #if FRUS_MAC_CHECK\n    return (makeLocalContainer(), false, nil, nil)\n    #endif\n    return (c, true, nil, nil)\n}\n",
              guarded: [3], unguarded: [], loose: []),
        .init(name: "the branch without its #if ships",
              source: "func f() -> T {\n    return (makeLocalContainer(), false, nil, nil)\n}\n",
              guarded: [], unguarded: [2], loose: []),
        .init(name: "the branch in the #else ships",
              source: "func f() -> T {\n    #if FRUS_MAC_CHECK\n    x()\n    #else\n    return (makeLocalContainer(), false, nil, nil)\n    #endif\n}\n",
              guarded: [], unguarded: [5], loose: []),
        .init(name: "a combined condition is loose and guards nothing",
              source: "func f() -> T {\n    #if FRUS_MAC_CHECK || DEBUG\n    return (makeLocalContainer(), false, nil, nil)\n    #endif\n}\n",
              guarded: [], unguarded: [3], loose: [2]),
        .init(name: "a negated condition is loose and guards nothing",
              source: "func f() -> T {\n    #if !FRUS_MAC_CHECK\n    return (makeLocalContainer(), false, nil, nil)\n    #endif\n}\n",
              guarded: [], unguarded: [3], loose: [2]),
        .init(name: "an #elseif FRUS_MAC_CHECK branch is loose and guards nothing",
              source: "func f() -> T {\n    #if os(iOS)\n    x()\n    #elseif FRUS_MAC_CHECK\n    return (makeLocalContainer(), false, nil, nil)\n    #endif\n}\n",
              guarded: [], unguarded: [5], loose: [4]),
        .init(name: "a return split across lines is read whole",
              source: "func f() -> T {\n    return (makeLocalContainer(),\n            false, nil, nil)\n}\n",
              guarded: [], unguarded: [2], loose: []),
        .init(name: "a comment or a string quoting the branch is not code",
              source: "// return (makeLocalContainer(), false, nil, nil)\nlet s = \"return (makeLocalContainer(), false, nil, nil)\"\n",
              guarded: [], unguarded: [], loose: []),
        .init(name: "the guard still holds nested in another #if",
              source: "#if os(macOS)\nfunc f() -> T {\n    #if FRUS_MAC_CHECK\n    return (makeLocalContainer(), false, nil, nil)\n    #endif\n}\n#endif\n",
              guarded: [4], unguarded: [], loose: []),
        .init(name: "an identifier ending in return is not a return",
              source: "func f() {\n    earlyreturn (makeLocalContainer(), false, nil, nil)\n}\n",
              guarded: [], unguarded: [], loose: []),
    ]

    /// Each rule of the scan, one fixture each.
    @Test("CodingStandardsAudit: the Mac check store scan's rules (#1512)", arguments: macCheckStoreFixtures)
    func macCheckStoreScanRules(_ fixture: MacCheckStoreFixture) {
        let scan = Self.macCheckStoreScan(source: fixture.source)
        #expect(scan.guarded == fixture.guarded, "guarded")
        #expect(scan.unguarded == fixture.unguarded, "unguarded")
        #expect(scan.looseConditions == fixture.loose, "loose")
    }

    /// A build-settings file mentioning the condition is caught wherever it says it; one that does
    /// not is clean.
    @Test("CodingStandardsAudit: a build setting defining FRUS_MAC_CHECK is found (#1512)")
    func macCheckConditionMentionsAreFound() {
        let yml = "settings:\n  configs:\n    Debug:\n      SWIFT_ACTIVE_COMPILATION_CONDITIONS: \"$(inherited) FRUS_MAC_CHECK\"\n"
        let pbx = "\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;\n\t\t\t\tOTHER_SWIFT_FLAGS = \"-D FRUS_MAC_CHECK\";\n"
        #expect(Self.macCheckConditionMentions(in: yml) == [4])
        #expect(Self.macCheckConditionMentions(in: pbx) == [2])
        #expect(Self.macCheckConditionMentions(in: "SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;\n").isEmpty)
    }
}
