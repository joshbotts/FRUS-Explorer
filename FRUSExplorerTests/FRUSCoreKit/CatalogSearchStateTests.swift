// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - CatalogSearchStateTests

/// The NARA Catalog's answer stays with the document it was asked for (row L175, the owner's answer 821).
///
/// Source Explorer's Mac window stays open while its document changes. A record found for one document could stand under the next
/// one, and so could the word "cancelled", since the view kept whatever came back last. Each test below plays one such
/// sequence, in the order the view would run it.
///
/// Version history:
///   1.0 — 2026-12-23: row L175
///   1.1 — 2026-12-28 (row L187, #2391): what the page says before the key is known and before the catalog has answered
///   1.2 — 2026-12-30 (row L198, #2403): the stand-in is an error of the app's own, as the client throws, and one that isn't has
///         the app's sentence
@Suite("NARA Catalog answers (L175)")
struct CatalogSearchStateTests {

    private func record(_ id: String) -> NARACatalogResult {
        NARACatalogResult(naId: id, title: "Series \(id)", catalogURL: URL(string: "https://catalog.archives.gov/id/\(id)")!,
                          scopeNote: nil, recordGroupNumber: "59", seriesTitle: nil, dateRange: nil)
    }

    /// An error of the app's own, as the client throws: the page says its sentence.
    private struct Cancelled: ReadableError { var errorDescription: String? { "cancelled" } }

    @Test("An answer that comes after another document is opened is dropped")
    func lateAnswerIsDropped() {
        var state = CatalogSearchState()
        state.beginLoad()
        let first = state.beginRequest()
        #expect(state.isSearching)
        // Another document is opened before the answer comes.
        state.beginLoad()
        #expect(!state.isSearching && state.results.isEmpty)
        state.finish(first, with: .success([record("1")]))
        #expect(state.results.isEmpty, "the first document's record stands under the second")
        // The second document's own request is unaffected, even with the first one's answer coming while it is out.
        let second = state.beginRequest()
        state.finish(first, with: .success([record("1")]))
        #expect(state.isSearching && state.results.isEmpty, "the second document's search is still running")
        state.finish(second, with: .success([record("2")]))
        #expect(state.results.map(\.naId) == ["2"] && !state.isSearching)
    }

    @Test("A request that was cancelled says nothing under the next document")
    func lateErrorIsDropped() {
        var state = CatalogSearchState()
        state.beginLoad()
        let first = state.beginRequest()
        state.beginLoad()
        state.finish(first, with: .failure(Cancelled()))
        #expect(state.error == nil, "\(state.error ?? "")")
        // The control: an error of the document on screen is shown, and its next request clears it.
        let second = state.beginRequest()
        state.finish(second, with: .failure(Cancelled()))
        #expect(state.error == "cancelled" && !state.isSearching)
        _ = state.beginRequest()
        #expect(state.error == nil && state.isSearching)
    }

