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
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// The names historians use for documents, which the series' graph of cross-references gives them (row L189, the owner's
/// answer 760): the table's own form, and its documents held to the bundled series.
///
/// Version history:
///   1.0 — 2026-12-28 (row L189): initial implementation
///   1.1 — 2026-12-29 (row L189): the nine with no heading are listed
@Suite("Series maps — the names historians use")
struct SeriesDocumentNamesTests {

    /// A line that doesn't parse is left out of `all`, and its document would go by its volume with nothing to say so.
    @Test("Every line of the table is a name, and no document has two")
    func everyLineIsAName() {
        let lines = SeriesDocumentNames.table.split(separator: "\n").map(String.init)
        let refused = lines.filter { SeriesDocumentNames.parse($0) == nil }
        #expect(refused.isEmpty, "not a name: \(refused)")
        #expect(lines.count == 564 && SeriesDocumentNames.all.count == 564, "\(lines.count) lines")
        let documents = SeriesDocumentNames.all.map { $0.volumeID + " " + $0.documentID }
        #expect(Set(documents).count == documents.count, "a document is named twice")
        for name in SeriesDocumentNames.all {
            // The year is given once, after the name, and is one that the series covers.
            #expect(!name.name.contains(String(name.year)), "\(name.title)")
            #expect((1861...1992).contains(name.year), "\(name.title)")
            #expect(name.title == "\(name.name), \(name.year)")
        }
    }

    /// The volumes print these nine with no heading, and the table has "-" for each. No words hold them to their documents, so
    /// they're listed: a tenth is then somebody's choice. The volumes' own suite holds each to what the Office's file has in the
    /// heading's place.
    @Test("Nine of the documents have no heading, and no tenth has joined them")
    func theNineWithNoHeading() {
        let unheaded = SeriesDocumentNames.all.filter { $0.heading.isEmpty }.map { $0.volumeID + " " + $0.documentID }
        #expect(unheaded.sorted() == ["frus1898 d711a", "frus1898 d712a", "frus1907p2 d508b", "frus1907p2 d508e", "frus1907p2 d508f",
                                      "frus1907p2 d508i", "frus1907p2 d508j", "frus1907p2 d508k", "frus1911 d313"])
    }

    @Test("A line of another form is no name")
    func linesOfAnotherForm() throws {
        let good = try #require(SeriesDocumentNames.parse("  frus1941v01 d372 | Atlantic Charter | 1941 | Joint Statement"))
        #expect(good.volumeID == "frus1941v01" && good.documentID == "d372" && good.title == "Atlantic Charter, 1941")
        #expect(good.heading == "Joint Statement")
        #expect(SeriesDocumentNames.parse("frus1898 d712a | Treaty of Paris | 1898 | -")?.heading == "")
        for line in ["", "frus1941v01 d372 | Atlantic Charter | 1941", "frus1941v01 | Atlantic Charter | 1941 | Joint",
                     "frus1941v01 d372 |  | 1941 | Joint", "frus1941v01 d372 | Atlantic Charter | c. 1941 | Joint"] {
            #expect(SeriesDocumentNames.parse(line) == nil, "\(line)")
        }
    }

    /// The bundled map and the bundled series maps held to it.
    private static func bundled() throws -> (map: SemanticMapFixture.Loaded, maps: SeriesBundledMaps) {
        let map = try SemanticMapFixture.load()
        return (map, try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: map.mapIndex))
    }

    /// The names the owner approved for the website's picture in November 2026, which one table now gives both.
    @Test("The ten documents most cited in the series go by the names on the website's picture, in its order")
    func theTenMostCited() throws {
        let (map, maps) = try Self.bundled()
        let citedBy = SeriesGraph.citedBy(links: maps.links)
        let ten = SeriesGraph.mostCited(citedBy: citedBy, scope: nil, limit: SeriesGraph.labelledDocumentLimit)
        let titles = ten.map { row -> String in
            guard let document = map.index.document(at: row) else { return "no document at \(row)" }
            return SeriesDocumentNames.name(volumeID: document.volumeID, documentID: document.documentID)?.title
                ?? document.volumeID + " " + document.documentID
        }
        #expect(titles == ["Atlantic Charter, 1941", "Potsdam communiqué, 1945", "Potsdam protocol, 1945",
                           "Moscow protocol, 1943", "Nine-Power Treaty, 1922", "Treaty with Germany, 1923",
                           "Yalta communiqué, 1945", "Five-Power Treaty, 1922", "Declaration by United Nations, 1942",
                           "Boxer Protocol, 1901"])
        #expect(SeriesDocumentNames.name(volumeID: "frus1906p2", documentID: "d569") == nil,
                "Secretary Root's letter is cited for the Act of Algeciras, which it doesn't hold")
    }

    /// The owner's rule of 2026-12-28 (answers 955 and 958): "cable 243 should be struck or should gain its originator".
    @Test("A name says whose the document is, where another could answer to it")
    func aNameSaysWhoseItIs() {
        func title(_ volumeID: String, _ documentID: String) -> String? {
            SeriesDocumentNames.name(volumeID: volumeID, documentID: documentID)?.title
        }
        #expect(title("frus1961-63v03", "d281") == "State Department Cable 243, 1963")
        #expect(title("frus1964-68v19", "d542") == "UN Resolution 242, 1967")
        #expect(title("frus1961-63v01", "d210") == "Taylor Report on Vietnam, 1961")
        #expect(title("frus1918Supp01v01", "d59") == "Wilson’s Four Principles, 1918")
        #expect(title("frus1955-57v17", "d78") == "U.S. aide-mémoire to Israel, February 11, 1957")
    }

    @Test("Each named document is in the series, and another document cites it")
    func eachIsInTheSeries() throws {
        let (map, maps) = try Self.bundled()
        let citedBy = SeriesGraph.citedBy(links: maps.links)
        for name in SeriesDocumentNames.all {
            let row = map.index.row(documentID: name.documentID, volumeID: name.volumeID)
            #expect(row != nil, "\(name.title): no \(name.volumeID) \(name.documentID)")
            if let row { #expect(citedBy[row] > 0, "\(name.title) is cited by nothing, so no graph names it") }
        }
    }

    /// A label tells two documents of one name apart by their volumes, as the Yalta communiqué's two printings.
    @Test("Documents that share a name are in different volumes")
    func sharedNamesAreInDifferentVolumes() {
        let shared = Dictionary(grouping: SeriesDocumentNames.all, by: \.title).filter { $0.value.count > 1 }
        #expect(shared.count == 11, "\(shared.keys.sorted())")
        for (title, documents) in shared {
            #expect(Set(documents.map(\.volumeID)).count == documents.count, "\(title): \(documents)")
        }
    }
}

