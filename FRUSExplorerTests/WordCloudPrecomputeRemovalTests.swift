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

/// The background word-cloud precompute is gone, its stored defaults are cleaned up, and the cost
/// it was meant to hide is now stated instead.
///
/// ## Why it was removed rather than throttled or left off
/// Measured on an owner iPad, build 42 (`cpu_resource_fatal`): the corpus job ran NLTagger at 97%
/// CPU for 50 seconds and iOS terminated the app. Turning it off (PR #954) stopped the harm, but a
/// switch nobody should ever turn on is not a setting — it is a trap with a label. And it could not
/// have paid for itself even had it completed: the disk key carries a fingerprint of the index
/// (`fp=`, its count of documents and, since L117, its volumes' files) and the enqueue site was
/// *the end of indexing a volume*, so any entry it wrote was invalidated by the next volume indexed.
///
/// What replaces it is honesty about the cost. A corpus cloud reads every indexed document; the
/// loading copy now says minutes and says the screen can be left, rather than "a moment".
///
/// Version history:
///   1.0 — removal of the precompute
///   1.1 — #1604: the scan reads every directory the app compiles, where it read `FRUSExplorer/`
///   1.2 — #1798: the corpus message's cost is the measured one, and it says closing stops the count
///   1.3 — L117: docs only — the disk key's fingerprint as it now reads
@Suite("The word-cloud precompute is removed")
struct WordCloudPrecomputeRemovalTests {

    private static var repoRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    private static var appRoot: URL { repoRoot.appending(path: "FRUSExplorer") }

    /// Every Swift file the app compiles (`AppSourceTree.compiledDirectories`), by its path from the
    /// repository root.
    ///
    /// Until #1604 this walked `FRUSExplorer/` alone. The precompute was enqueued at the end of
    /// indexing a volume, and `IndexingPipeline.swift` has been `FRUSCoreKit/`'s since 2026-10-05,
    /// so the scan had stopped reading the file likeliest to bring it back.
    private static func sources() throws -> [(String, String)] {
        try AppSourceTree.swiftFiles(in: repoRoot, directories: AppSourceTree.compiledDirectories).map {
            (String($0.path.dropFirst(repoRoot.path.count + 1)), try String(contentsOf: $0, encoding: .utf8))
        }
    }

    /// Nothing may reference the machinery — a leftover call site is how a removed feature comes
    /// back as a build error at the worst moment, or worse, half-returns.
    @Test("No code references the retired precompute machinery")
    func machineryIsGone() throws {
        let sources = try Self.sources()
        // A walk that reads nothing finds nothing. 549 files on 2026-10-09, in seven directories.
        #expect(sources.count > 400, "read only \(sources.count) Swift files — the walk is broken")
        #expect(sources.contains { $0.0 == "FRUSCoreKit/Search/IndexingPipeline.swift" },
                "the scan did not read the indexing pipeline, where the precompute was enqueued")
        var offenders: [String] = []
        for (path, text) in sources {
            // The cleanup function names the retired keys on purpose; it is the one exception.
            if path == "FRUSExplorer/Analytics/WordCloud/WordCloudSettings.swift" { continue }
            for symbol in ["WordCloudPrecomputeQueue", "drainWordCloudPrecompute",
                           "WordCloudLoader.precompute", "backgroundPrecompute"] where text.contains(symbol) {
                offenders.append("\(path): \(symbol)")
            }
        }
        #expect(offenders.isEmpty, """
            The precompute machinery is still referenced: \(offenders.joined(separator: ", ")).
            It was removed because it got the app killed by iOS and could not have paid for itself
            even when it finished.
            """)
    }

    /// The stored defaults are cleared, and the queue is the one that matters — it is state, not a
    /// preference, and could still name a scope enqueued by a build that had the feature.
    @Test("Launch clears the defaults the feature left behind")
    func retiredDefaultsAreCleared() {
        let defaults = UserDefaults.standard
        let keys = ["frus.wordcloud.backgroundPrecompute",
                    "frus.wordcloud.backgroundPrecompute.defaultOffMigrated",
                    "frus.wordcloud.precomputeQueue"]
        let saved = keys.map { defaults.object(forKey: $0) }
        defer { for (key, value) in zip(keys, saved) where value != nil { defaults.set(value, forKey: key) } }

        defaults.set(true, forKey: keys[0])
        defaults.set(true, forKey: keys[1])
        defaults.set(["corpus"], forKey: keys[2])
        WordCloudSettings.removeRetiredPrecomputeDefaults()
        for key in keys {
            #expect(defaults.object(forKey: key) == nil, """
                `\(key)` survived the cleanup. The queue especially: it is state rather than a
                setting, so a stale entry outlives the feature and looks meaningful later.
                """)
        }
        // Idempotent — it runs on every launch.
        WordCloudSettings.removeRetiredPrecomputeDefaults()
    }

    /// The cleanup has to actually run, or it is a function nobody calls — a shape this codebase
    /// has now shipped four times.
    @Test("The cleanup is called at launch")
    func cleanupIsWired() throws {
        let app = try String(contentsOf: Self.appRoot.appending(path: "App/FRUSExplorerApp.swift"),
                             encoding: .utf8)
        let code = app.components(separatedBy: .newlines)
            .map { line -> String in
                guard let slashes = line.range(of: "//") else { return line }
                return String(line[..<slashes.lowerBound])
            }.joined(separator: "\n")
        #expect(code.contains("WordCloudSettings.removeRetiredPrecomputeDefaults()"),
                "the defaults cleanup is declared but never called")
    }

    /// The cost is stated where the reader waits for it.
    @Test("A corpus cloud says what it costs, in minutes")
    func corpusLoadingStatesTheCost() throws {
        let view = try String(contentsOf: Self.appRoot.appending(path: "Analytics/WordCloud/WordCloudView.swift"),
                              encoding: .utf8)
        #expect(view.contains("wordcloud.loading.corpus.v2"), """
            The corpus loading message is still the old key. It said "this can take a moment" for a
            job that reads every indexed document, and the precompute that was supposed to make that
            true no longer exists.
            """)
        // "several minutes" until #1798, whose measurement over a full index (553 volumes, 321,749
        // documents, an iPhone 17 simulator on an M5 Mac) put a corpus count at about twenty, and
        // found that closing the cloud stops it: the message now says both (decision 9's rule).
        #expect(view.contains("about twenty minutes"),
                "the corpus message does not say how long it actually takes")
        #expect(view.contains("closing this screen before then stops it"),
                "the corpus message does not say that closing the cloud stops the count")
        #expect(!view.contains("this can take a moment"),
                "the understated copy is still present")
    }
}
