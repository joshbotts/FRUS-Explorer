// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if SWIFT_PACKAGE
import FTS5Store
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - FailureCauseTests

/// What stopped something, read from an error's domain and code, and what a log may hold of it (row L198, issue 2403).
///
/// ## The defect it stops
/// Every failure gave the system's sentence, so none had to be told apart. A sentence that says what to do has to know a full
/// disk from a folder that can't be written, and both from anything else. The cause is often one error down: a save says that
/// a file couldn't be saved, and the error inside it says that the disk is full.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@Suite("What stopped something, and what the log may hold of it (row L198, issue 2403)")
struct FailureCauseTests {

    /// An error, what it's called here, and the cause it should name.
    struct Case: CustomTestStringConvertible, Sendable {
        let testDescription: String
        let error: any Error
        let cause: FailureCause
        let trace: String
    }

    static let cases: [Case] = [
        Case(testDescription: "a full disk", error: CocoaError(.fileWriteOutOfSpace), cause: .noSpace, trace: "NSCocoaErrorDomain 640"),
        Case(testDescription: "a folder that can't be written", error: CocoaError(.fileWriteNoPermission), cause: .notAllowed,
             trace: "NSCocoaErrorDomain 513"),
        Case(testDescription: "a read-only disk", error: CocoaError(.fileWriteVolumeReadOnly), cause: .notAllowed,
             trace: "NSCocoaErrorDomain 642"),
        Case(testDescription: "a file that has gone", error: CocoaError(.fileReadNoSuchFile), cause: .other, trace: "NSCocoaErrorDomain 260"),
        Case(testDescription: "a full disk, one error down",
             error: CocoaError(.fileWriteUnknown, userInfo: [NSUnderlyingErrorKey: POSIXError(.ENOSPC)]), cause: .noSpace,
             trace: "NSCocoaErrorDomain 512 < NSPOSIXErrorDomain 28"),
        Case(testDescription: "a download that can't be written, on a full disk",
             error: URLError(.cannotWriteToFile, userInfo: [NSUnderlyingErrorKey: POSIXError(.ENOSPC)]), cause: .noSpace,
             trace: "NSURLErrorDomain -3003 < NSPOSIXErrorDomain 28"),
        Case(testDescription: "a download that can't be written, and doesn't say why", error: URLError(.cannotWriteToFile), cause: .other,
             trace: "NSURLErrorDomain -3003"),
        Case(testDescription: "a connection that drops", error: URLError(.networkConnectionLost), cause: .connectionLost,
             trace: "NSURLErrorDomain -1005"),
        Case(testDescription: "a server that can't be found", error: URLError(.cannotFindHost), cause: .unreachable,
             trace: "NSURLErrorDomain -1003"),
        Case(testDescription: "a server that doesn't answer", error: URLError(.timedOut), cause: .unreachable, trace: "NSURLErrorDomain -1001"),
        Case(testDescription: "an answer that says no", error: URLError(.badServerResponse), cause: .other, trace: "NSURLErrorDomain -1011"),
        Case(testDescription: "the index, on a full disk", error: IndexingError.sqliteError(code: 13, message: "Chile"), cause: .noSpace,
             trace: "SQLite 13"),
        Case(testDescription: "the index, by an extended code", error: IndexingError.sqliteError(code: 13 | (1 << 8), message: "Chile"),
             cause: .noSpace, trace: "SQLite 13"),
        Case(testDescription: "a damaged index", error: FTS5Error.sqliteError(code: 11, message: "Chile"), cause: .other, trace: "SQLite 11"),
        Case(testDescription: "the app's store, on a full disk", error: NSError(domain: "NSSQLiteErrorDomain", code: 13), cause: .noSpace,
             trace: "SQLite 13"),
        Case(testDescription: "an export the app couldn't write", error: ExportError.writeFailure(underlying: CocoaError(.fileWriteOutOfSpace)),
             cause: .noSpace, trace: "ExportError 0 < NSCocoaErrorDomain 640"),
        Case(testDescription: "a volume's file, not copied", error: SideloadError.copyFailed(underlying: POSIXError(.EACCES)), cause: .notAllowed,
             trace: "SideloadError 2 < NSPOSIXErrorDomain 13"),
        Case(testDescription: "a cancelled task", error: CancellationError(), cause: .other, trace: "Swift.CancellationError 1"),
    ]

    @Test("Each names its cause, and the log gets domains and codes", arguments: cases)
    func causes(_ one: Case) {
        #expect(FailureCause(one.error) == one.cause)
        // The app's own types carry their module's name, which differs between the app and the package.
        let trace = FailureCause.trace(of: one.error)
        #expect(trace == one.trace || trace.hasSuffix("." + one.trace), "\(trace)")
        #expect(!trace.contains("Chile"), "the log holds the error's own text: \(trace)")
    }

