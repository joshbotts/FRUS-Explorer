// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

/// The kit's sentences at a count of one, through the functions a host calls (row L139, #2229).
///
/// `CodingStandardsAuditTests`' count scan held 240 strings that wrote a count before a plural noun
/// with no singular, 16 of them in the kit. These are the kit's that a reader meets at one, driven
/// through the kit's own functions, so that a sentence's form is read as a reader gets it: on `v2`
/// as row L139 found it, each printed "1 results", "1 volumes indexed" or "1 documents jointly
/// supplied". The app's own are `CountCopySiteTests`'.
///
/// Version history:
///   1.0 — 2026-12-18: row L139 (#2229)
@Suite("Counts of one: the kit's sentences say one as one (#2229)")
struct CountsOfOneTests {

    /// The locale every count here is formatted in.
    static let locale = Locale(identifier: "en_US")

    /// The method appendix's host: no data files, and a fixed locale, calendar and time zone.
    static let host = QueryMethodAppendix.Host(
        appVersion: "1.1.1", resources: .none, locale: locale,
        calendar: Calendar(identifier: .gregorian), timeZone: TimeZone(identifier: "UTC")!)

    /// One search's line in the plain-text appendix a collection export prints, split at its
    /// separators: the date, the query, the count, the volumes indexed, then the scope's phrases.
    ///
    /// - Parameter count: The search's count, its volumes indexed and each of its scope's counts.
    /// - Returns: The line's parts.
    static func appendixLineParts(count: Int) -> [String] {
        let parameters = SearchParameters(
            keywords: "Kennan",
            subjectTagIds: (1...count).map { "subject-\($0)" },
            volumeIds: (1...count).map { "frus1946v0\($0)" },
            documentIds: (1...count).map { "frus1946v06/d\($0)" },
            excludeDocumentIds: (1...count).map { "frus1946v06/d\(100 + $0)" })
        let search = RecordedSearch(
            id: UUID(uuidString: "00000000-0000-0000-0000-00000000A139")!, queryText: "Kennan",
            resultCount: count, executedAt: Date(timeIntervalSince1970: 1_766_000_000),
            loadedCount: count, matchCount: count, fetchLimit: 7_500, indexedVolumeCount: count,
            scopeSignature: SearchScopeSignature.signature(for: parameters))
        let appendix = QueryMethodAppendix.make(
            recordedSearches: [search], corpusNames: [:], projectName: nil, researchQuestion: nil,
            generatedAt: Date(timeIntervalSince1970: 1_766_000_000))
        guard let line = appendix.plainTextLines(for: host).last else { return [] }
        return line.components(separatedBy: " · ").flatMap { $0.components(separatedBy: "; ") }
    }

    @Test("A method appendix line says 1 result, 1 volume indexed and a scope of 1 of each")
    func appendixLineAtOne() {
        let parts = Self.appendixLineParts(count: 1)
        for expected in ["1 result", "1 volume indexed", "1 volume", "1 document", "1 document excluded",
                         "1 subject tag"] {
            #expect(parts.contains(expected), "No “\(expected)” in \(parts)")
        }
    }

    @Test("The same line at two keeps its plurals")
    func appendixLineAtTwo() {
        let parts = Self.appendixLineParts(count: 2)
        for expected in ["2 results", "2 volumes indexed", "2 volumes", "2 documents", "2 documents excluded",
                         "2 subject tags"] {
            #expect(parts.contains(expected), "No “\(expected)” in \(parts)")
        }
    }

    @Test("The Archival network's shared-documents measure says 1 shared document")
    func sharedDocumentsAtOne() {
        #expect(ArchivalEdgeMeasure.sharedDocuments.detail(shared: 3, documents: 1)
                == "1 shared document")
        #expect(ArchivalEdgeMeasure.sharedDocuments.detail(shared: 3, documents: 2)
                == "2 shared documents")
    }

    @Test("The words over a cross-reference graph in groups count 1 document and 1 page")
    func graphGroupsAtOne() {
        #expect(DisplayGroup.countPhrase(documents: 1, pages: 0) == "1 document")
        #expect(DisplayGroup.countPhrase(documents: 2, pages: 1) == "2 documents and 1 page")
        #expect(DisplayGroup.countPhrase(documents: 1, pages: 3) == "1 document and 3 pages")
        #expect(DisplayGroup.countPhrase(documents: 0, pages: 1) == "1 page")
        #expect(DisplayGroup.note(documents: 40, pages: 1) == "40 documents and 1 page, in groups. Select one to open it.")
    }
}
