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
import Testing

@testable import FRUSExplorer

// MARK: - CollocationWiringAuditTests

/// Source-text audit of how collocation is wired into the two search hosts.
///
/// `CollocationTests` exercises the engine directly, which is right — and means it cannot see the
/// call sites at all. S-1 established that this gap is real rather than theoretical: inverting
/// `includeDiplomatic` in a view was invisible to all fourteen of that session's unit cases. This
/// feature has **two** such call sites, on two hosts that share no code.
///
/// Reading source is a weak tool — it sees text, not behaviour — so each check carries an
/// anti-vacuity floor and the file paths are asserted to exist.
///
/// Version history:
///   1.0 — S-2: initial implementation\n///   1.2 — Q wave step 6: the version-bump audit re-anchored onto the concurrent search,\n///          and extended to pin that the whole-query total lands before the bump\n///   1.1 — Q wave: mutual exclusion is asserted as an invariant, not as one mechanism —\n///          iOS now gets it structurally from ``ResultReading``, macOS still clears by hand
@Suite("Collocation wiring audit")
struct CollocationWiringAuditTests {

    private static let iOSHost = "FRUSExplorer/Search/SearchView.swift"
    private static let macHost = "FRUSExplorer/App/SearchSheet.swift"

    private func source(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
        #expect(text.count > 1_000, "\(relativePath) is implausibly small — did it move?")
        return text
    }

    /// Both hosts, so a check can never pass by only being true on one platform.
    private func bothHosts() throws -> [(name: String, text: String)] {
        [(Self.iOSHost, try source(Self.iOSHost)), (Self.macHost, try source(Self.macHost))]
    }

    /// The same source with comment lines removed.
    ///
    /// **Written after a mutation survived because of a doc comment.** `modesAreMutuallyExclusive`
    /// asserts `contains("let flags = selected.flags")`; when the macOS host adopted the Picker its
    /// doc comment *quoted that literal* to explain the rule, so breaking the assignment left the
    /// suite green — the guard was reading prose. This is the same failure recorded in
    /// `AdvancedFilterSignatureTests`, where a comment naming `includeFrontMatter` kept a deleted
    /// append alive. A scan that means "the code does this" has to read only code.
    ///
    /// Line comments only: a `//` inside a string literal would be stripped too, but no assertion
    /// in this suite keys on one, and the failure direction is safe — stripping too much can make a
    /// check fail, never pass.
    private func strippingComments(_ source: String) -> String {
        source
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }

    /// One function's text, bounded at its closing brace — not a character window.
    ///
    /// A `contains` over the whole file passes on any other call site that happens to use the same
    /// symbol, which is how the first version of the executed-query check went vacuous: the
    /// concordance uses `submittedSearchParameters` too.
    private func functionBody(named header: String, in source: String) throws -> String {
        let start = try #require(source.range(of: header), "\(header) not found")
        let rest = source[start.upperBound...]
        let end = try #require(rest.range(of: "\n    }"), "no closing brace for \(header)")
        return String(source[start.lowerBound..<end.upperBound])
    }