    @Test("Every cause is reached")
    func everyCauseIsReached() {
        #expect(Set(Self.cases.map(\.cause)) == Set(FailureCause.allCases))
    }

    /// Foundation's own errors for real failures, and not ones made for a test.
    @Test("A real save into a folder that can't be written, and into one that has gone, are told apart")
    func realSaves() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("frus-cause-\(UUID().uuidString)", isDirectory: true)
        let locked = folder.appendingPathComponent("Locked", isDirectory: true)
        try FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked.path)
            try? FileManager.default.removeItem(at: folder)
        }
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: locked.path)
        func stop(savingIn folder: URL) -> (any Error)? {
            do { try Data("x".utf8).write(to: folder.appendingPathComponent("a.bib"), options: .atomic) } catch { return error }
            return nil
        }
        // A test that runs as root can write anywhere, as the web edition's do on Linux.
        if let error = stop(savingIn: locked) { #expect(FailureCause(error) == .notAllowed, "\(error)") }
        let gone = try #require(stop(savingIn: folder.appendingPathComponent("Gone", isDirectory: true)))
        #expect(FailureCause(gone) == .other, "\(gone)")
    }

    /// Nothing keeps an error from holding one that holds it, so the reading has an end of its own.
    @Test("A long chain of errors is read to an end")
    func aLongChainEnds() {
        var error: any Error = POSIXError(.ENOSPC)
        for _ in 0..<40 { error = CocoaError(.fileWriteUnknown, userInfo: [NSUnderlyingErrorKey: error]) }
        #expect(FailureCause(error) == .other)
        #expect(FailureCause.trace(of: error).components(separatedBy: " < ").count == 8)
    }
}

// MARK: - The kit's own sentences

/// What the kit's errors say to a reader (the owner's answers 977 and 978), where they gave the system's sentence or named a
/// file of XML.
@Suite("The kit's errors say what failed and what to do (row L198, issue 2403)")
struct KitFailureSentenceTests {

    private func scratch() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("frus-words-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    @Test("A volume's file that's cut short, and one that has gone, each say so")
    func volumeFile() async throws {
        let folder = try scratch()
        defer { try? FileManager.default.removeItem(at: folder) }
        let cut = folder.appendingPathComponent("frus1961-63v14.xml"), gone = folder.appendingPathComponent("frus1961-63v15.xml")
        try Data(#"<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><div type="document" xml:id="d1"><p>Cut"#.utf8).write(to: cut)
        func said(_ url: URL) async -> String? {
            do { _ = try await FRUSDocumentParser().parseVolumeStructure(volumeURL: url) } catch { return (error as? any ReadableError)?.errorDescription }
            return nil
        }
        #expect(await said(cut) == "This volume’s file is damaged. Remove the volume in Settings → Volumes & Storage, then download it or add it again.")
        #expect(await said(gone) == "The app couldn’t open this volume’s file. Try again. If that fails too, remove the volume in Settings → Volumes & Storage, then download it or add it again.")
    }

    @Test("An export's file that couldn't be made says so, and a full device's says what to free")
    func exportFile() {
        #expect(ExportError.writeFailure(underlying: CocoaError(.fileWriteOutOfSpace)).errorDescription
                == "The app couldn’t make the file, because there isn’t enough space on this device. Free up some space, then export again.")
        #expect(ExportError.writeFailure(underlying: CocoaError(.fileWriteUnknown)).errorDescription
                == "The app couldn’t make the file. Try exporting it again.")
        #expect(ExportError.renderingFailed.errorDescription == "The export could not be rendered.", "its own sentence stands")
    }

    @Test("A volume's file that couldn't be copied in")
    func sideload() {
        #expect(SideloadError.copyFailed(underlying: CocoaError(.fileWriteOutOfSpace)).errorDescription
                == "The app couldn’t copy the file. Make sure this device has free space, then add it again.")
    }

    @Test("A Zotero send that stopped says why in Zotero's words, and a cancelled one says nothing")
    func zotero() {
        let progress = ZoteroSendProgress(userID: 1, at: Date(timeIntervalSince1970: 0))
        #expect(ZoteroSendStopped(cause: ZoteroAPIError.network("x"), progress: progress).errorDescription
                == "Couldn’t reach Zotero. Check your connection and try again.")
        #expect(ZoteroSendStopped(cause: CancellationError(), progress: progress).errorDescription == nil,
                "it read “The operation couldn’t be completed. (Swift.CancellationError error 1.)”")
    }
}
