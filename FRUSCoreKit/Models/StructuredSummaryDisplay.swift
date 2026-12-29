// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - StructuredSummaryDisplay

/// A stored summary as it is shown: a structured summary's fields as labelled text (2026-10-31), and any other
/// summary's text as it is stored, without the marks the model wrote in it (``pieces(_:)``, L197).
///
/// A structured summary stores a JSON object in `GeneratedSummary.responseText`, a string per field,
/// keyed by the field's name. Until 2026-10-31 every surface showed that object as it stands, braces
/// and quotes included. Few readers met it while the on-device model declined most structured
/// prompts; once those prompts were answered (the app's `StructuredSectionAnswer`), the owner chose to
/// show the fields: in both readers first, then in the collection inspector, the collection exports,
/// the research note editor, the Research rail's preview and the search index's summary text.
///
/// The fields come in the order of the schema the summary was made with, then any member the schema
/// does not name, by name. Text that is not a JSON object of strings (a headnote the reader edited,
/// say) is shown as it is stored, and so is a summary whose format is `.general`.
///
/// The app's readers draw ``fields(responseText:format:)`` with each label in bold (the app's
/// `StructuredSummaryDisplay.text(responseText:format:)`), and so do the collection exporters;
/// ``plainText(responseText:format:separator:)`` is the same fields as plain text, for a surface that
/// holds a `String`: a note the summary is inserted into, the search index, a one-line preview.
///
/// Version history:
///   1.0 — 2026-10-31: the app's reader display, `FRUSExplorer/Summarization/StructuredSummaryText.swift`
///   1.1 — 2026-10-31: moved into FRUSCoreKit, public, so the collection exporters read the fields;
///          ``label(for:)`` (the app's `StructuredSectionAnswer.heading(for:)`) and
///          ``plainText(responseText:format:separator:)`` added
///   1.2 — L197 (the owner's answer 982): the Markdown that the model writes in a plain summary now and then is read, and no
///          surface shows its marks: ``pieces(_:)`` gives the words it set in bold as bold
public enum StructuredSummaryDisplay {

    /// A labelled field of a structured summary.
    public struct Field: Equatable, Sendable {
        /// The field's name as words (``StructuredSummaryDisplay/label(for:)``).
        public let label: String
        /// The field's text.
        public let text: String

        /// A field with `label` and `text`.
        public init(label: String, text: String) {
            self.label = label
            self.text = text
        }
    }

    /// The label a field is shown with, and the heading the model is asked to write it under: its name
    /// with a space before each capital that follows a lowercase letter, so `KeyParticipants` reads
    /// *Key Participants*. A name the reader wrote with spaces keeps them.
    public static func label(for name: String) -> String {
        var label = ""
        for character in name {
            if character.isUppercase, let last = label.last, last.isLowercase { label.append(" ") }
            label.append(character)
        }
        return label
    }

    /// The fields of a structured summary's stored text, or `nil` for a plain-text summary and for text
    /// that is not a JSON object of strings.
    public static func fields(responseText: String, format: ResponseFormat) -> [Field]? {
        guard case .structured(let schema) = format,
              let object = try? JSONSerialization.jsonObject(with: Data(responseText.utf8)) as? [String: Any],
              !object.isEmpty
        else { return nil }
        var strings: [String: String] = [:]
        for (key, value) in object {
            guard let string = value as? String else { return nil }
            strings[key] = string
        }
        let named = schema.fields.map(\.name).filter { strings[$0] != nil }
        let others = strings.keys.filter { !named.contains($0) }.sorted()
        return (named + others).map {
            Field(label: label(for: $0), text: strings[$0]!.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    /// A piece of a plain summary's text, in bold or not.
    public struct Piece: Equatable, Sendable {
        /// The words, without the marks that stood around them.
        public let text: String
        /// Whether the model set them in bold, or wrote them as a heading.
        public let isBold: Bool

        /// A piece of `text`, in bold where `isBold` says.
        public init(text: String, isBold: Bool) {
            self.text = text
            self.isBold = isBold
        }
    }

    /// A plain summary's text in pieces, the words that the model set in bold apart from the rest, without its marks.
    ///
    /// Asked for prose, the on-device model answers in Markdown now and then: above all a numbered list, whose items each
    /// open with a label between asterisks. Of 6,654 summaries in one library 297 had bold marks, and 2,234 of the 2,337
    /// pieces in bold were such labels; 33 of the 297 had a heading too (counted by pattern, 2026-12-29).
    ///
    /// - Words between two pairs of asterisks on one line are bold. A pair that has no other stays as it is.
    /// - A line that opens with one to six `#` and a space is a heading: the signs go, and the line is bold.
    /// - Nothing else is read. A list keeps its numbers and its dashes, and every line break stays.
    ///
    /// What's stored is left as the model wrote it, so a summary made before this is shown so too, and nothing syncs again.
    ///
    /// - Parameter text: The summary's stored text, or a paragraph of it.
    /// - Returns: The pieces in order, no two in a row alike. One piece, the text itself, where the model wrote no mark.
    public static func pieces(_ text: String) -> [Piece] {
        guard text.contains("**") || text.contains("#") else {
            return text.isEmpty ? [] : [Piece(text: text, isBold: false)]
        }
        var pieces: [Piece] = []
        func add(_ words: some StringProtocol, isBold: Bool) {
            guard !words.isEmpty else { return }
            if let last = pieces.last, last.isBold == isBold {
                pieces[pieces.count - 1] = Piece(text: last.text + words, isBold: isBold)
            } else {
                pieces.append(Piece(text: String(words), isBold: isBold))
            }
        }
        for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            if index > 0 { add("\n", isBold: false) }
            if let heading = headingWords(line) {
                add(heading, isBold: true)
                continue
            }
            var rest = line
            while let open = rest.range(of: "**"),
                  let close = rest[open.upperBound...].range(of: "**") {
                let words = rest[open.upperBound..<close.lowerBound]
                guard !words.allSatisfy(\.isWhitespace) else {
                    // A pair with nothing after it opens no words.
                    add(rest[..<open.upperBound], isBold: false)
                    rest = rest[open.upperBound...]
                    continue
                }
                add(rest[..<open.lowerBound], isBold: false)
                add(words, isBold: true)
                rest = rest[close.upperBound...]
            }
            add(rest, isBold: false)
        }
        return pieces
    }

    /// The words of a line that is a Markdown heading, without its signs or any bold marks, or `nil` for any other line.
    private static func headingWords(_ line: Substring) -> String? {
        let start = line.drop { $0 == " " }
        let signs = start.prefix { $0 == "#" }
        guard (1...6).contains(signs.count), let next = start.dropFirst(signs.count).first, next == " " || next == "\t"
        else { return nil }
        let words = start.dropFirst(signs.count).trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: #"[ \t]+#+$"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "**", with: "")
        return words.isEmpty ? nil : words
    }

    /// A summary as plain text: a structured summary's fields each as *Label: text* (*Label:* alone for
    /// an empty field), joined by `separator` (a blank line by default, so each field is a paragraph), or
    /// the stored text without the model's marks (``pieces(_:)``).
    public static func plainText(responseText: String, format: ResponseFormat,
                                 separator: String = "\n\n") -> String {
        guard let fields = fields(responseText: responseText, format: format) else {
            return pieces(responseText).map(\.text).joined()
        }
        return fields.map { $0.text.isEmpty ? "\($0.label):" : "\($0.label): \($0.text)" }
            .joined(separator: separator)
    }
}
