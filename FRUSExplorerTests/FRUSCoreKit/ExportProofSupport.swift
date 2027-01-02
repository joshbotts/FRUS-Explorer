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
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - The export proofs' support (row Copy-1)
//
// A proof is an export's finished text: what a reader gets on a figure's plate and at the head of its CSV, written
// under a fixed host to a markdown file in `Docs/EditableContent/Proofs/`, each paragraph with the keys of the strings
// it was built from. The owner reviews that text rather than the templates (`Planning/App-Copy-Strategy-2026-12-04.md`,
// §3.2). Both runs build every proof and compare it with the committed file, and fail on a difference, printing it.
// Only the package's run writes, so `swift test --filter ExportProofTests` is the one command that rewrites them.
//
// The proofs are Apple's rendering, its dates and its number formats, so they are compiled only where Darwin is: FRUS
// Explorer Light's Linux run skips them rather than failing on a format its Foundation writes differently.
//
// Version history:
//   1.0 — 2026-12-05 (row Copy-1): initial implementation
//   1.1 — 2026-12-07 (row Copy-3): a short plate's proof says where the file's metadata holds the method
//   1.2 — 2026-12-13 (row L126, #2213 and #2216): a proof says how a CSV's file holds a line of its method, and lists
//          the lines only a figure's method holds; a key is found where the app sets the comma or the period that
//          follows a name inside the name's closing quotation mark; and a string isn't named for a longer one's sentence
//   1.3 — 2026-12-17 (row L129): a key is found where the value closes the quotation mark itself, “%@”., and the app
//          sets the period inside it or drops it after a name that ends in a mark

#if canImport(Darwin)

// MARK: - ExportProof

/// The fixed host every proof is written under, and where the proofs live.
enum ExportProof {

    /// English (United States), the locale a proof's counts and dates are written in.
    static let locale = Locale(identifier: "en_US")

    /// Coordinated Universal Time.
    static let timeZone: TimeZone = .gmt

    /// The Gregorian calendar, in UTC.
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = locale
        return calendar
    }

    /// FRUS Explorer 1.1, in English (United States), the Gregorian calendar and UTC.
    static var host: AnalyticsProvenance.Host {
        AnalyticsProvenance.Host(appVersion: "1.1", locale: locale, calendar: calendar, timeZone: timeZone)
    }

    /// 5 December 2026 at 12:00 UTC, when every proof's export was taken.
    static let exportDate = Date(timeIntervalSince1970: 1_796_472_000)

    /// The repository, from this file's place in it.
    static var repository: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    /// `Docs/EditableContent/Proofs/`.
    static var folder: URL { repository.appendingPathComponent("Docs/EditableContent/Proofs") }

    /// The command that rewrites the proofs.
    static let rewriteCommand = "swift test --filter ExportProofTests"

    /// `text` with the narrow and the ordinary no-break space a date format sets written as spaces, so a proof reads
    /// the same from macOS and from the iOS simulator.
    static func normalized(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: "\u{00A0}", with: " ")
    }

    /// `provenance` as exported at the proofs' fixed date.
    static func stamped(_ provenance: AnalyticsProvenance) -> AnalyticsProvenance {
        var stamped = provenance
        stamped.exportDate = exportDate
        return stamped
    }

    /// Compares `text` with the committed proof `name` and records a difference as an issue. The package's run writes
    /// `text` over the committed file when they differ, so the next run passes and `git diff` shows the change.
    /// - Parameters:
    ///   - text: The proof as the builders print it now.
    ///   - name: The proof's file name in `Docs/EditableContent/Proofs/`.
    ///   - sourceLocation: Where the issue is recorded.
    static func check(_ text: String, file name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let url = folder.appendingPathComponent(name)
        let committed = (try? String(contentsOf: url, encoding: .utf8)).map(normalized)
        guard committed != text else { return }
        let difference = committed.map { lineDifference(from: $0, to: text) }
            ?? "There is no committed proof at \(url.path)."
        #if SWIFT_PACKAGE
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let wrote = (try? text.write(to: url, atomically: true, encoding: .utf8)) != nil
        let action = wrote
            ? "This run has rewritten it: read `git diff Docs/EditableContent/Proofs/\(name)`, and commit it with the change that moved it."
            : "This run could not write it."
        #else
        let action = "Run `\(rewriteCommand)` from the repository to rewrite it, read its diff, and commit it with the change that moved it."
        #endif
        Issue.record(Comment(rawValue: """
            The proof \(name) is not what the export prints now. A change to an export's text, or to a bundled file a \
            proof reads, owes its proofs. \(action)
            \(difference)
            """), sourceLocation: sourceLocation)
    }

    /// The lines that differ between two texts, old and new, at most forty of each.
    private static func lineDifference(from old: String, to new: String) -> String {
        let oldLines = old.components(separatedBy: "\n")
        let newLines = new.components(separatedBy: "\n")
        let removed = oldLines.filter { !Set(newLines).contains($0) }
        let added = newLines.filter { !Set(oldLines).contains($0) }
        let removedText = removed.prefix(40).map { "- " + $0 }.joined(separator: "\n")
        let addedText = added.prefix(40).map { "+ " + $0 }.joined(separator: "\n")
        return "Committed lines no longer printed (\(removed.count)):\n\(removedText)\nLines printed now and not committed (\(added.count)):\n\(addedText)"
    }
}

// MARK: - ExportProofString

/// One string a proof's text can be built from: its key, its default value, and the file that declares it.
struct ExportProofString: Sendable, Equatable {
    /// The key, as `String(localized:)` names it.
    let key: String
    /// The default value, the English text the app ships.
    let value: String
    /// The file that declares it, by its path in the repository.
    let file: String
}

// MARK: - ExportProofStrings

