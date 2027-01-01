// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - ConcordancePage

/// What the Concordance has for the page of results on screen: its lines, or that the index couldn't be read for them.
///
/// Until row L198 both hosts took a read that failed for a page with nothing to line up, and the Concordance was blank under
/// "0 occurrences", with nothing to say why. Collocates has always said when its scan failed.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
struct ConcordancePage: Equatable {

    /// The lines. None until they are read, and none where they couldn't be.
    var result = ConcordanceResult(lines: [], omittedCount: 0, documentsWithoutLines: 0)

    /// Whether the index couldn't be read for them.
    var failed = false

    /// Reads the lines of `rows`, the page of results on screen.
    ///
    /// - Parameters:
    ///   - rows: The page's results, in the order they stand in.
    ///   - search: The search that found them, whose words the lines are centered on.
    ///   - service: What the lines are read through.
    /// - Returns: The page, or `nil` where the app itself stopped the reading, by turning to another page or closing the
    ///   Concordance: that says nothing of the index, and leaves the screen as it is.
    @MainActor
    static func reading(_ rows: [SearchResult], foundBy search: SearchParameters,
                        in service: SearchService) async -> ConcordancePage? {
        guard !rows.isEmpty else { return ConcordancePage() }
        do {
            return ConcordancePage(result: try await service.concordance(for: rows, parameters: search))
        } catch {
            guard !(error is CancellationError), !Task.isCancelled else { return nil }
            FailureWords.note(error, "Reading a page for the Concordance")
            return ConcordancePage(failed: true)
        }
    }
}

// MARK: - ConcordanceView

/// The keyword-in-context reading of a result page: every occurrence on its own line, the search
/// term in a fixed centre column, context running out to either side.
///
/// ## Shared deliberately
/// `SearchView` (iOS) and `SearchSheet` (macOS) are parallel implementations that do not share a
/// results list — a documented property of this codebase. The *rows* need not be duplicated, so this
/// view is the whole concordance and each host contributes only a mode toggle and the data. Two
/// copies of an alignment layout would drift, and a concordance whose columns differ between
/// platforms is a concordance that cannot be compared across them.
///
/// ## Alignment is the feature
/// The three columns are fixed-width so the eye can run down the margins. That is what makes a
/// repeated formula visible: twenty lines whose left column ends the same way are a house style, and
/// nothing about a list of snippets would show it. The left column is **trailing**-aligned for the
/// same reason — the words nearest the match line up against the centre.
///
/// Version history:
///   1.0 — R-3b: initial implementation
///   1.1 — row L120: each line is one child of the lazy table, and no text in a line is empty, so on the Mac a
///          scroll to the table's end lands there
///   1.2 — L130 (#2225): the Mac draws the lines as the table at every width, so a resize never swaps a `List` out
///          (which stopped the app), and its header draws *Align by* and the segments at their own size
///   1.3 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///          verb or pronoun a count governs agrees with it (the owner's answer 668)
///   1.4 — 2026-12-28 (row L185, the owner's answer 945): it has a line for every place the search found, so an empty page
///          and a document with no line say what's left of the reason: the words are in the reader's own notes or summaries
///          alone, or the search has none
///   1.5 — 2026-12-29 (row L198): it says when the index couldn't be read for its lines, and counts nothing there
///   1.6 — 2026-12-31 (row L200): its lines say when they come up, to be put back where the reader had them when a phone is
///          turned (`ComesUpInReading`)
struct ConcordanceView: View {

    /// Which set the search is showing, so the occurrence count can name its own denominator.
    let scope: ResultSetScope

    /// The lines to show, already built for the page on screen, or that the index couldn't be read for them.
    let page: ConcordancePage
    /// Whether the search has words, and not filters alone, as a person's *Find all mentions* has. It has nothing to line up
    /// without any.
    let searchHasWords: Bool
    /// The active ordering.
    @Binding var sort: KWICSort
    /// Opens a document when a line is chosen.
    let onOpen: (KWICLine) -> Void

    /// The context radius the lines were built with, so the table can be sized to show it
    /// (UI review P-3). Defaults to `SearchService.concordance`'s own default.
    var contextRadius: Int = 60

    /// Width this view was given, measured rather than assumed — the two-pane and inspector
    /// layouts mean the tab's width is not the container's.
    @State private var availableWidth: CGFloat = 0

    /// The page's lines.
    private var result: ConcordanceResult { page.result }

