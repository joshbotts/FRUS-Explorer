// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

// MARK: - DocumentChangeBannerTests

/// The in-document change banner's truth table (Volume-Update-Annotation-Integrity design §6, P2).
///
/// `DocumentChangeBanner.line` is the one sentence both document-view twins show above a changed
/// document, so every cell of the table is pinned here — including the two that must say
/// NOTHING: an unstamped row (the first index of a volume) and a reviewed one. The pre-P2 hedge is
/// pinned word for word, because a highlight made before the table existed still reaches it.
///
/// Version history:
///   1.0 — R-5 P2: initial implementation
///   1.1 — 2027-01-01 (row L217): over an iPhone's page the banner is one line at iOS's text sizes for accessibility
@Suite("Document change banner — every cell of the truth table")
struct DocumentChangeBannerTests {

    private func row(kind: String?, stamped: Bool = true, reviewed: Bool = false)
    -> IndexingPipeline.DocumentRevision {
        IndexingPipeline.DocumentRevision(
            volumeId: "frus1950v01", documentId: "d7",
            contentHash: "c", bodyHash: "b",
            changedAt: stamped ? "2026-09-03T12:00:00Z" : nil,
            changeKind: kind,
            reviewedAt: reviewed ? "2026-09-03T13:00:00Z" : nil)
    }

    private static let hedge = "Some highlights may be misaligned — the document has been updated since they were created."

    @Test("No row and no stale highlight: nothing")
    @MainActor
    func nothingToSay() {
        #expect(DocumentChangeBanner.line(revision: nil, highlightsStale: false) == nil)
    }

    @Test("No row but a stale highlight: the pre-P2 hedge, word for word")
    @MainActor
    func staleWithoutRow() {
        #expect(DocumentChangeBanner.line(revision: nil, highlightsStale: true) == Self.hedge)
    }

    /// Two unstamped rows: the first index's (no kind) and one CARRYING a kind — a shape the
    /// upsert never writes today, pinned because a future review path that clears `changed_at`
    /// and leaves `change_kind` must not re-raise the banner. The mutation sweep found the
    /// second necessary: without it, dropping the stamp check from the guard survived.
    @Test("An unstamped row says nothing, stale or not — even when it still carries a kind")
    @MainActor
    func unstampedRowIsSilent() {
        for first in [row(kind: nil, stamped: false), row(kind: "body", stamped: false)] {
            #expect(DocumentChangeBanner.line(revision: first, highlightsStale: false) == nil)
            #expect(DocumentChangeBanner.line(revision: first, highlightsStale: true) == Self.hedge)
        }
    }

    @Test("A reviewed row is silent again — a review must not need a delete")
    @MainActor
    func reviewedRowIsSilent() {
        let reviewed = row(kind: "body", reviewed: true)
        #expect(DocumentChangeBanner.line(revision: reviewed, highlightsStale: false) == nil)
        #expect(DocumentChangeBanner.line(revision: reviewed, highlightsStale: true) == Self.hedge)
    }

    @Test("A body change names the text, and hedges the highlights only when they are stale")
    @MainActor
    func bodyChange() throws {
        let fresh = try #require(DocumentChangeBanner.line(revision: row(kind: "body"), highlightsStale: false))
        let stale = try #require(DocumentChangeBanner.line(revision: row(kind: "body"), highlightsStale: true))
        #expect(fresh.hasPrefix("The text of this document changed"))
        #expect(fresh.contains("positions may have moved"))
        #expect(!fresh.contains("misaligned"))
        #expect(stale.hasPrefix("The text of this document changed"))
        #expect(stale.contains("misaligned"))
        #expect(fresh != stale)
    }

    @Test("An apparatus change says the text did NOT change — unless highlights are stale, when it says both")
    @MainActor
    func apparatusChange() throws {
        let fresh = try #require(DocumentChangeBanner.line(revision: row(kind: "apparatus"), highlightsStale: false))
        let stale = try #require(DocumentChangeBanner.line(revision: row(kind: "apparatus"), highlightsStale: true))
        #expect(fresh.hasPrefix("Footnotes, the source note, or the heading changed"))
        #expect(fresh.contains("The text did not"))
        #expect(!fresh.contains("misaligned"))
        #expect(stale.hasPrefix("Footnotes, the source note, or the heading changed"))
        #expect(stale.contains("misaligned"))
        #expect(!stale.contains("The text did not"))
    }

