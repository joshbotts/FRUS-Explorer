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

// MARK: - The screens' proofs' support (row Copy-6m)
//
// A screen's proof is the text a reader reads on one of the app's main paths, Search, the reader, Collections and the
// first run, as the kit builds it from the values a screen holds, written under a fixed host to a markdown file in
// `Docs/EditableContent/Proofs/Screens/`, each quotation with the keys of the strings it was built from. It is to a
// screen what an export's proof is to an export (`ExportProof`), and it is checked the same way: both runs build every
// proof and compare it with the committed file, and only the package's run writes, so
// `swift test --filter ScreenProofTests` is the one command that rewrites them.
//
// The proofs are Apple's rendering of a count and a list, so they are compiled only where Darwin is, as the exports'
// are: FRUS Explorer Light's Linux run skips them rather than failing on a format its Foundation writes differently.
//
// Version history:
//   1.0 — 2026-12-09 (row Copy-6m): initial implementation

#if canImport(Darwin)

// MARK: - ScreenProof

/// Where the screens' proofs live, and how one is compared with what the kit builds now.
enum ScreenProof {

    /// English (United States), the locale a proof's counts and lists are written in.
    static let locale = ExportProof.locale

    /// `Docs/EditableContent/Proofs/Screens/`.
    static var folder: URL { ExportProof.folder.appendingPathComponent("Screens") }

    /// The command that rewrites the proofs.
    static let rewriteCommand = "swift test --filter ScreenProofTests"