    @Test("Both hosts resolve the tokenisation ONCE and hand the same values to the guard")
    func configurationIsResolvedOnce() throws {
        for host in try bothHosts() {
            // The guard validates what a caller CLAIMS, not what its tokenizer was built with.
            // `CollocationConfiguration.live(languageAnalysis:)` is the single resolution; reading
            // the settings again for the baseline call is how the two silently diverge.
            #expect(host.text.contains("CollocationConfiguration.live(languageAnalysis: languageAnalysis)"),
                    "\(host.name) must resolve the live tokenisation through the shared type")
            #expect(host.text.contains("tuning: configuration.tuning"),
                    "\(host.name) must give the guard the SAME tuning the tokenizer was built with")
            #expect(host.text.contains("includeDiplomatic: configuration.includeDiplomatic"),
                    "\(host.name) must give the guard the SAME boilerplate setting")
            #expect(!host.text.contains("includeDiplomatic: !configuration.includeDiplomatic"),
                    "includeDiplomatic is NOT the inverse of excludeBoilerplate in this codebase")
        }
    }

    @Test("Both hosts collocate the whole retained set, never the page")
    func scansTheRetainedSet() throws {
        let ios = try source(Self.iOSHost)
        let mac = try source(Self.macHost)
        // A page yields ~400 window tokens across ~290 lemmas against a floor of 3, so a
        // page-scoped collocation is empty for most queries — the panel would read as broken.
        #expect(ios.contains("let results = vm.displayedResults"))
        #expect(mac.contains("let results = searchVM.displayedResults"))
        for host in try bothHosts() {
            #expect(!host.text.contains("for: pagedResults"),
                    "\(host.name) is collocating a page")
            let rebuild = try functionBody(named: "func rebuildCollocation", in: host.text)
            #expect(rebuild.contains("submittedSearchParameters"),
                    "\(host.name) must anchor the collocation on the EXECUTED query, not the live search field")
            #expect(!rebuild.contains("parameters: vm.searchParameters"),
                    "\(host.name) is collocating whatever is typed in the field, not what ran")
        }
    }

    @Test("The rebuild key carries the window and NOT the page")
    func rebuildKeyIsCorrect() throws {
        for host in try bothHosts() {
            #expect(host.text.contains("CollocationRebuildKey(mode: showCollocates, window: collocationWindow"),
                    "\(host.name): the window changes the answer and must trigger a rebuild")
            // Paging changes nothing about a whole-set measure; keying on it would rescan thousands
            // of documents to produce the identical ranking.
            let key = try #require(host.text.range(of: "CollocationRebuildKey(mode:"))
            let call = String(host.text[key.lowerBound...].prefix(200))
            #expect(!call.contains("currentPage"),
                    "\(host.name): a collocation must not rebuild on page turn")
        }
    }

    @Test("Each host enforces mutual exclusion, structurally or by clearing")
    func modesAreMutuallyExclusive() throws {
        // The INVARIANT is that no two readings can be on at once; the two hosts now reach it by
        // different means, so pinning one mechanism everywhere would fail the host that improved.
        // Branching is safe because a host doing NEITHER falls into the `else` and fails there.
        for host in try bothHosts() {
            // CODE ONLY — see `strippingComments`. Both branches below match on literals that a
            // doc comment explaining the rule would otherwise satisfy, and one did.
            let code = strippingComments(host.text)
            if code.contains("selection: readingSelection") {
                // Structural exclusivity (iOS since the Q wave, macOS since M-4 / 1b):
                // `ResultReading.flags` yields all three values at once and the setter assigns all
                // three, so no reachable assignment leaves two on. The hand-clearing toggles are
                // gone BECAUSE of that.
                #expect(code.contains("let flags = selected.flags"),
                        "\(host.name): a Picker without the whole-triple assignment behind it")
                #expect(!code.contains("showTimeline.toggle()"),
                        "\(host.name): a hand-rolled toggle returned alongside the Picker")
                // The negative used to name only the timeline, so a residual concordance or
                // collocates toggle passed. A half-migration is exactly what this test exists to
                // fail, and two thirds of it were unguarded.
                #expect(!code.contains("showConcordance.toggle()"),
                        "\(host.name): a hand-rolled concordance toggle returned alongside the Picker")
                #expect(!code.contains("showCollocates.toggle()"),
                        "\(host.name): a hand-rolled collocates toggle returned alongside the Picker")
            } else {
                // A host that has NOT migrated: three independent buttons, so every toggle must
                // clear the other two — the shape whose absence produced the empty-menu defect
                // recorded in AnalyticsView. Both hosts have migrated as of M-4 / 1b, so this
                // branch is now unreached; it stays because the invariant, not the mechanism, is
                // what this test is for, and a host that regressed would land here.
                #expect(code.contains("if showTimeline { showConcordance = false; showCollocates = false }"),
                        "\(host.name): the timeline toggle must clear both other modes")
                #expect(code.contains("if showConcordance { showTimeline = false; showCollocates = false }"),
                        "\(host.name): the concordance toggle must clear both other modes")
                #expect(code.contains("if showCollocates { showTimeline = false; showConcordance = false }"),
                        "\(host.name): the collocates toggle must clear both other modes")
            }
        }
    }

    @Test("Both hosts await the reference before reading it")
    func referenceIsPrepared() throws {
        for host in try bothHosts() {
            // Without this a read taken before the launch decode lands verdicts `.noArtifact` — a
            // claim of a missing bundle resource, when the truth is "not yet".
            #expect(host.text.contains("await BundledKeynessBaseline.prepare()"),
                    "\(host.name) must await the reference")
        }
    }

    @Test("Neither host leaves a loading state unread")
    func loadingStatesAreRendered() throws {
        for host in try bothHosts() {
            // macOS had `rebuildConcordance` setting nothing at all, so a slow rebuild looked
            // frozen. A state that is set and never read is worse than none: it reads as handled.
            #expect(host.text.contains("if isLoadingConcordance { ProgressView() }"),
                    "\(host.name): isLoadingConcordance is set but never rendered")
            #expect(host.text.contains("isLoading: isLoadingCollocation"),
                    "\(host.name): isLoadingCollocation is set but never rendered")
        }
    }

    @Test("Cancellation is never rendered as a claim about the query")
    func cancellationIsNotAResult() throws {
        for host in try bothHosts() {
            #expect(host.text.contains("catch is CancellationError"),
                    "\(host.name): a cancelled scan must not write a verdict — switching modes or re-searching cancels one, and `.noMatches` is a specific false claim")
            #expect(!host.text.contains("?? .unavailable(.noMatches)"),
                    "\(host.name): `try?` folds cancellation into a result")
        }
    }

    @Test("iOS bumps its search version AFTER the results and the total land")
    func versionBumpFollowsTheResults() throws {
        let vm = try source("FRUSExplorer/Search/SearchViewModel.swift")
        // Anchored on the await of the rows, not on the call: the fetch runs in a task of its own. Since
        // #1648 the rows are assigned after a check that no later search replaced the run, and since row L178
        // they come with their count, in one `SearchListFetch`; the anchors below moved with both and the rule did not.
        let body = try #require(vm.range(of: "let fetched = try await fetch.value"))
        // The success path: from the assignment to the `catch` that ends it. A window of 1,600
        // characters stood here until #1577 lane 1, whose timing lines pushed the bump past it;
        // the bound is the path's own end now, so the catch's own bump can never satisfy this.
        let tail = vm[body.lowerBound...]
        let pathEnd = try #require(tail.range(of: "} catch {"))
        let after = String(tail[..<pathEnd.lowerBound])
        // Bumped in the synchronous prefix, every `.task(id:)` keyed on it fires during the await —
        // against the PREVIOUS query's results, and never again.
        #expect(after.contains("executedSearchVersion &+= 1"),
                "the version must be bumped after `results` is replaced, matching MacSearchViewModel")
        let before = String(vm[..<body.lowerBound].suffix(600))
        #expect(!before.contains("executedSearchVersion &+= 1"),
                "a bump before the await makes the key fire against the previous result set")

        // The total must land with the results, before the bump. The version is what consumers
        // key on; a total assigned after it would let one read the new results beside the
        // previous query's denominator — the same defect the bump ordering exists to prevent,
        // one field over.
        let totalAt = try #require(after.range(of: "totalMatchCount = fetched.total"))
        let bumpAt = try #require(after.range(of: "executedSearchVersion &+= 1"))
        #expect(totalAt.upperBound < bumpAt.lowerBound,
                "the whole-query total must be assigned before the version is bumped")

        // Nor does a first page bump it (row L178): it's up before the list is whole, with none of the results a reading reads.
        let page = try #require(vm.range(of: "private func showFirstPage(_ page: SearchFirstPage, of run: Int) {"))
        let end = try #require(vm.range(of: "\n    }\n", range: page.upperBound..<vm.endIndex))
        #expect(!vm[page.upperBound..<end.lowerBound].contains("executedSearchVersion"),
                "a bump as the first page comes makes the key fire with no results to read")
    }

    @Test("The scan budget is on tokens and scales with the window")
    func matchBudgetIsPinned() {
        #expect(SearchService.collocationTokenBudget == 200_000)
        // A fixed MATCH budget calibrated at ±10 would let ±50 — offered by the picker — cost five
        // times its measurement.
        let atTen = SearchService.collocationMatchBudget(windowSize: 10)
        let atFifty = SearchService.collocationMatchBudget(windowSize: 50)
        #expect(atTen > atFifty)
        #expect(atTen / atFifty >= 4, "the budget must fall roughly in proportion to the window")
        #expect(SearchService.collocationChunkSize == 400,
                "400 pairs is 800 binds, under SQLite's 999-variable limit")
    }
}
