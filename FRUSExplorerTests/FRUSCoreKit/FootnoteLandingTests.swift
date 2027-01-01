// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

// MARK: - FootnoteLandingTests

/// The script that lands the reader on a footnote a cross-reference named (#988), as the kit builds
/// it. `FRUSOffsetEngineTests` runs it in WebKit through the app's reader; here its text is held.
///
/// Version history:
///   1.0 — FRUS Explorer Light: initial implementation, with the script moved into the kit
///   1.1 — 2027-01-01 (row L217): the script that takes a screen reader along
@Suite("Footnote landing (#988)")
struct FootnoteLandingTests {

    private static func sha256(_ bytes: some Sequence<UInt8>) -> String {
        SHA256.hash(data: Data(bytes)).map { String(format: "%02x", $0) }.joined()
    }

    @Test("A note's script finds its entry by the DOM key the serializer writes, JSON-encoded")
    func scriptNamesTheEntry() throws {
        let script = try #require(FootnoteLanding.script(anchor: "d16fn2"))
        #expect(script.contains(#"document.getElementById("fnote-" + "x-d16fn2")"#))
        #expect(script == FootnoteLanding.script(keyExpression: #""x-d16fn2""#))
    }

    @Test("A key is encoded, never interpolated: a non-ASCII id stays itself, and a quotation mark cannot end it")
    func keysAreEncoded() throws {
        let nonASCII = try #require(FootnoteLanding.script(anchor: "d89fnǁ"))
        #expect(nonASCII.contains(#"("fnote-" + "x-d89fnǁ")"#))
        let quoted = try #require(FootnoteLanding.script(anchor: #"a"b"#))
        #expect(quoted.contains(#"("fnote-" + "x-a\"b")"#))
    }

    @Test("The script sets the global the app's figure retry reads, and washes the entry for 2.4 seconds")
    func globalAndWash() {
        let script = FootnoteLanding.script(keyExpression: "key")
        #expect(FootnoteLanding.revealedGlobal == "FRUSRevealedFootnote")
        #expect(script.contains("window.FRUSRevealedFootnote = li.id;"))
        #expect(script.contains(#"li.classList.add("fn-arrived");"#))
        #expect(script.contains(#"setTimeout(() => li.classList.remove("fn-arrived"), 2400);"#))
    }

    @Test("An index entry's script finds its <li> by the serializer's ix- id, washes it with its own class, and shares the global")
    func indexEntryScript() throws {
        let script = try #require(IndexEntryLanding.script(anchor: "in2"))
        #expect(script.contains(#"document.getElementById("ix-" + "in2")"#))
        #expect(script == IndexEntryLanding.script(keyExpression: #""in2""#))
        #expect(script.contains(#"li.classList.add("ix-arrived");"#))
        #expect(script.contains(#"setTimeout(() => li.classList.remove("ix-arrived"), 2400);"#))
        #expect(!script.contains("fn-arrived") && !script.contains("fnote-"))
        // The same global, so the app's figure retry brings the entry back as it would a note.
        #expect(script.contains("window.FRUSRevealedFootnote = li.id;"))
        // The two scripts are one template: the same text but for the id and the class.
        let footnote = FootnoteLanding.script(keyExpression: #""in2""#)
        #expect(script.replacingOccurrences(of: #""ix-" + "in2""#, with: #""fnote-" + "in2""#)
                    .replacingOccurrences(of: "ix-arrived", with: "fn-arrived") == footnote)
        let quoted = try #require(IndexEntryLanding.script(anchor: #"a"b"#))
        #expect(quoted.contains(#"("ix-" + "a\"b")"#))
    }

    /// VoiceOver goes where the keyboard's focus goes, and not where a page is scrolled to (row L217). What the script does,
    /// `VoiceOverLandingTests` reads in WebKit. That it draws no ring is read here alone: WebKit draws none on a page that isn't
    /// in front, whatever the script says.
    @Test("A screen reader is taken to the same entry, after as long as the host says, and the page doesn't scroll or draw a ring for it")
    func screenReaderGoesAlong() throws {
        let note = try #require(FootnoteLanding.focusScript(anchor: "d16fn2", after: 1_200))
        #expect(note.contains(#"document.getElementById("fnote-" + "x-d16fn2")"#))
        #expect(note.contains("}, 1200);"))
        #expect(note.contains("block.focus({ preventScroll: true });") && note.contains(#"block.style.outline = "none";"#))
        #expect(IndexEntryLanding.focusScript(anchor: "in2", after: 1_200)
                    == note.replacingOccurrences(of: #""fnote-" + "x-d16fn2""#, with: #""ix-" + "in2""#))
        #expect(FootnoteLanding.focusScript(anchor: #"a"b"#, after: 0)?.contains(#"("fnote-" + "x-a\"b")"#) == true)
        // Every reader runs the landing itself, so it takes nobody's keyboard to the page.
        #expect(!FootnoteLanding.script(keyExpression: "key").contains(".focus("))
    }

    /// Two readers run this script, the app's and FRUS Explorer Light's, so a change to it is a
    /// change to both. Pinned as the reader's page is (`ReaderPageTests`): re-take the pin from the
    /// failure message, and say in the version history why the script changed. Since 2026-11-08 the
    /// text is `ReaderLanding`'s template, which `IndexEntryLanding` shares; the pin did not move.
    /// Re-taken for R6a (F6): the scroll brings the element's start into view (`block: "start"`), not
    /// its centre, so a tall index entry's first line shows; one byte shorter, nothing else changed.
    @Test("The script's text is pinned")
    func scriptIsPinned() {
        let bytes = Array(FootnoteLanding.script(keyExpression: "KEY").utf8)
        let pin = (sha256: "d394638f94f79f31d6e3e2c806f0a2d6832ad10ce831e4531900935f6a6234b7", bytes: 810)
        #expect(Self.sha256(bytes) == pin.sha256 && bytes.count == pin.bytes,
                "the script is \(bytes.count) bytes with SHA-256 \(Self.sha256(bytes)), not its pin")
    }
}
