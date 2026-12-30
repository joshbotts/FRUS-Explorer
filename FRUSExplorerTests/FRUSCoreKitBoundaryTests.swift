// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing

// MARK: - FRUSCoreKitBoundaryTests

/// FRUSCoreKit compiles with Foundation alone, on Apple platforms and on Linux, and names nothing
/// that lives only in the app.
///
/// ## Why a source scan
/// Both app targets compile `FRUSCoreKit/` into the app's own module, so the app's build cannot tell
/// a kit file that calls the app from one that does not: it builds either way. Only the package
/// fails — `swift build --target FRUSCoreKit`, which compiles the kit alone — and nothing runs that
/// on every change here. FRUS Explorer Light compiles the same files on Linux from a pinned commit,
/// so a kit file that imported SwiftUI or named `SearchViewModel` would break the web edition
/// unseen until its pin next moved. These scans read the source, so the app's own test run fails:
/// - every import but Foundation is a module the kit may use, inside the `#if canImport` that
///   selects it (``importRuleViolations(in:)``);
/// - no kit file reads `Bundle.main`, `UserDefaults` or the Keychain: the app reads them and passes the kit what
///   it read (the broken-refs index, the citation style);
/// - no kit file names a type, function, constant or variable the app declares at the top level of
///   a file under `FRUSExplorer/`, outside comments and string literals (``topLevelTypes(in:)``,
///   ``topLevelFunctionsAndGlobals(in:)``, ``appNames(in:among:except:)``);
/// - every line of code under `FRUSCoreKit/Linux/` is inside a `#if !canImport(…)`, so an Apple
///   platform compiles nothing from it;
/// - every suite under `FRUSExplorerTests/FRUSCoreKit/` opens with the header that imports the kit
///   in the package and the app in Xcode, imports the app's modules only in Xcode, and imports a
///   module the kit may use only behind the `canImport` that selects it;
/// - no suite there names, outside Xcode's branches (``linesByCompiler(_:)``), what the package
///   lacks: the app's top-level declarations, or those of the test target's other files, which
///   Xcode compiles beside the suites. Xcode builds and passes such a suite; `swift test` does not;
/// - `project.yml` compiles the kit in both app targets, and `Package.swift` declares it and its
///   suites as targets.
///
/// ## Only a name that can mean the app's declaration
/// The two name checks read a name only where it can refer to the app's top-level declaration
/// (``nameUses(in:among:except:where:)``). They skip a member after a `.`, an argument label or
/// parameter name (a name followed by `:` directly inside parentheses), and every name the scanned
/// code declares for itself, at any depth (``declaredNames(in:)``). So a change to the app alone
/// cannot fail them by adding a declaration whose name a kit file uses for something of its own: a
/// local `let log`, a member `.format`, a label `log:`, a parameter or a nested type.
///
/// What it cannot see: a member the app adds to a type it does not declare (an extension of a kit
/// type, or of a Foundation one such as `String`), an app type nested in another, and a declaration
/// whose keyword does not start its line. Nor, because it skips what cannot mean the app's: a use of
/// an app name the kit also declares anywhere (a local `let log` in one function hides a call to
/// the app's `log` in every other), a name followed by `:` inside parentheses that is not a label,
/// such as a ternary's middle operand, and a name the app's module qualifies
/// (`FRUSExplorer.AppState`). The package build catches all of those.
///
/// What it still reads as the app's: a name the kit takes from Foundation or the standard library —
/// a type such as `URL`, a function such as `max`, or an inherited member such as `rawValue` —
/// once the app declares the same name at the top level, since the two then meet in the one module
/// the app compiles. Rename the app's declaration.
///
/// Version history:
///   1.0 — FRUSCoreKit, part 1: initial implementation
///   1.1 — FRUSCoreKit, part 1, review: the name checks read only a name that can mean the app's
///         declaration, so a change to the app alone does not fail them by reusing a name the kit
///         uses for something of its own
///   1.2 — FRUSCoreKit, part 2: the kit and its suites may import OSLog, SQLite3 (CSQLite on Linux)
///         and FTS5Store, each behind the `canImport` that selects it, as the indexer does; the
///         bundle check also catches a `Bundle = .main` default; the walks' sanity sets name
///         `SearchViewModel`, `WindowTargetingTests` and `makeAnalyticsPipeline`, since the pipeline
///         and `makeTestPipeline` moved into the kit and its suites
///   1.3 — Session 2026-11-08 (FRUS Explorer Light, S21a): the app-name walk's sanity set names
///         `decodeFRUSSelectionEvent`, since `frusSubseries` moved into the kit with the live
///         listing's diff
///   1.4 — Session 2026-11-08 (FRUS Explorer Light, S21a): the kit may import TEIHeaderKit behind
///         `canImport(TEIHeaderKit)`, as `LocalVolumeCatalog` does since it moved into the kit
///   1.5 — Session 2026-11-11 (FRUS Explorer Light, S22c): the kit may import FoundationNetworking
///         behind `canImport(FoundationNetworking)`, where Linux's `URLSession` lives, for the NARA and
///         Zotero clients
///   1.6 — 2026-11-11 (FRUS Explorer Light, S24a): the suites' walk's sanity set names `measureCoverage`,
///         since `makeAnalyticsPipeline` moved into the kit's suites with `CorpusAnalyticsServiceTests`
///   1.7 — 2026-11-12 (FRUS Explorer Light, S24c): the kit may import CoreGraphics behind
///         `canImport(CoreGraphics)`, for the archival network's layout and the graphs' label rules
///   1.8 — 2026-11-22 (FRUS Explorer Light, #1911): the import rule takes a kit's allowances
///         (``importRuleViolations(in:permitted:anywhere:)``), FRUSCoreKit's being ``permittedImports``,
///         and the app-state rule is one function (``readsAppState(_:)``) that reads the Keychain too, as
///         `CLAUDE.md`'s rule 1 says; `SharedKitsBoundaryTests`, below, holds the other shared kits to the
///         same rules with them
///   1.9 — 2026-11-23 (FRUS Explorer Light, S26a): the kit may import SemanticVectorsKit behind
///         `canImport(SemanticVectorsKit)`, as Related Documents' semantic axis and Project Home's reach
///         do since they moved into the kit
///   1.10 — 2026-11-24 (FRUS Explorer Light, S29b): the kit may import WordCloudKit behind
///          `canImport(WordCloudKit)`, as the word cloud's count, the keyness ranking, Collocates and the
///          shared-word chips do since they moved into the kit
@Suite("FRUSCoreKit — Foundation only, and nothing that lives in the app")
struct FRUSCoreKitBoundaryTests {

    /// The repository root, from this file's location.
    static let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// Each `.swift` file under `directory` (relative to the repository root), by its path from the
    /// root, with its text.
    static func sources(under directory: String) throws -> [(path: String, text: String)] {
        let root = repoRoot.appendingPathComponent(directory)
        return try FileManager.default.subpathsOfDirectory(atPath: root.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
            .map { ("\(directory)/\($0)", try String(contentsOf: root.appendingPathComponent($0), encoding: .utf8)) }
    }

    /// `source` with every comment and string literal blanked, as lines.
    static func codeLines(_ source: String) -> [String] {
        String(decoding: CodingStandardsAuditTests.maskedCode(source), as: UTF8.self)
            .components(separatedBy: "\n")
    }

    // MARK: Imports

    /// The modules a kit file may import besides Foundation, each with the condition whose branch
    /// it must sit in: swift-crypto's `Crypto` stands in for CryptoKit, so it is the `#else`.
    /// The indexer's modules joined in part 2: OSLog, whose Linux stand-in is `Linux/LinuxOSLogShims.swift`;
    /// SQLite3, for which the web edition supplies `CSQLite` on Linux; and FTS5Store, a module of its
    /// own in a package and compiled into the app in Xcode, where `canImport(FTS5Store)` is false.
    /// TEIHeaderKit joined with the library's rules (FRUS Explorer Light's S21a), the same way as
    /// FTS5Store: `LocalVolumeCatalog` reads a side-loaded volume's header with it. FoundationNetworking
    /// joined with the NARA and Zotero clients (S22c): Linux's `URLSession` is there, and Darwin's in
    /// Foundation, where `canImport(FoundationNetworking)` is false. CoreGraphics joined with the
    /// archival network's layout and the graphs' label rules (S24c): on Apple platforms the geometry
    /// types' conformances and members (`Equatable`, `.zero`, `union`) are its overlay's, which
    /// Foundation alone does not bring into the package's module, and on Linux, where
    /// `canImport(CoreGraphics)` is false, Foundation declares the same types itself. SemanticVectorsKit
    /// joined with Related Documents' semantic axis and Project Home's reach (S26a), the same way as
    /// TEIHeaderKit: they read the bundled vector tiers and a host's shards with it. WordCloudKit joined
    /// with the word cloud's count, the keyness ranking, Collocates and the shared-word chips (S29b), the
    /// same way: they count with its tokenizer, over a tagger their host gives, and rank with its keyness.
    static let permittedImports: [String: (condition: String, inElse: Bool)] = [
        "FoundationXML": ("canImport(FoundationXML)", false),
        "FoundationNetworking": ("canImport(FoundationNetworking)", false),
        "CryptoKit": ("canImport(CryptoKit)", false),
        "Crypto": ("canImport(CryptoKit)", true),
        "SourceNoteKit": ("canImport(SourceNoteKit)", false),
        "OSLog": ("canImport(OSLog)", false),
        "SQLite3": ("canImport(SQLite3)", false),
        "CSQLite": ("canImport(SQLite3)", true),
        "FTS5Store": ("canImport(FTS5Store)", false),
        "TEIHeaderKit": ("canImport(TEIHeaderKit)", false),
        "CoreGraphics": ("canImport(CoreGraphics)", false),
        "SemanticVectorsKit": ("canImport(SemanticVectorsKit)", false),
        "WordCloudKit": ("canImport(WordCloudKit)", false),
    ]

    /// The module a line of code imports, or `nil` when it imports none: after any attributes
    /// (`@testable`, `@preconcurrency`) and an access level (`internal import`, SE-0409), and for an
    /// import of one declaration (`import struct Foundation.URL`), the module that declares it.
    static func importedModule(_ code: String) -> String? {
        let declaration = /^(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|package|internal|fileprivate|private)\s+)?import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?([A-Za-z_]\w*)/
        return code.firstMatch(of: declaration).map { String($0.1) }
    }

