// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Errors thrown by `TEIHeaderFetcher`.
public enum TEIHeaderFetcherError: Error, Sendable, Equatable {
    /// The host answered with this status, which is not a success.
    case badHTTPStatus(Int)
    /// The answer was not HTTP's.
    case unexpectedResponseType
    /// The file ended, or 512,000 bytes of it had been read, with no `</teiHeader>`.
    case headerNotFound
}

/// Streams a FRUS volume XML file and returns only the `<teiHeader>` portion.
///
/// FRUS volumes range from 1 MB to 30+ MB, and a header is far shorter: half of the 553 end within 8 KB, and the longest,
/// a microfiche supplement's, at 441 KB (measured 2026-12-29, corpus `e971439bc`). This fetcher reads the response in 4 KB
/// chunks and stops as soon as `</teiHeader>` is encountered, avoiding the cost of downloading the full file.
///
/// Two read a header with it: the manifest generator, for every volume, and the app, for a volume that the Office of the
/// Historian has published since the app was made (`NewVolumeCatalog`, row L205). What the app needs last, the day of
/// publication, stands at the header's end, so nothing shorter would do.
///
/// The returned `Data` ends with `</teiHeader></TEI>`, valid XML for passing to `TEIHeaderParser`.
///
/// Version history:
///   1.0 — Session 02: initial implementation
///   1.1 — Session 2026-10-04: imports `FoundationNetworking` where it exists (Linux), which holds
///          `URLSession` there. swift-corelibs-foundation has no `URLSession.bytes(for:)`, so on
///          Linux the response is read whole with `data(for:)` and then scanned for `</teiHeader>`
///          as before; Apple platforms still stream it with `bytes(for:)`
///   1.2 — #2022 (row L61): `isWorthRetrying(_:)`, the statuses the manifest run tries again
///   1.3 — 2026-12-29 (row L205): moved into TEIHeaderKit from ManifestGeneratorCore, for the app to read a new volume's header
///          with. It takes the name it gives the host and how long it waits, and ends the transfer once it has the header
///   1.4 — 2026-12-29 (row L211): `header(of:)`, the same cut for a file that is here already
public struct TEIHeaderFetcher {

    /// The name the manifest generator gives the host.
    public static let generatorUserAgent = "FRUSExplorer/ManifestGenerator 2.0"

    /// Whether a fetch that failed may succeed if it is tried again: the host answered 429, too
    /// many requests, or a 5xx (#2022). Anything else, a 404 or a header that is not there among
    /// them, answers the same way every time, and so does a transport error the runner sees here
    /// only as itself.
    ///
    /// - Parameter error: What `fetch(from:session:)` threw.
    /// - Returns: `true` for `badHTTPStatus` 429 or 500 to 599.
    public static func isWorthRetrying(_ error: any Error) -> Bool {
        guard let fetchError = error as? TEIHeaderFetcherError,
              case .badHTTPStatus(let status) = fetchError else { return false }
        return status == 429 || (500...599).contains(status)
    }

    /// Maximum bytes to read before giving up on finding `</teiHeader>`.
    /// Headers are always within the first 512 KB; this guards against malformed files.
    private static let maxBytesToRead = 512_000

    /// Byte buffer chunk size. Balances memory use with search frequency.
    private static let chunkSize = 4_096

    private init() {}

    /// Fetches a FRUS volume XML file and returns bytes up to and including `</teiHeader>`.
    ///
    /// - Parameters:
    ///   - url: The raw download URL for the volume XML.
    ///   - session: URLSession to use. Defaults to `.shared`.
    ///   - userAgent: The name to give the host. The generator's by default.
    ///   - timeout: How long the host may say nothing before the read fails, in seconds. Default 60, `URLRequest`'s own.
    /// - Returns: Raw XML bytes from the start of the file through `</teiHeader>`.
    /// - Throws: `TEIHeaderFetcherError` if the request fails or the header is not found
    ///   within `maxBytesToRead` bytes.
    public static func fetch(from url: URL, session: URLSession = .shared, userAgent: String = generatorUserAgent,
                             timeout: TimeInterval = 60) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")

        #if canImport(FoundationNetworking)
        // URLSession.bytes(for:) does not exist in swift-corelibs-foundation.
        let (fullData, response) = try await session.data(for: request)
        let asyncBytes = AsyncStream<UInt8> { c in for b in fullData { c.yield(b) }; c.finish() }
        #else
        let (asyncBytes, response) = try await session.bytes(for: request)
        // The rest of the file is not wanted once the header is here, or once the read has failed.
        defer { asyncBytes.task.cancel() }
        #endif

        guard let http = response as? HTTPURLResponse else {
            throw TEIHeaderFetcherError.unexpectedResponseType
        }
        guard (200..<300).contains(http.statusCode) else {
            throw TEIHeaderFetcherError.badHTTPStatus(http.statusCode)
        }

        let terminator = Data("</teiHeader>".utf8)
        var buffer = Data()
        var chunk = [UInt8]()
        chunk.reserveCapacity(chunkSize)

        for try await byte in asyncBytes {
            chunk.append(byte)

            if chunk.count >= chunkSize {
                buffer.append(contentsOf: chunk)
                chunk.removeAll(keepingCapacity: true)

                if buffer.range(of: terminator) != nil {
                    break
                }
                if buffer.count > maxBytesToRead {
                    break
                }
            }
        }

        // Flush any remaining bytes from the last partial chunk.
        if !chunk.isEmpty {
            buffer.append(contentsOf: chunk)
        }

        guard let header = header(of: buffer) else { throw TEIHeaderFetcherError.headerNotFound }
        return header
    }

    /// The beginning of a volume's file, up to and including `</teiHeader>`, which any partial text after it is no part of.
    ///
    /// `</TEI>` is appended to close the root element, which makes the fragment valid XML for Foundation's `XMLParser`: the
    /// `<text>` element was never opened in it.
    ///
    /// - Parameter file: The file's bytes, or its first ones.
    /// - Returns: The header, or `nil` where `file` doesn't hold the end of one.
    public static func header(of file: Data) -> Data? {
        guard let end = file.range(of: Data("</teiHeader>".utf8)) else { return nil }
        return Data(file[..<end.upperBound]) + Data("</TEI>".utf8)
    }
}
