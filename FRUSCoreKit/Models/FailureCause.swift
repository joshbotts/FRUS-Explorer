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
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - ReadableError

/// An error of the app's own whose `errorDescription` is written for a reader: what failed, and what to do about it
/// (row L198, issue 2403).
///
/// A screen shows such a sentence as it is. Any other error's text is the system's or SQLite's, and stays off the
/// screen: the caller gives a sentence of the app's instead, by ``FailureCause`` where two causes need two answers, and
/// the log gets ``FailureCause/trace(of:)``.
///
/// `LocalizedError` alone can't tell the two apart. The system's own errors conform to it as well: Apple Intelligence's
/// read "Exceeded rate limit", and one of them names a method of its session.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198, issue 2403): initial implementation
public protocol ReadableError: LocalizedError {
    /// The error this one was made from, for its cause and a log's code: the system's own, under an export that couldn't be
    /// written. `nil` by default.
    var errorBeneath: (any Error)? { get }
}

extension ReadableError {
    public var errorBeneath: (any Error)? { nil }
}

// MARK: - FailureCause

/// What stopped something, as far as a sentence has to tell causes apart: a reader does one thing about a full disk, and
/// another about a folder the app can't write in (row L198, issue 2403).
///
/// Read from the error's domain and code, and from those of the errors beneath it, and never from its text: a save that
/// failed says only that a file couldn't be saved, and the error inside it says that the disk is full.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198, issue 2403): initial implementation
public enum FailureCause: Sendable, Equatable, CaseIterable {
    /// There is no space left where the app was writing.
    case noSpace
    /// The app may not write there: a folder or a file it has no permission for, or a read-only disk.
    case notAllowed
    /// The connection dropped partway.
    case connectionLost
    /// The server couldn't be reached at all.
    case unreachable
    /// Anything else.
    case other

    /// Reads what stopped something from its error, the outermost cause that says more than ``other`` first.
    public init(_ error: any Error) {
        self = Self.chain(from: error).lazy.compactMap(Self.named(by:)).first ?? .other
    }

    /// What a log may hold of `error`, and of each error beneath it: its domain and its code, or SQLite's code.
    ///
    /// Never its text, which can hold a file's name, a record's or a reader's own words, in a log that anyone who has the
    /// device can read.
    public static func trace(of error: any Error) -> String {
        chain(from: error).map { step in
            if let code = sqliteCode(of: step) { return "SQLite \(code)" }
            return "\(step._domain) \(step._code)"
        }
        .joined(separator: " < ")
    }

    // MARK: The error, and those beneath it

    /// How many errors deep ``chain(from:)`` reads. A chain of five is the longest seen; this only keeps one that holds
    /// itself from being read for ever.
    private static let deepest = 8

    /// `error`, then the error it says is beneath it, and so on.
    private static func chain(from error: any Error) -> [any Error] {
        var steps: [any Error] = [error]
        while steps.count < deepest, let last = steps.last, let next = beneath(last) { steps.append(next) }
        return steps
    }

    /// The error that `error` says is beneath it, if it says.
    private static func beneath(_ error: any Error) -> (any Error)? {
        if let own = error as? any ReadableError { return own.errorBeneath }
        #if canImport(ObjectiveC)
        return (error as NSError).userInfo[NSUnderlyingErrorKey] as? any Error
        #else
        return (error as? CocoaError)?.underlying
        #endif
    }

    /// SQLite's own primary code, where the index or the app's store threw it. The low byte is the primary code, where a
    /// connection gives extended ones.
    private static func sqliteCode(of error: any Error) -> Int32? {
        switch error {
        case IndexingError.sqliteError(let code, _), FTS5Error.sqliteError(let code, _), PersonMentionError.sqliteError(let code, _):
            return code & 0xFF
        default:
            return error._domain == sqliteDomain ? Int32(truncatingIfNeeded: error._code) & 0xFF : nil
        }
    }

    /// The domain of the errors that SwiftData's store gives with SQLite's code in them.
    private static let sqliteDomain = "NSSQLiteErrorDomain"

    // MARK: What each code says

    /// The cause that `error` names by itself, or `nil` where it says nothing a sentence needs.
    private static func named(by error: any Error) -> FailureCause? {
        if let code = sqliteCode(of: error) {
            // SQLITE_FULL, SQLITE_READONLY.
            return code == 13 ? .noSpace : code == 8 ? .notAllowed : nil
        }
        switch error._domain {
        case NSCocoaErrorDomain:
            switch CocoaError.Code(rawValue: error._code) {
            case .fileWriteOutOfSpace: return .noSpace
            case .fileWriteNoPermission, .fileWriteVolumeReadOnly: return .notAllowed
            default: return nil
            }
        case NSPOSIXErrorDomain:
            switch POSIXError.Code(rawValue: Int32(truncatingIfNeeded: error._code)) {
            case .ENOSPC, .EDQUOT: return .noSpace
            case .EACCES, .EPERM, .EROFS: return .notAllowed
            default: return nil
            }
        case NSURLErrorDomain:
            return network(error._code)
        default:
            return nil
        }
    }

    /// The cause a `URLError`'s code names. One that says a file couldn't be written says nothing by itself: the error
    /// beneath it does, and where there is none it's ``other``.
    private static func network(_ code: Int) -> FailureCause? {
        switch code {
        case NSURLErrorNetworkConnectionLost:
            return .connectionLost
        case NSURLErrorTimedOut, NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost, NSURLErrorDNSLookupFailed,
             NSURLErrorNotConnectedToInternet, NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff,
             NSURLErrorSecureConnectionFailed, NSURLErrorServerCertificateHasBadDate,
             NSURLErrorServerCertificateUntrusted, NSURLErrorServerCertificateHasUnknownRoot,
             NSURLErrorServerCertificateNotYetValid:
            return .unreachable
        default:
            return nil
        }
    }
}
