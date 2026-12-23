// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation

// MARK: - SearchListFetch

/// A search's list as a screen holds it (row L178, the owner's answer 862): its rows, and how many documents the search
/// matches in all.
///
/// A list can be 15,000 rows long, and one page of it is on screen. So the rows come without the lines under them
/// (``SearchResult/awaitsSnippet``), and a page's lines are cut when the reader comes to it (``ResultLines``).
///
/// ## The first page comes first
///
/// Before anything of the index is in memory, 15,000 rows of a common word take about a second, and the first 25 a tenth of
/// one. So a screen that lists its results by relevance asks for its first page, which is handed over while the rest is
/// read (`SearchService.fetchList(parameters:limit:firstPage:wait:holding:show:)`). It's the list's own first page, in the same
/// order and with its lines, so that nothing on it moves when the rest arrives. By date no page is known until every row is.
///
/// Version history:
///   1.0 — 2026-12-23 (row L178): initial implementation
struct SearchListFetch: Sendable {
    /// The rows, at most the limit asked for, in the search's order. Those of a first page have their lines.
    let rows: [SearchResult]
    /// How many documents the search matches, or `nil` when they could not be counted.
    let total: Int?
    /// The time from sending the search to the rows' return.
    let rowsTime: Duration
    /// The time from sending the search to the total's return.
    let totalTime: Duration
}

extension SearchService {

    /// How long a first page waits for the rest of its list before it's shown by itself. Most lists are whole by then, so
    /// the screen is drawn once for them.
    static let firstPageWait: Duration = .milliseconds(100)

    /// Reads a search's list: its first page, where one is asked for, and then every row and the total.
    ///
    /// A first page that isn't full is the whole list, and its length is the total, so a search that finds little asks the
    /// index nothing more.
    ///
    /// The rows and the count are asked for together: the two statements share their joins, so the second runs over pages
    /// the first has already read. A count that fails doesn't fail the search. The screen says that the total isn't known.
    ///
    /// - Parameters:
    ///   - parameters: The search.
    ///   - limit: The most rows the list holds.
    ///   - size: How many rows a first page has, or `nil` for a list that shows none before it's whole.
    ///   - wait: How long the first page waits for the rest.
    ///   - hold: How long the rest is held back once the first page is in. `nil` but in a test, which looks at the page.
    ///   - show: Called on the main actor with the first page, at most once, if the rest has not come by then. Never called
    ///     once this has returned.
    /// - Returns: The list.
    /// - Throws: What ``search(parameters:limit:offset:)`` throws, `CancellationError` included (#1680).
    nonisolated func fetchList(
        parameters: SearchParameters, limit: Int, firstPage size: Int? = nil, wait: Duration = firstPageWait,
        holding hold: Duration? = nil, show: @escaping @MainActor @Sendable ([SearchResult]) -> Void = { _ in }
    ) async throws -> SearchListFetch {
        let clock = ContinuousClock()
        let sent = clock.now
        var first: [SearchResult] = []
        if let size, size < limit {
            first = try await search(parameters: parameters, limit: size)
            if first.count < size {
                let time = clock.now - sent
                return SearchListFetch(rows: first, total: first.count, rowsTime: time, totalTime: time)
            }
        }
        let showing = first.isEmpty ? nil : Task { @MainActor [first] in
            try await Task.sleep(for: wait)
            try Task.checkCancellation()
            show(first)
        }
        defer { showing?.cancel() }
        if let hold, !first.isEmpty { try await Task.sleep(for: hold) }
        async let fetched = searchRows(parameters: parameters, limit: limit)
        async let counted: Int? = {
            do { return try await searchCount(parameters: parameters) } catch { return nil }
        }()
        var rows = try await fetched
        let rowsTime = clock.now - sent
        // The first page's rows, which have their lines, in place of the same rows without.
        for (index, row) in first.enumerated() where index < rows.count && rows[index].id == row.id {
            rows[index] = row
        }
        let total = await counted
        return SearchListFetch(rows: rows, total: total, rowsTime: rowsTime, totalTime: clock.now - sent)
    }
}

// MARK: - ResultLines

/// The lines under a list's rows, for the pages the reader has come to (row L178).
///
/// A view model keeps them beside its rows and not in them, so that turning a page changes nothing else that reads the list.
/// They are one list's, which the view model names by its count of the searches it has shown
/// (`SearchViewModel.executedSearchVersion`): under other words the same document has other lines, so another list starts over.
///
/// Version history:
///   1.0 — 2026-12-23 (row L178): initial implementation
struct ResultLines: Sendable {

    /// The list the lines are of.
    private var list = 0
    /// Each row's lines, by ``SearchResult/id``.
    private var snippets: [String: String] = [:]

    /// `rows` in their order, each with its lines where they have been cut.
    ///
    /// - Parameters:
    ///   - rows: Rows of a list.
    ///   - list: The list they are of. Lines kept for another fill none of them.
    /// - Returns: The rows.
    func filling(_ rows: some Sequence<SearchResult>, ofList list: Int) -> [SearchResult] {
        guard list == self.list, !snippets.isEmpty else { return Array(rows) }
        return rows.map { row in
            guard row.awaitsSnippet, let snippet = snippets[row.id] else { return row }
            return row.replacingSnippet(snippet)
        }
    }

    /// Keeps the lines cut for some of a list's rows, and forgets another list's.
    ///
    /// - Parameters:
    ///   - cut: The lines, from `SearchService.snippets(for:parameters:)`.
    ///   - list: The list the rows are of.
    mutating func keep(_ cut: [String: String], ofList list: Int) {
        if list != self.list {
            self.list = list
            snippets = [:]
        }
        snippets.merge(cut) { _, new in new }
    }
}
