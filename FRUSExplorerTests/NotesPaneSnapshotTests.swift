// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - NotesPaneSnapshotTests

/// Tests the macOS Notes pane's row model and filtering (S-5b).
///
/// The filtering used to live in a computed property inside the view, over three live `@Query`
/// results, which is why nothing tested it — and why its "Untagged" option shipped broken for
/// however long it existed. Pulling it into a value type is what makes these assertions possible.
struct NotesPaneSnapshotTests {

    // MARK: - Fixtures

    private func row(id: UUID = UUID(),
                     volume: String = "frus1969-76v01",
                     document: String = "d1",
                     body: String = "A note",
                     projects: [UUID] = [],
                     tags: [UUID] = [],
                     modified: Date? = nil) -> NotesPaneSnapshot.Row {
        NotesPaneSnapshot.Row(id: id,
                              volumeId: volume,
                              documentId: document,
                              bodyText: body,
                              projectNames: [],
                              tagNames: [],
                              lastModified: modified,
                              projectIds: projects,
                              userTagIds: tags)
    }

    // MARK: - Filtering

    /// The defect this type exists to fix. "Untagged" was tagged with the all-zeros UUID and
    /// matched with `projectIds.contains(_:)`; no note's project list contains that, so the
    /// option always produced zero results and the "no notes match" empty state.
    @Test("Unfiled matches notes with no project, not a sentinel id")
    func unfiledMatchesEmptyProjectList() {
        let filed = UUID()
        let snapshot = NotesPaneSnapshot(
            rows: [row(body: "filed", projects: [filed]), row(body: "loose", projects: [])],
            projects: [(id: filed, name: "Berlin")],
            tags: [])

        let unfiled = snapshot.filtered(project: .unfiled)
        #expect(unfiled.count == 1)
        #expect(unfiled.first?.bodyText == "loose")

        // And the sentinel that used to stand in for it matches nothing, as it always did.
        let sentinel = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
        #expect(snapshot.filtered(project: .id(sentinel)).isEmpty)
    }

    /// No filter shows everything — a cleared picker must not blank the list.
    @Test("The any/nil filters pass every row through")
    func anyMatchesAll() {
        let snapshot = NotesPaneSnapshot(
            rows: [row(body: "a"), row(body: "b"), row(body: "c")], projects: [], tags: [])
        #expect(snapshot.filtered().count == 3)
        #expect(snapshot.filtered(project: .any, tagId: nil).count == 3)
    }

    /// Project and tag filters are an AND, as the pane has always presented them.
    @Test("Project and tag filters intersect")
    func filtersIntersect() {
        let project = UUID(), tag = UUID()
        let snapshot = NotesPaneSnapshot(
            rows: [
                row(body: "both", projects: [project], tags: [tag]),
                row(body: "project only", projects: [project]),
                row(body: "tag only", tags: [tag]),
            ],
            projects: [(id: project, name: "P")],
            tags: [(id: tag, name: "T")])

        #expect(snapshot.filtered(project: .id(project)).count == 2)
        #expect(snapshot.filtered(tagId: tag).count == 2)
        let both = snapshot.filtered(project: .id(project), tagId: tag)
        #expect(both.count == 1)
        #expect(both.first?.bodyText == "both")
    }

    /// A filter naming something no note carries returns nothing rather than everything.
    @Test("An unmatched filter returns no rows")
    func unmatchedFilterIsEmpty() {
        let snapshot = NotesPaneSnapshot(rows: [row(projects: [UUID()])], projects: [], tags: [])
        #expect(snapshot.filtered(project: .id(UUID())).isEmpty)
        #expect(snapshot.filtered(tagId: UUID()).isEmpty)
    }

    // MARK: - Row copy

    /// The row's primary line is the note's first line — a multi-line note must not smear its
    /// whole body across the label.
    @Test("Title is the first non-empty line")
    func titleIsFirstLine() {
        #expect(row(body: "Opening line\nsecond line\nthird").title == "Opening line")
        #expect(row(body: "  padded  \nrest").title == "padded")
    }

