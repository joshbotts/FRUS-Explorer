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
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - CollectionRelationsTests

/// The three derivations behind #762's additions to `CollectionDetailView`.
///
/// These run against synthetic corpora *and* the shipped `collection-authority.json`, because
/// the two catch different things: a synthetic corpus is the only way to prove the ranking
/// prefers what it claims to prefer (the artifact has no clean two-record contrast), and the
/// artifact is the only way to prove the rule survives 4,423 real records — where 64% cite a
/// single volume and every naive similarity metric degenerates.
///
/// Version history:
///   1.0 — Session 2026-08-08: #762 (archival analytics Phase 1)
@Suite("Collection relations — #762")
struct CollectionRelationsTests {

    // MARK: - Fixtures

    private func record(_ id: String, _ name: String, volumes: [String],
                        repository: String? = nil, recordGroup: String? = nil,
                        lot: String? = nil) -> AuthorityCollectionRecord {
        AuthorityCollectionRecord(id: id, name: name, repository: repository,
                                  recordGroup: recordGroup, lotFileNorm: lot,
                                  volumeIds: volumes)
    }

    private func volumes(_ range: ClosedRange<Int>) -> [String] {
        range.map { "frusV\($0)" }
    }

    // MARK: - Ranking: the metric is the overlap coefficient, not the raw count