    /// Monospaced so the columns line up character-for-character; a proportional face would make
    /// the margins ragged and defeat the scan.
    private let lineFont = Font.system(.caption, design: .monospaced)

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if !result.lines.isEmpty {
                lines
            } else if page.failed || result.documentsWithoutLines > 0 || !searchHasWords {
                emptyState
            } else {
                // Nothing is built yet, so there's nothing to say of it.
                Color.clear
            }
            if result.omittedCount > 0 || hasDocumentsWithoutLines { caveats }
        }
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onChange(of: proxy.size.width, initial: true) { _, width in
                        availableWidth = width
                    }
            }
        }
    }

    // MARK: - Pieces

    /// The lines: the scrolling table, or on iOS a `List` where the table fits.
    ///
    /// **The Mac draws the table at every width, and no `List` (#2225).** A Mac `List` is an `NSTableView`, and until
    /// 1.1.1 the Concordance swapped one for the table when its width fell under `ConcordanceMetrics.naturalWidth`. A
    /// drag of the window's corner that took the width across that line stopped the app: the swap took the list's
    /// table out of a window in a live resize, AppKit had the table update its rows as it left, and SwiftUI asserted
    /// on a row its list no longer held. It did so on each of three drags in the check copy, from 1,206 points toward
    /// 906, from 1,060 toward 965 and from 1,009 toward 914; a move of the window's frame across the line, which is no
    /// live resize, did not. With nothing swapped, a resize changes only the table's width and which ways it scrolls.
    @ViewBuilder
    private var lines: some View {
        let sideways = ConcordanceMetrics.needsHorizontalScroll(radius: contextRadius, available: availableWidth)
        #if os(macOS)
        scrollingTable(sideways: sideways)
        #else
        if sideways {
            scrollingTable(sideways: true)
        } else {
            List(sort.apply(to: result.lines)) { line in
                Button { onOpen(line) } label: { row(line) }
                    .buttonStyle(.plain)
                    .contentShape(Rectangle())
            }.measuresLastRows()
            .listStyle(.plain)
            .modifier(ComesUpInReading())
        }
        #endif
    }

    /// The lines as one lazy table in a scroll view.
    ///
    /// - Parameter sideways: Whether the table is wider than the space it has. It then keeps its natural width and
    ///   scrolls sideways as well as down. Otherwise it fills the width the scroll view gives it, which a Mac's
    ///   always-shown scroll bars narrow, and scrolls down only, so a table that fits has no stray sideways scroll.
    private func scrollingTable(sideways: Bool) -> some View {
        // **P-3: the columns keep their geometry and the viewport scrolls.** The lines
        // already carry a 60-character radius; a phone was showing about a quarter of it
        // and calling the result a concordance. A phone-specific arrangement would break
        // this view's own stated contract — that columns must not differ between
        // platforms, or two concordances cannot be compared — so the table is laid out at
        // its natural width everywhere and only the narrow screen scrolls to it.
        //
        // ONE scroll view over the whole table, both axes. Per-row horizontal scrolling
        // would let rows drift out of step, which destroys the alignment that is the
        // entire feature.
        //
        // **Each line is ONE child of the lazy stack, the line and its divider together (row L120).**
        // A lazy stack counts the children it has not drawn by the ones it has, and on the Mac a drag of
        // the scroll bar to its foot stops where that count ends. As two children, a line and a 1-point
        // divider, the count drifted: a jump to the end of 300 lines stopped 143 points short. As one,
        // every child is the same height (`row(_:)` keeps every line to one), so the count is exact
        // however far it has drawn, and the table stays lazy for a page of thousands of lines.
        ScrollView(sideways ? [.horizontal, .vertical] : .vertical) {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(sort.apply(to: result.lines)) { line in
                    VStack(spacing: 0) {
                        Button { onOpen(line) } label: { row(line) }
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())
                        Divider()
                    }
                }
            }
            .frame(width: sideways ? ConcordanceMetrics.tableWidth(radius: contextRadius, available: availableWidth)
                                   : nil,
                   alignment: .leading)
            .frame(maxWidth: sideways ? nil : .infinity, alignment: .leading)
            .padding(.horizontal)
        }
        .modifier(ComesUpInReading())
    }

    private var header: some View {
        #if os(macOS)
        // **The name and the segments at their own size (#2225).** The picker was capped at 380 points with its label
        // inside it, and the segments' own width is about 338, so the label had what was left and wrapped onto two
        // lines at every width. The owner saw it go altogether after a resize, with the row grown to about 120 points.
        // So the label is drawn as its own text, the picker's own label hidden, and neither can be squeezed. Where the
        // row can't hold the count beside them, the count goes under them rather than squeezing either.
        ViewThatFits(in: .horizontal) {
            HStack {
                alignControl
                Spacer(minLength: 8)
                occurrenceCount
            }
            VStack(alignment: .leading, spacing: 6) {
                alignControl
                occurrenceCount
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        #else
        HStack {
            Picker(selection: $sort) {
                ForEach(KWICSort.allCases, id: \.self) { Text($0.pickerLabel).tag($0) }
            } label: {
                Text(Self.alignByLabel)
            }
            Spacer(minLength: 8)
            occurrenceCount
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        #endif
    }

    #if os(macOS)
    /// *Align by* and the four orders as segments, each at its own size (#2225). The text is the one a reader sees;
    /// VoiceOver reads the name from the picker, whose label is hidden from sight.
    private var alignControl: some View {
        HStack(spacing: 8) {
            Text(Self.alignByLabel)
                .accessibilityHidden(true)
            Picker(selection: $sort) {
                ForEach(KWICSort.allCases, id: \.self) { Text($0.pickerLabel).tag($0) }
            } label: {
                Text(Self.alignByLabel)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
        }
        .fixedSize()
    }
    #endif

    /// The order control's name.
    private static var alignByLabel: String {
        String(localized: "search.kwic.sort", defaultValue: "Align by")
    }

    /// How many lines the page gave, and from which set.
    ///
    /// Qualified by the set it came from: a bare "214 occurrences" travels out of context
    /// in a screenshot with nothing to say it came from 25 documents rather than a thousand.
    ///
    /// Left out where the index couldn't be read: nothing was counted, and "0 occurrences" stood over it (row L198).
    @ViewBuilder
    private var occurrenceCount: some View {
        if !page.failed {
            Text(scope.concordanceCountDescription(occurrences: result.lines.count))
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    /// One line of the table. Every line is the same height, which the lazy table's count of the lines it has not
    /// drawn relies on (row L120): each text is one line, and none is empty (`holdingItsHeight(_:)`).
    private func row(_ line: KWICLine) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Self.holdingItsHeight(line.left))
                    .lineLimit(1)
                    .truncationMode(.head)          // keep the words NEAREST the match
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Text(line.match)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentColor)
                    .lineLimit(1)
                    .layoutPriority(1)               // the term never truncates; it is the anchor
                Text(Self.holdingItsHeight(line.right))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(lineFont)
            Text(Self.holdingItsHeight(sourceLabel(line)))
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .lineLimit(1)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        // VoiceOver reads the line as a sentence; the visual alignment carries no meaning aloud.
        .accessibilityLabel(Text("\(line.left) \(line.match) \(line.right). \(sourceLabel(line))"))
        .accessibilityHint(Text(String(localized: "search.kwic.open.hint",
                                       defaultValue: "Opens this document")))
    }

    private func sourceLabel(_ line: KWICLine) -> String {
        let date = line.dateISO.map { String($0.prefix(10)) }
        return [line.header, date].compactMap { $0 }.joined(separator: " · ")
    }

    /// `text`, or a single space when it is empty (row L120). An empty `Text` stands a point taller than one that
    /// holds anything, so a line with nothing on one side of its match, or no label, was a point taller than the
    /// others. That is common: in a full index 174,519 of the 321,749 documents' texts end on a word, most often
    /// the signer's name, so a search for a signer gives lines with nothing to the right. A space draws nothing.
    /// - Parameter text: A context or a label, as the line holds it.
    /// - Returns: The text to draw.
    static func holdingItsHeight(_ text: String) -> String {
        text.isEmpty ? " " : text
    }

    /// A page with no line: a search with no words, documents that only the reader's own notes or summaries brought, or an
    /// index that couldn't be read.
    private var emptyState: some View {
        ContentUnavailableView(
            String(localized: "search.kwic.empty.title.v2", defaultValue: "No Lines"),
            systemImage: "text.alignleft",
            description: Text(Self.emptyDetail(searchHasWords: searchHasWords, failed: page.failed))
        )
        // All the room there is, or a Mac's Search window centers its rows around the page (L18).
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Why a page of results has no line. Not private, so that a test can read the sentences.
    static func emptyDetail(searchHasWords: Bool, failed: Bool = false) -> String {
        if failed { return FailureWords.indexNotSearched }
        return searchHasWords
            ? String(localized: "search.kwic.empty.ownWords",
                     defaultValue: "Your words aren’t in the text of these documents. They’re only in your own notes or summaries, which the Concordance doesn’t read.")
            : String(localized: "search.kwic.empty.noWords",
                     defaultValue: "This search has filters and no words, so there’s nothing to line up. Add a word or a phrase to see each place it’s used.")
    }

    /// Whether some of the page's documents have no line beside others that have, which the empty page says of all of them.
    private var hasDocumentsWithoutLines: Bool { result.documentsWithoutLines > 0 && !result.lines.isEmpty }

    /// That `count` of the page's documents have no line, and why. Not private, so that a test can read it.
    static func withoutLines(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "search.kwic.withoutLines.one",
                                     defaultValue: "On this page, %@ document has no line, because your words are only in your own note or summary."),
                         many: String(localized: "search.kwic.withoutLines.many",
                                      defaultValue: "On this page, %@ documents have no line, because your words are only in your own notes or summaries."),
                         locale: locale)
    }

    /// What the concordance could not show. Stated rather than left to be inferred from a short list.
    private var caveats: some View {
        VStack(alignment: .leading, spacing: 2) {
            if result.omittedCount > 0 {
                Text(CountCopy.phrase(result.omittedCount,
                                      one: String(localized: "search.kwic.omitted.one",
                                                  defaultValue: "%1$@ further occurrence isn’t shown — each document contributes at most %2$@."),
                                      many: String(localized: "search.kwic.omitted.many",
                                                   defaultValue: "%1$@ further occurrences aren’t shown — each document contributes at most %2$@."),
                                      then: [CountCopy.phrase(KWICBuilder.maxLinesPerDocument,
                                                              one: String(localized: "search.kwic.omitted.lines.one",
                                                                          defaultValue: "%@ line"),
                                                              many: String(localized: "search.kwic.omitted.lines.many",
                                                                           defaultValue: "%@ lines"))]))
            }
            if hasDocumentsWithoutLines { Text(Self.withoutLines(result.documentsWithoutLines)) }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 6)
    }
}

// MARK: - ConcordanceRebuildKey

/// The inputs that change what a concordance page should contain.
///
/// A `.task(id:)` key rather than three `onChange` handlers: the rebuild is one async unit of work,
/// and three handlers racing to start it is how the occurrence measure acquired a second producer
/// against a shared token.
///
/// **`sort` is deliberately NOT a member.** Sorting is applied at render time, over lines already in
/// memory; including it here would make every change of ordering a database fetch and a scan — a
/// visible stall for a control that should feel instantaneous. The key names only what changes which
/// lines EXIST, not how they are arranged.
struct ConcordanceRebuildKey: Equatable {
    /// Whether concordance mode is open at all.
    let mode: Bool
    /// The documents on screen — the concordance covers exactly them.
    ///
    /// This was the page *index*, which is not the same thing. Two things change which documents
    /// a page holds without re-running a search or moving the page: **changing the sort order**
    /// (`displayedResults` is `results` in another order) and **marking a document reviewed** in
    /// checklist mode (`displayedResults` drops it and everything after shifts up). Neither moved
    /// `page` or `version`, so neither rebuilt, and the concordance went on showing lines from
    /// documents that were no longer on screen.
    ///
    /// That is precisely the failure the page bound exists to prevent:
    /// `SearchService.concordance(for:parameters:radius:)` takes the caller's displayed rows rather
    /// than re-running the query specifically so "the concordance and the list [cannot] disagree
    /// about what they are showing". Keying on the identity of those rows is what actually
    /// enforces it; keying on the page index only enforced it against paging.
    ///
    /// Empty while `mode` is false, so the composite keys are not built on every body pass of a
    /// screen that is not showing a concordance.
    let documentKeys: [String]
    /// Bumped once per COMPLETED search, so a rebuild cannot fire against a half-replaced set.
    ///
    /// Still needed alongside ``documentKeys``: a new query can match the same documents while
    /// centring on a different term, and the lines would differ though the keys did not.
    let version: Int

    /// Builds the key for a host, taking the rows only when a concordance is actually open.
    ///
    /// - Parameters:
    ///   - mode: whether concordance mode is on.
    ///   - rows: the displayed page. Not read at all when `mode` is false.
    ///   - version: the host's completed-search counter.
    init(mode: Bool, rows: @autoclosure () -> [SearchResult], version: Int) {
        self.mode = mode
        self.documentKeys = mode ? rows().map { "\($0.volumeId)/\($0.documentId)" } : []
        self.version = version
    }
}