/// The kit's strings, read from its source: the package's run reads no app source, so the app's strings come from
/// `ExportProofAppStrings` instead, which Xcode's run holds to the app.
enum ExportProofStrings {

    /// Every `localized:` key with a `defaultValue:` in a Swift file under `FRUSCoreKit/`, read once.
    static let kit: [ExportProofString] = read(folder: "FRUSCoreKit")

    /// The kit's strings declared in `files`, each a path in the repository or a folder's path ending in `/`.
    static func kit(in files: [String]) -> [ExportProofString] {
        kit.filter { string in
            files.contains { $0.hasSuffix("/") ? string.file.hasPrefix($0) : string.file == $0 }
        }
    }

    /// The pairs in every Swift file under `folder`, each with its file's path in the repository.
    static func read(folder: String) -> [ExportProofString] {
        let root = ExportProof.repository.standardizedFileURL
        let base = root.appendingPathComponent(folder)
        guard let files = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil) else { return [] }
        var strings: [ExportProofString] = []
        for case let url as URL in files where url.pathExtension == "swift" {
            guard let source = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let path = String(url.standardizedFileURL.path.dropFirst(root.path.count + 1))
            strings += pairs(in: source, file: path)
        }
        return strings.sorted { ($0.file, $0.key, $0.value) < ($1.file, $1.key, $1.value) }
    }

    /// The `localized: "…", defaultValue: "…"` pairs in `source`, in order. A default written as a multi-line literal
    /// (`"""`) is not read: no export sets one.
    static func pairs(in source: String, file: String) -> [ExportProofString] {
        let pattern = #"localized:\s*"((?:[^"\\\n]|\\.)*)"\s*,\s*defaultValue:\s*"((?:[^"\\\n]|\\.)*)""#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let text = source as NSString
        return regex.matches(in: source, range: NSRange(location: 0, length: text.length)).map { match in
            ExportProofString(key: unescaped(text.substring(with: match.range(at: 1))),
                              value: unescaped(text.substring(with: match.range(at: 2))), file: file)
        }
    }

    /// A Swift string literal's contents with its escapes read: `\"`, `\\`, `\n`, `\t`, `\r`, `\0` and `\u{…}`. An
    /// interpolation, `\(…)`, is read as `%@`, any text, as a format specifier is (row Copy-5: the collection and trip
    /// packet strings interpolate their values where the analytics strings format them).
    static func unescaped(_ literal: String) -> String {
        var result = ""
        var characters = literal.makeIterator()
        while let character = characters.next() {
            guard character == "\\" else {
                result.append(character)
                continue
            }
            guard let escaped = characters.next() else { break }
            switch escaped {
            case "n": result.append("\n")
            case "t": result.append("\t")
            case "r": result.append("\r")
            case "0": result.append("\0")
            case "(":
                var depth = 1
                while depth > 0, let next = characters.next() {
                    if next == "(" { depth += 1 } else if next == ")" { depth -= 1 }
                }
                result.append("%@")
            case "u":
                var hex = ""
                _ = characters.next()
                while let digit = characters.next(), digit != "}" { hex.append(digit) }
                if let value = UInt32(hex, radix: 16), let scalar = Unicode.Scalar(value) {
                    result.unicodeScalars.append(scalar)
                }
            default: result.append(escaped)
            }
        }
        return result
    }
}

// MARK: - ExportProofKeyMatcher

/// Finds the strings a printed paragraph was built from.
///
/// A default value is read as a pattern, each format specifier standing for any text (`%@`) or a number (`%lld`), and
/// each interpolation (`\(…)`) for any text. A paragraph lists, in the order they appear in it, the keys of every value
/// that is one of its segments whole (a facts line's parts between ` · `, a CSV field's name and value), or that is
/// found in it and has at least three words of its own. A value of one short word, such as "%@ volumes", is listed only
/// where it is a segment whole. Keys that share one value are listed together, joined with ` = `.
///
/// Four rules keep a value from being listed for text it did not write. A value that lies wholly inside the words of
/// another value found in the paragraph is that value's text: "Department of State" inside the credit, "Scope" inside
/// a caveat that opens "Scope:". A value that opens on a text placeholder is found inside a paragraph only where the
/// placeholder holds a short value, from a digit, a capital or a quotation mark, at the start of a sentence, a clause
/// or an item of a list: "%@ in the series" is not the end of "the busiest day in the series". And glue, fewer than two
/// words of its own beside one text placeholder or more ("%1$@ and %2$@", "Documents %@"), is a segment whole only
/// where each placeholder holds a short value with no sentence break in it.
///
/// Nor is a value listed whose own words all stand in another's, which has more of them: "This figure only colors the
/// %1$@." is found in "…colors the %1$@, and shows %2$@ of them.", and wrote none of it (row L126). Each place a value
/// fits is judged by itself, and the value is listed at the first that no other explains: "%1$@ of %2$@" fits both
/// parts of "963 of 963 documents indexed on this device · 140 of 1,000 terms drawn", and wrote the second; and "%1$@
/// wrote the headnote to %2$@." wrote Jane Doe's sentence, after the one that opens "Apple Intelligence wrote".
///
/// A comma or a period that follows a text placeholder may stand inside the quotation mark that closes the
/// placeholder's text, where the app sets it (`SemanticMapPlateScope.insideQuotes`): "the %1$@, and shows %2$@ of them"
/// is printed "the working corpus “Berlin,” and shows 1 of them" (row L126). Where the value closes the quotation mark
/// itself, the mark after it may stand inside it, or not at all after a name that ends in a question mark, an
/// exclamation point or, for a period, a period: "the working corpus “%@”." is printed "the working corpus “Berlin,
/// the blockade, etc.”" (row L129).
struct ExportProofKeyMatcher {