    /// Each import in `source` that breaks the kit's rule, as `line: import`: Foundation anywhere;
    /// a permitted module only directly inside the branch of its own condition; nothing else.
    static func importRuleViolations(in source: String) -> [String] {
        importRuleViolations(in: source, permitted: permittedImports)
    }

    /// Each import in `source` that breaks a kit's rule, as `line: import`: Foundation anywhere, a
    /// module in `anywhere` anywhere, a module in `permitted` only directly inside the branch of its
    /// own condition, and nothing else. FRUSCoreKit's rule is ``permittedImports`` with nothing
    /// anywhere; each other shared kit has its own (`SharedKitsBoundaryTests.Kit`).
    static func importRuleViolations(in source: String, permitted: [String: (condition: String, inElse: Bool)],
                                     anywhere: Set<String> = []) -> [String] {
        var branches: [(condition: String, inElse: Bool)] = []
        var violations: [String] = []
        for (index, line) in codeLines(source).enumerated() {
            let code = line.trimmingCharacters(in: .whitespaces)
            if code.hasPrefix("#if ") {
                branches.append((String(code.dropFirst(4)).trimmingCharacters(in: .whitespaces), false))
            } else if code.hasPrefix("#elseif") || code.hasPrefix("#else"), !branches.isEmpty {
                branches[branches.count - 1].inElse = true
            } else if code.hasPrefix("#endif"), !branches.isEmpty {
                branches.removeLast()
            } else if let module = importedModule(code) {
                if module == "Foundation" || anywhere.contains(module) { continue }
                guard let rule = permitted[module], let branch = branches.last,
                      branch.condition == rule.condition, branch.inElse == rule.inElse else {
                    violations.append("\(index + 1): \(code)")
                    continue
                }
            }
        }
        return violations
    }

