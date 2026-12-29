// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import CentralFilesIndexGeneratorCore

/// Tests that the v2 search response decoder matches NARA's real response shape
/// (`body.hits.hits[]._source.record`, cursor in `sort[0]`), as used by NARA's own
/// bulk-download scripts.
struct CatalogResponseDecodeTests {

    /// A page shaped like the real API: `naId` as a number, cursor as a number.
    private let pageJSON = """
    {
      "statusCode": 200,
      "body": {
        "hits": {
          "hits": [
            {
              "_source": { "record": { "naId": 19779414, "title": "Numerical File: 7179-7187" } },
              "sort": [ 19779414 ]
            },
            {
              "_source": { "record": { "naId": "19174810", "title": "Numerical File: 682-699" } },
              "sort": [ "abc123" ]
            }
          ]
        }
      }
    }
    """

    @Test("Decodes records with numeric or string naId and a cursor")
    func decodesPage() throws {
        let data = Data(pageJSON.utf8)
        let page = try NARACatalogHarvestClient.decodePage(data)

        #expect(page.records.count == 2)
        #expect(page.records[0] == CatalogRecord(naId: "19779414", title: "Numerical File: 7179-7187"))
        #expect(page.records[1].naId == "19174810")
        // Cursor is the last hit's sort[0], stringified.
        #expect(page.nextCursor == "abc123")
    }

    @Test("Extracts the record group number from the recordGroup-level ancestor")
    func decodesRecordGroup() throws {
        let json = """
        { "statusCode": 200, "body": { "hits": { "hits": [
          { "_source": { "record": {
              "naId": 602231, "title": "The Secretary's Memorandums of Conversation",
              "levelOfDescription": "series",
              "ancestors": [
                { "naId": 10, "levelOfDescription": "recordGroup", "recordGroupNumber": 59,
                  "title": "General Records of the Department of State", "distance": 1 }
              ] } }, "sort": [1] }
        ] } } }
        """
        let page = try NARACatalogHarvestClient.decodePage(Data(json.utf8))
        #expect(page.records.first?.recordGroupNumber == "59")
        // A record with no recordGroup ancestor exposes nil (trusted by the lot verifier).
        let plain = try NARACatalogHarvestClient.decodePage(Data(pageJSON.utf8))
        #expect(plain.records.first?.recordGroupNumber == nil)
    }

    @Test("Empty hits list yields no records and no cursor (end of pagination)")
    func decodesEmptyPage() throws {
        let json = #"{ "statusCode": 200, "body": { "hits": { "hits": [] } } }"#
        let page = try NARACatalogHarvestClient.decodePage(Data(json.utf8))
        #expect(page.records.isEmpty)
        #expect(page.nextCursor == nil)
    }

    @Test("Drops records missing naId or title")
    func dropsIncompleteRecords() throws {
        let json = """
        { "statusCode": 200, "body": { "hits": { "hits": [
          { "_source": { "record": { "title": "Numerical File: 1-9" } }, "sort": [1] },
          { "_source": { "record": { "naId": 42 } }, "sort": [2] },
          { "_source": { "record": { "naId": 7, "title": "Numerical File: 10-19" } }, "sort": [3] }
        ] } } }
        """
        let page = try NARACatalogHarvestClient.decodePage(Data(json.utf8))
        #expect(page.records.count == 1)
        #expect(page.records[0].naId == "7")
    }

    @Test("Throws on a non-2xx API statusCode")
    func throwsOnAPIError() {
        let json = #"{ "statusCode": 429, "body": { "hits": { "hits": [] } } }"#
        #expect(throws: NARACatalogHarvestError.self) {
            _ = try NARACatalogHarvestClient.decodePage(Data(json.utf8))
        }
    }
}

/// What the harvest client's own searches ask the Catalog for, read back from a stub that puts the address in each record's title.
///
/// No key is used and nothing is sent. The two searches sent `rows` and `description.recordGroupNumber`, which version 2 of the API
/// doesn't know and ignores, so a lot was looked for in every record group.
///
/// Version history:
///   1.0 — 2026-12-28 (row L187): initial implementation
@Suite("What the harvest client's searches ask for (L187)")
struct HarvestSearchNamesTests {

    /// Answers with one record: of the level asked for, or a series; of the record group asked for; with the lot number asked for.
    final class EchoingCatalog: URLProtocol {
        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func stopLoading() {}

        override func startLoading() {
            let asked = HarvestSearchNamesTests.names(in: request.url!)
            let group = Int(asked["recordGroupNumber"] ?? "") ?? 0
            let record: [String: Any] = [
                "naId": 7, "title": request.url!.absoluteString, "levelOfDescription": asked["levelOfDescription"] ?? "series",
                "recordGroupNumber": group, "ancestors": [["distance": 1, "levelOfDescription": "recordGroup", "recordGroupNumber": group]],
                "variantControlNumbers": [["number": asked["variantControlNumber_is"] ?? ""]],
            ]
            let body = try! JSONSerialization.data(withJSONObject: ["statusCode": 200, "body": ["hits": ["hits": [["_source": ["record": record], "sort": [7]]]]]])
            client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!,
                                cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    /// The names a search's address sends, with their values.
    static func names(in url: URL) -> [String: String] {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(items.map { ($0.name, $0.value ?? "") }) { first, _ in first }
    }

    @Test("A lot and a record group are looked for by the names version 2 of the Catalog's API has")
    func searchesSendTheCatalogsNames() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [EchoingCatalog.self]
        let client = NARACatalogHarvestClient(apiKey: "none", session: URLSession(configuration: configuration))
        let lot = try #require(try await client.resolveLotFile(normalized: "63D351", recordGroup: "59"), "the lot's search accepted nothing")
        let lotSearch = try #require(URL(string: lot.record.title))
        #expect(Self.names(in: lotSearch) == ["variantControlNumber_is": "63D351", "recordGroupNumber": "59", "limit": "20"])
        let group = try #require(try await client.resolveRecordGroup(number: "84"))
        let groupSearch = try #require(URL(string: group.title))
        #expect(Self.names(in: groupSearch) == ["recordGroupNumber": "84", "levelOfDescription": "recordGroup", "limit": "3"])
    }
}