    /// One default value, the keys that carry it, and its patterns.
    private struct Template {
        /// The keys with this value.
        let keys: [String]
        /// The value as a pattern for a whole segment.
        let whole: NSRegularExpression
        /// The value as a pattern found anywhere in a paragraph, when it has at least three words of its own.
        let part: NSRegularExpression?
        /// Its first stretch of text with a letter in it, which places a match found in a paragraph.
        let firstLiteral: String
        /// Whether each placeholder, in order, stands for text rather than a number.
        let isText: [Bool]
        /// Whether the value is glue: fewer than two words of its own between two or more text placeholders.
        let isGlue: Bool
    }

    /// A value found in a paragraph.
    private struct Hit {
        /// Where it is placed in the paragraph, for the order the keys are listed in.
        let offset: Int
        /// Its keys, joined with ` = `.
        let label: String
        /// The text it matched, in the paragraph.
        let range: NSRange
        /// The text each placeholder holds, in the paragraph.
        let captures: [NSRange]

        /// The stretches of `range` that are the value's own words: its range less what its placeholders hold.
        var ownText: [NSRange] {
            var stretches: [NSRange] = []
            var cursor = range.location
            for capture in captures.filter({ $0.location != NSNotFound }).sorted(by: { $0.location < $1.location }) {
                if capture.location > cursor {
                    stretches.append(NSRange(location: cursor, length: capture.location - cursor))
                }
                cursor = max(cursor, capture.location + capture.length)
            }
            if cursor < range.location + range.length {
                stretches.append(NSRange(location: cursor, length: range.location + range.length - cursor))
            }
            return stretches
        }
    }