    @Test("Every kit file imports Foundation, and any other module only behind the canImport that selects it")
    func kitImportsOnlyWhatLinuxHas() throws {
        let kit = try Self.sources(under: "FRUSCoreKit")
        #expect(kit.count >= 15, "read only \(kit.count) kit files: the walk is broken, not the kit clean")
        let violations = kit.flatMap { file in Self.importRuleViolations(in: file.text).map { "\(file.path):\($0)" } }
        #expect(violations.isEmpty, """
            A kit file imports a module Linux does not have, or outside its guard. The kit compiles \
            with Foundation alone; an Apple-only declaration it needs moves into the kit, and an \
            Apple-only half of a kit type moves into the app (CLAUDE.md, FRUSCoreKit):
            \(violations.joined(separator: "\n"))
            """)
    }

    @Test("The import rule: Foundation anywhere, a permitted module only in its own branch")
    func importRule() {
        #expect(Self.importRuleViolations(in: "import Foundation\n").isEmpty)
        #expect(Self.importRuleViolations(in: "#if canImport(FoundationXML)\nimport FoundationXML\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "#if canImport(CryptoKit)\nimport CryptoKit\n#else\nimport Crypto\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "#if canImport(SQLite3)\nimport SQLite3\n#else\nimport CSQLite\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "#if canImport(OSLog)\nimport OSLog\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "#if canImport(FTS5Store)\nimport FTS5Store\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "#if canImport(TEIHeaderKit)\nimport TEIHeaderKit\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "import TEIHeaderKit\n") == ["1: import TEIHeaderKit"])
        #expect(Self.importRuleViolations(in: "#if canImport(CoreGraphics)\nimport CoreGraphics\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "import CoreGraphics\n") == ["1: import CoreGraphics"])
        #expect(Self.importRuleViolations(in: "#if canImport(SemanticVectorsKit)\nimport SemanticVectorsKit\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "import SemanticVectorsKit\n") == ["1: import SemanticVectorsKit"])
        #expect(Self.importRuleViolations(in: "#if canImport(WordCloudKit)\nimport WordCloudKit\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "import WordCloudKit\n") == ["1: import WordCloudKit"])
        // WordCloudKit's own tagging framework stays its own: the kit may not import NaturalLanguage, guarded or not.
        #expect(Self.importRuleViolations(in: "#if canImport(NaturalLanguage)\nimport NaturalLanguage\n#endif\n")
                == ["2: import NaturalLanguage"])
        // Apple-only, guarded or not.
        #expect(Self.importRuleViolations(in: "import SwiftUI\n") == ["1: import SwiftUI"])
        #expect(Self.importRuleViolations(in: "#if canImport(SwiftUI)\nimport SwiftUI\n#endif\n") == ["2: import SwiftUI"])
        // A permitted module unguarded, in the wrong branch, or under another module's guard.
        #expect(Self.importRuleViolations(in: "import CryptoKit\n") == ["1: import CryptoKit"])
        #expect(Self.importRuleViolations(in: "#if canImport(CryptoKit)\nimport Crypto\n#endif\n") == ["2: import Crypto"])
        #expect(Self.importRuleViolations(in: "import SQLite3\n") == ["1: import SQLite3"])
        #expect(Self.importRuleViolations(in: "#if canImport(SQLite3)\nimport CSQLite\n#endif\n") == ["2: import CSQLite"])
        #expect(Self.importRuleViolations(in: "import OSLog\n") == ["1: import OSLog"])
        #expect(Self.importRuleViolations(in: "#if canImport(SQLite3)\nimport FTS5Store\n#endif\n") == ["2: import FTS5Store"])
        // Still forbidden, guarded or not: what the indexer left in the app.
        #expect(Self.importRuleViolations(in: "#if canImport(CoreSpotlight)\nimport CoreSpotlight\n#endif\n")
                == ["2: import CoreSpotlight"])
        #expect(Self.importRuleViolations(in: "#if canImport(Darwin)\nimport SourceNoteKit\n#endif\n")
                == ["2: import SourceNoteKit"])
        // An attributed import is an import, and an import in a comment or a string is not.
        #expect(Self.importRuleViolations(in: "@preconcurrency import WebKit\n") == ["1: @preconcurrency import WebKit"])
        #expect(Self.importRuleViolations(in: "// import SwiftUI\nlet s = \"import UIKit\"\n").isEmpty)
        // An import with an access level (SE-0409) is an import, attributed or not, and an import of one
        // declaration imports its module.
        #expect(Self.importRuleViolations(in: "internal import SwiftUI\npublic import AppKit\npackage import UIKit\n")
                == ["1: internal import SwiftUI", "2: public import AppKit", "3: package import UIKit"])
        #expect(Self.importRuleViolations(in: "@preconcurrency internal import WebKit\n") == ["1: @preconcurrency internal import WebKit"])
        #expect(Self.importRuleViolations(in: "#if canImport(SQLite3)\ninternal import SQLite3\n#endif\n").isEmpty)
        #expect(Self.importRuleViolations(in: "import struct Foundation.URL\nimport class SwiftUI.Text\n")
                == ["2: import class SwiftUI.Text"])
        #expect(Self.importedModule("let importance = 1") == nil)
    }

    // MARK: The app's settings, bundle and Keychain

    /// Whether a line of code, comments and string literals blanked (``codeLines(_:)``), reads what the
    /// app keeps for itself: its bundle (`Bundle.main`, a `Bundle = .main` or `Bundle? = .main` default,
    /// or a `bundle: .main` argument), its settings (`UserDefaults`), or the Keychain, through the
    /// Security framework's item calls and keys (`SecItemCopyMatching`, `kSecClass`, …).
    static func readsAppState(_ line: String) -> Bool {
        line.contains("Bundle.main") || line.contains("UserDefaults")
            || line.range(of: #"Bundle\??\s*=\s*\.main\b|\bbundle:\s*\.main\b"#, options: .regularExpression) != nil
            || line.range(of: #"\b(SecItem\w*|SecKeychain\w*|kSec[A-Z]\w*)"#, options: .regularExpression) != nil
    }

    @Test("No kit file reads Bundle.main, UserDefaults or the Keychain")
    func kitReadsNoBundleOrDefaults() throws {
        var sites: [String] = []
        for file in try Self.sources(under: "FRUSCoreKit") {
            for (index, line) in Self.codeLines(file.text).enumerated() where Self.readsAppState(line) {
                sites.append("\(file.path):\(index + 1)")
            }
        }
        #expect(sites.isEmpty, """
            A kit file reads the app's bundle, settings or Keychain. The kit is given what the app read — \
            `BrokenRefsIndexStore`, `CitationStyle.current` and the indexer's `IndexingResources.bundled` \
            and `UserDefaults` stamp store stay in the app for this reason, and the NARA client's key comes \
            through a `NARACatalogKeyProvider`, which the app's `KeychainStore` answers:
            \(sites.joined(separator: "\n"))
            """)
    }

    @Test("The app-state rule reads the bundle, the settings and the Keychain, and only in code")
    func appStateRule() {
        #expect(Self.readsAppState("let url = Bundle.main.url(forResource: name, withExtension: ext)"))
        #expect(Self.readsAppState("init(bundle: Bundle = .main) {}"))
        #expect(Self.readsAppState("init(bundle: Bundle? = .main) {}"))
        #expect(Self.readsAppState("let text = NSLocalizedString(key, bundle: .main, comment: note)"))
        #expect(Self.readsAppState("let defaults = UserDefaults.standard"))
        #expect(Self.readsAppState("let status = SecItemCopyMatching(query as CFDictionary, &item)"))
        #expect(Self.readsAppState("query[kSecClass as String] = kSecClassGenericPassword"))
        // A bundle the code is given, and a name that only begins like a Security key, are not reads.
        #expect(!Self.readsAppState("let bundle = Bundle(url: url)"))
        #expect(!Self.readsAppState("let bundle: Bundle? = given, mainBundle = .mainline"))
        #expect(!Self.readsAppState("let kSeconds = 60"))
        // A comment or a string literal is blanked before the rule reads its line.
        #expect(Self.codeLines("// Bundle.main\nlet s = \"UserDefaults SecItemAdd\"\n").allSatisfy { !Self.readsAppState($0) })
    }

    // MARK: The app's types

    /// The types `source` declares at the top level of its file and could be named from another
    /// file: every `struct`, `class`, `enum`, `actor`, `protocol` or `typealias` at the start of a
    /// line, after its attributes and modifiers, unless it is `private` or `fileprivate`.
    static func topLevelTypes(in source: String) -> Set<String> {
        let declaration = /^(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|open|final|nonisolated|indirect)\s+)*(?:struct|class|enum|actor|protocol|typealias)\s+([A-Z]\w*)/
        var names: Set<String> = []
        for line in codeLines(source) {
            if let match = line.firstMatch(of: declaration) { names.insert(String(match.1)) }
        }
        return names
    }

    /// The functions, constants and variables `source` declares at the top level of its file and
    /// could be named from another file: every `func`, `let` or `var` at the start of a line, after
    /// its attributes and modifiers, unless it is `private` or `fileprivate`. An operator has no name
    /// to find, so it is left out.
    static func topLevelFunctionsAndGlobals(in source: String) -> Set<String> {
        let declaration = /^(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|nonisolated(?:\(unsafe\))?)\s+)*(?:func|let|var)\s+([A-Za-z_]\w*)/
        var names: Set<String> = []
        for line in codeLines(source) {
            if let match = line.firstMatch(of: declaration) { names.insert(String(match.1)) }
        }
        return names
    }

    /// Everything the files under `directory` declare at the top level that another file could name:
    /// types (``topLevelTypes(in:)``), and functions, constants and variables
    /// (``topLevelFunctionsAndGlobals(in:)``).
    static func topLevelDeclarations(under directory: String) throws -> Set<String> {
        try sources(under: directory).reduce(into: Set<String>()) {
            $0.formUnion(topLevelTypes(in: $1.text))
            $0.formUnion(topLevelFunctionsAndGlobals(in: $1.text))
        }
    }

    // MARK: The kit's own names

    /// The names `source` declares for itself (``declaredNames(inCode:)``).
    static func declaredNames(in source: String) -> Set<String> {
        declaredNames(inCode: codeLines(source))
    }

    /// The names code declares for itself, at any depth and in any scope:
    /// - the name after each `struct`, `class`, `enum`, `actor`, `protocol`, `typealias`,
    ///   `associatedtype`, `func`, `let`, `var` or `case`, and the rest of an enum's `case a, b` line;
    /// - a type's or a function's generic parameters;
    /// - each label and name in the parameters of a `func`, `init` or `subscript`;
    /// - what a `for … in`, a closure's `{ a, b in` or `{ (a, b) in`, and a `let (a, b)` bind.
    ///
    /// A name the code declares is its own, so its uses are not read as the app's declaration of
    /// that name. Only the first name is read from a switch's `case a, b:` and from a `let` with
    /// several bindings (`let a = 1, b = 2`).
    /// - Parameter lines: The code, comments and literals blanked, as ``codeLines(_:)`` gives it.
    static func declaredNames(inCode lines: [String]) -> Set<String> {
        let code = lines.joined(separator: "\n")
        var names: Set<String> = []
        // A declaration's keyword and its name; `case let x` and `class func f` name `x` and `f`.
        for match in code.matches(of: /\b(?:struct|class|enum|actor|protocol|typealias|associatedtype|func|let|var|case)\s+(?!(?:let|var|func)\b)([A-Za-z_][A-Za-z0-9_]*)/) {
            names.insert(String(match.1))
        }
        // The rest of an enum's `case a, b(String), c = 1`: a line opening `case` with no `:`
        // outside brackets, which a switch's `case .a, .b:` has.
        for line in lines where line.contains("case") {
            guard let match = line.firstMatch(of: /^\s*(?:(?:public|internal|indirect)\s+)*case\s+(.+)$/) else { continue }
            let items = topLevelItems(match.1)
            guard !items.contains(where: { $0.contains(":") }) else { continue }
            for item in items {
                if let first = item.firstMatch(of: /^\s*([A-Za-z_][A-Za-z0-9_]*)/) { names.insert(String(first.1)) }
            }
        }
        for match in code.matches(of: /\b(?:struct|class|enum|actor|protocol|typealias|func)\s+[A-Za-z_][A-Za-z0-9_]*\s*<([^<>(){}]*)>/) {
            names.formUnion(parameterNames(in: match.1))
        }
        // A signature's parameters: the parenthesized list after a function's name (an operator's
        // too) and generic clause, or after `init` or `subscript` — not after `self.init` or
        // `.init`, which are calls.
        for match in code.matches(of: /\b(?:func\s+(?:[A-Za-z_][A-Za-z0-9_]*|[-+*\/%<>=!&|^~?]+)|init[?!]?|subscript)\s*(?:<[^<>(){}]*>)?\s*\(/) {
            if match.range.lowerBound > code.startIndex, code[code.index(before: match.range.lowerBound)] == "." {
                continue
            }
            var depth = 1
            var end = match.range.upperBound
            while end < code.endIndex {
                if code[end] == "(" { depth += 1 }
                if code[end] == ")" {
                    depth -= 1
                    if depth == 0 { break }
                }
                end = code.index(after: end)
            }
            names.formUnion(parameterNames(in: code[match.range.upperBound..<end]))
        }
        // A closure's parameters, after any capture list: `{ a, b in`, `{ [weak self] (a, b: Int) -> T in`.
        for match in code.matches(of: /\{\s*(?:\[[^\[\]]*\]\s*)?(?:\(([^()]*)\)|([A-Za-z_][A-Za-z0-9_]*(?:\s*,\s*[A-Za-z_][A-Za-z0-9_]*)*))\s*(?:async\s+)?(?:throws\s+)?(?:->[^{}()]*?)?\s*\bin\b/) {
            names.formUnion(parameterNames(in: match.1 ?? match.2 ?? ""))
        }
        for match in code.matches(of: /\bfor\s+(?:try\s+)?(?:await\s+)?(?:case\s+)?(?:(?:let|var)\s+)?(?:\(([^()]*)\)|([A-Za-z_][A-Za-z0-9_]*))\s+in\b/) {
            names.formUnion(parameterNames(in: match.1 ?? match.2 ?? ""))
        }
        for match in code.matches(of: /\b(?:let|var)\s*\(([^()]*)\)/) {
            names.formUnion(parameterNames(in: match.1))
        }
        names.remove("_")
        return names
    }

    /// `text` split at each comma outside brackets, with what each item's brackets hold dropped:
    /// `a, b(x: Int, y: Int), c: [K: V] = [:]` is `a`, ` b()` and ` c: [] = []`. The `>` of an
    /// arrow closes nothing.
    static func topLevelItems(_ text: Substring) -> [String] {
        var items: [String] = []
        var item = ""
        var depth = 0
        var previous: Character = " "
        for character in text {
            let opens = "([{<".contains(character)
            let closes = ")]}".contains(character) || character == ">" && previous != "-"
            if opens { depth += 1 }
            if character == ",", depth == 0 {
                items.append(item)
                item = ""
            } else if depth == 0 || depth == 1 && (opens || closes) {
                item.append(character)
            }
            if closes { depth = max(0, depth - 1) }
            previous = character
        }
        items.append(item)
        return items
    }

    /// The names a parameter list binds: for each item (``topLevelItems(_:)``), every word before
    /// its `:` — the label and the name — or the item itself when it is one word, as a closure's
    /// untyped parameter is.
    static func parameterNames(in list: Substring) -> [String] {
        topLevelItems(list).flatMap { item -> [String] in
            let head = item.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
            let words = head.split(whereSeparator: \.isWhitespace).map(String.init)
            guard item.contains(":") || words.count == 1 else { return [] }
            return words.filter { $0.wholeMatch(of: /[A-Za-z_][A-Za-z0-9_]*/) != nil }
        }
    }

    // MARK: The app's names, where they can mean the app's

    /// Each identifier in `lines` that is in `names` and can refer to that declaration, with its
    /// 1-based line, on the lines `counts` accepts (by 0-based index). It skips:
    /// - a member, right after a `.` (`x.format`, `.log`, `\.log`), though not after a `...` range;
    /// - a name followed by `:` directly inside parentheses: an argument label, a parameter, or a
    ///   tuple's or an associated value's label (`f(log: x)`). Not inside `[…]`, where
    ///   `[AppType: Int]` names the type, and never the name after the colon (`let x: AppType`);
    /// - a name in `own`, which the scanned code declares for itself (``declaredNames(in:)``).
    ///
    /// Brackets are followed across lines, so a label on a line of its own inside a call is a label.
    /// A ternary's middle operand inside parentheses reads as a label and goes unseen.
    static func nameUses(in lines: [String], among names: Set<String>, except own: Set<String> = [],
                         where counts: (Int) -> Bool = { _ in true }) -> [(line: Int, name: String)] {
        func isWordByte(_ byte: UInt8) -> Bool {
            switch byte {
            case UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "A")...UInt8(ascii: "Z"),
                 UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "_"): true
            default: false
            }
        }
        let openers: [UInt8: UInt8] = [UInt8(ascii: ")"): UInt8(ascii: "("), UInt8(ascii: "]"): UInt8(ascii: "["),
                                       UInt8(ascii: "}"): UInt8(ascii: "{")]
        var open: [UInt8] = []
        var uses: [(line: Int, name: String)] = []
        for (index, line) in lines.enumerated() {
            let bytes = Array(line.utf8)
            var start = 0
            while start < bytes.count {
                let byte = bytes[start]
                guard isWordByte(byte) else {
                    if openers.values.contains(byte) {
                        open.append(byte)
                    } else if let opener = openers[byte], let last = open.lastIndex(of: opener) {
                        // Closing through its own opener drops whatever a regex literal's
                        // unpaired bracket left open inside it.
                        open.removeSubrange(last...)
                    }
                    start += 1
                    continue
                }
                var end = start
                while end < bytes.count, isWordByte(bytes[end]) { end += 1 }
                var next = end
                while next < bytes.count, bytes[next] == UInt8(ascii: " ") || bytes[next] == UInt8(ascii: "\t") {
                    next += 1
                }
                let word = String(decoding: bytes[start..<end], as: UTF8.self)
                let isNumber = byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9")
                let isMember = start > 0 && bytes[start - 1] == UInt8(ascii: ".")
                    && !(start > 1 && bytes[start - 2] == UInt8(ascii: "."))
                let isLabel = next < bytes.count && bytes[next] == UInt8(ascii: ":") && open.last == UInt8(ascii: "(")
                if counts(index), !isNumber, !isMember, !isLabel, names.contains(word), !own.contains(word) {
                    uses.append((index + 1, word))
                }
                start = end
            }
        }
        return uses
    }

    /// The identifiers in `source`'s code that can refer to a declaration in `names` and are not in
    /// `own` (``nameUses(in:among:except:where:)``), each as `line: name`.
    static func appNames(in source: String, among names: Set<String>, except own: Set<String> = []) -> [String] {
        nameUses(in: codeLines(source), among: names, except: own).map { "\($0.line): \($0.name)" }
    }

    @Test("No kit file names a type, function, constant or variable the app declares")
    func kitNamesNoAppType() throws {
        let declared = try Self.topLevelDeclarations(under: "FRUSExplorer")
        // The walk is real: the app's model and two view models are among them, and two of its free
        // functions.
        #expect(declared.isSuperset(of: ["SearchViewModel", "DocumentViewModel", "AppState", "DocumentHighlight",
                                         "decodeFRUSSelectionEvent", "formattedBytes"]),
                "the app's declarations were not read: \(declared.count) found")
        let kit = try Self.sources(under: "FRUSCoreKit")
        let own = kit.reduce(into: Set<String>()) { $0.formUnion(Self.declaredNames(in: $1.text)) }
        // And so is the kit's: a type, a parameter's label, a closure's parameter and a loop's.
        #expect(own.isSuperset(of: ["FRUSDocumentParser", "readerOf", "slug", "numeral"]),
                "the kit's own names were not read: \(own.count) found")
        var sites: [String] = []
        for file in kit {
            sites += Self.appNames(in: file.text, among: declared, except: own).map { "\(file.path):\($0)" }
        }
        #expect(sites.isEmpty, """
            A kit file names a declaration that lives in the app. The app builds — it compiles both \
            into one module — but `swift build --target FRUSCoreKit` and FRUS Explorer Light do not. \
            Move the declaration into the kit, with a forwarder or typealias in the app under the old \
            name. If the change touched no kit file, the kit using the same name for something of its \
            own is not the cause: this test ignores a member after a `.`, an argument label or \
            parameter, and every name the kit declares, so each site is a kit file naming the app's \
            declaration. The exception is a name the kit takes from Foundation or the standard library \
            (`URL`, `max`, an inherited `rawValue`), which a new top-level app declaration now meets in \
            the app's one module: rename the app's declaration.
            \(sites.joined(separator: "\n"))
            """)
    }

    @Test("The app-type rule reads top-level declarations, and code only")
    func appTypeRule() {
        let app = """
            @Observable @MainActor
            public final class Viewer {}
            struct Store { enum Nested {} }
            private struct Hidden {}
            extension Formatter {}
            typealias Alias = Int
            """
        // An attribute on a line of its own leaves the keyword's line to be read; a nested type, a
        // private one and an extension are not names another file can call.
        #expect(Self.topLevelTypes(in: app) == ["Viewer", "Store", "Alias"])
        #expect(Self.topLevelTypes(in: "@MainActor final class Viewer {}\n") == ["Viewer"])
        let kit = """
            // Viewer calls this.
            let s = "Store"
            let x = Store.shared
            """
        #expect(Self.appNames(in: kit, among: ["Store", "Viewer"]) == ["3: Store"])
        // Free functions and globals, read the same way; a member, an operator and a private one are
        // not names another file can call.
        let globals = """
            func frusSubseries(from id: String) -> String? { nil }
            @MainActor public func bringToFront() {}
            nonisolated(unsafe) var cache = 0
            let log = 1
            private func helper() {}
            fileprivate let hidden = 2
            func == (a: Store, b: Store) -> Bool { true }
            struct Store { func member() {}; static let shared = Store() }
                let indented = 3
            """
        #expect(Self.topLevelFunctionsAndGlobals(in: globals) == ["frusSubseries", "bringToFront", "cache", "log"])
    }

    @Test("The kit's own names: each declaration at any depth, each parameter, and what a loop or closure binds")
    func kitOwnNamesRule() {
        let source = """
            public struct Outer<Element: Hashable> {
                enum Kind {
                    case plain, quoted(String)
                    case numbered(Int)
                }
                func render(_ value: Int, with label: String, using: (Int) -> Void = { _ in }) -> String {
                    let (first, second) = (1, 2)
                    for (index, item) in items.enumerated() {}
                    for entry in entries where entry > 0 {}
                    _ = items.map { element in element }
                    _ = items.map { [weak self] a, b in a }
                    _ = items.map { (c: Int, d) -> Int in c }
                    switch kind {
                    case .plain, .quoted: break
                    default: break
                    }
                    return ""
                }
                init?(rawValue: Int) { self.init(other: rawValue) }
                static func < (lhs: Outer, rhs: Outer) -> Bool { true }
            }
            """
        // `other` labels a call, not a parameter; a switch's cases and the types named are not the
        // code's own.
        #expect(Self.declaredNames(in: source) == [
            "Outer", "Element", "Kind", "plain", "quoted", "numbered", "render", "value", "with", "label",
            "using", "first", "second", "index", "item", "entry", "element", "a", "b", "c", "d",
            "rawValue", "lhs", "rhs",
        ])
    }

    @Test("The app-name rule skips a member, a label and the kit's own names, and reads what can mean the app's")
    func appNameRuleReadsWhatCanMeanTheApp() {
        // Names the app declares at the top level, which the first fixture uses for things of its own.
        let app: Set<String> = ["log", "format", "label", "value", "Entry", "item", "SearchViewModel",
                                "frusSubseries", "AppState"]
        let ownUses = """
            struct Report {
                struct Entry { let text: String }
                func render(_ value: Int, items: [Int]) -> String {
                    let log = Log()
                    log.write(value)
                    let text = formatter.format(value, style: .format)
                    emit(text, label: "Total")
                    emit(
                        text,
                        label: "Total"
                    )
                    let parts = items.map { item in Entry(text: String(item)) }
                    return parts.map { $0.text }.joined()
                }
            }
            """
        // A member and a label are skipped whoever declares the name, so with the kit's own names
        // left out, only the nested type, the local, the parameter and the closure's are read.
        #expect(Self.appNames(in: ownUses, among: app)
                == ["2: Entry", "4: log", "5: log", "5: value", "6: value", "12: item", "12: Entry", "12: item"])
        // The kit declares those, so none of them is the app's.
        #expect(Self.appNames(in: ownUses, among: app, except: Self.declaredNames(in: ownUses)).isEmpty)

        // A type before a `.`, after a colon or as a dictionary's key, a call, and a value passed
        // under a label are read.
        let appUses = """
            let type = SearchViewModel.self
            let subseries = frusSubseries(from: id)
            let state: AppState? = nil
            let counts: [AppState: Int] = [:]
            configure(state: AppState.shared, log: log)
            """
        #expect(Self.appNames(in: appUses, among: app, except: Self.declaredNames(in: appUses))
                == ["1: SearchViewModel", "2: frusSubseries", "3: AppState", "4: AppState", "5: AppState", "5: log"])

        // In a suite, Xcode's lines are not read, and the rest are read the same way.
        let suite = """
            #if SWIFT_PACKAGE
            @testable import FRUSCoreKit
            #else
            @testable import FRUSExplorer
            #endif
            #if !SWIFT_PACKAGE
            let pipeline = SearchViewModel.self
            #endif
            let made = makeTestPipeline(label: value.label)
            """
        let lines = Self.linesByCompiler(suite)
        let uses = Self.nameUses(in: lines.map(\.code), among: ["SearchViewModel", "makeTestPipeline", "label"],
                                 where: { !lines[$0].xcodeOnly })
        #expect(uses.map { "\($0.line): \($0.name)" } == ["9: makeTestPipeline"])
    }

    // MARK: Linux-only files

    @Test("Every line of code under FRUSCoreKit/Linux/ is compiled out wherever Darwin exists")
    func linuxShimsCompileToNothingOnApplePlatforms() throws {
        let shims = try Self.sources(under: "FRUSCoreKit/Linux")
        #expect(!shims.isEmpty, "FRUSCoreKit/Linux/ holds no Swift file")
        var unguarded: [String] = []
        for file in shims {
            var conditions: [String] = []
            for (index, line) in Self.codeLines(file.text).enumerated() {
                let code = line.trimmingCharacters(in: .whitespaces)
                if code.hasPrefix("#if ") { conditions.append(String(code.dropFirst(4))); continue }
                if code.hasPrefix("#endif") { _ = conditions.popLast(); continue }
                if code.hasPrefix("#else") || code.hasPrefix("#elseif") {
                    // An #else would compile on the platforms the #if left out: the Apple ones.
                    unguarded.append("\(file.path):\(index + 1): \(code)")
                    continue
                }
                guard !code.isEmpty else { continue }
                if !conditions.contains(where: { $0.hasPrefix("!canImport(") }) {
                    unguarded.append("\(file.path):\(index + 1): \(code)")
                }
            }
        }
        #expect(unguarded.isEmpty, """
            Code under FRUSCoreKit/Linux/ that an Apple platform compiles. Those files are stand-ins \
            for what only Apple's Foundation has, and the app must reach the system's own:
            \(unguarded.joined(separator: "\n"))
            """)
    }

    // MARK: The kit's suites

    /// Each line of `source`'s code, with whether only Xcode compiles it: inside `#if !SWIFT_PACKAGE`,
    /// or in the `#else` of `#if SWIFT_PACKAGE`. A directive's own line counts as Xcode's, since it
    /// names nothing either compiler builds.
    static func linesByCompiler(_ source: String) -> [(code: String, xcodeOnly: Bool)] {
        var branches: [(condition: String, inElse: Bool)] = []
        var lines: [(code: String, xcodeOnly: Bool)] = []
        for line in codeLines(source) {
            let code = line.trimmingCharacters(in: .whitespaces)
            if code.hasPrefix("#if ") {
                branches.append((String(code.dropFirst(4)), false))
            } else if code.hasPrefix("#else"), !branches.isEmpty {
                branches[branches.count - 1].inElse = true
            } else if code.hasPrefix("#endif"), !branches.isEmpty {
                branches.removeLast()
            } else {
                let xcodeOnly = branches.contains { $0.condition == "SWIFT_PACKAGE" && $0.inElse }
                    || branches.contains { $0.condition == "!SWIFT_PACKAGE" && !$0.inElse }
                lines.append((line, xcodeOnly))
                continue
            }
            lines.append((line, true))
        }
        return lines
    }

    @Test("Every suite under FRUSExplorerTests/FRUSCoreKit/ imports the kit in the package and the app only in Xcode")
    func kitSuitesCompileAgainstTheKitAlone() throws {
        let suites = try Self.sources(under: "FRUSExplorerTests/FRUSCoreKit")
        #expect(suites.count >= 11, "read only \(suites.count) suites under FRUSExplorerTests/FRUSCoreKit/")
        let header = "#if SWIFT_PACKAGE\n@testable import FRUSCoreKit\n#else\n"
        var problems: [String] = []
        for file in suites {
            if !file.text.contains(header) { problems.append("\(file.path): no `#if SWIFT_PACKAGE` header") }
            // A module the kit itself may import is allowed where the kit allows it, directly inside
            // the branch of its own condition: the package builds FTS5Store, SourceNoteKit and SQLite
            // as modules of their own, which the indexer's suites import as the indexer does.
            let outsideItsBranch = Set(Self.importRuleViolations(in: file.text).compactMap {
                Int($0.prefix { $0 != ":" })
            })
            for (index, line) in Self.linesByCompiler(file.text).enumerated() where !line.xcodeOnly {
                let code = line.code.trimmingCharacters(in: .whitespaces)
                guard let module = Self.importedModule(code) else { continue }
                guard !["Foundation", "Testing", "FRUSCoreKit"].contains(module) else { continue }
                if Self.permittedImports[module] != nil, !outsideItsBranch.contains(index + 1) { continue }
                problems.append("\(file.path):\(index + 1): \(code) outside the Xcode branch")
            }
        }
        #expect(problems.isEmpty, """
            A suite the package compiles against FRUSCoreKit alone imports the app, or lacks the header \
            that chooses the module. `swift test --filter FRUSCoreKitTests` would not build:
            \(problems.joined(separator: "\n"))
            """)
    }

    @Test("No suite under FRUSExplorerTests/FRUSCoreKit/ names what the package lacks outside Xcode's branches")
    func kitSuitesNameOnlyWhatThePackageHas() throws {
        // What the package lacks: the app's top-level declarations, and those of the test target's
        // other files, which Xcode compiles beside the suites and the package does not.
        var absent = try Self.topLevelDeclarations(under: "FRUSExplorer")
        for file in try Self.sources(under: "FRUSExplorerTests") where !file.path.hasPrefix("FRUSExplorerTests/FRUSCoreKit/") {
            absent.formUnion(Self.topLevelTypes(in: file.text))
            absent.formUnion(Self.topLevelFunctionsAndGlobals(in: file.text))
        }
        // The walk is real: the app's view model and scheme handler, and a suite and a helper of the
        // test target's, so both its types and its free functions are read.
        #expect(absent.isSuperset(of: ["SearchViewModel", "FRUSURLSchemeHandler", "WindowTargetingTests",
                                       "measureCoverage"]),
                "the declarations the package lacks were not read: \(absent.count) found")
        // What the package has of its own: the kit's names, and those the suites declare where the
        // package compiles them.
        let suites = try Self.sources(under: "FRUSExplorerTests/FRUSCoreKit")
        var own = try Self.sources(under: "FRUSCoreKit").reduce(into: Set<String>()) {
            $0.formUnion(Self.declaredNames(in: $1.text))
        }
        for file in suites {
            own.formUnion(Self.declaredNames(inCode: Self.linesByCompiler(file.text).map { $0.xcodeOnly ? "" : $0.code }))
        }
        var sites: [String] = []
        for file in suites {
            let lines = Self.linesByCompiler(file.text)
            sites += Self.nameUses(in: lines.map(\.code), among: absent, except: own, where: { !lines[$0].xcodeOnly })
                .map { "\(file.path):\($0.line): \($0.name)" }
        }
        #expect(sites.isEmpty, """
            A suite the package compiles against FRUSCoreKit alone names a declaration of the app's or \
            of the test target's other files. Xcode builds and passes it; `swift test --filter \
            FRUSCoreKitTests` and FRUS Explorer Light do not. Call the kit's name, or put the line \
            inside `#if !SWIFT_PACKAGE` with the reason on the guard. If the change touched no suite \
            here, the suite using the same name for something of its own is not the cause: this test \
            ignores a member after a `.`, an argument label or parameter, and every name the kit or \
            the suites declare, so each site names that declaration:
            \(sites.joined(separator: "\n"))
            """)
    }

    @Test("The compiler rule: Xcode's lines are inside #if !SWIFT_PACKAGE or the #else of #if SWIFT_PACKAGE")
    func compilerRule() {
        let suite = """
            #if SWIFT_PACKAGE
            @testable import FRUSCoreKit
            #else
            @testable import FRUSExplorer
            #endif
            let kit = FRUSURLScheme.self
            #if !SWIFT_PACKAGE // the app's
            let app = SearchViewModel.self
            #else
            let packageOnly = 1
            #endif
            """
        let lines = Self.linesByCompiler(suite)
        #expect(lines.count == 11)
        let both = lines.enumerated().filter { !$0.element.xcodeOnly }.map { $0.offset + 1 }
        // The kit's import, the line both compile and the package's own branch; never the app's.
        #expect(both == [2, 6, 10])
    }

    // MARK: Who compiles the kit

    @Test("Both app targets compile FRUSCoreKit/, and the package builds it and its suites as targets of their own")
    func theKitIsCompiledByBothTargetsAndThePackage() throws {
        let project = try String(contentsOf: Self.repoRoot.appendingPathComponent("project.yml"), encoding: .utf8)
        let sourcePaths = project.components(separatedBy: "\n").filter {
            $0.trimmingCharacters(in: .whitespaces) == "- path: FRUSCoreKit"
        }
        #expect(sourcePaths.count == 2, "project.yml names FRUSCoreKit as a source path \(sourcePaths.count) time(s), not once per app target")
        let manifest = try String(contentsOf: Self.repoRoot.appendingPathComponent("Package.swift"), encoding: .utf8)
        let paths = CodingStandardsAuditTests.packageTargetPaths(in: manifest)
        #expect(paths.contains("FRUSCoreKit"), "Package.swift declares no target at FRUSCoreKit")
        #expect(paths.contains("FRUSExplorerTests/FRUSCoreKit"), "Package.swift declares no test target at FRUSExplorerTests/FRUSCoreKit")
    }
}

// MARK: - SharedKitsBoundaryTests

/// The other shared kits, each with its suites' folder, keep FRUSCoreKit's rules, each with its own
/// allowances (FRUS Explorer Light, #1911): FTS5Store, SourceNoteKit, CrossRefKit, GeneratorKit,
/// TEIHeaderKit, SemanticVectorsKit and WordCloudKit, and eight generators' cores: ManifestGeneratorCore,
/// CloudVectorsGeneratorCore, and SourceExplorerExportGeneratorCore with the five it builds on. The web
/// edition compiles them on Linux from a pinned commit (`CLAUDE.md`, "Web edition"). Five of them are
/// compiled into the app as well (`project.yml`), so the app's build cannot tell a file of theirs that
/// names the app's code from one that does not; CrossRefKit, GeneratorKit and the cores are the
/// package's alone, but for two of CollectionAuthorityGeneratorCore's extractors, which import none of
/// its dependencies and which the unit target compiles too. Before these tests a change that broke one
/// of them on Linux was found only by the web edition's daily watch, after it landed on `v2`. They read
/// the source with `FRUSCoreKitBoundaryTests`' scanner, comments and string literals blanked, and its
/// name rules:
/// - every import, an attribute or an access level before `import` included, is Foundation, one the kit
///   imports behind the `canImport` that selects it, directly inside that branch, or one it may import
///   anywhere, which ``Kit`` names with its reason (``kits``).
///   WordCloudKit's NaturalLanguage and `os` sit inside `#if canImport(NaturalLanguage)`;
/// - no file reads `Bundle.main` (a `Bundle = .main` or `Bundle? = .main` default and a `bundle: .main`
///   argument included), `UserDefaults` or the Keychain (``FRUSCoreKitBoundaryTests/readsAppState(_:)``);
/// - no file names a type, function, constant or variable declared at the top level of a file under
///   `FRUSExplorer/`, nor a suite one under `FRUSExplorerTests/`, beyond what the kit, the kits it
///   imports and, for a suite, its folder declare for themselves.
///
/// A suite's lines that only Xcode compiles, inside `#if !SWIFT_PACKAGE` or the `#else` of
/// `#if SWIFT_PACKAGE`, are the app's own and exempt (``FRUSCoreKitBoundaryTests/linesByCompiler(_:)``):
/// `WordCloudKitTests/KeynessTests.swift`, which the unit target compiles too, imports the app there.
/// A kit's own files have no such exemption.
///
/// What it cannot see: a file of one kit the app compiles naming a declaration of another the app
/// compiles that its package target does not depend on (WordCloudKit naming a FRUSCoreKit type), which
/// Xcode's one module builds and the package does not; a file of a core's that the unit target compiles
/// too (CollectionAuthorityGeneratorCore's two extractors) naming one of the unit target's, which that
/// module builds and the package does not, since a kit's own files are read against the app's
/// declarations alone; and what FRUSCoreKit's scans cannot see either (that suite's note). `swift build`
/// of the kit's target catches all three.
///
/// Version history:
///   1.0 — 2026-11-22 (FRUS Explorer Light, #1911): initial implementation
///   1.1 — 2026-11-24 (FRUS Explorer Light, S26b's follow-up): CloudVectorsGeneratorCore, which the web
///         edition compiles since its S26b, and its suites; a generator core's row,
///         ``core(_:suites:dependencies:guarded:declares:)``, whose package dependencies it imports with
///         no guard, ManifestGeneratorCore's among them; and a kit's suites take a dependency's guarded
///         modules only when that dependency's own suites live in their folder (``suitesGuarded(_:)``)
///   1.2 — 2026-11-24 (FRUS Explorer Light, S26b's follow-up): the Source Explorer export generator's
///         core and the five it builds on, which the web edition compiles to hold the kit's Source
///         Explorer resolution to the export's records, and their suites
///   1.3 — 2026-12-30 (rows L205 and L211): TEIHeaderKit's FoundationNetworking, for the header's fetcher, and
///         ManifestGeneratorCore's FoundationXML, for its reading of a volume's chapters
@Suite("Shared kits — Foundation and their own guarded modules, and nothing that lives in the app")
struct SharedKitsBoundaryTests {

    /// The scanner every kit is read with: FRUSCoreKit's.
    typealias Boundary = FRUSCoreKitBoundaryTests

    /// A module imported directly inside the branch of `condition`, or of its `#else` when `inElse`.
    typealias Branch = (condition: String, inElse: Bool)

    /// One shared kit, its suites' folder, and what each may import besides Foundation.
    struct Kit: Sendable, CustomTestStringConvertible {
        /// The kit's package target, and its folder from the repository's root.
        let name: String
        /// Its suites' folder, or `nil` when they live in another kit's.
        let suites: String?
        /// The kits whose modules its files import: their top-level declarations are the package's to
        /// name, and their suites may live in this kit's suites' folder.
        var dependencies: [String] = []
        /// What its files import behind the `canImport` that selects each, which says why; its suites,
        /// and those of the kits that depend on it, may too.
        var guarded: [String: Branch] = [:]
        /// What its files may import anywhere, each with the reason; its suites may too.
        var anywhere: [String: String] = [:]
        /// What its suites may import anywhere, beyond the kit's, each with the reason.
        var suitesAnywhere: [String: String] = [:]
        /// A name the kit declares, so that a walk that read nothing fails rather than passes.
        let declares: String

        var testDescription: String { name }
    }

    /// SQLite and its stand-in, FTS5Store's: the system's on Apple platforms, `CSQLite` on Linux.
    static let sqlite: [String: Branch] = ["SQLite3": ("canImport(SQLite3)", false), "CSQLite": ("canImport(SQLite3)", true)]

    /// CryptoKit and swift-crypto's `Crypto`, which stands in for it where it is missing.
    static let crypto: [String: Branch] = ["CryptoKit": ("canImport(CryptoKit)", false), "Crypto": ("canImport(CryptoKit)", true)]

    /// WordCloudKit's tagging code's, rule 1's one exception: NaturalLanguage and `os`, inside
    /// `#if canImport(NaturalLanguage)` alone (#1900).
    static let tagging: [String: Branch] = ["NaturalLanguage": ("canImport(NaturalLanguage)", false),
                                            "os": ("canImport(NaturalLanguage)", false)]

    /// What every suites' folder imports anywhere: the test framework, and the kit it tests, a module of
    /// the package's that no app target compiles them beside.
    static func suiteModules(_ kit: String) -> [String: String] {
        ["Testing": "the suites' framework",
         kit: "the kit its suites test, a module of the package's; a suite the unit target compiles too imports it inside `#if SWIFT_PACKAGE`"]
    }

    /// A generator's core: a package target whose files no app target compiles, but for files that import
    /// none of the core's package dependencies. So it imports each of them with no guard: wherever a file
    /// of its that imports one is built, that dependency is a module of its own.
    static func core(_ name: String, suites: String, dependencies: [String], guarded: [String: Branch] = [:],
                     declares: String) -> Kit {
        let reason = "its package dependency, which no guard needs: no app target compiles a file of the core's that imports it (project.yml), so wherever such a file is built it is a module of its own"
        return Kit(name: name, suites: suites, dependencies: dependencies, guarded: guarded,
                   anywhere: Dictionary(uniqueKeysWithValues: dependencies.map { ($0, reason) }),
                   suitesAnywhere: suiteModules(name), declares: declares)
    }

    /// The fifteen kits, each with what it imports today: behind a guard, or anywhere with the reason.
    static let kits: [Kit] = [
        Kit(name: "FTS5Store", suites: "FTS5StoreTests",
            guarded: sqlite.merging(["OSLog": ("canImport(OSLog)", false)]) { kit, _ in kit },
            suitesAnywhere: suiteModules("FTS5Store"), declares: "FTS5Store"),
        Kit(name: "SourceNoteKit", suites: "SourceNoteKitTests",
            suitesAnywhere: suiteModules("SourceNoteKit"), declares: "SourceNoteParser"),
        Kit(name: "CrossRefKit", suites: "CrossRefKitTests",
            suitesAnywhere: suiteModules("CrossRefKit"), declares: "CrossRefGrammar"),
        Kit(name: "GeneratorKit", suites: "GeneratorKitTests",
            suitesAnywhere: suiteModules("GeneratorKit"), declares: "VolumeCorpusEnumerator"),
        // Its suites are in ManifestGeneratorTests, ManifestGeneratorCore's, which imports it. FoundationNetworking, which holds
        // `URLSession` on Linux, since the header's fetcher moved in from that core (row L205).
        Kit(name: "TEIHeaderKit", suites: nil,
            guarded: ["FoundationXML": ("canImport(FoundationXML)", false),
                      "FoundationNetworking": ("canImport(FoundationNetworking)", false)], declares: "TEIHeaderParser"),
        Kit(name: "SemanticVectorsKit", suites: "SemanticVectorsKitTests", guarded: crypto,
            suitesAnywhere: suiteModules("SemanticVectorsKit"), declares: "SemanticVectorsArtifacts"),
        Kit(name: "WordCloudKit", suites: "WordCloudKitTests",
            guarded: crypto.merging(tagging) { kit, _ in kit },
            suitesAnywhere: suiteModules("WordCloudKit"), declares: "WordCloudTokenizer"),
        // The generators' cores. The manifest's has FoundationXML, which holds `XMLParser` on Linux, since it reads the chapters of
        // a volume that comes out in parts from the volume's own file (row L211).
        core("ManifestGeneratorCore", suites: "ManifestGeneratorTests", dependencies: ["TEIHeaderKit"],
             guarded: ["FoundationXML": ("canImport(FoundationXML)", false),
                       "FoundationNetworking": ("canImport(FoundationNetworking)", false)],
             declares: "ManifestGeneratorRunner"),
        // The cloud-vector generator's, which the web edition runs with a tagger of its own.
        core("CloudVectorsGeneratorCore", suites: "CloudVectorsGeneratorTests",
             dependencies: ["WordCloudKit", "GeneratorKit"], declares: "CloudVectorsRunner"),
        // The Source Explorer export generator's, and the five it builds on: the web edition compiles them
        // to hold the kit's Source Explorer resolution to the export's records.
        core("LotClaimantsIndexGeneratorCore", suites: "LotClaimantsIndexGeneratorTests",
             dependencies: ["GeneratorKit", "SourceNoteKit"], declares: "LotClaimantsIndexRunner"),
        core("CentralFilesIndexGeneratorCore", suites: "CentralFilesIndexGeneratorTests",
             dependencies: ["GeneratorKit", "SourceNoteKit", "LotClaimantsIndexGeneratorCore"],
             guarded: ["FoundationNetworking": ("canImport(FoundationNetworking)", false)],
             declares: "CentralFilesIndexGeneratorRunner"),
        core("VolumeSourcesIndexGeneratorCore", suites: "VolumeSourcesIndexGeneratorTests",
             dependencies: ["CentralFilesIndexGeneratorCore", "SourceNoteKit", "GeneratorKit"],
             guarded: ["FoundationXML": ("canImport(FoundationXML)", false)], declares: "VolumeSourcesIndexRunner"),
        core("CollectionAuthorityGeneratorCore", suites: "CollectionAuthorityGeneratorTests",
             dependencies: ["SourceNoteKit", "VolumeSourcesIndexGeneratorCore"],
             guarded: ["FoundationXML": ("canImport(FoundationXML)", false)], declares: "CollectionAuthorityRunner"),
        // TEIHeaderKit since L176: a volume's decade goes by its years, which the app reads from the same rule.
        core("SourceProvenanceIndexGeneratorCore", suites: "SourceProvenanceIndexGeneratorTests",
             dependencies: ["SourceNoteKit", "GeneratorKit", "TEIHeaderKit"],
             guarded: ["FoundationXML": ("canImport(FoundationXML)", false)], declares: "SourceProvenanceIndexRunner"),
        // FRUSCoreKit since #1976 (L31): the export reads each document's year from the kit's parse, by the
        // rule the views read it by.
        core("SourceExplorerExportGeneratorCore", suites: "SourceExplorerExportGeneratorTests",
             dependencies: ["SourceNoteKit", "GeneratorKit", "SourceProvenanceIndexGeneratorCore",
                            "CollectionAuthorityGeneratorCore", "VolumeSourcesIndexGeneratorCore",
                            "CentralFilesIndexGeneratorCore", "FRUSCoreKit"],
             guarded: ["FoundationXML": ("canImport(FoundationXML)", false)], declares: "SourceExplorerExportRunner"),
    ]

    /// Each Swift file of the kit's folder with its lines of code, and of its suites' folder with the lines
    /// both compilers build, Xcode's own blanked.
    static func code(of kit: Kit) throws -> (kit: [(path: String, lines: [String])], suites: [(path: String, lines: [String])]) {
        let files = try Boundary.sources(under: kit.name).map { ($0.path, Boundary.codeLines($0.text)) }
        let suites = try (kit.suites.map { try Boundary.sources(under: $0) } ?? []).map { file in
            (file.path, Boundary.linesByCompiler(file.text).map { $0.xcodeOnly ? "" : $0.code })
        }
        return (files, suites)
    }

    /// The kit named `name`, among ``kits``.
    static func kit(named name: String) -> Kit? {
        kits.first { $0.name == name }
    }

    /// What a kit's suites may import behind a guard: the kit's own guarded modules, and those of each kit
    /// it depends on that has no suites' folder of its own, since its suites live in this kit's
    /// (TEIHeaderKit's are in ManifestGeneratorTests). A dependency with a folder of its own keeps its
    /// modules to its own suites: CloudVectorsGeneratorTests may not import WordCloudKit's NaturalLanguage,
    /// which rule 1 allows WordCloudKit's tagging code and its suites alone.
    static func suitesGuarded(_ kit: Kit) -> [String: Branch] {
        kit.dependencies.compactMap { Self.kit(named: $0) }.filter { $0.suites == nil }.map(\.guarded)
            .reduce(kit.guarded) { $0.merging($1) { own, _ in own } }
    }

    /// Each import in a suite's `source` that breaks its kit's rule, as `line: import`, but for those on a
    /// line only Xcode compiles (``FRUSCoreKitBoundaryTests/linesByCompiler(_:)``), which are the app's own.
    /// A violation whose line cannot be read is kept, never passed.
    static func suiteImportViolations(in source: String, permitted: [String: Branch], anywhere: Set<String>) -> [String] {
        let lines = Boundary.linesByCompiler(source)
        return Boundary.importRuleViolations(in: source, permitted: permitted, anywhere: anywhere).filter { violation in
            guard let line = Int(violation.prefix { $0 != ":" }), lines.indices.contains(line - 1) else { return true }
            return !lines[line - 1].xcodeOnly
        }
    }

    @Test("Each kit and its suites import Foundation, and any other module only where the kit's rule allows it", arguments: kits)
    func importsFollowTheKitsRule(_ kit: Kit) throws {
        let files = try Boundary.sources(under: kit.name)
        #expect(!files.isEmpty, "read no file under \(kit.name)/: the walk is broken, not the kit clean")
        var violations = files.flatMap { file in
            Boundary.importRuleViolations(in: file.text, permitted: kit.guarded, anywhere: Set(kit.anywhere.keys))
                .map { "\(file.path):\($0)" }
        }
        if let folder = kit.suites {
            let suites = try Boundary.sources(under: folder)
            #expect(!suites.isEmpty, "read no suite under \(folder)/")
            let anywhere = Set(kit.anywhere.keys).union(kit.suitesAnywhere.keys)
            for file in suites {
                violations += Self.suiteImportViolations(in: file.text, permitted: Self.suitesGuarded(kit), anywhere: anywhere)
                    .map { "\(file.path):\($0)" }
            }
        }
        #expect(violations.isEmpty, """
            A file of \(kit.name)'s imports a module Linux does not have, or outside its guard. The shared \
            kits compile with Foundation and the guarded modules each imports today (CLAUDE.md, "Web \
            edition", rule 1); an import a kit needs anew is a decision for the web edition too, with its \
            guard and an allowance here that says why:
            \(violations.joined(separator: "\n"))
            """)
    }

    @Test("No kit or suite of theirs reads Bundle.main, UserDefaults or the Keychain", arguments: kits)
    func readsNoAppState(_ kit: Kit) throws {
        let code = try Self.code(of: kit)
        var sites: [String] = []
        for file in code.kit + code.suites {
            for (index, line) in file.lines.enumerated() where Boundary.readsAppState(line) {
                sites.append("\(file.path):\(index + 1)")
            }
        }
        #expect(sites.isEmpty, """
            A file of \(kit.name)'s reads the app's bundle, settings or Keychain, which a shared kit is \
            given instead (CLAUDE.md, "Web edition", rule 1):
            \(sites.joined(separator: "\n"))
            """)
    }

    /// What the app declares at the top level of a file under `FRUSExplorer/`, read once for every kit.
    static let appDeclarations: Set<String> = (try? Boundary.topLevelDeclarations(under: "FRUSExplorer")) ?? []

    /// What the unit target's files declare at the top level, which no kit's package suite can see.
    static let testTargetDeclarations: Set<String> = (try? Boundary.sources(under: "FRUSExplorerTests"))?
        .reduce(into: Set<String>()) {
            $0.formUnion(Boundary.topLevelTypes(in: $1.text))
            $0.formUnion(Boundary.topLevelFunctionsAndGlobals(in: $1.text))
        } ?? []

    @Test("No kit or suite of theirs names a type, function, constant or variable the app declares", arguments: kits)
    func namesNothingOfTheApp(_ kit: Kit) throws {
        // The walks are real: the app's model and view models, and a suite and a helper of the unit target's.
        #expect(Self.appDeclarations.isSuperset(of: ["SearchViewModel", "AppState", "decodeFRUSSelectionEvent"]),
                "the app's declarations were not read: \(Self.appDeclarations.count) found")
        #expect(Self.testTargetDeclarations.isSuperset(of: ["WindowTargetingTests", "measureCoverage"]),
                "the unit target's declarations were not read: \(Self.testTargetDeclarations.count) found")
        let code = try Self.code(of: kit)
        // What the kit has of its own: every name it declares, and what the kits it imports declare at the
        // top level, which is all of theirs it can see; for its suites, the names they declare too.
        var own = Set<String>()
        for file in try Boundary.sources(under: kit.name) { own.formUnion(Boundary.declaredNames(in: file.text)) }
        for dependency in kit.dependencies { own.formUnion(try Boundary.topLevelDeclarations(under: dependency)) }
        #expect(own.contains(kit.declares), "\(kit.name)'s own names were not read: \(own.count) found")
        let suitesOwn = code.suites.reduce(into: own) { $0.formUnion(Boundary.declaredNames(inCode: $1.lines)) }
        var sites: [String] = []
        for file in code.kit {
            sites += Boundary.nameUses(in: file.lines, among: Self.appDeclarations, except: own)
                .map { "\(file.path):\($0.line): \($0.name)" }
        }
        for file in code.suites {
            sites += Boundary.nameUses(in: file.lines, among: Self.appDeclarations.union(Self.testTargetDeclarations),
                                      except: suitesOwn)
                .map { "\(file.path):\($0.line): \($0.name)" }
        }
        #expect(sites.isEmpty, """
            A file of \(kit.name)'s names a declaration that lives in the app, or a suite of its one of the \
            unit target's. Xcode may build it; the package and FRUS Explorer Light do not. Move the \
            declaration into the kit, or pass the value in (CLAUDE.md, "Web edition", rule 2). As for \
            FRUSCoreKit, a member after a `.`, an argument label or parameter and every name the kit \
            declares are not read, so each site names the app's declaration, or a name the kit takes from \
            Foundation or the standard library that a new top-level app declaration now meets:
            \(sites.joined(separator: "\n"))
            """)
    }

    @Test("The kits are CLAUDE.md's shared code besides FRUSCoreKit, each with its suites a target of the package's")
    func theKitsAreTheSharedCode() throws {
        let guide = try String(contentsOf: Boundary.repoRoot.appendingPathComponent("CLAUDE.md"), encoding: .utf8)
        let line = try #require(guide.components(separatedBy: "\n").first { $0.hasPrefix("Shared code: ") },
                                "CLAUDE.md's \"Web edition\" section names no shared code")
        // A pin on that sentence's shape, "Shared code: A, B, … and FRUSCoreKit/, with …": reword the two together.
        let listed = try #require(line.firstMatch(of: /^Shared code: (.+?) and FRUSCoreKit\//)?.1,
                                  "CLAUDE.md's shared code no longer reads \"Shared code: <kits> and FRUSCoreKit/\": \(line)")
        let names = listed.components(separatedBy: ", ")
        #expect(Set(names) == Set(Self.kits.map(\.name)), """
            CLAUDE.md's shared code and these tests' kits differ: a kit added there needs its rules here
            """)
        #expect(names.count == Self.kits.count)
        let manifest = try String(contentsOf: Boundary.repoRoot.appendingPathComponent("Package.swift"), encoding: .utf8)
        let paths = CodingStandardsAuditTests.packageTargetPaths(in: manifest)
        for kit in Self.kits {
            #expect(paths.contains(kit.name), "Package.swift declares no target at \(kit.name)")
            if let suites = kit.suites { #expect(paths.contains(suites), "Package.swift declares no target at \(suites)") }
        }
    }

    @Test("The import rule with a kit's allowances: a module allowed anywhere is read anywhere, a guarded one only in its branch, and a suite's Xcode lines are left out")
    func importRuleWithAllowances() throws {
        #expect(Boundary.importRuleViolations(in: "import TEIHeaderKit\n", permitted: [:], anywhere: ["TEIHeaderKit"]).isEmpty)
        #expect(Boundary.importRuleViolations(in: "import TEIHeaderKit\n", permitted: [:]) == ["1: import TEIHeaderKit"])
        // WordCloudKit's tagging modules, inside their guard alone.
        let tagging = "#if canImport(NaturalLanguage)\nimport NaturalLanguage\nimport os\n#endif\n"
        #expect(Boundary.importRuleViolations(in: tagging, permitted: Self.tagging).isEmpty)
        #expect(Boundary.importRuleViolations(in: "import os\n", permitted: Self.tagging) == ["1: import os"])
        #expect(Boundary.importRuleViolations(in: "#if canImport(OSLog)\nimport os\n#endif\n", permitted: Self.tagging)
                == ["2: import os"])
        #expect(Boundary.importRuleViolations(in: tagging, permitted: Self.crypto) == ["2: import NaturalLanguage", "3: import os"])
        // An app framework is never allowed, and FRUSCoreKit's own modules belong to its table alone.
        #expect(Boundary.importRuleViolations(in: "import SwiftUI\n", permitted: Self.tagging, anywhere: ["Testing"])
                == ["1: import SwiftUI"])
        #expect(Boundary.importRuleViolations(in: "#if canImport(SourceNoteKit)\nimport SourceNoteKit\n#endif\n",
                                             permitted: Self.sqlite) == ["2: import SourceNoteKit"])
        // A suite that both compilers build imports the kit in the package and the app in Xcode's branch,
        // which the suites' filter leaves out, and nothing else: the line after it, or before, is read.
        let suite = "import Testing\n#if SWIFT_PACKAGE\n@testable import WordCloudKit\n#else\n@testable import FRUSExplorer\n#endif\n"
        #expect(Boundary.importRuleViolations(in: suite, permitted: [:], anywhere: ["Testing", "WordCloudKit"])
                == ["5: @testable import FRUSExplorer"])
        #expect(Self.suiteImportViolations(in: suite, permitted: [:], anywhere: ["Testing", "WordCloudKit"]).isEmpty)
        #expect(Self.suiteImportViolations(in: suite + "import SwiftUI\n", permitted: [:], anywhere: ["Testing", "WordCloudKit"])
                == ["7: import SwiftUI"])
        #expect(Self.suiteImportViolations(in: "import SwiftUI\n#if !SWIFT_PACKAGE\n@testable import FRUSExplorer\n#endif\n",
                                           permitted: [:], anywhere: []) == ["1: import SwiftUI"])
        // A dependency's guarded modules are its dependants' suites' too: TEIHeaderKit's parser suites live in
        // ManifestGeneratorTests. A core with no guarded module of its own shows it, since ManifestGeneratorCore has both of
        // TEIHeaderKit's in its own row (L211).
        let bare = Self.core("ACore", suites: "ACoreTests", dependencies: ["TEIHeaderKit"], declares: "ACoreRunner")
        #expect(bare.guarded.isEmpty)
        #expect(Self.suitesGuarded(bare)["FoundationXML"]?.condition == "canImport(FoundationXML)")
        #expect(Self.suiteImportViolations(in: "#if canImport(FoundationXML)\nimport FoundationXML\n#endif\n",
                                           permitted: Self.suitesGuarded(bare), anywhere: []).isEmpty)
        // A kit's own are its suites' as well.
        let manifest = try #require(Self.kit(named: "ManifestGeneratorCore"))
        #expect(Self.suitesGuarded(manifest)["FoundationNetworking"]?.condition == "canImport(FoundationNetworking)")
        // A dependency with suites of its own keeps its guarded modules to them: WordCloudKit's tagging
        // modules are not the cloud-vector generator's suites'.
        let cloud = try #require(Self.kit(named: "CloudVectorsGeneratorCore"))
        #expect(Self.suitesGuarded(cloud)["NaturalLanguage"] == nil)
        #expect(Self.suiteImportViolations(in: "#if canImport(NaturalLanguage)\nimport NaturalLanguage\n#endif\n",
                                           permitted: Self.suitesGuarded(cloud), anywhere: [])
                == ["2: import NaturalLanguage"])
    }
}
