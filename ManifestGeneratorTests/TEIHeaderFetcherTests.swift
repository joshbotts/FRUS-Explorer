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
import TEIHeaderKit

/// Reading a volume's header and no more of its file, for the manifest generator and, since row L205, for the app.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation, as the fetcher moved into TEIHeaderKit
@Suite("TEIHeaderFetcher — the beginning of a volume's file")
struct TEIHeaderFetcherTests {

    /// Answers a volume's file from its address alone: a header of the length the address gives, then a body; a file with no
    /// header in it; or a status that is no success. It sends the name it was asked under back as the volume's title.
    final class StubHost: URLProtocol {
        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func stopLoading() {}

        override func startLoading() {
            guard let url = request.url, let client else { return }
            let parts = url.lastPathComponent.split(separator: "-").map(String.init)
            let status = parts[0] == "status" ? Int(parts[1]) ?? 500 : 200
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
            client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            let name = request.value(forHTTPHeaderField: "User-Agent") ?? "nobody"
            let open = "<TEI><teiHeader><fileDesc><titleStmt><title>\(name)</title></titleStmt></fileDesc><note>"
            switch parts[0] {
            case "header":
                let body = open + String(repeating: "n", count: Int(parts[1]) ?? 0) + "</note></teiHeader><text>"
                    + String(repeating: "body ", count: 40_000)
                client.urlProtocol(self, didLoad: Data(body.utf8))
            case "headerless":
                client.urlProtocol(self, didLoad: Data(String(repeating: "n", count: Int(parts[1]) ?? 0).utf8))
            default: break
            }
            client.urlProtocolDidFinishLoading(self)
        }
    }

    private static func fetch(_ file: String, as userAgent: String? = nil) async throws -> Data {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubHost.self]
        let url = try #require(URL(string: "https://example.com/\(file)"))
        let session = URLSession(configuration: configuration)
        guard let userAgent else { return try await TEIHeaderFetcher.fetch(from: url, session: session) }
        return try await TEIHeaderFetcher.fetch(from: url, session: session, userAgent: userAgent, timeout: 5)
    }

    /// The longest header of the 553 volumes ends 441 KB into its file, and the day of publication stands at a header's end.
    @Test("The header comes back whole and alone, short or as long as the longest", arguments: [10, 4_000, 4_096, 60_000, 441_386])
    func theHeaderAlone(length: Int) async throws {
        let data = try await Self.fetch("header-\(length)")
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.hasSuffix("</note></teiHeader></TEI>"))
        #expect(!text.contains("body"))
        #expect(data.count == length + "<TEI><teiHeader><fileDesc><titleStmt><title>\(TEIHeaderFetcher.generatorUserAgent)</title></titleStmt></fileDesc><note></note></teiHeader></TEI>".utf8.count)
        #expect(try TEIHeaderParser.parse(data).title == TEIHeaderFetcher.generatorUserAgent)
    }

    @Test("The host is given the name the caller has")
    func theCallersName() async throws {
        #expect(try TEIHeaderParser.parse(try await Self.fetch("header-10", as: "FRUSExplorer/2.0")).title == "FRUSExplorer/2.0")
    }

    @Test("A file with no header in it says so, whether it ends or goes on", arguments: [0, 100, 600_000])
    func noHeader(length: Int) async {
        await #expect(throws: TEIHeaderFetcherError.headerNotFound) { _ = try await Self.fetch("headerless-\(length)") }
    }

    @Test("A file that is here already is cut at the same place (row L211)")
    func aFileHere() throws {
        let file = Data("<TEI><teiHeader><a/></teiHeader><text>The rest</text></TEI>".utf8)
        #expect(TEIHeaderFetcher.header(of: file) == Data("<TEI><teiHeader><a/></teiHeader></TEI>".utf8))
        #expect(TEIHeaderFetcher.header(of: file.dropFirst(5)) == Data("<teiHeader><a/></teiHeader></TEI>".utf8), "a part of a file")
        #expect(TEIHeaderFetcher.header(of: Data("<TEI><text/></TEI>".utf8)) == nil)
    }

    @Test("A status that is no success is the error, and only a busy host is worth asking again", arguments: [
        (404, false), (403, false), (429, true), (503, true),
    ])
    func aStatus(status: Int, isWorthRetrying: Bool) async {
        await #expect(throws: TEIHeaderFetcherError.badHTTPStatus(status)) { _ = try await Self.fetch("status-\(status)") }
        #expect(TEIHeaderFetcher.isWorthRetrying(TEIHeaderFetcherError.badHTTPStatus(status)) == isWorthRetrying)
    }
}

#if !canImport(FoundationNetworking)
// It keeps no state. Linux's `URLProtocol` is explicitly not `Sendable`, so there it conforms to nothing.
extension TEIHeaderFetcherTests.StubHost: @unchecked Sendable {}
#endif