    @Test("A fully-contained small collection outranks a broader one that shares more volumes")
    func overlapCoefficientOutranksRawSharedCount() {
        // The whole point of dividing by the *smaller* list: `umbrella` shares more volumes
        // with the focus than `tight` does, but only because it is cited nearly everywhere.
        // Under raw-shared ranking `umbrella` wins and this test fails — which is what makes
        // it a test of the metric rather than of the sort call.
        let focus = record("focus", "Focus", volumes: volumes(1...20))
        let tight = record("tight", "Tight", volumes: volumes(1...4))            // 4/4  → 1.00
        let umbrella = record("umbrella", "Umbrella",
                              volumes: volumes(1...10) + volumes(50...100))      // 10/20 → 0.50

        let ranked = CollectionRelations.related(to: focus, in: [focus, tight, umbrella])

        #expect(ranked.map(\.id) == ["tight", "umbrella"], """
            Ranking is not the overlap coefficient: `umbrella` shares 10 volumes to `tight`'s \
            4, so a raw-count or Jaccard-free ordering puts it first. Measured on the shipped \
            artifact, that ordering makes the 157-volume Central Files record the top answer \
            on nearly every large collection — the umbrella problem the coefficient exists to \
            damp.
            """)
        #expect(ranked.first?.overlap == 1.0)
        #expect(ranked.first?.sharedVolumeCount == 4)
        #expect(ranked.last?.overlap == 0.5)
    }

    @Test("A partner sharing one volume is not related, however perfect its coefficient")
    func oneSharedVolumeIsBelowTheFloor() {
        // `singleton`'s entire volume list sits inside the focus, so it scores exactly 1.000 —
        // the highest score available — and without the floor it is the FIRST row. On the
        // shipped artifact 2,846 records are of exactly this shape; measured, they take 80.3%
        // of the top-5 slots for large collections when the floor is removed.
        let focus = record("focus", "Focus", volumes: volumes(1...20))
        let singleton = record("singleton", "Singleton", volumes: ["frusV1"])
        let real = record("real", "Real", volumes: volumes(1...3))

        let ranked = CollectionRelations.related(to: focus, in: [focus, singleton, real])

        #expect(!ranked.contains { $0.id == "singleton" }, """
            A one-volume record cleared the floor. It scores 1.000 by construction — its list is \
            a subset of every list containing it — so it lands in the top rows on score, and on \
            the shipped corpus, where 2,846 records are exactly this shape, it lands there \
            repeatedly.
            """)
        #expect(ranked.map(\.id) == ["real"])
    }

    @Test("Two citing volumes is enough to have a list; one is not")
    func theGateSitsAtTwoVolumes() {
        // The boundary itself, from both sides. Without this, a gate moved to three volumes
        // passes every other test in the suite while silently emptying 764 records' sections.
        let two = record("two", "Two", volumes: volumes(1...2))
        let one = record("one", "One", volumes: ["frusV1"])
        let partner = record("partner", "Partner", volumes: volumes(1...3))
        #expect(CollectionRelations.related(to: two, in: [two, one, partner]).map(\.id) == ["partner"],
                "a collection cited in exactly two volumes must still get a list")
        #expect(CollectionRelations.related(to: one, in: [one, two, partner]).isEmpty)
    }

    @Test("A collection cited in one volume has no related collections at all")
    func singleVolumeFocusHasNoRelations() {
        let focus = record("focus", "Focus", volumes: ["frusV1"])
        let other = record("other", "Other", volumes: ["frusV1", "frusV2"])
        #expect(CollectionRelations.related(to: focus, in: [focus, other]).isEmpty, """
            With one citing volume there is no evidence of a shared neighbourhood — every \
            collection in that volume ties, and the ranking would be arbitrary.
            """)
    }

    @Test("Among equal coefficients, stronger evidence wins, then the more specific collection")
    func tieBreaksPreferEvidenceThenSpecificity() {
        let focus = record("focus", "Focus", volumes: volumes(1...10))
        // Two pairs, each tied on the coefficient, each isolating one tie-break.
        //
        // The NAMES are chosen to sort in exactly the reverse of the expected order (A, B, C, D
        // alphabetically against D, C, B, A expected). Names are the last tie-break, so a fixture
        // whose names happen to agree with the expectation passes with the real tie-breaks
        // deleted — measured, that is precisely what the first version of this test did.
        //
        // 4/min(10,8) = 0.5 and 2/min(10,4) = 0.5 — same score, different evidence.
        let strongEvidence = record("strongEvidence", "D — strongest evidence",
                                    volumes: volumes(1...4) + volumes(50...53))
        let weakEvidence = record("weakEvidence", "C — weaker evidence",
                                  volumes: volumes(1...2) + volumes(60...61))
        // 3/min(10,13) = 0.3 and 3/min(10,33) = 0.3 — same score, same evidence, different breadth.
        let specific = record("specific", "B — specific partner",
                              volumes: volumes(1...3) + volumes(20...29))
        let sprawling = record("sprawling", "A — sprawling partner",
                               volumes: volumes(1...3) + volumes(30...59))

        let ranked = CollectionRelations.related(
            to: focus, in: [focus, sprawling, weakEvidence, specific, strongEvidence])

        #expect(ranked.map(\.overlap) == [0.5, 0.5, 0.3, 0.3],
                "fixture is wrong — the tie-breaks are only exercised when the scores tie")
        #expect(ranked.map(\.id) == ["strongEvidence", "weakEvidence", "specific", "sprawling"], """
            Tie-break order is wrong. Coefficients saturate across wide bands, so shared count \
            is what separates strong evidence from weak — note `strongEvidence` is the broader \
            of its pair and still wins, so breadth must not outrank evidence. Among equal \
            evidence the *smaller* partner is the more specifically related one, not another \
            umbrella.
            """)
    }

    @Test("The ranking does not depend on the order records arrive in")
    func rankingIsDeterministic() {
        let focus = record("focus", "Focus", volumes: volumes(1...12))
        var corpus = (1...30).map { i in
            record("r\(i)", "Record \(i)", volumes: volumes(1...(i % 9 + 2)))
        }
        corpus.append(focus)
        let forward = CollectionRelations.related(to: focus, in: corpus).map(\.id)
        let reversed = CollectionRelations.related(to: focus, in: corpus.reversed()).map(\.id)
        #expect(!forward.isEmpty, "fixture produced no rows — the comparison would be vacuous")
        #expect(forward == reversed, """
            Two orderings of the same corpus produced different rankings, so the sort is \
            resolving ties by input order. Swift's sort is not stable; the list would reshuffle \
            between launches.
            """)
    }

    @Test("A record is never related to itself, and empty records never appear")
    func selfAndEmptyRecordsAreExcluded() {
        let focus = record("focus", "Focus", volumes: volumes(1...5))
        let clone = record("clone", "Clone", volumes: volumes(1...5))
        let empty = record("empty", "Empty", volumes: [])
        let ranked = CollectionRelations.related(to: focus, in: [focus, clone, empty])
        #expect(ranked.map(\.id) == ["clone"])
    }

    // MARK: - Ranking against the shipped artifact

    @Test("The shipped authority ranks a real lot into a coherent, well-formed list")
    func shippedArtifactRanking() throws {
        let index = try #require(CollectionAuthorityStore.shared,
                                 "collection-authority.json must decode from the app bundle")
        let focus = try #require(index.record(forLotNorm: "63D351"),
                                 "S/S–NSC Files: Lot 63 D 351 is the worked example in the plan")
        #expect(focus.volumeIds.count > 50, "the focus record should be a broadly-cited lot")

        let ranked = CollectionRelations.related(to: focus, in: index.collections)
        #expect(ranked.count > 100, "guard is vacuous — only \(ranked.count) related records")

        for item in ranked {
            #expect(item.sharedVolumeCount >= CollectionRelations.minimumSharedVolumes,
                    "\(item.record.name) cleared the list with \(item.sharedVolumeCount) shared")
            #expect(item.record.id != focus.id)
            #expect(item.overlap > 0 && item.overlap <= 1.0,
                    "\(item.record.name) has an out-of-range coefficient \(item.overlap)")
        }

        // The documented total order, re-derived independently of the implementation's sort.
        for (a, b) in zip(ranked, ranked.dropFirst()) {
            let ordered = a.overlap > b.overlap
                || (a.overlap == b.overlap && a.sharedVolumeCount > b.sharedVolumeCount)
                || (a.overlap == b.overlap && a.sharedVolumeCount == b.sharedVolumeCount
                    && a.record.volumeIds.count <= b.record.volumeIds.count)
            #expect(ordered, "\(a.record.name) is ranked above \(b.record.name) out of order")
        }

        // The failure the floor exists to prevent, checked where it actually bit.
        let topFive = ranked.prefix(CollectionRelations.previewRowCap)
        #expect(topFive.allSatisfy { $0.record.volumeIds.count >= 2 }, """
            A single-volume record reached the top five of a 98-volume lot. That is the \
            measured pre-floor failure mode, not a hypothetical.
            """)
    }

    @Test("Every shipped record ranks without producing an out-of-contract row")
    func shippedArtifactIsWellBehavedCorpusWide() throws {
        let index = try #require(CollectionAuthorityStore.shared)
        // A sample rather than all 4,423 × 4,423: the contract is per-record, and the cost of
        // the full cross-product is minutes of test time for no extra coverage.
        let sampled = index.collections.enumerated()
            .filter { $0.offset % 60 == 0 }
            .map(\.element)
        var withRelations = 0
        var checked = 0
        for focus in sampled {
            let ranked = CollectionRelations.related(to: focus, in: index.collections)
            checked += 1
            if !ranked.isEmpty { withRelations += 1 }
            #expect(!ranked.contains { $0.record.id == focus.id })
            if focus.volumeIds.count < CollectionRelations.minimumSharedVolumes {
                #expect(ranked.isEmpty,
                        "\(focus.name) cites \(focus.volumeIds.count) volume(s) but ranked rows")
            }
        }
        #expect(checked > 50, "guard is vacuous — only \(checked) records sampled")
        #expect(withRelations > 5,
                "guard is vacuous — \(withRelations) of \(checked) sampled records had relations")
    }

    // MARK: - Coverage eras

    @Test("The era table partitions the series without gaps or overlaps")
    func erasArePartitioned() {
        let eras = CollectionRelations.coverageEras
        #expect(eras.count > 10, "the axis collapsed to a handful of buckets")
        #expect(eras.first?.startYear == 1861, "the table must start at the FRUS series' own floor")
        for (a, b) in zip(eras, eras.dropFirst()) {
            #expect(a.endYear >= a.startYear, "\(a.fullLabel) is inverted")
            #expect(b.startYear == a.endYear + 1,
                    "gap or overlap between \(a.fullLabel) and \(b.fullLabel)")
            #expect(b.index == a.index + 1)
        }
    }

    @Test("The postwar buckets are the published subseries, not decades")
    func postwarBucketsMatchSubseries() {
        // This axis exists because SA-3's decades are the wrong grain for one collection.
        // Both assertions below distinguish the two: a decade axis splits 1969–76 in half and
        // merges 1960 with 1961, and FRUS's own volumes do neither.
        #expect(CollectionRelations.eraIndex(forMidpointYear: 1969)
                == CollectionRelations.eraIndex(forMidpointYear: 1976), """
                The 1969–1976 subseries — 66 volumes, the largest in the corpus — was split \
                across two buckets at the 1970 decade line.
                """)
        #expect(CollectionRelations.eraIndex(forMidpointYear: 1962)
                != CollectionRelations.eraIndex(forMidpointYear: 1966), """
                The 1961–63 and 1964–68 subseries landed in one bucket. Measured over the \
                shipped manifest, a decade axis puts volumes from five subseries — 1952–54 \
                through 1969–76 — into its single 1960s bar.
                """)

        let spans = Set(CollectionRelations.coverageEras.map { "\($0.startYear)-\($0.endYear)" })
        // Exactly the published subseries ids from 1955 on.
        for expected in ["1955-1957", "1958-1960", "1961-1963", "1964-1968",
                         "1969-1976", "1977-1980", "1981-1988", "1989-1992"] {
            #expect(spans.contains(expected), "\(expected) is not a bucket — the axis has drifted")
        }
        // The two earlier buckets the approved design names, which group the per-year
        // subseries of those years (the manifest carries 1948, 1949, 1950 separately).
        #expect(spans.contains("1948-1950"))
        #expect(spans.contains("1951-1954"))
    }

    @Test("Axis labels never let an 1860s bucket read as a 1960s one")
    func shortLabelsAreUnambiguous() throws {
        let nineteenth = try #require(CollectionRelations.coverageEras.first)
        #expect(nineteenth.shortLabel == "1861–1870",
                "a pre-1900 bucket must spell its years out; '61–70 would read as 1961–1970")
        let sixties = CollectionRelations.coverageEras.first { $0.startYear == 1961 }
        #expect(sixties?.shortLabel == "’61–63")
        #expect(sixties?.fullLabel == "1961–1963")
    }

    @Test("Midpoint attribution matches the rule SA-3a's generator uses")
    func midpointMatchesSA3a() {
        #expect(CollectionRelations.midpointYear(earliest: "1947-01-01T00:00:00Z",
                                                 latest: "1949-12-31T00:00:00Z") == 1948)
        #expect(CollectionRelations.midpointYear(earliest: "1969-01-01", latest: "1976-12-31") == 1972)
        // One endpoint missing falls back to the other, rather than dropping the volume.
        #expect(CollectionRelations.midpointYear(earliest: "1955-06-01", latest: nil) == 1955)
        #expect(CollectionRelations.midpointYear(earliest: nil, latest: "1955-06-01") == 1955)
        #expect(CollectionRelations.midpointYear(earliest: nil, latest: nil) == nil)
        #expect(CollectionRelations.midpointYear(earliest: "not a date", latest: nil) == nil)
    }

    @Test("Midpoints outside the table clamp instead of dropping the volume")
    func outOfRangeMidpointsClamp() {
        // frus1872p2v5 covers 1620–1872, giving a midpoint of 1740 — before the series' own
        // 1861 floor. Dropping it would shrink a count the reader takes as complete.
        #expect(CollectionRelations.eraIndex(forMidpointYear: 1740) == 0)
        #expect(CollectionRelations.eraIndex(forMidpointYear: 1861) == 0)
        let last = CollectionRelations.coverageEras.count - 1
        #expect(CollectionRelations.eraIndex(forMidpointYear: 2050) == last)
        #expect(CollectionRelations.eraIndex(forMidpointYear: 1962)
                == CollectionRelations.coverageEras.firstIndex { $0.startYear == 1961 })
    }

    @Test("The timeline runs first-to-last and keeps interior gaps")
    func timelineKeepsInteriorGaps() {
        // 1948–50, nothing in 1951–54, then 1955–57 twice.
        let buckets = CollectionRelations.citedOverTime(volumeMidpoints: [1949, 1956, 1956])
        #expect(buckets.map(\.era.fullLabel) == ["1948–1950", "1951–1954", "1955–1957"], """
            The empty middle bucket was dropped. A gap in a collection's use is the shape the \
            chart exists to show; closing it up would draw two adjacent bars and imply \
            continuous citation.
            """)
        #expect(buckets.map(\.volumeCount) == [1, 0, 2])
    }

    @Test("Volumes inside a single era produce no chart")
    func singleEraProducesNoChart() {
        #expect(CollectionRelations.citedOverTime(volumeMidpoints: [1962, 1962, 1963]).isEmpty,
                "one bar states nothing the section header does not already say")
        #expect(CollectionRelations.citedOverTime(volumeMidpoints: []).isEmpty)
    }

    @Test("Every shipped record's citing volumes bucket cleanly against the manifest")
    func shippedVolumesAllBucket() throws {
        let index = try #require(CollectionAuthorityStore.shared)
        let manifestURL = try testManifestURL()
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self,
                                               from: Data(contentsOf: manifestURL))
        let byId = Dictionary(uniqueKeysWithValues: entries.map { ($0.volumeId, $0) })

        var resolved = 0
        var charted = 0
        for record in index.collections {
            var midpoints: [Int] = []
            for volumeId in record.volumeIds {
                let entry = try #require(byId[volumeId],
                                         "\(record.name) cites \(volumeId), absent from the manifest")
                let mid = try #require(CollectionRelations.midpointYear(
                    earliest: entry.dateRange.earliest, latest: entry.dateRange.latest),
                    "\(volumeId) has no parseable coverage year")
                midpoints.append(mid)
                resolved += 1
            }
            let buckets = CollectionRelations.citedOverTime(volumeMidpoints: midpoints)
            if !buckets.isEmpty {
                charted += 1
                #expect(buckets.reduce(0) { $0 + $1.volumeCount } == midpoints.count,
                        "\(record.name) lost volumes between the midpoints and the buckets")
            }
        }
        #expect(resolved > 10_000, "guard is vacuous — only \(resolved) memberships bucketed")
        #expect(charted > 100, "guard is vacuous — only \(charted) records reached two eras")
    }

    // MARK: - The generated caption

    /// The sentence for buckets given as `(start year, count)` pairs.
    private func narrative(_ points: [(Int, Int)]) -> String {
        CollectionRelations.timelineNarrative(for: timeline(points))
    }

    @Test("A rise-and-fall shape names its first, last and tallest bars")
    func narrativeNamesFirstLastAndTallest() {
        #expect(narrative([(1948, 1), (1951, 3), (1955, 8), (1958, 2)])
                == "The first bar is 1948–1950, and the last is 1958–1960. The tallest is 1955–1957.")
    }

    @Test("A shape still rising at the end ends on its tallest bar")
    func narrativeEndsOnItsTallestBar() {
        #expect(narrative([(1948, 1), (1951, 3), (1955, 9)])
                == "The first bar is 1948–1950. The last, 1955–1957, is the tallest.")
    }

    /// A chart, as `(start year, count)` pairs, and the sentence it gets.
    private struct TallestCase: Sendable {
        let points: [(Int, Int)]
        let sentence: String
        init(_ points: [(Int, Int)], _ sentence: String) { self.points = points; self.sentence = sentence }
    }

    /// Charts whose tallest bars stand side by side: at the start, in the middle and at the end, two, three and four of them.
    private static let tallestCases: [TallestCase] = [
        // At the start: Lot 70 D 467's sentence, as the owner approved it.
        TallestCase([(1948, 5), (1951, 5), (1955, 5), (1958, 2), (1964, 1), (1969, 1)],
         "The first three bars, 1948–1950, 1951–1954, and 1955–1957, are the tallest. The last is 1969–1976."),
        TallestCase([(1955, 4), (1958, 4), (1961, 1), (1964, 1)],
         "The first two bars, 1955–1957 and 1958–1960, are the tallest. The last is 1964–1968."),
        // In the middle.
        TallestCase([(1941, 1), (1948, 6), (1951, 6), (1955, 2), (1969, 1)],
         "The first bar is 1941–1947, and the last is 1969–1976. The tallest are 1948–1950 and 1951–1954."),
        TallestCase([(1941, 1), (1948, 6), (1951, 6), (1955, 6), (1969, 1)],
         "The first bar is 1941–1947, and the last is 1969–1976. The tallest are 1948–1950, 1951–1954, and 1955–1957."),
        // At the end.
        TallestCase([(1948, 1), (1951, 3), (1955, 3)],
         "The first bar is 1948–1950. The last two, 1951–1954 and 1955–1957, are the tallest."),
        TallestCase([(1948, 1), (1951, 3), (1955, 3), (1958, 3)],
         "The first bar is 1948–1950. The last three, 1951–1954, 1955–1957, and 1958–1960, are the tallest."),
        // Four: none in the series today.
        TallestCase([(1948, 3), (1951, 3), (1955, 3), (1958, 3), (1961, 1)],
         "The first four bars, 1948–1950, 1951–1954, 1955–1957, and 1958–1960, are the tallest. The last is 1961–1963."),
    ]

    /// The owner's answer 793: under the rule that counts a volume by the years in its title, two collections have three tallest
    /// bars side by side, and the sentence names every one, wherever they stand.
    @Test("Every tallest bar is named where several stand side by side", arguments: tallestCases.indices)
    func narrativeNamesEveryTallestBar(index: Int) {
        let shape = Self.tallestCases[index]
        #expect(narrative(shape.points) == shape.sentence)
    }

    @Test("One volume in each bar is not a tallest bar")
    func narrativeDoesNotInventATallestBar() {
        #expect(narrative([(1948, 1), (1951, 1), (1955, 1)]) == "The first bar is 1948–1950, and the last is 1955–1957.")
    }

    @Test("Two isolated single citations have no tallest bar, and the gap is said")
    func narrativeSaysWhereThereIsNoBar() {
        // One volume in 1948–50, none in 1951–54, one in 1955–57. The maximum is 1 and its run is
        // the first bucket alone — so the "does the run span everything" guard does NOT fire, and
        // only the check on the maximum itself stops the sentence calling the first bar the tallest. Measured: this
        // is the case the mutation sweep found nothing else covering.
        #expect(narrative([(1948, 1), (1955, 1)])
                == "The first bar is 1948–1950, and the last is 1955–1957. Some years between them have no bar.")
        // `Lot 66 D 199`'s real shape: once in the 1951–1954 volumes, once in 1964–1968, and in none of the three eras between.
        #expect(narrative([(1952, 1), (1966, 1)])
                == "The first bar is 1951–1954, and the last is 1964–1968. Some years between them have no bar.")
        // An unbroken run says nothing of a gap.
        #expect(!narrative([(1952, 1), (1956, 1), (1959, 1)]).contains("no bar"))
    }

    @Test("A collection cited evenly throughout has no tallest bar to name")
    func narrativeDoesNotNameABarWhenEverythingTies() {
        // Every era at 3 clears the "is there enough here" bar, but the run is the whole width.
        #expect(narrative([(1948, 3), (1951, 3), (1955, 3)]) == "The first bar is 1948–1950, and the last is 1955–1957.")
    }

    @Test("A maximum that comes back after a dip is not named")
    func narrativeRefusesANonAdjacentMaximum() {
        // The shipped shape: "Department of the Treasury" is cited by two 1955–1957 volumes and
        // two 1977–1980 volumes and nothing between — counts [2, 0, 0, 0, 0, 2]. Scanning forward
        // from the first maximum names 1955–1957 as the tallest, with the
        // last bar drawn exactly as tall as the first.
        let text = narrative([(1956, 2), (1978, 2)])
        #expect(!text.contains("tallest"), "the maximum occurs twice, with a gap between: \(text)")
        #expect(text.contains("1955–1957") && text.contains("1977–1980"))
        // The same with a bar between, `Lot 69 D 302`'s kind of shape.
        #expect(narrative([(1948, 4), (1951, 1), (1955, 4)]) == "The first bar is 1948–1950, and the last is 1955–1957.")
    }

    @Test("A collection whose first bar is its tallest names it once")
    func narrativeDoesNotNameTheSameBarTwice() {
        #expect(narrative([(1949, 8), (1952, 3), (1956, 2)]) == "The first bar, 1948–1950, is the tallest. The last is 1955–1957.")
    }

    @Test("Standing alone, the caption still refuses to call a lone citation the tallest")
    func narrativeRefusesASingleCitationOnHandBuiltBuckets() {
        // `citedOverTime` never emits a trailing empty bucket, so this shape can only arrive from
        // a direct caller — which is exactly why the two-volume condition is kept: without it,
        // [1, 1, 0] has an unbroken maximum that does not span the width, and the sentence would
        // name two single citations as the tallest bars.
        let eras = CollectionRelations.coverageEras
        let buckets = [
            CollectionEraCount(era: eras[9], volumeCount: 1),
            CollectionEraCount(era: eras[10], volumeCount: 1),
            CollectionEraCount(era: eras[11], volumeCount: 0),
        ]
        let text = CollectionRelations.timelineNarrative(for: buckets)
        #expect(!text.contains("tallest"), "one volume per era is the noise floor: \(text)")
    }

    @Test("No shipped collection gets a caption that contradicts its own chart")
    func shippedCaptionsAgreeWithTheirCharts() throws {
        // The invariants, stated independently of how the caption is computed: the bars it names as the
        // tallest are all the bars at the maximum and no others, they stand side by side, and it says that some years
        // have no bar only where the chart has an empty one. Each is a property of the chart, so this cannot drift into
        // mirroring the implementation.
        let index = try #require(CollectionAuthorityStore.shared)
        let manifestURL = try testManifestURL()
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self,
                                               from: Data(contentsOf: manifestURL))
        let byId = Dictionary(uniqueKeysWithValues: entries.map { ($0.volumeId, $0) })

        var captioned = 0
        var claimedTallest = 0
        for record in index.collections {
            let midpoints = record.volumeIds.compactMap { id -> Int? in
                byId[id].flatMap {
                    CollectionRelations.midpointYear(earliest: $0.dateRange.earliest,
                                                     latest: $0.dateRange.latest)
                }
            }
            let buckets = CollectionRelations.citedOverTime(volumeMidpoints: midpoints)
            guard !buckets.isEmpty else { continue }
            let text = CollectionRelations.timelineNarrative(for: buckets)
            guard !text.isEmpty else { continue }
            captioned += 1
            let counts = buckets.map(\.volumeCount)
            let peak = counts.max() ?? 0
            #expect(text.contains(buckets[0].era.fullLabel) && text.contains(buckets[buckets.count - 1].era.fullLabel),
                    "\(record.name) leaves out an end of its chart: \(text)")
            #expect(text.contains("no bar") ? counts.contains(0) : true, "\(record.name): \(counts) \(text)")
            guard text.contains("tallest") else { continue }
            claimedTallest += 1
            let atPeak = counts.indices.filter { counts[$0] == peak }
            #expect(atPeak.count == (atPeak.last! - atPeak.first! + 1), """
                \(record.name) names a tallest bar, but its maximum recurs after a dip. Counts: \(counts)
                """)
            #expect(peak >= 2, "\(record.name) calls a single citation the tallest bar: \(counts)")
            let named = buckets.indices.filter { text.contains(buckets[$0].era.fullLabel) }
            #expect(Set(named) == Set(atPeak + [0, buckets.count - 1]), """
                \(record.name) names bars \(named), and its tallest are \(atPeak). Counts: \(counts). \(text)
                """)
        }
        #expect(captioned > 100, "guard is vacuous — only \(captioned) captions generated")
        #expect(claimedTallest > 100, "guard is vacuous — only \(claimedTallest) captions named a tallest bar")
    }

    @Test("Fewer than two buckets produces no sentence")
    func narrativeIsEmptyWithoutAShape() {
        #expect(CollectionRelations.timelineNarrative(for: []).isEmpty)
        #expect(CollectionRelations.timelineNarrative(for: timeline([(1961, 4)])).isEmpty)
    }

    /// Builds contiguous buckets from `(startYear, count)` pairs, filling the eras between.
    private func timeline(_ points: [(Int, Int)]) -> [CollectionEraCount] {
        var counts: [Int: Int] = [:]
        for (year, count) in points {
            counts[CollectionRelations.eraIndex(forMidpointYear: year), default: 0] += count
        }
        guard let first = counts.keys.min(), let last = counts.keys.max() else { return [] }
        return (first...last).map {
            CollectionEraCount(era: CollectionRelations.coverageEras[$0], volumeCount: counts[$0] ?? 0)
        }
    }
}

// MARK: - CollectionDetailWiringTests

#if !SWIFT_PACKAGE // reads the app's views' source
/// That `CollectionDetailView` actually mounts and gates the three #762 sections.
///
/// A SwiftUI `View` cannot be evaluated in this test target, so the section builders above are
/// reachable only through the source. These assertions are deliberately scoped to `body` and
/// to code lines: a section that exists as a `private var` but is never mounted renders
/// nothing, and every earlier audit in this repo that matched anywhere in a file eventually
/// matched a doc comment instead of the control path.
///
/// Version history:
///   1.0 — Session 2026-08-08: #762
///   1.1 — #1301 round 4: the two loader scans match `private func loadRelated(` and
///          `private func loadTimeline(` up to the parenthesis, because both loaders now take the
///          ticket `CollectionDetailLoad.open(for:)` issues. The scans' windows and calls are
///          unchanged
@Suite("Collection detail wiring — #762")
struct CollectionDetailWiringTests {

    private static func source() throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appending(path: "FRUSExplorer/SourceExplorer/CollectionDetailView.swift")
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(text.count > 5_000, "CollectionDetailView.swift is implausibly small")
        return text
    }

    private static func codeLines(_ source: String) -> [String] {
        source.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.hasPrefix("//") && !$0.hasPrefix("///") && !$0.hasPrefix("*") }
    }

    /// `body`'s `List { … }` contents — the only place a section is actually mounted.
    private static func listBody(_ source: String) throws -> [String] {
        let start = try #require(source.range(of: "var body: some View {"))
        let rest = source[start.upperBound...]
        let end = try #require(rest.range(of: "// MARK: - Overview"))
        return codeLines(String(rest[..<end.lowerBound]))
    }

    @Test("codeLines keeps code and drops prose")
    func codeLinesFilters() {
        let sample = """
            // relatedCollectionsSection in a comment
            /// relatedCollectionsSection in prose
            relatedCollectionsSection
            """
        #expect(Self.codeLines(sample) == ["relatedCollectionsSection"])
    }

    @Test("All three new sections are mounted in body, not merely declared")
    func sectionsAreMounted() throws {
        let body = try Self.listBody(try Self.source())
        for section in ["relatedCollectionsSection", "citedOverTimeSection", "dividedAtNARASection"] {
            #expect(body.contains { $0.contains(section) }, """
                \(section) is not referenced inside `body`'s List. A section that exists only \
                as a private var compiles, passes a whole-file `contains` check, and renders \
                nothing (#762).
                """)
        }
    }

    @Test("Each new section's gate is the line that mounts it, not one elsewhere in body")
    func sectionGatesGuardTheirOwnSections() throws {
        // Adjacency, not membership: a gate that merely appears somewhere in `body` proves
        // nothing about the section it is supposed to guard, and every weak audit in this repo
        // has failed by matching a true-but-unrelated line.
        let body = try Self.listBody(try Self.source())
        let gates = [
            ("relatedCollectionsSection",
             "if record.volumeIds.count >= CollectionRelations.minimumSharedVolumes {",
             """
             Related Collections is not gated on the focus record's own volume count, so a \
             one-volume collection — 2,846 of the 4,423 shipped records — shows a section \
             that can only ever be empty.
             """),
            ("citedOverTimeSection", "if !timeline.isEmpty {",
             "Cited Over Time would mount with no buckets, drawing a blank chart"),
            ("dividedAtNARASection", "if let claimants = dividedLotClaimants {",
             "Divided at NARA would mount for every record, not the 113 with a divided lot"),
        ]
        for (section, gate, why) in gates {
            let index = try #require(body.firstIndex { $0.contains(section) },
                                     "\(section) is not mounted in body")
            #expect(index > 0, "\(section) is the first line of body — it cannot be gated")
            // Whole-line equality, not `contains`: `if true || <gate> {` still contains the gate
            // and still mounts the section unconditionally (measured — the sweep's M16b survived
            // a `contains` check). Reformatting this line is expected to fail this test.
            #expect(body[index - 1] == gate,
                    "\(why). The line before it reads: \(body[index - 1])")
        }
    }

    @Test("The loaders actually call the computation they are named for")
    func loadersAreWiredToTheComputation() throws {
        // Without this, every other assertion in this suite passes over sections that mount,
        // gate correctly, and are permanently empty because nothing ever fills their state.
        let lines = Self.codeLines(try Self.source())
        // Matched up to the open parenthesis: since #1301 round 4 both loaders take the ticket
        // `CollectionDetailLoad.open(for:)` issues, and what this test is about is the call inside.
        for (loader, call) in [("private func loadRelated(", "CollectionRelations.related("),
                               ("private func loadTimeline(", "CollectionRelations.citedOverTime(")] {
            guard let start = lines.firstIndex(where: { $0.contains(loader) }) else {
                Issue.record("\(loader) is gone — its section can never fill")
                return
            }
            let body = lines[start..<min(start + 12, lines.count)]
            #expect(body.contains { $0.contains(call) },
                    "\(loader) never calls \(call), so its section renders empty forever")
        }
    }

    @Test("The related-collections scan runs off the main thread")
    func relatedScanIsOffMain() throws {
        let lines = Self.codeLines(try Self.source())
        guard let start = lines.firstIndex(where: { $0.contains("private func loadRelated(") }) else {
            Issue.record("loadRelated() is gone — the related list has no loader")
            return
        }
        let bodyLines = lines[start..<min(start + 8, lines.count)]
        #expect(bodyLines.contains { $0.contains("Task.detached") }, """
            loadRelated() intersects this record's volume list against all 4,423 shipped \
            records on whatever actor called it. It shares an appear with the SQLite \
            local-stats query; neither should be able to hold a frame.
            """)
    }

    @Test("Both long lists are capped on the rows they render, with a disclosed expansion")
    func longListsAreCapped() throws {
        // The cap has to be applied to the ROWS. Asserting only that `previewRowCap` appears in
        // the section passes while the ForEach renders everything, because the "Show all" button's
        // own condition mentions the constant too (measured — the sweep's M18 and M19 both
        // survived that weaker check).
        let source = try Self.source()
        let cases = [
            ("private var citingVolumesSection: some View {",
             "record.volumeIds.prefix(CollectionRelations.previewRowCap)",
             "collection.detail.volumes.showAll",
             """
             The citing-volume list renders every row. The widest shipped record cites 157 \
             volumes, which buries the three new sections above it.
             """),
            ("private var relatedCollectionsSection: some View {",
             "related.prefix(CollectionRelations.previewRowCap)",
             "collection.detail.related.showAll",
             """
             The related-collections list renders every row. A broadly-cited lot has over a \
             thousand collections clearing the floor; the top five plus a disclosed expansion \
             is the whole shape of the section.
             """),
        ]
        for (anchor, capExpression, showAllKey, why) in cases {
            let start = try #require(source.range(of: anchor), "\(anchor) is gone")
            let rest = source[start.upperBound...]
            let end = rest.range(of: "// MARK: -")?.lowerBound ?? rest.endIndex
            let section = Self.codeLines(String(rest[..<end]))
            #expect(section.contains { $0.contains(capExpression) }, "\(why)")
            #expect(section.contains { $0.contains(showAllKey) }, """
                A cap without a stated total is a silent truncation — the house rule the \
                "Show all N" row exists to satisfy (\(anchor)).
                """)
        }
    }
}
#endif