    /// The page said any error's own text until row L198 (#2403), and the text of an error that isn't the app's is the system's.
    @Test("An error that isn't the app's own has the app's sentence, and never its own text")
    func anErrorOfTheSystemsHasTheAppsSentence() {
        struct Systems: LocalizedError {
            var errorDescription: String? { "The operation couldn’t be completed. (NSURLErrorDomain error -1005.)" }
        }
        var state = CatalogSearchState()
        state.beginLoad()
        state.finish(state.beginRequest(), with: .failure(Systems()))
        #expect(state.content(hasKey: true)
                == .failed("The app couldn’t read the NARA Catalog’s answer. Try again later."))
    }

    /// The reader's own search runs in a task that nothing cancels, and it can also be started while the app's lookup is out.
    @Test("A search the reader typed is dropped with its document, and takes the place of the app's own lookup")
    func typedSearch() {
        var state = CatalogSearchState()
        state.beginLoad()
        let automatic = state.beginRequest()
        let typed = state.beginRequest(automatic: false)
        state.finish(typed, with: .success([record("7")]))
        #expect(state.results.map(\.naId) == ["7"] && !state.isAutomatic)
        state.finish(automatic, with: .success([record("1")]))
        #expect(state.results.map(\.naId) == ["7"] && !state.isAutomatic, "the app's own lookup came later and replaced the reader's answer")
        let again = state.beginRequest(automatic: false)
        state.beginLoad()
        state.finish(again, with: .success([record("8")]))
        #expect(state.results.isEmpty && state.isAutomatic, "the reader's search landed on the next document")
    }

    /// The Mac draws the catalog's box beside a library that the app knows once something has been asked, whatever came of it. After
    /// one search, every later document of such a library had the box too.
    @Test("Whether the catalog was asked is the document's own")
    func hasAskedIsTheDocuments() {
        var state = CatalogSearchState()
        state.beginLoad()
        #expect(!state.hasAsked)
        let request = state.beginRequest(automatic: false)
        #expect(state.hasAsked, "a search that is still running is seen")
        state.finish(request, with: .success([]))
        #expect(state.hasAsked, "a search that finds nothing is seen")
        state.finish(state.beginRequest(automatic: false), with: .failure(Cancelled()))
        #expect(state.hasAsked, "a search that fails is seen")
        state.beginLoad()
        #expect(!state.hasAsked, "the next document hasn't been searched for")
        let again = state.beginRequest()
        state.beginLoad(keepingAnswer: true)
        state.finish(again, with: .success([]))
        #expect(state.hasAsked, "the same document has")
    }

    /// A failed search leaves what an earlier one found, marked as it was.
    @Test("A failure leaves the records that are there, and what they are")
    func failureKeepsTheRecords() {
        var state = CatalogSearchState()
        state.beginLoad()
        state.finish(state.beginRequest(), with: .success([record("1")]))
        state.finish(state.beginRequest(automatic: false), with: .failure(Cancelled()))
        #expect(state.results.map(\.naId) == ["1"] && state.isAutomatic)
    }

    /// iPhone and iPad keep what is on screen when the document is the same: a page was pushed over the sheet, or the index came up.
    @Test("Loading the same document again keeps its answer, and still drops a late one")
    func sameDocumentKeepsItsAnswer() {
        var state = CatalogSearchState()
        state.beginLoad()
        state.finish(state.beginRequest(), with: .success([record("1")]))
        let pending = state.beginRequest()
        state.beginLoad(keepingAnswer: true)
        #expect(state.results.map(\.naId) == ["1"] && !state.isSearching)
        state.finish(pending, with: .failure(Cancelled()))
        #expect(state.error == nil && state.results.map(\.naId) == ["1"])
    }

    /// iPhone and iPad asked for a key that was saved until the index had been read, and the Mac, which read the key first, said that no
    /// record was found before it had looked (#2391).
    @Test("The page says nothing it doesn't know: not of the key, and not of what the catalog has")
    func contentIsWhatIsKnown() {
        var state = CatalogSearchState()
        state.beginLoad()
        #expect(state.content(hasKey: nil) == .waiting, "the key hasn't been read")
        #expect(state.content(hasKey: false) == .needsKey)
        #expect(state.content(hasKey: true) == .waiting, "a key is saved, and the catalog hasn't been asked")

        let empty = state.beginRequest()
        #expect(state.content(hasKey: true) == .searching)
        state.finish(empty, with: .success([]))
        #expect(state.content(hasKey: true) == .nothingFound, "the control: the catalog answered with none")

        state.finish(state.beginRequest(), with: .failure(Cancelled()))
        #expect(state.content(hasKey: true) == .failed("cancelled"))
        state.finish(state.beginRequest(), with: .success([record("1")]))
        #expect(state.content(hasKey: true) == .records)
        #expect(state.content(hasKey: false) == .needsKey, "the key was taken out of Settings")

        // The next document hasn't been asked about, so an answer for the last one says nothing of it.
        state.beginLoad()
        #expect(state.content(hasKey: true) == .waiting)
        // The same document again: a request that its new load disowned was never answered, and one that was answered is.
        _ = state.beginRequest()
        state.beginLoad(keepingAnswer: true)
        #expect(state.content(hasKey: true) == .waiting, "no answer came, so none can be told")
        state.finish(state.beginRequest(), with: .success([]))
        state.beginLoad(keepingAnswer: true)
        #expect(state.content(hasKey: true) == .nothingFound)
    }
}
