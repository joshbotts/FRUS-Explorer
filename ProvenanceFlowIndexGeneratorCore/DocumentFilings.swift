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
import FRUSCoreKit
import SourceNoteKit

// MARK: - DocumentFilings

/// The year each document of a central file was filed in, from the app's full index.
///
/// The Department gave its file numbers new meanings in 1950, and a few of them again in 1960, so what a document's number means depends
/// on when it was filed. From about 1944 a number says so itself: `868.00/3–747` was filed on March 7, 1947. An older one has a serial
/// number there, and its document's own date stands for it. A collection's *Sources & Archives* goes by the same rule
/// (`DecimalFileSegment.filingYear`).
///
/// Version history:
///   1.0 — 2026-12-31 (row L215, the owner's answer 1122)
public struct DocumentFilings: Sendable {

    /// What the index has on one document.
    struct Filing: Sendable, Equatable {
        /// Its file's number, as its source note gives it: `868.00/3–747`.
        let number: String?
        /// Its date, where that is a day.
        let day: DecimalFileSegment.DocumentDay?
        /// The year of its date.
        let year: Int?

        /// - Parameters:
        ///   - number: The file's number.
        ///   - date: The document's date as the index keeps it, `1947-03-07`.
        ///   - precision: How exact that is: `day`, `month` or `year`.
        init(number: String?, date: String?, precision: String?) {
            let parts = date?.split(separator: "-").compactMap { Int($0) } ?? []
            self.number = number
            year = parts.first
            day = parts.count == 3 && (precision ?? "day") == "day"
                ? DecimalFileSegment.DocumentDay(year: parts[0], month: parts[1], day: parts[2]) : nil
        }
    }

    /// Each document's filing, by `"volume/document"`.
    private let filings: [String: Filing]

    /// None, for a run that tells no two files apart.
    public init() { filings = [:] }

    /// Filings given by hand, for a test.
    init(_ filings: [String: Filing]) { self.filings = filings }

    /// Reads the filings of every document whose class the full index at `database` has.
    static func read(database: URL) throws -> DocumentFilings {
        var filings: [String: Filing] = [:]
        try FullIndexFile(database).each("""
            SELECT s.volume_id, s.document_id, s.series_name, d.date_iso, d.date_precision
            FROM document_sources s LEFT JOIN document_dates d ON d.volume_id = s.volume_id AND d.document_id = s.document_id
            WHERE s.decimal_class IS NOT NULL
            """) { row in
            guard let volume = row[0], let document = row[1] else { return }
            filings["\(volume)/\(document)"] = Filing(number: row[2], date: row[3], precision: row[4])
        }
        return DocumentFilings(filings)
    }

    /// The year a document was filed in: its file number's own, or else its own.
    ///
    /// Where the two give one day of two different years, one of them is a misprint. `DecimalFileSegment.filingYear` takes the document's,
    /// which is right 74 times in the series. Its volume says when it's the document's that is wrong: `frus1950v04` prints a telegram of
    /// January 24, 1949, from file `611.68/1–2450`. There are 15 of those.
    ///
    /// - Parameters:
    ///   - document: The document, as `"volume/document"`.
    ///   - volumeYears: The years its volume covers.
    /// - Returns: The year, or `nil` where the index has none.
    func year(of document: String, volumeYears: ClosedRange<Int>?) -> Int? {
        guard let filing = filings[document] else { return nil }
        let year = DecimalFileSegment.filingYear(for: filing.number, documentDay: filing.day, documentYear: filing.year)
        guard let own = DecimalFileSegment.filingYear(for: filing.number, documentDay: nil, documentYear: nil), own != year,
              let volumeYears, volumeYears.contains(own), year.map(volumeYears.contains) != true else { return year }
        return own
    }
}

// MARK: - Files that share a number

extension ProvenanceFlowIndexRunner {

    /// Tells the files of a number that had two meanings apart, by the year each document was filed in: `868.00` becomes
    /// `868.00|1910-1949` for a paper on Greece and `868.00|1950-1963` for one on Yugoslavia (`CentralFileID`, the owner's answer 1122).
    ///
    /// Which numbers those are is the kit's rule over every document of the series (`DecimalClassLabelTable.periods(of:citedIn:)`), and
    /// the app's ranking takes the list from this file, so the two count the same files.
    ///
    /// - Parameters:
    ///   - classOf: Each document's class, by `"volume/document"`. It's changed where the document's number is two files.
    ///   - labels: What the Department's manuals say each number means.
    ///   - filings: When each document was filed.
    ///   - volumeYears: The years each volume covers, for a document whose year the index lacks.
    /// - Returns: The numbers with two meanings, with the years of each as `CentralFileID` writes them: `["1910-1949", "1950-1963"]`.
    static func separateRenumbered(_ classOf: inout [String: String], labels: DecimalClassLabelTable, filings: DocumentFilings,
                                   volumeYears: [String: ClosedRange<Int>]) -> [String: [String]] {
        var filed: [String: [(document: String, years: ClosedRange<Int>)]] = [:]
        for (document, key) in classOf where !CollectionKeying.isSubjectNumericClass(key) {
            let volume = volumeYears[String(document.prefix { $0 != "/" })]
            guard let years = filings.year(of: document, volumeYears: volume).map({ $0...$0 }) ?? volume else { continue }
            filed[key, default: []].append((document, years))
        }
        var renumbered: [String: [String]] = [:]
        for (key, documents) in filed {
            let counts = documents.reduce(into: [ClosedRange<Int>: Int]()) { $0[$1.years, default: 0] += 1 }
            guard let periods = labels.periods(of: key, citedIn: counts) else { continue }
            renumbered[key] = periods.all.map { "\($0.lowerBound)-\($0.upperBound)" }
            for (document, years) in documents {
                classOf[document] = CentralFileID(number: key, years: periods.period(of: years)).text
            }
        }
        return renumbered
    }

    /// The years each volume of the manifest covers, by the rule the app places volumes by (`VolumeYears`).
    static func volumeYears(manifestPath: String) throws -> [String: ClosedRange<Int>] {
        try ProvenanceFlowMeasurement.yearsByVolume(manifestPath: manifestPath).mapValues { $0.first...$0.last }
    }
}