    /// A format specifier: `%@`, `%1$@`, `%lld`, `%2$lld`, `%d`, `%.1f`, `%%`.
    private static let specifier = try? NSRegularExpression(
        pattern: #"%(?:[0-9]+\$)?(?:@|lld|ld|llu|lu|d|i|u|\.[0-9]+f|f|%)"#)

    /// Where a value that opens on a text placeholder may begin inside a paragraph: at its start, or after the end of a
    /// sentence or clause (a lower-case letter, a digit or a closing mark, then `.`, `!`, `?`, `;` or `:` and a space,
    /// so "U.S. " and "F. " are not ends), a comma, a dash, an opening parenthesis, "and" or "or".
    private static let itemStart = #"(?:^|(?<=[a-z0-9’”)][.!?;:] )|(?<=, )|(?<=— )|(?<=\()|(?<=and )|(?<=or ))"#

    /// A sentence break inside a placeholder's text, read as `itemStart` reads one.
    private static let sentenceBreak = try? NSRegularExpression(pattern: #"[a-z0-9’”)][.!?;:] "#)

    /// The longest short value a glue value's placeholder, or an opening placeholder found in a paragraph, may hold.
    private static let shortValue = 48

    /// The values, in the order first met.
    private let templates: [Template]

    /// A matcher over `strings`.
    /// - Parameter strings: The strings a proof's text can be built from.
    init(strings: [ExportProofString]) {
        var keysByValue: [String: [String]] = [:]
        var order: [String] = []
        for string in strings {
            if keysByValue[string.value] == nil { order.append(string.value) }
            if !(keysByValue[string.value] ?? []).contains(string.key) {
                keysByValue[string.value, default: []].append(string.key)
            }
        }
        templates = order.compactMap { Self.template($0, keys: keysByValue[$0] ?? []) }
    }

    /// `value` as a template, or `nil` when it has no word of its own and a text placeholder: such a value ("%1$@ —
    /// %2$@") would be found in almost anything.
    private static func template(_ value: String, keys: [String]) -> Template? {
        guard let specifier else { return nil }
        let text = value as NSString
        var pattern = ""
        var literals: [String] = []
        var isText: [Bool] = []
        var cursor = 0
        for match in specifier.matches(in: value, range: NSRange(location: 0, length: text.length)) {
            let literal = text.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            pattern += literalPattern(literal, afterText: isText.last == true)
            literals.append(literal)
            let spec = text.substring(with: match.range)
            if spec == "%%" {
                pattern += "%"
            } else if spec.hasSuffix("@") {
                pattern += "(.+?)"
                isText.append(true)
            } else if spec.hasSuffix("f") {
                pattern += "(-?[0-9]+(?:\\.[0-9]+)?)"
                isText.append(false)
            } else {
                pattern += "(-?[0-9]+)"
                isText.append(false)
            }
            cursor = match.range.location + match.range.length
        }
        let tail = text.substring(from: cursor)
        pattern += literalPattern(tail, afterText: isText.last == true)
        literals.append(tail)
        let words = literals.joined(separator: " ")
            .split { !$0.isLetter && $0 != "’" && $0 != "'" }
            .filter { $0.count >= 2 }
            .count
        let textPlaceholders = isText.filter { $0 }.count
        guard words >= 1 || (!isText.isEmpty && textPlaceholders == 0),
              let whole = try? NSRegularExpression(pattern: "^" + pattern + "$") else { return nil }
        var part: NSRegularExpression?
        if words >= 3 {
            if literals.first == "", isText.first == true {
                // An opening placeholder holds a short value at the start of a sentence, a clause or an item.
                let rest = String(pattern.dropFirst("(.+?)".count))
                part = try? NSRegularExpression(
                    pattern: itemStart + "([0-9A-Z“‘(][^;:!?]{0,\(shortValue - 1)}?)" + rest)
            } else {
                part = try? NSRegularExpression(pattern: pattern)
            }
        }
        let first = literals.first { $0.contains { $0.isLetter } } ?? ""
        // Glue, and since row Copy-5 a value of one word and a text placeholder ("Documents %@"), which would otherwise
        // be any segment that opens with its word.
        return Template(keys: keys, whole: whole, part: part, firstLiteral: first, isText: isText,
                        isGlue: words < 2 && textPlaceholders >= 1)
    }

    /// A value's own text as a pattern: after a text placeholder, its opening comma or period stands as it is or inside
    /// the quotation mark that closes the placeholder's text. Where the text opens with that quotation mark and then a
    /// comma or a period, the mark stands as it is, inside the quotation mark, or not at all after a name that ends in
    /// a question mark, an exclamation point or, for a period, a period, as `SemanticMapPlateScope.insideQuotes` sets it.
    private static func literalPattern(_ literal: String, afterText: Bool) -> String {
        let characters = Array(literal)
        if afterText, characters.count >= 2, characters[0] == "”", characters[1] == "," || characters[1] == "." {
            let mark = NSRegularExpression.escapedPattern(for: String(characters[1]))
            let ends = characters[1] == "." ? "[.?!]" : "[?!]"
            return "(?:”\(mark)|\(mark)”|(?<=\(ends))”)"
                + NSRegularExpression.escapedPattern(for: String(characters.dropFirst(2)))
        }
        guard afterText, let mark = literal.first, mark == "," || mark == "." else {
            return NSRegularExpression.escapedPattern(for: literal)
        }
        let escaped = NSRegularExpression.escapedPattern(for: String(mark))
        return "(?:\(escaped)”|\(escaped))" + NSRegularExpression.escapedPattern(for: String(literal.dropFirst()))
    }

    /// Whether each text placeholder of `match` in `text` holds a short value with no sentence break in it.
    private static func holdsShortValues(_ match: NSTextCheckingResult, in text: NSString, isText: [Bool]) -> Bool {
        for (index, holdsText) in isText.enumerated() where holdsText {
            let range = match.range(at: index + 1)
            guard range.location != NSNotFound else { continue }
            let held = text.substring(with: range)
            if range.length > shortValue { return false }
            let whole = NSRange(location: 0, length: (held as NSString).length)
            if sentenceBreak?.firstMatch(in: held, range: whole) != nil { return false }
        }
        return true
    }

    /// The keys of the strings `paragraph` was built from, in the order they appear in it.
    /// - Parameters:
    ///   - paragraph: The paragraph as printed.
    ///   - segments: Its parts that a string may be whole, in order; the paragraph itself when it has none.
    /// - Returns: Each value's keys, joined with ` = `.
    func keys(in paragraph: String, segments: [String]) -> [String] {
        let text = paragraph as NSString
        var placed: [(segment: String, offset: Int)] = []
        var searchFrom = 0
        for segment in segments {
            let range = text.range(of: segment, options: [],
                                   range: NSRange(location: searchFrom, length: text.length - searchFrom))
            placed.append((segment, range.location == NSNotFound ? 0 : range.location))
            if range.location != NSNotFound { searchFrom = range.location + range.length }
        }
        // A value may also be the paragraph whole, when the paragraph was split into segments.
        if segments != [paragraph] { placed.append((paragraph, 0)) }
        // Every place each value fits, the surest first: the segments it is whole, then the places it is found in the
        // paragraph.
        var found: [Hit] = []
        for template in templates {
            let label = template.keys.joined(separator: " = ")
            found += placed.compactMap { Self.hit(template, label: label, whole: $0.segment, at: $0.offset) }
            guard let part = template.part else { continue }
            found += part.matches(in: paragraph, range: NSRange(location: 0, length: text.length)).map { match in
                let literal = template.firstLiteral.isEmpty
                    ? NSNotFound : text.range(of: template.firstLiteral, options: [], range: match.range).location
                return Hit(offset: literal == NSNotFound ? match.range.location : literal, label: label,
                           range: match.range, captures: (0..<template.isText.count).map { match.range(at: $0 + 1) })
            }
        }
        // A value that lies wholly inside another value's own words is that value's text, not a string of its own; and so
        // is one whose own words all stand in another's, where the other has more of them.
        let ownText = found.map { (label: $0.label, stretches: $0.ownText) }
        let kept = found.filter { hit in
            let own = hit.ownText
            return !ownText.contains { other in
                guard other.label != hit.label else { return false }
                return other.stretches.contains { $0.holds(hit.range) }
                    || (!own.isEmpty && own.length < other.stretches.length
                        && own.allSatisfy { stretch in other.stretches.contains { $0.holds(stretch) } })
            }
        }
        // Each value once, at the surest place left to it.
        var listed: Set<String> = []
        return kept.filter { listed.insert($0.label).inserted }
            .sorted { $0.offset == $1.offset ? $0.label < $1.label : $0.offset < $1.offset }.map(\.label)
    }

    /// `template` as the whole of `segment`, which stands at `offset` in its paragraph, or `nil` where it is not.
    private static func hit(_ template: Template, label: String, whole segment: String, at offset: Int) -> Hit? {
        let text = segment as NSString
        let all = NSRange(location: 0, length: text.length)
        guard let match = template.whole.firstMatch(in: segment, range: all),
              !template.isGlue || holdsShortValues(match, in: text, isText: template.isText) else { return nil }
        let captures = (0..<template.isText.count).map { index -> NSRange in
            let range = match.range(at: index + 1)
            return range.location == NSNotFound ? range : NSRange(location: range.location + offset, length: range.length)
        }
        return Hit(offset: offset, label: label, range: NSRange(location: offset, length: text.length),
                   captures: captures)
    }
}

private extension NSRange {
    /// Whether the whole of `other` lies inside this range.
    func holds(_ other: NSRange) -> Bool {
        location <= other.location && other.location + other.length <= location + length
    }
}

private extension [NSRange] {
    /// How much text these ranges cover between them, none of them overlapping.
    var length: Int { reduce(0) { $0 + $1.length } }
}

// MARK: - ExportProofDocument

/// A proof as it is written: markdown, each export's text in the order a reader meets it, and under each paragraph its
/// number, its role and its keys.
struct ExportProofDocument {

    /// The lines written so far.
    private(set) var lines: [String] = []
    /// Whether the proof has printed a CSV, over the first of which it says how a file holds a method line.
    private var hasCSV = false
    /// The matcher that names each paragraph's keys.
    private let matcher: ExportProofKeyMatcher

    /// A proof with its title and its opening paragraphs.
    /// - Parameters:
    ///   - title: What the proof is of.
    ///   - intro: What it holds and what it was built from, a paragraph each.
    ///   - strings: The strings its text can be built from.
    init(title: String, intro: [String], strings: [ExportProofString]) {
        matcher = ExportProofKeyMatcher(strings: strings)
        lines = ["# Proof: \(title)", "",
                 "<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `\(ExportProof.rewriteCommand)`, which rewrites it. -->",
                 ""]
        let host = "Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), "
            + "on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph "
            + "are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; "
            + "a string of one short word, such as a count's noun, is named only where it stands alone."
        for paragraph in intro + [host] { lines += [paragraph, ""] }
    }

    /// The proof as written, ending in a newline.
    var text: String { ExportProof.normalized(lines.joined(separator: "\n")).trimmingCharacters(in: .newlines) + "\n" }

    /// Starts a situation: a heading and what it is.
    mutating func situation(_ title: String, _ paragraphs: [String]) {
        lines += ["## \(title)", ""]
        for paragraph in paragraphs { lines += [paragraph, ""] }
    }

    /// Starts an export within a situation.
    mutating func export(_ title: String, _ paragraphs: [String] = []) {
        lines += ["### \(title)", ""]
        for paragraph in paragraphs { lines += [paragraph, ""] }
    }

    /// Writes a figure's plate, each paragraph quoted, and returns it for the CSV that follows.
    /// - Parameter provenance: The figure's statement.
    /// - Returns: The plate's paragraphs as printed.
    @discardableResult
    mutating func plate(_ provenance: AnalyticsProvenance) -> [String] {
        lines += ["#### The figure's plate", ""]
        let plate = ExportProof.stamped(provenance).plateLines(for: ExportProof.host)
        var printed: [String] = []
        for (index, line) in plate.enumerated() {
            let text = ExportProof.normalized(line.text)
            printed.append(text)
            let segments = line.role == .facts ? text.components(separatedBy: " · ") : [text]
            lines += ["> " + text, "", "¶\(index + 1) · \(Self.roleName(line.role))\(keyList(text, segments: segments))", ""]
        }
        // Row Copy-3 (D1): a short plate's method is in the file's own metadata, which a proof shows by saying where.
        if provenance.plate != nil {
            lines += ["The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, "
                      + "without their # marks) and “\(AnalyticsProvenance.appCredit(for: ExportProof.host))”.", ""]
        }
        return printed
    }

    /// Writes the caption an exported image prints under its title in place of a plate: one line, its segments
    /// joined by " · ".
    /// - Parameter text: The caption.
    mutating func caption(_ text: String) {
        let text = ExportProof.normalized(text)
        lines += ["#### The image's caption", "", "> " + text, "",
                  "¶1 · caption\(keyList(text, segments: text.components(separatedBy: " · ")))", ""]
    }

    /// Writes a text export as a reader meets it: each block between blank lines a paragraph, quoted line for line,
    /// under its number and the keys of the strings its lines were built from (row Copy-5: a surface that is not a
    /// figure gets a proof, decision 637).
    /// - Parameters:
    ///   - text: The export's text.
    ///   - heading: A part of the export, as the proof names it, or `nil` for the export whole.
    mutating func blocks(_ text: String, heading: String? = nil) {
        if let heading { lines += ["#### \(heading)", ""] }
        let blocks = ExportProof.normalized(text).components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .newlines) }
            .filter { !$0.isEmpty }
        for (index, block) in blocks.enumerated() {
            let blockLines = block.components(separatedBy: "\n")
            // Each line's text without its indent and list marker, and a row's second text apart from its first (two
            // spaces, as Word prints them), so that a string is matched whole where it is one.
            let segments = blockLines.flatMap { line -> [String] in
                var body = line.drop { $0 == " " }
                if body.hasPrefix("- ") { body = body.dropFirst(2) }
                return body.components(separatedBy: "  ").filter { !$0.isEmpty }
            }
            lines += blockLines.map { "> " + $0 }
            lines += ["", "¶\(index + 1)\(keyList(block, segments: segments))", ""]
        }
    }

