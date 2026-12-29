// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - SystemErrorTextTests

/// No screen shows an error's own text, and the log gets a domain and a code (row L198, issue 2403).
///
/// ## The defect it stops
/// 78 places read `error.localizedDescription` on `v2` at `c43039b7`, and gave a reader whatever was thrown there. For an
/// error of the system's or of SQLite's that is "The operation couldn’t be completed. (NSSQLiteErrorDomain error 13.)".
///
/// ## What the scan reads
/// The code of every Swift file under `FRUSExplorer/` and `FRUSCoreKit/`, and the code inside each interpolation, for an
/// error's text by any of its names: `localizedDescription` and its two neighbors, `String(describing:)` of an error, an
/// error interpolated as it is, and AppKit's own alerts for one. A `print` is passed over, since it's compiled for a debug
/// build alone. A logger's line isn't: anyone who has the device can read it.
///
/// `phase = .error(error.localizedDescription)` looks like a log call, and two of the 78 were missed for it, so a line is
/// passed over by the name of the call around it, and never by a word in it.
///
/// ## When it fails
/// - **A new place.** Give the reader a sentence: what failed, and what to do (`FailureWords.sentence(for:_:otherwise:)`).
///   Put the error in the log with `FailureWords.note(_:_:)`. Never list it.
/// - **A stale entry.** The place is gone, or there are fewer: delete the entry, or lower its count.
///
/// ## What it can't see
/// An error under another name than those in `SystemErrorTextScan.names`, and a sentence that isn't true of what can reach
/// it.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198, issue 2403): initial implementation
@Suite("No screen shows an error's own text (row L198, issue 2403)")
struct SystemErrorTextTests {

    /// The places that may read it, by file: how many, and why no reader meets the text. **Only shrinks.**
    static let allowed: [String: (count: Int, why: String)] = [
        "../FRUSCoreKit/Search/IndexingPipeline.swift":
            (4, "log lines of the index's own errors, whose text is SQLite's and names a table, and no file"),
        "App/CSUserQueryEvalRunner.swift": (1, "a developer's measurement, which writes a file of its own"),
        "App/SemanticEncoderFootprintRunner.swift": (1, "a developer's measurement, which writes a file of its own"),
        "Diagnostics/CloudKitErrorInspector.swift": (1, "looks for a schema's identifiers in iCloud's text, and keeps those alone"),
        "Semantic/SemanticModelFetcher.swift": (2, "kept in the error; the screen says AppState.describeModelError's sentence"),
        "Semantic/SemanticQuerySearcher+App.swift": (1, "kept in the error; the screen says that the search didn't run"),
        "Semantic/SemanticShardFetcher.swift": (2, "kept in the error, which no screen reads"),
        "Semantic/SemanticShardStore.swift": (1, "kept in the error, which no screen reads"),
        "Summarization/BackgroundSummarizationService.swift": (1, "for the debug build's probe"),
        "Summarization/SummarizationBackgroundProbe.swift": (1, "for the debug build's probe"),
    ]