#if !SWIFT_PACKAGE
/// Each name held to its document's heading in the published volumes (row L189): where the Office corrects a volume and a
/// document's number moves, its name would go to another document.
///
/// It runs only with `TEST_RUNNER_FRUS_TEI_MIRROR` set on the xcodebuild process; without it, it is skipped, and a green
/// run proves nothing. `tools/series-maps/maps_names.py` asks the same of each corpus the website's pictures are drawn
/// from.
///
/// Version history:
///   1.0 — 2026-12-28 (row L189): initial implementation
///   1.1 — 2026-12-29 (row L189): the nine documents printed with no heading are held to the *[Untitled]* that the Office's files
///          give them. L206 found that the project didn't name this file, so Xcode had never compiled this suite
@Suite("Series maps — the names against the volumes",
       .enabled(if: RealTEICorpus.hasVolumes(Array(Set(SeriesDocumentNames.all.map(\.volumeID)))),
                "requires FRUS_TEI_MIRROR pointing at a local frus TEI volumes mirror"))
struct SeriesDocumentNamesCorpusTests {

    /// What the Office's files give a document that is printed with no heading, for which the table has "-".
    private static let untitled = "[Untitled]"

    /// A volume's documents' headings are read out of its bytes, since a parse of 258 volumes takes minutes.
    @Test("Every named document still has the heading its name was given for")
    func everyHeadingIsAsItWas() throws {
        let folder = try #require(RealTEICorpus.volumesDirectory)
        var read = 0
        for (volumeID, names) in Dictionary(grouping: SeriesDocumentNames.all, by: \.volumeID) {
            let xml = try Data(contentsOf: folder.appendingPathComponent(volumeID + ".xml"), options: .mappedIfSafe)
            for name in names {
                guard let heading = Self.heading(of: name.documentID, in: xml) else {
                    Issue.record("\(name.title): \(volumeID) has no \(name.documentID)")
                    continue
                }
                #expect(Self.letters(heading).contains(Self.letters(name.heading.isEmpty ? Self.untitled : name.heading)),
                        "\(name.title): \(volumeID) \(name.documentID) is headed “\(heading.prefix(90))”")
                read += 1
            }
        }
        #expect(read == SeriesDocumentNames.all.count)
    }

    /// The heading a volume prints for a document, its notes and its marks aside, or `""` for one with none; `nil` where the
    /// volume has no such document.
    private static func heading(of documentID: String, in xml: Data) -> String? {
        guard let start = xml.range(of: Data("xml:id=\"\(documentID)\"".utf8)) else { return nil }
        guard let open = xml.range(of: Data("<head".utf8), in: start.upperBound..<xml.endIndex),
              let close = xml.range(of: Data("</head>".utf8), in: open.upperBound..<xml.endIndex) else { return "" }
        // The next division's heading is another document's.
        if let next = xml.range(of: Data("<div".utf8), in: start.upperBound..<xml.endIndex), next.lowerBound < open.lowerBound {
            return ""
        }
        return String(decoding: xml[open.lowerBound..<close.lowerBound], as: UTF8.self)
            .replacingOccurrences(of: "<note[\\s\\S]*?</note>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
    }

    /// A heading without its spaces or its capitals: a line break in one is a space, or nothing.
    private static func letters(_ text: String) -> String {
        text.components(separatedBy: .whitespacesAndNewlines).joined().lowercased()
    }
}
#endif