    /// Writes a CSV's preamble: the text of its lines, its method lines named by the plate's paragraphs where the plate
    /// prints them, and a table of the keys of the lines the plate does not print. A line is printed after its `#`; in
    /// the file it is a cell of its own after one (row L126), which the proof says over its first CSV.
    /// - Parameters:
    ///   - provenance: The CSV's statement.
    ///   - plate: The plate's paragraphs, when the export has a figure.
    ///   - heading: The section's heading: a slice's figure shows its method where its image's metadata holds it, since
    ///     its regions CSV carries no slice (row Copy-5).
    mutating func csv(_ provenance: AnalyticsProvenance, plate: [String]? = nil,
                      heading: String = "The CSV's preamble") {
        lines += ["#### \(heading)", ""]
        if !hasCSV {
            lines += ["In a CSV's file, each line that begins with # is the #, then the line's text in a cell of its own, "
                      + "in quotation marks. The text alone is written here, after its #.", ""]
            hasCSV = true
        }
        let stamped = ExportProof.stamped(provenance)
        let preamble = Self.markedLines(of: stamped)
        let caveats = stamped.allCaveats(for: ExportProof.host).map(ExportProof.normalized)
        let header = Array(preamble.dropLast(caveats.count + 2))
        let closing = Array(preamble.suffix(2))
        let numbers = plate.map { plate in caveats.compactMap { caveat in plate.firstIndex(of: caveat).map { $0 + 1 } } }
        let onPlate = numbers.map { $0.count == caveats.count && $0 == $0.sorted() } ?? false
        var block = header
        var keyed: [(line: Int, text: String)] = header.enumerated().map { ($0.offset + 1, $0.element) }
        if onPlate, let numbers, !numbers.isEmpty {
            block.append("# [the figure's \(Self.paragraphList(numbers)), word for word]")
        } else {
            for caveat in caveats {
                block.append("# " + caveat)
                keyed.append((block.count, "# " + caveat))
            }
        }
        for line in closing {
            block.append(line)
            keyed.append((block.count, line))
        }
        lines += ["```text"] + block + ["```", ""]
        if onPlate, let plate, let numbers {
            let absent = (1...plate.count).filter { number in
                !numbers.contains(number) && number > 2 && number < plate.count - 1
            }
            if !absent.isEmpty {
                lines += ["Not in the CSV: the figure's \(Self.paragraphList(absent)).", ""]
            }
        }
        lines += ["| Line | Keys |", "| --- | --- |"]
        for entry in keyed where entry.text != "#" {
            let body = entry.text.hasPrefix("# ") ? String(entry.text.dropFirst(2)) : entry.text
            let colon = body.range(of: ": ")
            let segments = colon.map { [String(body[..<$0.lowerBound]), String(body[$0.upperBound...])] } ?? [body]
            let keys = matcher.keys(in: body, segments: segments)
            lines.append("| \(entry.line) | \(keys.isEmpty ? "no key: values only" : keys.map { "`\($0)`" }.joined(separator: " · ")) |")
        }
        lines.append("")
    }