    /// Compares `text` with the committed proof `name` and records a difference as an issue. The package's run writes
    /// `text` over the committed file when they differ, so the next run passes and `git diff` shows the change.
    /// - Parameters:
    ///   - text: The proof as the kit builds it now.
    ///   - name: The proof's file name in `Docs/EditableContent/Proofs/Screens/`.
    ///   - sourceLocation: Where the issue is recorded.
    static func check(_ text: String, file name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let url = folder.appendingPathComponent(name)
        let committed = (try? String(contentsOf: url, encoding: .utf8)).map(ExportProof.normalized)
        guard committed != text else { return }
        let difference = committed.map { lineDifference(from: $0, to: text) }
            ?? "There is no committed proof at \(url.path)."
        #if SWIFT_PACKAGE
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let wrote = (try? text.write(to: url, atomically: true, encoding: .utf8)) != nil
        let action = wrote
            ? "This run has rewritten it: read `git diff Docs/EditableContent/Proofs/Screens/\(name)`, and commit it with the change that moved it."
            : "This run could not write it."
        #else
        let action = "Run `\(rewriteCommand)` from the repository to rewrite it, read its diff, and commit it with the change that moved it."
        #endif
        Issue.record(Comment(rawValue: """
            The proof \(name) is not what the screens show now. A change to the text of a screen it proofs owes the \
            proof. \(action)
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

    /// Every string `text` writes in backticks: the keys a proof names, as the coverage scan reads them.
    /// - Parameter text: A proof.
    /// - Returns: The strings.
    static func namedKeys(in text: String) -> Set<String> {
        guard let ticked = try? NSRegularExpression(pattern: "`([^`\n]+)`") else { return [] }
        var keys = Set<String>()
        for match in ticked.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            if let range = Range(match.range(at: 1), in: text) { keys.insert(String(text[range])) }
        }
        return keys
    }
}

// MARK: - ScreenProofStrings

/// The kit's strings a screen's text is built from, read from its source with their interpolations.
///
/// `ExportProofStrings` reads a default value as a plain literal, which the exports' builders keep: their counts go in
/// through `String(format:)`. A screen's sentence often interpolates its values in the default itself (`"Showing first
/// \(cap) of \(total) documents"`), and an interpolation may hold literals of its own (`\(count == 1 ? "" : "s")`).
/// This reader writes each interpolation as `%@`, which the key matcher reads as any text, a count included.
enum ScreenProofStrings {

    /// One string read from source.
    struct Declared: Sendable {
        /// The key, the default value and the file.
        let string: ExportProofString
        /// Whether the key is written out: `false` for a key-less `String(localized: "…")`, whose text is its key.
        let hasKey: Bool
    }

    /// The strings declared in `files`, each a path in the repository, in the form the key matcher takes.
    /// - Parameter files: The kit's files a screen's text is built from.
    /// - Returns: Every key with its default value, and every key-less string whose text has no interpolation.
    static func strings(in files: [String]) -> [ExportProofString] {
        declared(in: files).map(\.string)
    }

    /// The strings declared in `files`, with whether each has a key of its own.
    /// - Parameter files: Paths in the repository.
    /// - Returns: The strings, file by file, in source order.
    static func declared(in files: [String]) -> [Declared] {
        files.flatMap { file -> [Declared] in
            let url = ExportProof.repository.appendingPathComponent(file)
            guard let source = try? String(contentsOf: url, encoding: .utf8) else { return [] }
            return declared(in: source, file: file)
        }
    }

    /// The `localized:` strings of `source`: a key followed by `defaultValue:`, or a key-less literal that is its own
    /// key. A key-less literal with an interpolation is left out, since its key is written with format specifiers this
    /// reader cannot know without the interpolated values' types.
    /// - Parameters:
    ///   - source: A Swift file's text.
    ///   - file: Its path in the repository.
    /// - Returns: The strings, in order.
    static func declared(in source: String, file: String) -> [Declared] {
        let characters = Array(source)
        let marker = Array("localized:")
        let label = Array("defaultValue:")
        var strings: [Declared] = []
        var index = 0
        while index < characters.count {
            guard starts(marker, in: characters, at: index) else {
                index += 1
                continue
            }
            let keyStart = skippingSpace(in: characters, from: index + marker.count)
            guard let key = literal(in: characters, at: keyStart) else {
                index += marker.count
                continue
            }
            let after = skippingSpace(in: characters, from: key.end)
            let next = skippingSpace(in: characters, from: after + 1)
            if after < characters.count, characters[after] == ",", starts(label, in: characters, at: next),
               let value = literal(in: characters, at: skippingSpace(in: characters, from: next + label.count)) {
                if !key.isInterpolated {
                    strings.append(Declared(string: ExportProofString(key: key.text, value: value.text, file: file),
                                            hasKey: true))
                }
                index = value.end
                continue
            }
            if after < characters.count, !key.isInterpolated,
               characters[after] == ")" || isComment(in: characters, after: after) {
                // A key-less string, `String(localized: "No results")`, whose text is its key.
                strings.append(Declared(string: ExportProofString(key: key.text, value: key.text, file: file),
                                        hasKey: false))
            }
            index = key.end
        }
        return strings
    }

    /// Whether a `, comment:` argument follows the literal that ends just before `index`, as it may a key-less string.
    private static func isComment(in characters: [Character], after index: Int) -> Bool {
        guard index < characters.count, characters[index] == "," else { return false }
        return starts(Array("comment:"), in: characters, at: skippingSpace(in: characters, from: index + 1))
    }

    /// Whether `word` is spelled in `characters` from `index`.
    private static func starts(_ word: [Character], in characters: [Character], at index: Int) -> Bool {
        guard index + word.count <= characters.count else { return false }
        return Array(characters[index..<(index + word.count)]) == word
    }

    /// The first index at or after `index` that is not a space or a line break.
    private static func skippingSpace(in characters: [Character], from index: Int) -> Int {
        var index = index
        while index < characters.count, characters[index].isWhitespace { index += 1 }
        return index
    }

    /// The single-line string literal that opens at `start`, its escapes read and each interpolation written `%@`.
    /// - Parameters:
    ///   - characters: The source.
    ///   - start: The index of the literal's opening quotation mark.
    /// - Returns: Its text, whether it interpolates, and the index after its closing quotation mark; `nil` where no
    ///   single-line literal opens there.
    static func literal(in characters: [Character], at start: Int)
        -> (text: String, isInterpolated: Bool, end: Int)? {
        guard start < characters.count, characters[start] == "\"" else { return nil }
        if start + 2 < characters.count, characters[start + 1] == "\"", characters[start + 2] == "\"" { return nil }
        var text = ""
        var isInterpolated = false
        var index = start + 1
        while index < characters.count {
            let character = characters[index]
            if character == "\"" { return (text, isInterpolated, index + 1) }
            if character == "\n" { return nil }
            guard character == "\\" else {
                text.append(character)
                index += 1
                continue
            }
            guard index + 1 < characters.count else { return nil }
            switch characters[index + 1] {
            case "(":
                guard let end = interpolationEnd(in: characters, from: index + 2) else { return nil }
                text += "%@"
                isInterpolated = true
                index = end
                continue
            case "u":
                var hex = ""
                var cursor = index + 3
                while cursor < characters.count, characters[cursor] != "}" {
                    hex.append(characters[cursor])
                    cursor += 1
                }
                if let value = UInt32(hex, radix: 16), let scalar = Unicode.Scalar(value) {
                    text.unicodeScalars.append(scalar)
                }
                index = cursor + 1
                continue
            case "n": text.append("\n")
            case "t": text.append("\t")
            case "r": text.append("\r")
            case "0": text.append("\0")
            default: text.append(characters[index + 1])
            }
            index += 2
        }
        return nil
    }

    /// The index just past the parenthesis that closes an interpolation whose contents begin at `start`, stepping over
    /// the literals inside it.
    private static func interpolationEnd(in characters: [Character], from start: Int) -> Int? {
        var depth = 1
        var index = start
        while index < characters.count {
            let character = characters[index]
            if character == "\"" {
                guard let nested = literal(in: characters, at: index) else { return nil }
                index = nested.end
                continue
            }
            if character == "(" { depth += 1 }
            if character == ")" {
                depth -= 1
                if depth == 0 { return index + 1 }
            }
            index += 1
        }
        return nil
    }
}

// MARK: - ScreenProofDocument

/// A screen's proof as it is written: markdown, each section a state a reader can be in, each text quoted as the
/// screen shows it, and under each its number in its section, what it is on the screen, and its keys.
struct ScreenProofDocument {

    /// The lines written so far.
    private(set) var lines: [String] = []
    /// The matcher that names each text's keys.
    private let matcher: ExportProofKeyMatcher
    /// Each key's value, for the rule that drops an echo of another key (`withoutEchoes(_:)`).
    private let values: [String: String]
    /// The number of the last text quoted in the current section.
    private var number = 0

    /// A proof with its title and its opening paragraphs.
    /// - Parameters:
    ///   - title: The path it proofs.
    ///   - intro: What it holds and what it takes as given, a paragraph each.
    ///   - strings: The strings its text can be built from.
    init(title: String, intro: [String], strings: [ExportProofString]) {
        matcher = ExportProofKeyMatcher(strings: strings)
        values = Dictionary(strings.map { ($0.key, $0.value) }, uniquingKeysWith: { first, _ in first })
        lines = ["# Proof: \(title)", "",
                 "<!-- Written by ScreenProofTests (FRUSExplorerTests/FRUSCoreKit/ScreenProofTests.swift). Do not edit it by hand: change the app's text, then run `\(ScreenProof.rewriteCommand)`, which rewrites it. -->",
                 ""]
        let host = "Every text here was built under one fixed host: FRUS Explorer 1.1, in English (United States). "
            + "Under each quotation are its number in its section (¶), what it is on the screen, and the keys of "
            + "the strings it was built from, in order; a string of one short word, such as a count's noun, is "
            + "named only where it stands alone. “No key found” marks text built from values alone, or from a "
            + "string with no key of its own."
        for paragraph in intro + [host] { lines += [paragraph, ""] }
    }

    /// The proof as written, ending in a newline.
    var text: String { ExportProof.normalized(lines.joined(separator: "\n")).trimmingCharacters(in: .newlines) + "\n" }

    /// Starts a section: a state the reader is in, a heading and what it is.
    mutating func section(_ title: String, _ paragraphs: [String] = []) {
        lines += ["## \(title)", ""]
        for paragraph in paragraphs { lines += [paragraph, ""] }
        number = 0
    }

    /// Writes a paragraph of the proof's own, between quotations.
    mutating func note(_ paragraph: String) {
        lines += [paragraph, ""]
    }

    /// Quotes one text as the screen shows it, with its number, its role and its keys.
    /// - Parameters:
    ///   - text: The text.
    ///   - role: What it is on the screen.
    ///   - separators: The marks between the parts a string may be whole: " · " unless a text says otherwise.
    mutating func shows(_ text: String, _ role: String, separators: [String] = [" · "]) {
        number += 1
        let text = ExportProof.normalized(text)
        var segments = [text]
        for separator in separators {
            segments = segments.flatMap { $0.components(separatedBy: separator) }.filter { !$0.isEmpty }
        }
        lines += text.components(separatedBy: "\n").map { "> " + $0 }
            + ["", "¶\(number) · \(role)\(keyList(text, segments: segments))", ""]
    }

    /// Quotes a text as each platform shows it: once where the two are the same, otherwise once for each, labeled.
    /// - Parameters:
    ///   - text: The text, for a platform.
    ///   - role: What it is on the screen.
    mutating func shows(_ text: (ScreenPlatform) -> String, _ role: String) {
        let phone = text(.iOS)
        let mac = text(.macOS)
        guard phone != mac else { return shows(phone, role) }
        shows(phone, role + ", on iPhone and iPad")
        shows(mac, role + ", on the Mac")
    }

    /// Writes a table of short texts, such as a menu's items or a button's title, each with its keys.
    /// - Parameter rows: What each is, and its text.
    mutating func labels(_ rows: [(role: String, text: String)]) {
        lines += ["| What it is | Its text | Keys |", "| --- | --- | --- |"]
        for row in rows {
            let keys = withoutEchoes(matcher.keys(in: row.text, segments: [row.text]))
            let named = keys.isEmpty ? "no key found" : Self.ticked(keys)
            lines.append("| \(row.role) | \(row.text) | \(named) |")
        }
        lines.append("")
    }

    /// ` · key · key`, or ` · no key found`.
    private func keyList(_ text: String, segments: [String]) -> String {
        let keys = withoutEchoes(matcher.keys(in: text, segments: segments))
        return keys.isEmpty ? " · no key found" : " · " + Self.ticked(keys)
    }

    /// `labels` without a key that another key found in the same text makes an echo: when every word of one's value lies
    /// in the other's, whose literal text is longer, the text is the longer one's, and the shorter matched it only
    /// because its placeholder took the longer one's extra words. "A citation for each of 24 documents." is
    /// `export.sentence.citations.many`, not `….one`'s "A citation for %@." with "each of 24 documents" in it; "Mentioned
    /// in 37 indexed documents" is `document.persons.mentionCount.many`, not `count.documents.many`'s "%@ documents" with
    /// "Mentioned in 37 indexed" in it; and "1–20 of 412 results" is `search.count.page`, not `search.count.ofTotal`'s
    /// "%1$@ of %2$@ results", whose text is shorter by the dash. The shared matcher keeps both, and the export proofs'
    /// keys are left as it finds them (decision 183).
    private func withoutEchoes(_ labels: [String]) -> [String] {
        labels.filter { label in
            let key = Self.firstKey(of: label)
            guard let value = values[key] else { return true }
            let chunks = Self.literalChunks(of: value)
            return !labels.contains { other in
                let otherKey = Self.firstKey(of: other)
                guard other != label, let otherValue = values[otherKey], otherValue != value,
                      Self.literalText(of: value).count < Self.literalText(of: otherValue).count
                else { return false }
                return chunks.allSatisfy { Self.holds(otherValue, $0) }
            }
        }
    }

    /// Whether `value` holds `chunk` as whole words, a plural's ending allowed: " document" is in "%@ documents", the
    /// singular's echo in a plural's text, but " match" is not in "every matching document".
    private static func holds(_ value: String, _ chunk: String) -> Bool {
        var from = value.startIndex
        while from < value.endIndex, let found = value.range(of: chunk, range: from..<value.endIndex) {
            let opensWord = chunk.first?.isLetter ?? false
            let closesWord = chunk.last?.isLetter ?? false
            let before = found.lowerBound == value.startIndex || !value[value.index(before: found.lowerBound)].isLetter
            let ending = value[found.upperBound...].prefix { $0.isLetter }
            if (!opensWord || before) && (!closesWord || ["", "s", "es"].contains(ending)) { return true }
            from = value.index(after: found.lowerBound)
        }
        return false
    }

    /// The first key of a label, which names keys that share a value as `a = b`.
    private static func firstKey(of label: String) -> String {
        label.components(separatedBy: " = ").first ?? label
    }

    /// A value without its placeholders.
    private static func literalText(of value: String) -> String {
        value.replacingOccurrences(of: #"%(\d+\$)?(@|lld|ld|d)"#, with: "", options: .regularExpression)
    }

    /// A value's words between its placeholders, each with a letter in it.
    private static func literalChunks(of value: String) -> [String] {
        value.replacingOccurrences(of: #"%(\d+\$)?(@|lld|ld|d)"#, with: "\u{0}", options: .regularExpression)
            .components(separatedBy: "\u{0}")
            .filter { $0.contains { $0.isLetter } }
    }

    /// The keys each in backticks, joined with ` · `. Keys that share a value, which the matcher joins with ` = `, are
    /// each ticked apart, `` `a` = `b` ``, so that each is read as a key of its own (`ScreenProof.namedKeys(in:)`).
    private static func ticked(_ keys: [String]) -> String {
        keys.map { label in
            label.components(separatedBy: " = ").map { "`\($0)`" }.joined(separator: " = ")
        }.joined(separator: " · ")
    }
}

#endif