    @Test("A vanished row says so regardless of highlights")
    @MainActor
    func vanished() throws {
        let a = try #require(DocumentChangeBanner.line(revision: row(kind: "vanished"), highlightsStale: false))
        let b = try #require(DocumentChangeBanner.line(revision: row(kind: "vanished"), highlightsStale: true))
        #expect(a == b)
        #expect(a.contains("no longer in the volume"))
    }

    /// Nothing about it changed, so an open one has no strip over it (L186). Highlights made on it before a new parse can
    /// be out of place, as on any document, and the hedge says only that.
    @Test("A document an update added is no changed one: silence, and the hedge if its highlights are stale")
    @MainActor
    func addedDocument() {
        #expect(DocumentChangeBanner.line(revision: row(kind: "added"), highlightsStale: false) == nil)
        #expect(DocumentChangeBanner.line(revision: row(kind: "added"), highlightsStale: true) == Self.hedge)
    }

    @Test("A change kind this build does not know falls back: hedge if stale, silence if not")
    @MainActor
    func unknownKind() {
        #expect(DocumentChangeBanner.line(revision: row(kind: "renumbered"), highlightsStale: false) == nil)
        #expect(DocumentChangeBanner.line(revision: row(kind: "renumbered"), highlightsStale: true) == Self.hedge)
    }

    #if canImport(UIKit)
    /// Row L217 (the owner's answer 1144). At the largest size an iPhone SE showed "Some highli…" and "R…", since the sentence and the
    /// button shared a row that had no room for either.
    @Test("Over an iPhone's page the banner is its sign and Review… on one line at the text sizes for accessibility, and what it was at the others")
    @MainActor
    func theBannerIsOneLineOverAnIPhonesPage() throws {
        func size(_ text: DynamicTypeSize, short: Bool, opens: Bool = true, in width: CGFloat) -> CGSize {
            UIHostingController(rootView: DocumentChangeBanner(revision: nil, highlightsStale: true, onReview: opens ? {} : nil,
                                                               isShortAtLargeText: short).dynamicTypeSize(text))
                .sizeThatFits(in: CGSize(width: width, height: 10_000))
        }
        for width in [375, 402] as [CGFloat] {
            for text in DynamicTypeSize.allCases where text.isAccessibilitySize {
                let short = size(text, short: true, in: width), whole = size(text, short: false, in: width)
                #expect(short.height < 110 && short.width < width + 0.5, "\(text), \(width) wide: the banner is \(short)")
                #expect(whole.height > short.height * 1.8, "\(text), \(width) wide: the sentence takes no more than the line, so this says nothing")
                #expect(size(text, short: true, opens: false, in: width) == size(text, short: false, opens: false, in: width), "with nothing to open, the sentence stays")
            }
            for text in DynamicTypeSize.allCases where !text.isAccessibilitySize {
                #expect(size(text, short: true, in: width) == size(text, short: false, in: width), "\(text), \(width) wide: the banner isn't what it was")
            }
        }
        // The iPhone's and iPad's reader asks for it where its rail is a sheet, and the Mac's never does.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("FRUSExplorer")
        #expect(try String(contentsOf: root.appendingPathComponent("DocumentView/DocumentView.swift"), encoding: .utf8).contains("isShortAtLargeText: railIsSheet)"))
        #expect(try !String(contentsOf: root.appendingPathComponent("App/MacDocumentView.swift"), encoding: .utf8).contains("isShortAtLargeText"))
        #expect(try String(contentsOf: root.appendingPathComponent("DocumentView/DocumentChangeBanner.swift"), encoding: .utf8).contains("sign.accessibilityLabel(line)"),
                "VoiceOver has no sentence where the eye has the sign alone")
    }
    #endif
}