    /// A note that was never written into says so, rather than rendering as a blank row.
    @Test("An empty body reads as a placeholder")
    func emptyBodyPlaceholder() {
        #expect(row(body: "").title == "Empty note")
        #expect(row(body: "\n\n").title == "Empty note")
        #expect(row(body: "   ").title == "Empty note")
    }

    /// The regression the first version shipped: a note with no newline in it — the ordinary
    /// case, since a text editor soft-wraps and only a pressed Return stores one — made the
    /// whole body the row's label, and the label had no line limit, so one note could be taller
    /// than the pane. The title is bounded in the value type now.
    @Test("A single-paragraph note does not become the whole row")
    func longSingleLineIsBounded() {
        let body = String(repeating: "diplomatic correspondence ", count: 40)
        let title = row(body: body).title
        #expect(title.count <= NotesPaneSnapshot.Row.titleLimit + 1, "got \(title.count) characters")
        #expect(title.hasSuffix("…"))
        #expect(body.hasPrefix(String(title.dropLast())))
    }

    /// A body just under the limit is shown whole, with no stray ellipsis.
    @Test("A short first line is not elided")
    func shortLineIsNotElided() {
        let body = String(repeating: "a", count: NotesPaneSnapshot.Row.titleLimit)
        #expect(row(body: body).title == body)
        #expect(!row(body: body).title.hasSuffix("…"))
    }

    /// A note pasted from Windows or Word carries CRLF line breaks. Swift stores "\r\n" as a
    /// single grapheme that does not equal "\n", so splitting on the literal newline would fail
    /// to find any line break at all and smear the whole body across the row.
    @Test("CRLF line breaks split like any other newline")
    func crlfSplits() {
        #expect(row(body: "First line\r\nsecond line").title == "First line")
        #expect(row(body: "First line\rsecond line").title == "First line")
    }

    /// Leading blank lines are skipped rather than yielding the placeholder for a note that
    /// clearly has content.
    @Test("Leading blank lines are skipped")
    func leadingBlankLines() {
        #expect(row(body: "\n\n  \nReal content").title == "Real content")
    }

    /// The detail line leads with where the note lives, then what it is filed under.
    @Test("Detail lists location then filing")
    func detailComposition() {
        let r = NotesPaneSnapshot.Row(id: UUID(),
                                      volumeId: "frus1977-80v06",
                                      documentId: "d42",
                                      bodyText: "x",
                                      projectNames: ["Panama"],
                                      tagNames: ["Cables", "Treaty"],
                                      lastModified: nil,
                                      projectIds: [],
                                      userTagIds: [])
        #expect(r.detail == "frus1977-80v06 / d42 · Panama · Cables · Treaty")
    }

    /// A note filed under nothing shows only its location — no stray separators.
    @Test("Detail has no trailing separator when nothing is filed")
    func detailWithoutFiling() {
        #expect(row(volume: "v", document: "d").detail == "v / d")
    }

    // MARK: - Counts

    /// Two forms, because the app ships no String Catalog and `inflect:` is inert.
    @Test("Note counts agree in number")
    func noteCountAgreement() {
        #expect(NotesPaneSnapshot.noteCount(1) == "1 note")
        #expect(NotesPaneSnapshot.noteCount(0) == "0 notes")
        #expect(NotesPaneSnapshot.noteCount(2) == "2 notes")
        #expect(NotesPaneSnapshot.noteCount(312) == "312 notes")
    }

    /// "Showing 5 of 312 notes" only when something is actually hidden; otherwise the plain count.
    @Test("Showing-count only qualifies when the list is truncated")
    func showingCount() {
        #expect(NotesPaneSnapshot.showingCount(shown: 5, of: 312) == "Showing 5 of 312 notes")
        #expect(NotesPaneSnapshot.showingCount(shown: 3, of: 3) == "3 notes")
        #expect(NotesPaneSnapshot.showingCount(shown: 1, of: 1) == "1 note")
        // A shown count above the total is nonsense; it must not produce "Showing 9 of 3".
        #expect(NotesPaneSnapshot.showingCount(shown: 9, of: 3) == "3 notes")
    }