    @Test("Each place that reads an error's own text is one of the few listed, with why no reader meets it")
    func noErrorTextReachesAReader() throws {
        var found: [String: [SystemErrorTextScan.Hit]] = [:]
        let files = try CodingStandardsAuditTests.lexedAppSources()
        for (path, lexed) in files {
            let hits = SystemErrorTextScan.hits(in: lexed)
            if !hits.isEmpty { found[path] = hits }
        }
        #expect(files.count > 600, "read \(files.count) Swift files: the scan is broken, not the tree clean")
        for (path, hits) in found.sorted(by: { $0.key < $1.key }) {
            let allowed = Self.allowed[path]?.count ?? 0
            #expect(hits.count <= allowed, """
                \(path) reads an error's own text in \(hits.count) places, and \(allowed) are allowed. What it says can be the \
                system's. Say what failed and what to do instead (FailureWords.sentence(for:_:otherwise:)), and put the \
                error in the log with FailureWords.note(_:_:):
                \(hits.map { "line \($0.line): \($0.what)" }.joined(separator: "\n"))
                """)
        }
        let stale = Self.allowed.filter { (found[$0.key]?.count ?? 0) < $0.value.count }.map { path, entry in
            "\(path): \(entry.count) listed, \(found[path]?.count ?? 0) found"
        }
        #expect(stale.isEmpty, "the list allows more than there are. Lower it: \(stale.sorted().joined(separator: "; "))")
    }

    /// An error with a sentence of the app's is a `ReadableError`: one that is a `LocalizedError` alone keeps its sentence
    /// from every screen, since `FailureWords` can't tell it from the system's.
    @Test("Each of the app's errors that has a sentence is a ReadableError")
    func eachSentenceIsReadable() throws {
        let declaration = try NSRegularExpression(pattern: #"\b(?:enum|struct|class|extension)\s+[\w.]+\s*:[^{]*\bLocalizedError\b"#)
        let readable = try NSRegularExpression(pattern: #"\b(?:enum|struct|class)\s+[\w.]+\s*:[^{]*\bReadableError\b"#)
        var others: [String] = [], count = 0
        for (path, lexed) in try CodingStandardsAuditTests.lexedAppSources() {
            let code = String(decoding: lexed.masked, as: UTF8.self)
            let whole = NSRange(code.startIndex..., in: code)
            count += readable.numberOfMatches(in: code, range: whole)
            others += declaration.matches(in: code, range: whole).compactMap { match in
                Range(match.range, in: code).map { "\(path): \(code[$0])" }
            }
        }
        #expect(others.isEmpty, "make each a ReadableError: \(others.joined(separator: "; "))")
        // The 19 of 1.1.1's, and those that row L198 added.
        #expect(count >= 19, "\(count) ReadableErrors found: the scan is broken, not the tree clean")
    }

    /// One fixture for the scan's rule.
    struct Fixture: CustomTestStringConvertible, Sendable {
        let testDescription: String
        let source: String
        let hits: Int
    }

    static let fixtures: [Fixture] = [
        Fixture(testDescription: "a screen's own property", source: "loadError = error.localizedDescription", hits: 1),
        Fixture(testDescription: "a case named error, which isn't a log", source: "phase = .error(error.localizedDescription)", hits: 1),
        Fixture(testDescription: "inside a sentence",
                source: #"let a = String(localized: "a", defaultValue: "The export failed: \(error.localizedDescription)")"#, hits: 1),
        Fixture(testDescription: "an error interpolated as it is", source: #"message = "Failed: \(error)""#, hits: 1),
        Fixture(testDescription: "described", source: "failure = String(describing: error)", hits: 1),
        Fixture(testDescription: "a public log line",
                source: #"logger.error("no index: \(error.localizedDescription, privacy: .public)")"#, hits: 1),
        Fixture(testDescription: "AppKit's alert for an error", source: "NSAlert(error: error).runModal()", hits: 1),
        Fixture(testDescription: "a debug build's print", source: #"print("[A] failed: \(error.localizedDescription) \(error)")"#, hits: 0),
        Fixture(testDescription: "a comment that names it", source: "// error.localizedDescription", hits: 0),
        Fixture(testDescription: "words that name it", source: #"let a = "error.localizedDescription""#, hits: 0),
        Fixture(testDescription: "the app's own sentence", source: "FailureWords.sentence(for: error, \"Saving\") { _ in said }", hits: 0),
        Fixture(testDescription: "a type described", source: "String(describing: type(of: error))", hits: 0),
        Fixture(testDescription: "a count named errors", source: #"let a = "\(errors) errors""#, hits: 0),
    ]

    @Test("The scan's rule", arguments: fixtures)
    func rule(_ fixture: Fixture) {
        let hits = SystemErrorTextScan.hits(in: CodingStandardsAuditTests.LexedSource(fixture.source))
        #expect(hits.count == fixture.hits, "\(hits.map(\.what))")
    }
}

// MARK: - SystemErrorTextScan

/// Where a file's code reads an error's own text.
enum SystemErrorTextScan {

    /// One place.
    struct Hit {
        /// The 1-based line.
        let line: Int
        /// The code that reads it.
        let what: String
    }

    /// The names an error goes by.
    static let names = "(?:self\\.)?(?:error|err|failure|underlying|cause|nsError)"

    /// An error's text, by any of its names in Foundation and AppKit.
    static let pattern = try! NSRegularExpression(pattern:
        #"\.localized(?:Description|FailureReason|RecoverySuggestion)\b"#
        + #"|String\(\s*(?:describing|reflecting):\s*"# + names + #"\s*\)"#
        + #"|NSAlert\(error:|\bpresentError\("#)

    /// An interpolation of an error and nothing else, with or without a log's privacy.
    static let interpolated = try! NSRegularExpression(pattern: #"^\s*"# + names + #"\s*(?:,[^)]*)?$"#)

    /// Each place in `lexed` that isn't a `print`'s.
    static func hits(in lexed: CodingStandardsAuditTests.LexedSource) -> [Hit] {
        let code = String(decoding: lexed.masked, as: UTF8.self)
        func isPrinted(_ offset: Int) -> Bool {
            CodingStandardsAuditTests.IOSClickScan.enclosingCalls(of: offset, in: lexed, limit: 4).contains("print")
        }
        var hits: [Hit] = []
        for match in pattern.matches(in: code, range: NSRange(code.startIndex..., in: code)) {
            guard let range = Range(match.range, in: code) else { continue }
            let offset = code.utf8.distance(from: code.startIndex, to: range.lowerBound)
            guard !isPrinted(offset) else { continue }
            hits.append(Hit(line: code.utf8.prefix(offset).reduce(1) { $1 == 0x0A ? $0 + 1 : $0 }, what: String(code[range])))
        }
        for literal in lexed.literals {
            for case .interpolation(let inside) in literal.segments
            where interpolated.firstMatch(in: inside, range: NSRange(inside.startIndex..., in: inside)) != nil {
                guard !isPrinted(literal.range.lowerBound) else { continue }
                hits.append(Hit(line: literal.line, what: "\\(\(inside))"))
            }
        }
        return hits.sorted { $0.line < $1.line }
    }
}

// MARK: - LoggedPathTests

/// No line the app logs gives a file's name or a folder's path to anyone who reads the log (row L198).
///
/// On a Mac a path has the account's name in it, and a file's name can be the reader's own. Six lines gave one as the index
/// opened. `privacy: .private` keeps it for a developer with Xcode attached, and for a web host's own log, which holds no
/// reader's names.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@Suite("No log line gives a path in public (row L198)")
struct LoggedPathTests {

    /// A URL's path or name, given to a log in public.
    static let path = try! NSRegularExpression(
        pattern: #"\.(?:path(?:\(\))?|absoluteString|relativePath|lastPathComponent)\s*,\s*privacy:\s*\.public"#)

    @Test("No path or file name is logged in public, in the app or in the code it shares")
    func noPathInPublic() throws {
        let root = CodingStandardsAuditTests.copyScanSourceRoot.deletingLastPathComponent()
        var read = 0
        var found: [String] = []
        for folder in ["FRUSExplorer", "FRUSCoreKit", "FTS5Store", "SemanticVectorsKit", "SourceNoteKit", "TEIHeaderKit", "WordCloudKit"] {
            let files = try FileManager.default.subpathsOfDirectory(atPath: root.appendingPathComponent(folder).path)
            for file in files.sorted() where file.hasSuffix(".swift") {
                read += 1
                let source = try String(contentsOf: root.appendingPathComponent(folder).appendingPathComponent(file), encoding: .utf8)
                for (index, line) in source.components(separatedBy: "\n").enumerated()
                where Self.path.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil {
                    found.append("\(folder)/\(file):\(index + 1)")
                }
            }
        }
        #expect(read > 500, "read \(read) files: the scan is broken, not the tree clean")
        #expect(found.isEmpty, "a path or a file's name is logged in public. Make it private, or leave it out: \(found)")
        // What it finds, and what it leaves alone.
        for (line, isFound) in [(#"logger.info("At \(url.path, privacy: .public)")"#, true),
                                (#"logger.info("At \(url.lastPathComponent, privacy: .public)")"#, true),
                                (#"logger.info("At \(url.path, privacy: .private)")"#, false),
                                (#"logger.info("For \(volumeId, privacy: .public)")"#, false)] {
            #expect((Self.path.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil) == isFound, "\(line)")
        }
    }
}

// MARK: - StraightApostropheTests

/// The app's text has curly apostrophes, as the rest of it has (row L198, issue 2404).
///
/// ## What the scan reads
/// The text a reader is shown, under `FRUSExplorer/` and `FRUSCoreKit/`: a `defaultValue:`, a `String(localized:)` that is
/// its own key, and what a SwiftUI view or modifier is given. An apostrophe is straight where it stands between two letters,
/// or after a plural's *s*.
///
/// ## What it can't see
/// A plain literal that reaches a view by another way, as the Research Guide's pages and Source Explorer's reasons do. The
/// Archives Visit's packet is one, and is written with straight marks throughout, since it's plain text for an email.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198, issue 2404): initial implementation. It found the issue's 21 and four more, one of them in a
///          text of several lines, which a search for the mark had missed
@Suite("The app's text has curly apostrophes (row L198, issue 2404)")
struct StraightApostropheTests {

    /// A straight apostrophe between two letters, or after an *s* that ends a word.
    static let straight = try! NSRegularExpression(pattern: #"(?<=[A-Za-z])'(?=[A-Za-z])|(?<=s)'(?=\s)"#)

    /// Whether `literal` is text a reader is shown.
    static func isShown(_ literal: CodingStandardsAuditTests.LexedSource.Literal) -> Bool {
        CodingStandardsAuditTests.CopyChecks.isShownText(literal)
            || (literal.callee == "String" && literal.keyIndex == nil && literal.catalogText.contains(" "))
    }

    @Test("No text a reader is shown has a straight apostrophe")
    func apostrophesAreCurly() throws {
        var read = 0
        var found: [String] = []
        for (path, lexed) in try CodingStandardsAuditTests.lexedAppSources() {
            for literal in lexed.literals where Self.isShown(literal) {
                read += 1
                let text = literal.catalogText
                guard Self.straight.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil else { continue }
                found.append("\(path), line \(literal.line): \(text.prefix(90))")
            }
        }
        #expect(read > 5_000, "read \(read) texts: the scan is broken, not the tree clean")
        #expect(found.isEmpty, "\(found.count) text(s) have a straight apostrophe. Make it ’:\n\(found.joined(separator: "\n"))")
    }

    @Test("The rule", arguments: [
        (#"Text("the reader's note")"#, true), (#"Text("the volumes' people")"#, true),
        (#"String(localized: "It isn't here")"#, true), (#"String(localized: "a.b", defaultValue: "It isn’t here")"#, false),
        (#"Text("said ‘Berlin’ and 'Cuba'")"#, false), (#"print("the reader's note")"#, false),
    ])
    func rule(_ source: String, _ isStraight: Bool) {
        let lexed = CodingStandardsAuditTests.LexedSource(source)
        let hits = lexed.literals.filter { literal in
            let text = literal.catalogText
            return Self.isShown(literal) && Self.straight.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        }
        #expect(!hits.isEmpty == isStraight)
    }
}
