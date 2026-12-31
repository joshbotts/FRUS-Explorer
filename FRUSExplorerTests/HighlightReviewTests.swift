// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftData
@testable import FRUSExplorer

// MARK: - HighlightReviewTests

/// The per-highlight review verbs (design §5.4, R-5 P3) and the repaint signature.
///
/// `confirm` is the first post-creation write to `renderingVersion` the app has ever made, and
/// `HighlightSignature` is what makes it visible: the web view used to compare id lists, so a
/// confirmed highlight stayed amber until reload. The signature test is the repaint claim.
///
/// Version history:
///   1.0 — R-5 P3: initial implementation
///   1.1 — L207 (the owner's answer 1063): which highlight a tap is on, a passage moved to another color, and a repaint for one
@Suite("Highlight review — confirm, delete, move to another color, and the repaint signature")
struct HighlightReviewTests {

    @MainActor
    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(for: DocumentHighlight.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    private func highlight(version: String, passage: String = "the Ambassador") -> DocumentHighlight {
        let h = DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: 4, endOffset: 18,
                                  noteId: nil, renderingVersion: version)
        h.selectedText = passage
        return h
    }

    @Test("Status: aligned when versions match, stale otherwise, unverifiable with nothing to compare")
    func status() {
        let h = highlight(version: "abc")
        #expect(HighlightReview.status(of: h, currentVersion: "abc") == .aligned)
        #expect(HighlightReview.status(of: h, currentVersion: "def") == .stale(hasPassage: true))
        #expect(HighlightReview.status(of: highlight(version: "abc", passage: ""), currentVersion: "def")
                == .stale(hasPassage: false))
        #expect(HighlightReview.status(of: h, currentVersion: nil) == .unverifiable)
        #expect(HighlightReview.status(of: h, currentVersion: "") == .unverifiable)
    }

    @Test("Confirm rewrites renderingVersion and nothing else; an empty version is refused")
    @MainActor
    func confirm() throws {
        let container = try makeContainer()
        let h = highlight(version: "old")
        container.mainContext.insert(h)
        HighlightReview.confirm(h, currentVersion: "new")
        #expect(h.renderingVersion == "new")
        #expect(h.startOffset == 4 && h.endOffset == 18 && h.selectedText == "the Ambassador")
        HighlightReview.confirm(h, currentVersion: "")
        #expect(h.renderingVersion == "new")
        #expect(HighlightReview.status(of: h, currentVersion: "new") == .aligned)
    }

    @Test("Delete removes the row")
    @MainActor
    func delete() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let h = highlight(version: "v")
        context.insert(h)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<DocumentHighlight>()) == 1)
        HighlightReview.delete(h, in: context)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<DocumentHighlight>()) == 0)
    }

    /// Moving a passage to another color changes its color and nothing else, so its note, its words and the time it was made
    /// stay, and a quotation made from it keeps its own.
    @Test("A passage moves to another color, and nothing else about it changes")
    @MainActor
    func recolor() throws {
        let container = try makeContainer()
        let h = highlight(version: "v"), made = h.createdAt, note = UUID()
        h.noteId = note
        container.mainContext.insert(h)
        HighlightReview.recolor(h, to: .teal)
        #expect(h.colorTag == "teal" && h.color == .teal)
        #expect(h.startOffset == 4 && h.endOffset == 18 && h.selectedText == "the Ambassador")
        #expect(h.renderingVersion == "v" && h.noteId == note && h.createdAt == made)
        // A color that only a later version knows is gray here, and choosing gray on its card leaves the later one's word.
        h.colorTag = "orange"
        HighlightReview.recolor(h, to: .gray)
        #expect(h.colorTag == "orange" && h.color == .gray)
        HighlightReview.recolor(h, to: .yellow)
        #expect(h.colorTag == "yellow")
    }

    /// The page says a tapped highlight's place and the color it's painted in, and a passage can be highlighted twice.
    @Test("A tap is on the highlight at its place in its color, and of two alike on the later")
    @MainActor
    func tapped() throws {
        func tap(_ start: Int, _ end: Int, _ color: String) throws -> HighlightTap {
            try #require(HighlightTap(body: ["startOffset": start, "endOffset": end, "color": color,
                                             "rect": ["x": 1.0, "y": 1, "w": 1, "h": 1]]))
        }
        let yellow = highlight(version: "v"), blue = highlight(version: "v"), blueAgain = highlight(version: "v")
        blue.colorTag = "blue"
        blueAgain.colorTag = "blue"
        let elsewhere = highlight(version: "v")
        elsewhere.startOffset = 40
        elsewhere.endOffset = 44
        let all = [yellow, blue, blueAgain, elsewhere]
        #expect(HighlightReview.tapped(try tap(4, 18, "yellow"), in: all)?.id == yellow.id)
        #expect(HighlightReview.tapped(try tap(4, 18, "blue"), in: all)?.id == blueAgain.id)
        #expect(HighlightReview.tapped(try tap(40, 44, "yellow"), in: all)?.id == elsewhere.id)
        // A later version's color is painted gray, and is found by it.
        yellow.colorTag = "orange"
        #expect(HighlightReview.tapped(try tap(4, 18, "gray"), in: all)?.id == yellow.id)
        // The card stays on its highlight as the highlight moves to another color, and is on none once it's gone.
        elsewhere.colorTag = "pink"
        #expect(HighlightReview.tapped(try tap(40, 44, "yellow"), in: all)?.id == elsewhere.id)
        #expect(HighlightReview.tapped(try tap(40, 44, "yellow"), in: [yellow, blue]) == nil)
    }

    @Test("The repaint signature changes on a confirm, on a moved offset and on another color, not on an unrelated field")
    func signature() {
        let h = highlight(version: "old")
        let before = HighlightSignature.signature(of: [h])
        h.noteId = UUID()
        #expect(HighlightSignature.signature(of: [h]) == before, "a linked note is not painted")
        h.colorTag = "green"
        #expect(HighlightSignature.signature(of: [h]) != before, "a passage moved to another color must repaint (L207)")
        h.colorTag = "yellow"
        #expect(HighlightSignature.signature(of: [h]) == before)
        HighlightReview.confirm(h, currentVersion: "new")
        #expect(HighlightSignature.signature(of: [h]) != before, "a confirm must repaint")
        let confirmed = HighlightSignature.signature(of: [h])
        h.startOffset = 5
        #expect(HighlightSignature.signature(of: [h]) != confirmed, "a moved offset must repaint")
        #expect(HighlightSignature.signature(of: []).isEmpty)
    }

    @Test("The sheet's standing line: vanished wins, then one sentence per status")
    @MainActor
    func statusLines() {
        let vanished = DocumentChangeReviewSheet.statusLine(.aligned, vanished: true)
        #expect(vanished.contains("no longer in the volume"))
        #expect(DocumentChangeReviewSheet.statusLine(.stale(hasPassage: true), vanished: true) == vanished)
        #expect(DocumentChangeReviewSheet.statusLine(.aligned, vanished: false) == "Matches the current text.")
        let stale = DocumentChangeReviewSheet.statusLine(.stale(hasPassage: true), vanished: false)
        let noPassage = DocumentChangeReviewSheet.statusLine(.stale(hasPassage: false), vanished: false)
        #expect(stale.contains("position may have moved") && !stale.contains("by eye"))
        #expect(noPassage.contains("by eye") && noPassage.contains("not stored"))
        #expect(DocumentChangeReviewSheet.statusLine(.unverifiable, vanished: false).contains("no record"))
    }
}