    /// Writes the lines of a figure's method that its table's does not hold: the part of a map the figure shows, and
    /// what its markers are (row L126). The figure's image holds them in its metadata.
    /// - Parameters:
    ///   - figure: The figure's statement.
    ///   - table: The table's statement.
    mutating func figureMethod(_ figure: AnalyticsProvenance, beyond table: AnalyticsProvenance) {
        let tables = ExportProof.stamped(table).allCaveats(for: ExportProof.host)
        let own = ExportProof.stamped(figure).allCaveats(for: ExportProof.host).filter { !tables.contains($0) }
            .map(ExportProof.normalized)
        guard !own.isEmpty else { return }
        lines += ["#### Only in the figure's method", "",
                  "The metadata's method also holds \(own.count == 1 ? "this line" : "these lines"), which no table's does.", ""]
        for text in own {
            let segments = text.range(of: ": ").map { [String(text[..<$0.lowerBound]), String(text[$0.upperBound...])] } ?? [text]
            lines += ["> " + text, "", "A line of the figure's method\(keyList(text, segments: segments))", ""]
        }
    }

    /// A statement's method as the proofs print it: each line's text after its `#`, and an empty line as the `#` alone.
    private static func markedLines(of provenance: AnalyticsProvenance) -> [String] {
        provenance.methodText(for: ExportProof.host).components(separatedBy: "\n")
            .map { $0.isEmpty ? "#" : "# " + ExportProof.normalized($0) }
    }

    /// Writes how a further chart of the same export differs from the one written in full before it: the paragraphs
    /// of its plate and the lines of its CSV that are not the same.
    /// - Parameters:
    ///   - title: The chart, as the screen names it.
    ///   - provenance: Its statement.
    ///   - base: The statement written in full.
    ///   - hasFigure: Whether the chart exports a figure with a plate.
    ///   - caption: The caption its image prints in place of a plate, if it has one.
    ///   - baseCaption: The caption of the export written in full.
    ///   - note: What sets it apart, when its title does not say.
    mutating func variant(_ title: String, _ provenance: AnalyticsProvenance, of base: AnalyticsProvenance,
                          hasFigure: Bool = true, caption: String? = nil, baseCaption: String? = nil,
                          note: String? = nil) {
        lines += ["### \(title)", ""]
        if let note { lines += [note, ""] }
        let host = ExportProof.host
        let plate = ExportProof.stamped(provenance).plateLines(for: host).map { ExportProof.normalized($0.text) }
        let basePlate = ExportProof.stamped(base).plateLines(for: host).map { ExportProof.normalized($0.text) }
        let preamble = Self.markedLines(of: ExportProof.stamped(provenance))
        let basePreamble = Self.markedLines(of: ExportProof.stamped(base))
        var differences: [String] = []
        if hasFigure {
            for (index, text) in plate.enumerated() where !basePlate.contains(text) {
                differences += ["> " + text, "",
                                "¶\(index + 1) on its plate\(keyList(text, segments: text.components(separatedBy: " · ")))", ""]
            }
            for text in basePlate where !plate.contains(text) {
                differences += ["Its plate does not print: “\(text)”", ""]
            }
        }
        if let caption, caption != baseCaption {
            let text = ExportProof.normalized(caption)
            differences += ["> " + text, "",
                            "Its image's caption\(keyList(text, segments: text.components(separatedBy: " · ")))", ""]
        }
        for (index, line) in preamble.enumerated() where !basePreamble.contains(line) {
            let body = line.hasPrefix("# ") ? String(line.dropFirst(2)) : line
            let colon = body.range(of: ": ")
            let segments = colon.map { [String(body[..<$0.lowerBound]), String(body[$0.upperBound...])] } ?? [body]
            differences += ["```text", line, "```", "", "Line \(index + 1) of its CSV\(keyList(body, segments: segments))", ""]
        }
        for line in basePreamble where !preamble.contains(line) {
            differences += ["Its CSV does not print: `\(line)`", ""]
        }
        lines += ["Everything else is as above. What differs:", ""] + differences
    }

    /// ` · key · key`, or ` · no key: values only`.
    private func keyList(_ text: String, segments: [String]) -> String {
        let keys = matcher.keys(in: text, segments: segments)
        return keys.isEmpty ? " · no key: values only" : " · " + keys.map { "`\($0)`" }.joined(separator: " · ")
    }