    /// `total` counts every row, not the filtered subset — the denominator in the pane's footer.
    @Test("Total is the unfiltered row count")
    func totalIsUnfiltered() {
        let snapshot = NotesPaneSnapshot(
            rows: [row(projects: [UUID()]), row(), row()], projects: [], tags: [])
        #expect(snapshot.total == 3)
        #expect(snapshot.filtered(project: .unfiled).count == 2)
        #expect(snapshot.total == 3)
    }
}

#if os(iOS)
// MARK: - AllNotesFiltersTests (L170)

/// All Notes' two filters keep their words whole at every text size (the owner's answer 860).
///
/// ## The defect it stops
/// Each kept half an iPhone's width however large the text was. At the largest size both broke inside their words, "All / proj
/// / ect / s" beside "All / tag / s". At the usual one *All projects* took two lines, though its half has room for it on one:
/// the menu was the system's own button, which breaks a name like that in one width of four.
///
/// ## What it measures
/// A picture of the screen as Research has it: how many lines of text stand over the search field, and how tall each is
/// beside the same words drawn alone.
///
/// Version history:
///   1.0 — 2026-12-23: L170
@Suite("All Notes' two filters keep their words whole (L170)") @MainActor
struct AllNotesFiltersTests {

    private static let setting = WarningColorContrastTests.Setting(style: .light, contrast: .normal)

    /// How tall each line of text is that stands over the search field, from the top, on a screen `width` points wide.
    private func lines(at size: DynamicTypeSize, width: CGFloat) async throws -> [CGFloat] {
        let container = try ModelContainer(
            for: Schema(ModelContainer.frusModelTypes),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let notes = NotesPaneSnapshot(rows: [], projects: [(id: UUID(), name: "Berlin")], tags: [(id: UUID(), name: "Cables")])
        let screen = AllNotesScreen(presentation: .embedded, snapshot: notes) {}
            .environment(AppState()).modelContainer(container).frame(width: width).dynamicTypeSize(size)

        // Where the search field begins, from the screen itself: UIKit's own field, inside the border drawn around it.
        let host = try HostedView(screen, in: Self.setting)
        host.window.layoutIfNeeded()
        let field = try #require(Self.fields(in: host.window).first { $0.placeholder == "Search notes…" })
        let top = field.convert(field.bounds, to: host.window).minY, left = (host.window.bounds.width - width) / 2
        host.close()

        let picture = try await DrawnView(screen, in: Self.setting)
        return try picture.inkRuns(along: .vertical, in: CGRect(x: left, y: 0, width: width, height: top - 10), on: 0xFFFFFF)
            .map { $0.upperBound - $0.lowerBound }
    }

    /// How tall "All projects" is alone at `size`, by its ink.
    private func alone(at size: DynamicTypeSize) async throws -> CGFloat {
        let words = Text("All projects").dynamicTypeSize(size)
        let host = try HostedView(words, in: Self.setting), screen = host.window.bounds
        host.close()
        let ink = try await DrawnView(words, in: Self.setting).inkRuns(along: .vertical, in: screen, on: 0xFFFFFF)
        return try #require(ink.last).upperBound - #require(ink.first).lowerBound
    }

    /// Every text field in `view`'s tree.
    private static func fields(in view: UIView) -> [UITextField] {
        [view as? UITextField].compactMap(\.self) + view.subviews.flatMap { fields(in: $0) }
    }

    /// The screens of an iPhone 17, 16, 17e and SE. With the system's button the first of them fails, and the others pass.
    @Test("At the usual text size the two share a line, and each takes one line of it",
          arguments: [402, 393, 390, 375] as [CGFloat])
    func atTheUsualSize(_ width: CGFloat) async throws {
        let (drawn, words) = (try await lines(at: .large, width: width), try await alone(at: .large))
        #expect(drawn.count == 1 && drawn.allSatisfy { $0 < words * 1.3 }, "lines \(drawn), and the words alone are \(words) tall")
    }

    @Test("At the largest text size each has a line of its own", arguments: [402, 375] as [CGFloat])
    func atTheLargestSize(_ width: CGFloat) async throws {
        let (drawn, words) = (try await lines(at: .accessibility5, width: width), try await alone(at: .accessibility5))
        #expect(drawn.count == 2 && drawn.allSatisfy { $0 < words * 1.3 }, "lines \(drawn), and the words alone are \(words) tall")
    }
}
#endif
