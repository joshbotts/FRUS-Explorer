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
#if canImport(OSLog)
import OSLog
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
///   1.1 — 2026-12-30 (row L210): ``note(_:_:during:)``, which was the app's `FailureWords.note`, for what the kit answers
///         with less than was asked, and says nothing of to a reader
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

    /// The log's own category. In Console: subsystem `bottsywattsy.FRUS-Explorer`, category *Failures*.
    private static let log = Logger(subsystem: "bottsywattsy.FRUS-Explorer", category: "Failures")

    /// Writes in the log that `what` failed, with the error's domain and code (``trace(of:)``).
    ///
    /// For a failure that is answered where it happens: a screen that says so, or one that goes without something and has
    /// no need to. An error that is passed on is written where it ends up, and not here as well.
    ///
    /// - Parameters:
    ///   - error: What stopped it.
    ///   - what: What the app was doing: a literal, so that nothing of the reader's can stand in it.
    ///   - step: Which step of it, by the app's own name for the step, and never by anything of the reader's.
    public static func note(_ error: any Error, _ what: StaticString, during step: String? = nil) {
        let doing = [String(describing: what), step].compactMap { $0 }.joined(separator: ", ")
        log.error("\(doing, privacy: .public) failed: \(trace(of: error), privacy: .public)")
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

    /// Whether `error` says only that the index hasn't the table or the column that was asked for: it's from an earlier
    /// version of the app, and was opened to be read only, so nothing has brought it up to date (row L210).
    ///
    /// That's an answer, "none," and nothing has failed. SQLite gives it its general code. A page that's damaged, a disk
    /// that fails and a file that's locked each have a code of their own.
    static func isFromAnEarlierIndex(_ error: any Error) -> Bool { sqliteCode(of: error) == 1 }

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

// MARK: - IndexReads

/// What a piece of work asks of the index, and the first of it that couldn't be read (row L210).
///
/// For work that asks many questions through functions that answer and don't throw: a collection's blocks, and the packet of
/// an Archives Visit. A question that fails is answered as one that found nothing, so the functions stay as they are, and
/// the work looks at ``failure`` before it hands anything over. Nobody looked until then. A collection's Chronology put
/// every document under *Undated*, its Sources & Archives said that none of its documents has anything to list, and the
/// reader sent the file on.
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
@MainActor
final class IndexReads {

    /// What stopped the first question that couldn't be answered, or `nil` while each one could.
    private(set) var failure: (any Error)?

    /// Starts again, for another piece of work: nothing has been asked yet.
    func begin() { failure = nil }

    /// Asks `question`, and answers `nothing` where it can't be read, which ``failure`` keeps and the log gets.
    ///
    /// An index from an earlier version answers `nothing` too, and that isn't a failure
    /// (``FailureCause/isFromAnEarlierIndex(_:)``). Nor is work that was stopped.
    ///
    /// - Parameters:
    ///   - what: What was being read, for the log: a literal, so that nothing of the reader's can stand in it.
    ///   - nothing: The answer of an index that has none.
    ///   - question: The read.
    func answer<Answer>(_ what: StaticString, else nothing: Answer,
                        _ question: @MainActor () async throws -> Answer) async -> Answer {
        do {
            return try await question()
        } catch {
            guard !(error is CancellationError), !FailureCause.isFromAnEarlierIndex(error) else { return nothing }
            FailureCause.note(error, what)
            if failure == nil { failure = error }
            return nothing
        }
    }
}