    /// What a plate line is, in words.
    private static func roleName(_ role: AnalyticsPlateLine.Role) -> String {
        switch role {
        case .title: return "title"
        case .facts: return "facts"
        case .caveat: return "caveat"
        case .attribution: return "credit"
        case .dataPointer: return "data pointer"
        }
    }

    /// "¶3–¶11", "¶3–¶5 and ¶9", "¶3, ¶5 and ¶9".
    static func paragraphList(_ numbers: [Int]) -> String {
        var runs: [ClosedRange<Int>] = []
        for number in numbers.sorted() {
            if let last = runs.last, last.upperBound + 1 == number {
                runs[runs.count - 1] = last.lowerBound...number
            } else {
                runs.append(number...number)
            }
        }
        let names = runs.map { $0.count == 1 ? "¶\($0.lowerBound)" : "¶\($0.lowerBound)–¶\($0.upperBound)" }
        guard names.count > 1 else { return names.first ?? "" }
        return names.dropLast().joined(separator: ", ") + " and " + (names.last ?? "")
    }
}

// MARK: - ExportProofSituations

/// The situations the map family's proofs share: the whole series, a working corpus of three volumes, and a
/// president's term. The proofs' device has indexed the working corpus's three volumes and no others.
struct ExportProofSituations {

    /// One situation: its name, its scope as the map holds it, and what the statements say of it.
    struct Situation {
        /// The heading.
        let title: String
        /// What it is, in a sentence or two.
        let description: String
        /// The scope bar's label, or `nil` for the whole series.
        let scopeLabel: String?
        /// The map's scope, or `nil` for the whole series.
        let mask: SemanticMapColouring.ScopeMask?
        /// The sentence a set's or a term's scope comes to, or `nil`.
        let scopeDescription: String?
        /// What a figure's short plate calls the scope (row Copy-3, the owner's answer 287), or `nil`.
        let plateScope: SemanticMapPlateScope?
        /// Whether the map moves its camera to the scope's documents: a set of the reader's own does (row L80), a
        /// president's term does not, being as wide as a scope of volumes.
        let framesTheMap: Bool
        /// The lens the chronology's proof colors by: the regions', but for the collection's, which reads the era lens
        /// (row Copy-4), so that a lens other than the regions' is read in place.
        var chronologyLens: SemanticMapLens = .cluster
    }

    /// The working corpus's volumes: the Soviet Union and the two Berlin crisis volumes of 1961–1963.
    static let workingCorpusVolumes = ["frus1961-63v05", "frus1961-63v14", "frus1961-63v15"]

    /// The working corpus's name.
    static let workingCorpusName = "Berlin and the Soviet Union, 1961–1963"
    /// The small collection's name (row Copy-4).
    static let smallCollectionName = "Reading list"

    /// The volumes the proofs' device has indexed: the working corpus's.
    static var indexedVolumeIDs: Set<String> { Set(workingCorpusVolumes) }

    /// The bundled map.
    let map: SemanticMapFixture.Loaded
    /// The bundled series maps.
    let maps: SeriesBundledMaps
    /// John F. Kennedy's administration, from the bundled profiles.
    let kennedy: AdministrationProfile
    /// The four situations every proof of the map family takes, in order.
    let situations: [Situation]
    /// A scope of whole volumes, as *By Subseries* makes it, which has no sentence of its own (row L126).
    let volumes: Situation
    /// A range of dates, as *Dates* makes it: the thirteen days of the Cuban missile crisis (row L179).
    let range: Situation
    /// One kind of source shown alone, as the menu beside *Color by* makes it (row L217): the libraries, of the whole series.
    let kind: Situation
    /// The same kind in the scope of volumes.
    let kindInScope: Situation

    /// The situations, from the bundled files.
    init() throws {
        map = try SemanticMapFixture.load()
        maps = try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: map.mapIndex)
        let url = try #require(appBundledURL(forResource: "administration-profiles-index", withExtension: "json"))
        let profiles = try AdministrationProfilesIndex(contentsOf: url)
        kennedy = try #require(profiles.administrations.first { $0.id == "kennedy" })

