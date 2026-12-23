// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - VolumeYears

/// The years one FRUS volume covers, and the one year it counts under wherever the app groups volumes by years.
///
/// ## The rule (the owner's answer 793)
/// A volume covers the years its title gives, narrowed to its documents' own years where the two overlap. Where volumes go
/// into decades, eras or other groups of years, each counts once, under the middle of its years (``middle``).
///
/// - A title that gives the series' years and then the volume's own (`Foreign Relations of the United States, 1969–1976,
///   Volume XXXVII, Energy Crisis, 1974–1980`) counts by its own, from the first year it names to the last.
/// - A title that gives no year takes the years in its subseries' name: 18 volumes, `frus1861` to `frus1868p2`.
/// - Where neither gives one, as for a side-loaded file with a name and a title of its own, the documents' years stand.
///
/// ## Why not the documents' years alone
/// Until row L176 a volume stood halfway between its earliest and its latest document, so one date moved a whole volume.
/// `frus1955-57v15` counted under 1960, because a telegram of 4 May 1956 is misprinted 1965, and `frus1952-54Guat` under
/// 1963, because its last document is from 1975. Measured on 2026-12-23 against an index of the whole series at version 81:
/// 501 of the 553 volumes stood in the group of years most of their documents fall in, and by this rule 549 do.
///
/// ## Why it is here
/// The app and its kit, the generator of `source-provenance-index.json` and the packer of the semantic map each place volumes,
/// and each had the arithmetic for itself. This is the smallest kit that all of them can read, and it already owns what a
/// volume's header says.
///
/// Version history:
///   1.0 — Session 2026-12-23 (L176): initial implementation
public struct VolumeYears: Sendable, Hashable {

    /// The first year the volume covers.
    public let first: Int

    /// The last year the volume covers, never earlier than ``first``.
    public let last: Int

    /// The year the volume counts under: the middle of its years, the earlier of the two where their number is even.
    public var middle: Int { (first + last) / 2 }

    /// The years between two, in either order.
    public init(_ one: Int, _ other: Int) {
        first = min(one, other)
        last = max(one, other)
    }

    /// The years a volume covers, by the rule above, or `nil` when nothing gives one.
    ///
    /// - Parameters:
    ///   - title: The volume's full title. A header breaks it over several lines, which are read as one.
    ///   - subseries: The subseries' name, as the manifest writes it (`1969-76`, `1861`).
    ///   - earliest: The volume's earliest document date, as the header gives it, in ISO form.
    ///   - latest: The volume's latest document date. Where only one of the two gives a year, it stands for both.
    public init?(title: String, subseries: String, earliest: String?, latest: String?) {
        let dates = [earliest, latest].compactMap { $0.flatMap(Self.year(inDate:)) }
        let documents = dates.first.flatMap { one in dates.last.map { VolumeYears(one, $0) } }
        guard let named = Self.named(in: title) ?? Self.sets(in: subseries).first?.years else {
            guard let documents else { return nil }
            self = documents
            return
        }
        if let documents, max(named.first, documents.first) <= min(named.last, documents.last) {
            self.init(max(named.first, documents.first), min(named.last, documents.last))
        } else {
            self = named
        }
    }

    // MARK: Reading a title

    /// The years a title gives the volume itself, from the first it names to the last, or `nil` when it names none.
    ///
    /// The series' years come right after the series' name, and are left out when the title goes on to give the volume's own.
    /// `The Conferences at Washington, 1941–1942, and Casablanca, 1943` names no years for the series, so both of its sets
    /// are the volume's: 1941 to 1943.
    static func named(in title: String) -> VolumeYears? {
        let text = title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        var sets = sets(in: text)
        if sets.count > 1,
           String(decoding: text.utf8.prefix(sets[0].offset), as: UTF8.self).hasSuffix("United States, ") {
            sets.removeFirst()
        }
        guard let first = sets.map(\.years.first).min(), let last = sets.map(\.years.last).max() else { return nil }
        return VolumeYears(first, last)
    }

    /// Each set of years `text` names, in order, with where it starts: a year alone, or two joined by a dash, the second in
    /// full or by its last two digits (`1961–1963`, `1961-63`).
    ///
    /// A number counts as a year when it has four digits and falls in 1700–2099, so a volume's or a document's number is
    /// never read as one.
    static func sets(in text: String) -> [(years: VolumeYears, offset: Int)] {
        let bytes = Array(text.utf8)
        var found: [(years: VolumeYears, offset: Int)] = []
        var index = 0
        while index < bytes.count {
            let number = number(in: bytes, at: index)
            guard number.length > 0 else { index += 1; continue }
            let start = index
            index += number.length
            guard number.length == 4, (1700...2099).contains(number.value) else { continue }
            var years = VolumeYears(number.value, number.value)
            let dash = dashLength(in: bytes, at: index)
            let second = dash > 0 ? Self.number(in: bytes, at: index + dash) : (value: 0, length: 0)
            let end = second.length == 2 ? number.value / 100 * 100 + second.value : second.length == 4 ? second.value : 0
            if end >= number.value {
                years = VolumeYears(number.value, end)
                index += dash + second.length
            }
            found.append((years, start))
        }
        return found
    }

    /// The year in a date, its first four digits that stand together (`1952-01-01T00:00:00-05:00`), or `nil` for text with none.
    private static func year(inDate date: String) -> Int? {
        let bytes = Array(date.utf8)
        var index = 0
        while index < bytes.count {
            let number = number(in: bytes, at: index)
            if number.length == 4 { return number.value }
            index += max(number.length, 1)
        }
        return nil
    }

    /// The whole number that starts at `index`, with how many digits it has: none where no digit stands there. The value is
    /// of its first nine digits, and no caller reads one longer than four.
    private static func number(in bytes: [UInt8], at index: Int) -> (value: Int, length: Int) {
        var value = 0, length = 0
        while index + length < bytes.count, (48...57).contains(bytes[index + length]) {
            if length < 9 { value = value * 10 + Int(bytes[index + length] - 48) }
            length += 1
        }
        return (value, length)
    }

    /// The length in bytes of the hyphen or dash at `index`, or 0 where there is none. The en and em dashes and their kin are
    /// three bytes in UTF-8, E2 80 90 to E2 80 95.
    private static func dashLength(in bytes: [UInt8], at index: Int) -> Int {
        guard index < bytes.count else { return 0 }
        if bytes[index] == 0x2D { return 1 }
        guard index + 2 < bytes.count, bytes[index] == 0xE2, bytes[index + 1] == 0x80,
              (0x90...0x95).contains(bytes[index + 2]) else { return 0 }
        return 3
    }
}
