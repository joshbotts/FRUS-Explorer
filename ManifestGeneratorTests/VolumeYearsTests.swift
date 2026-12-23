// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import TEIHeaderKit

/// The one rule for the years a volume covers (`VolumeYears`, the owner's answer 793).
///
/// The titles and dates are the shipped manifest's own, written out here so that each case can be read; ``shippedManifest()``
/// reads the file itself.
///
/// Version history:
///   1.0 — Session 2026-12-23 (L176): initial implementation
@Suite("A volume's years")
struct VolumeYearsTests {

    /// The first and last years, and the middle one, that `title` and its volume's facts give.
    private func years(_ title: String, _ subseries: String, _ earliest: String?, _ latest: String?) -> [Int]? {
        VolumeYears(title: title, subseries: subseries, earliest: earliest, latest: latest)
            .map { [$0.first, $0.last, $0.middle] }
    }

    @Test("The years in the title count, narrowed to the documents' own")
    func theTitleNarrowedByTheDocuments() {
        let series = "Foreign Relations of the United States, "
        // One stray date moved each of these whole: a telegram of 1956 misprinted 1965, and a document from 1975.
        #expect(years(series + "1955–1957, Arab-Israeli Dispute, January 1–July 26, 1956, Volume XV", "1955-57",
                      "1956-01-01T00:00:00-05:00", "1965-05-04T23:59:59-05:00") == [1956, 1956, 1956])
        #expect(years(series + "1952–1954, Guatemala", "1952-54", "1952-01-11", "1975-05-12") == [1952, 1954, 1953])
        #expect(years("Foreign Relations of the United States, Diplomatic Papers, The Conference of Berlin (The Potsdam "
                      + "Conference), 1945, Volume II", "1945", "1945-02-11", "1960-03-28") == [1945, 1945, 1945])
        // The documents narrow a title that says more than the volume holds.
        #expect(years(series + "1917–1972, Public Diplomacy, World War I", "1917-72", "1917-08-13", "1919-06-01")
                == [1917, 1919, 1918])
        // Dates that never meet the title's years leave the title's standing (these are made up: no volume is so).
        #expect(years("Papers Relating to the Foreign Relations of the United States, 1902, Appendix II", "1902",
                      "1697-01-01", "1700-01-01") == [1902, 1902, 1902])
    }

    @Test("A title that gives the series' years and its own counts by its own, from the first to the last")
    func theVolumesOwnYears() {
        let series = "Foreign Relations of the United States, "
        #expect(years(series + "1969–1976, Volume XXXVII, Energy Crisis, 1974–1980", "1969-76",
                      "1974-08-13", "1981-01-13") == [1974, 1980, 1977])
        #expect(years(series + "1952–1954, Iran, 1951–1954, Second Edition", "1951-54", "1951-02-23", "1954-12-07")
                == [1951, 1954, 1952])
        #expect(years(series + "1961–1963, Volume X, Cuba, January 1961–September 1962", "1961-63", "1961-01-03",
                      "1962-09-28") == [1961, 1962, 1961])
        // Two parts with years of their own: both count.
        #expect(years(series + "1969–1976, Volume XXIV, Middle East Region and Arabian Peninsula, 1969–1972; Jordan, "
                      + "September 1970", "1969-76", "1969-01-21", "1972-12-31") == [1969, 1972, 1970])
        // Neither set is the series', since neither follows its name.
        #expect(years(series + "The Conferences at Washington, 1941–1942, and Casablanca, 1943", "1941-43",
                      "1941-12-08", "1943-02-04") == [1941, 1943, 1942])
        // The day a message went to Congress is a year of the title's too, and the middle stays the volume's own.
        #expect(years("Papers Relating to the Foreign Relations of the United States, For the Year 1887, Transmitted to "
                      + "Congress, With a Message of the President, June 26, 1888", "1887", "1880-12-04", "1888-06-26")
                == [1887, 1888, 1887])
    }

    @Test("A title that gives no year takes its subseries' years, and with neither the documents' stand")
    func whereTheTitleGivesNone() {
        #expect(years("Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the First "
                      + "Session Thirty-eighth Congress, Part I", "1863", "1861-11-13", "1863-12-15") == [1863, 1863, 1863])
        #expect(years("Volume in preparation", "1969-76", "1971-02-01", "1973-06-30") == [1971, 1973, 1972])
        // A side-loaded file with a name and a title of its own.
        #expect(years("Selected Memoranda of Conversation", "sideloaded", "1971-02-01", "1973-06-30")
                == [1971, 1973, 1972])
        #expect(years("Selected Memoranda of Conversation", "sideloaded", nil, "1963-06-30") == [1963, 1963, 1963])
        #expect(years("Selected Memoranda of Conversation", "sideloaded", "1955", nil) == [1955, 1955, 1955])
        #expect(years("Selected Memoranda of Conversation", "sideloaded", "n.d.", "unknown") == nil)
        #expect(years("Selected Memoranda of Conversation", "sideloaded", nil, nil) == nil)
    }

    @Test("A title reads the same broken over lines, with a hyphen for a dash, or with a second year cut to two digits")
    func waysOfWritingTheSameYears() {
        let broken = "Foreign Relations of the United\n                    States, 1969–1976, Volume\n"
            + "                    XXXVII, Energy Crisis, 1974–1980"
        #expect(years(broken, "1969-76", nil, nil) == [1974, 1980, 1977])
        for set in ["1974–1980", "1974-1980", "1974—1980", "1974–80", "1974-80"] {
            #expect(years("Foreign Relations of the United States, 1969–76, Volume XXXVII, Energy Crisis, \(set)", "", nil,
                          nil) == [1974, 1980, 1977], "\(set)")
        }
        // Numbers of four digits that are no year, a year inside a longer number, and a day after a year.
        #expect(years("Lot 6530, Box 19455, Decision 1066", "", nil, nil) == nil)
        #expect(years("Records from 1947-06-05 on", "", nil, nil) == [1947, 1947, 1947])
        // A second year before the first is not a range.
        #expect(years("Letters, 1950-49", "", nil, nil) == [1950, 1950, 1950])
    }

    @Test("Every volume in the shipped manifest has years, and stands inside the series'")
    func shippedManifest() throws {
        struct Entry: Decodable {
            struct Dates: Decodable { let earliest: String?; let latest: String? }
            let volumeId: String
            let title: String
            let subseries: String
            let dateRange: Dates
        }
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/manifest.json")
        let entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: url))
        #expect(entries.count > 500, "read only \(entries.count) volumes")
        var yearless: [String] = []
        for entry in entries {
            let years = try #require(VolumeYears(title: entry.title, subseries: entry.subseries,
                                                 earliest: entry.dateRange.earliest, latest: entry.dateRange.latest),
                                     "\(entry.volumeId) has no years")
            #expect((1861...1992).contains(years.first) && (1861...1992).contains(years.last),
                    "\(entry.volumeId): \(years.first)–\(years.last)")
            guard let named = VolumeYears.named(in: entry.title) else { yearless.append(entry.volumeId); continue }
            #expect(named.first <= years.first && years.last <= named.last,
                    "\(entry.volumeId) covers \(years.first)–\(years.last), outside its title's \(named.first)–\(named.last)")
        }
        // The saved tables say that such a volume takes the year in its subseries' name.
        #expect(yearless.sorted().first == "frus1861" && yearless.sorted().last == "frus1868p2" && yearless.count == 18,
                "\(yearless)")
    }
}