        var keys: [String] = []
        for volume in Self.workingCorpusVolumes {
            let documents = try #require(map.index.documentIDs(forVolume: volume), "\(volume) is not on the map")
            keys += documents.map { "\(volume)/\($0)" }
        }
        let reading = SemanticMapScopeReading(kind: .workingCorpus, documentKeys: keys, source: .record)
        let corpusMask = SemanticMapColouring.scopeMask(documentKeys: keys, map: map.map, index: map.index,
                                                        eraForVolume: { _ in nil })
        // Row Copy-4: a collection small enough to be drawn as markers (100 documents or fewer), the first 24 of the
        // working corpus's first volume, so that the markers' plate sentences are read in place on both figures.
        let small = Array(keys.prefix(24))
        let smallMask = SemanticMapColouring.scopeMask(documentKeys: small, map: map.map, index: map.index,
                                                       eraForVolume: { _ in nil })
        let smallReading = SemanticMapScopeReading(kind: .collection, documentKeys: small, source: .record)
        let term = try #require(SemanticMapTerm(profile: kennedy))
        let termMask = SemanticMapColouring.scopeMask(term: term, dates: maps.dates, map: map.map, index: map.index,
                                                      handovers: try PresidentialHandoversTests.bundled(),
                                                      eraForVolume: { _ in nil })
        situations = [
            Situation(title: "1. The whole series",
                      description: "No scope: the map as it opens, colored by region.",
                      scopeLabel: nil, mask: nil, scopeDescription: nil, plateScope: nil, framesTheMap: false),
            Situation(title: "2. A working corpus of three volumes",
                      description: "The map scoped to a working corpus named “\(Self.workingCorpusName)”, which holds every document of \(Self.workingCorpusVolumes.joined(separator: ", ")). The device has indexed those three volumes.",
                      scopeLabel: Self.workingCorpusName, mask: corpusMask,
                      scopeDescription: SemanticMapColouring.scopeSummary(
                          reading: reading, mask: corpusMask, indexedVolumeIDs: Self.indexedVolumeIDs,
                          locale: ExportProof.locale),
                      plateScope: .set(.workingCorpus, name: Self.workingCorpusName),
                      framesTheMap: true),
            Situation(title: "3. A president's term",
                      description: "The map scoped to \(kennedy.president)'s term, from the bundled administration profiles.",
                      scopeLabel: kennedy.president, mask: termMask,
                      scopeDescription: SemanticMapColouring.scopeSummary(term: term, mask: termMask,
                                                                          locale: ExportProof.locale),
                      plateScope: .term(term, successor: SemanticMapPlateScope.successor(
                          of: kennedy.id, in: profiles.administrations)),
                      framesTheMap: false),
            Situation(title: "4. A small collection",
                      description: "The map scoped to a collection named “\(Self.smallCollectionName)”, which holds the first 24 documents of \(Self.workingCorpusVolumes[0]): few enough to be drawn as markers.",
                      scopeLabel: Self.smallCollectionName, mask: smallMask,
                      scopeDescription: SemanticMapColouring.scopeSummary(
                          reading: smallReading, mask: smallMask, indexedVolumeIDs: Self.indexedVolumeIDs,
                          locale: ExportProof.locale),
                      plateScope: .set(.collection, name: Self.smallCollectionName),
                      framesTheMap: true, chronologyLens: .era),
        ]
        // As the map's scope bar makes it: every volume of the subseries on the map, by the bar's own rule, whichever of
        // them the device has indexed.
        let subseries = Set(map.index.volumes.map(\.volumeID).filter {
            CorpusAnalyticsService.subseries(fromVolumeId: $0) == "1961-63"
        })
        let subseriesMask = try #require(SemanticMapColouring.scopeMask(
            volumeIDs: subseries, map: map.map, index: map.index, eraForVolume: { _ in nil }))
        volumes = Situation(
            title: "A scope of volumes",
            description: "The map scoped By Subseries to 1961-63: all \(subseriesMask.volumeCount) of its volumes, whether or not the device has indexed them.",
            scopeLabel: "1961-63", mask: subseriesMask, scopeDescription: nil,
            plateScope: .volumes(name: "1961-63", volumeCount: subseriesMask.volumeCount), framesTheMap: false)
        let crisis = SemanticMapDateRange(SeriesMapArtifacts.day(year: 1962, month: 10, day: 16),
                                          SeriesMapArtifacts.day(year: 1962, month: 10, day: 28))
        let crisisMask = SemanticMapColouring.scopeMask(range: crisis, dates: maps.dates, map: map.map, index: map.index,
                                                        eraForVolume: { _ in nil })
        range = Situation(
            title: "A range of dates",
            description: "The map scoped by Dates to the thirteen days of the Cuban missile crisis, October 16 to 28, 1962.",
            scopeLabel: crisis.name(locale: ExportProof.locale), mask: crisisMask,
            scopeDescription: SemanticMapColouring.scopeSummary(range: crisis, mask: crisisMask, locale: ExportProof.locale),
            plateScope: .range(crisis), framesTheMap: false)
        // Row L217 (the owner's answer 1126). In a scope of volumes the scope's own line comes first, as the app's exports have it.
        let libraries = SemanticMapKind.source(.presidentialLibrary)
        let category = SemanticMapVolumes.dominantProvenance(byVolume: try SemanticMapFixture.provenanceByVolume())
        let colours = SemanticMapColouring.indices(for: .provenance, map: map.map, index: map.index, eraForVolume: { _ in nil },
                                                   isDownloaded: { _ in false }, provenanceForVolume: { category[$0] })
        let alone = SemanticMapColouring.scopeMask(showing: libraries, colours: colours, within: nil, map: map.map, index: map.index,
                                                   eraForVolume: { _ in nil })
        kind = Situation(
            title: "One kind of source",
            description: "The map colored by Provenance, by the bundled source-provenance-index.json, with \(libraries.name()) chosen in the menu beside it, and no scope.",
            scopeLabel: libraries.label(within: nil), mask: alone,
            scopeDescription: SemanticMapColouring.kindSentence(libraries, mask: alone, locale: ExportProof.locale),
            plateScope: .kind(libraries, within: nil), framesTheMap: false, chronologyLens: .provenance)
        let both = SemanticMapColouring.scopeMask(showing: libraries, colours: colours, within: subseriesMask, map: map.map, index: map.index,
                                                  eraForVolume: { _ in nil })
        kindInScope = Situation(
            title: "One kind of source in a scope",
            description: "The same, with the map scoped By Subseries to 1961-63.",
            scopeLabel: libraries.label(within: "1961-63"), mask: both,
            scopeDescription: SemanticMapColouring.scopeSummary(
                documents: subseriesMask.documentCount, volumes: subseriesMask.volumeCount, ofVolumes: map.index.volumes.count,
                locale: ExportProof.locale) + " " + SemanticMapColouring.kindSentence(libraries, mask: both, locale: ExportProof.locale),
            plateScope: .kind(libraries, within: .volumes(name: "1961-63", volumeCount: subseriesMask.volumeCount)), framesTheMap: false,
            chronologyLens: .provenance)
    }

    /// The bundled files the map family's proofs read, with their stamps.
    var filesRead: String {
        "Read from the bundled files: semantic-map-index.json (generated \(map.mapIndex.generated)), "
            + "the series maps' index (generated \(maps.index.generated), corpus \(String(maps.index.corpusCommit.prefix(8)))), "
            + "the semantic vectors' index, administration-profiles-index.json and presidential-handovers.json."
    }
}

#endif
