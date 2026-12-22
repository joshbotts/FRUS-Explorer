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

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// The V-2 device substrate, in the app host — where `Bundle.main` reaches the shipped artifacts.
///
/// The kit's own suite covers the readers and the kernel against synthetic fixtures. What can only be
/// checked here is that the **real** bundled artifacts are enrolled, decodable, and mutually
/// consistent, and that the shard store's disk behaviour is what teardown depends on. An un-enrolled
/// bundle resource produces no build error and no crash — only a permanently dark feature — which is
/// exactly why `KeynessBaselineArtifactTests` exists and why this does too.
///
/// Version history:
///   1.0 — V-2: initial implementation
///   1.1 — 2026-11-23: FRUS Explorer Light's S26a — moved into the kit's suites: the tiers' tests load
///          them with SemanticVectorsKit's loader, by URL (`BundledTiersFixture`), from the repository in
///          the package and from the test host's bundle in Xcode, where the first test still checks the
///          app's own load of its bundle; the shard store and the launch's wiring are the app's, so their
///          tests are Xcode's alone
///   1.2 — 2026-12-22: row L166 of the plan of record from 2026-12-12 (#2320) — `bundledTiersLoad` loads the app's
///          tiers again keeping the ones it holds, where it emptied the loader under the suites beside it, and tells the
///          new load's tiers from the held ones by their address
@Suite("Semantic substrate")
struct SemanticSubstrateTests {

    // MARK: - Bundled artifacts

    /// The load the app performs at launch, against the real bundle.
    @MainActor
    @Test("The bundled tiers load, agree on provenance, and cover the shipped corpus")
    func bundledTiersLoad() async throws {
        #if SWIFT_PACKAGE
        // The load a host outside the app makes, by URL, of the files the app bundles.
        let (index, vectors) = try BundledTiersFixture.tiers()
        #else
        // The app's load runs again and keeps the tiers it holds until it succeeds, since suites beside this one read
        // them (#2320). Until L166 this test emptied the loader first.
        await BundledSemanticVectors.prepare()
        let held = BundledSemanticVectors.corpusVectors
        await BundledSemanticVectors.reloadForTesting()
        // Queued before this test waits, so it looks before the load finishes, as a suite beside this one may.
        let beside = Task { @MainActor in BundledSemanticVectors.isAvailable }
        await BundledSemanticVectors.prepare()

        #expect(BundledSemanticVectors.isAvailable,
                "semantic artifacts are not loading: \(BundledSemanticVectors.availability)")
        #expect(await beside.value, "the loader had no tiers while it loaded again, so a suite beside this one finds none")
        let index = try #require(BundledSemanticVectors.index)
        let vectors = try #require(BundledSemanticVectors.corpusVectors)
        // A refused load leaves the held tiers in place, and the loader still says it has them. Each load maps the file
        // afresh, and the held tiers are alive until this line, so only a load that succeeded has another address.
        #expect(Self.address(of: vectors) != held.map(Self.address(of:)),
                "the load was refused, and these tiers are the ones held before it")
        #endif

        // The two tiers must describe the same corpus, or a row means different things to each.
        #expect(vectors.documentCount == index.documentCount)
        #expect(vectors.dims == index.provenance.shippingDims)
        // 552 → 553 and 314,483 → 314,571 when FRUS 1981–1988 vol. XVI was harvested and packed.
        // 314,571 → 314,616 at corpus `99d851c79` (2026-10-10): `frus1952-54v09p1`'s 47 restored
        // documents came in, and `frus1902app1`'s two re-typed sections went out.
        #expect(index.volumes.count == 553)
        #expect(index.documentCount == 314_616)
        // 553 volume centroids + 107 subseries centroids. The subseries count does not move —
        // v16 joins the existing 1981-88 group rather than opening one.
        #expect(vectors.centroidCount == index.volumes.count + index.file.subseries.count)
    }

    #if !SWIFT_PACKAGE
    /// Where a corpus tier's sign bits are in memory, which tells one load's tier from another's while both are held.
    private static func address(of vectors: SemanticCorpusVectors) -> UInt {
        vectors.withSignBits { base, _ in UInt(bitPattern: base) }
    }
    #endif

    /// Row keying over the real artifact: a spot-check that the identity layer survived packing.
    @MainActor
    @Test("Real row keying round-trips at the corpus's boundaries")
    func realRowKeyingRoundTrips() async throws {
        let (index, _) = try BundledTiersFixture.tiers()

        // First row, last row, and a volume boundary — the places an off-by-one lives.
        var probes = [0, index.documentCount - 1]
        if index.volumes.count > 1 {
            probes.append(index.volumes[1].rowOffset)
            probes.append(index.volumes[1].rowOffset - 1)
        }
        for row in probes {
            let document = try #require(index.document(at: row), "row \(row)")
            #expect(index.row(documentID: document.documentID, volumeID: document.volumeID) == row)
            let located = try #require(index.volumeSlot(containing: row))
            #expect(index.volumes[located.slot].volumeID == document.volumeID)
            #expect(index.volumes[located.slot].rowOffset + located.localRow == row)
        }
    }

    /// `volumeSlot` is the hot path and `document(at:)` the readable one; they must never disagree
    /// about which volume owns a row.
    @MainActor
    @Test("The fast row lookup agrees with the readable one across every volume boundary")
    func fastAndReadableLookupsAgree() async throws {
        let (index, _) = try BundledTiersFixture.tiers()
        for volume in index.volumes {
            let first = volume.rowOffset
            let last = volume.rowOffset + volume.documentCount - 1
            for row in [first, last] {
                let located = try #require(index.volumeSlot(containing: row), "row \(row)")
                let document = try #require(index.document(at: row), "row \(row)")
                #expect(index.volumes[located.slot].volumeID == document.volumeID,
                        "\(volume.volumeID) row \(row)")
            }
        }
    }

    // MARK: - Shard store
    //
    // Xcode's alone, as the launch's wiring below is: the store is the app's (`SemanticShardStore`),
    // which keeps its shards behind SemanticVectorsKit's `SemanticShardSource` for the kit's passes.
    #if !SWIFT_PACKAGE

    /// Builds a store over a scratch directory, using the real bundled pin.
    @MainActor
    static func makeStore() async throws -> (SemanticShardStore, SemanticVectorIndex, URL) {
        await BundledSemanticVectors.prepare()
        let index = try #require(BundledSemanticVectors.index)
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("semantic-shards-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = SemanticShardStore(
            directory: directory, provenance: index.provenance,
            expectedCounts: Dictionary(
                index.volumes.map { ($0.volumeID, $0.documentCount) },
                uniquingKeysWith: { first, _ in first }))
        return (store, index, directory)
    }

    @Test("An absent shard is nil, not a crash, and is remembered as refused")
    func absentShardIsTyped() async throws {
        let (store, index, _) = try await Self.makeStore()
        let volumeID = index.volumes[0].volumeID
        #expect(await store.shard(for: volumeID) == nil)
        #expect(await store.refusal(for: volumeID) == .noArtifact)
        #expect(await store.volumeIDsOnDisk().isEmpty)
    }

    /// The adoption seam validates before it keeps — otherwise a bad file lands in the directory and
    /// a later listing reports the volume as semantic-ready.
    @Test("A file that is not a valid shard is refused and never lands in the store")
    func adoptionRefusesInvalidFiles() async throws {
        let (store, index, directory) = try await Self.makeStore()
        let volumeID = index.volumes[0].volumeID
        let bogus = directory.appendingPathComponent("bogus.bin")
        try Data(repeating: 0, count: 512).write(to: bogus)

        await #expect(throws: SemanticUnavailable.self) {
            try await store.adoptShard(from: bogus, for: volumeID)
        }
        #expect(!FileManager.default.fileExists(
            atPath: store.shardURL(for: volumeID).path))
        #expect(await store.volumeIDsOnDisk().isEmpty)
    }

    /// Teardown must be idempotent: the Settings storage paths run it twice, because `removeVolumes`
    /// calls the pipeline and then `DownloadManager.deleteVolume`, whose callback runs it again.
    @Test("Removing a shard twice is safe and leaves nothing behind")
    func removalIsIdempotent() async throws {
        let (store, index, _) = try await Self.makeStore()
        let volumeID = index.volumes[0].volumeID
        await store.removeShard(for: volumeID)
        await store.removeShard(for: volumeID)
        #expect(await store.volumeIDsOnDisk().isEmpty)
        await store.removeAllShards()
        #expect(await store.volumeIDsOnDisk().isEmpty)
    }

    /// A round trip through the real adoption path, using a shard the packer wrote — present only on
    /// a machine that has run the generator, so the test says what it skipped rather than failing.
    @Test("A packer-written shard adopts, maps, and scores against the bundled tier")
    func realShardAdoptsAndScores() async throws {
        let (store, index, _) = try await Self.makeStore()
        let repoShards = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Planning/semantic-vectors/shards")
        let volume = index.volumes[0]
        let source = repoShards.appendingPathComponent("\(volume.volumeID).vec")
        guard FileManager.default.fileExists(atPath: source.path) else {
            print("[SemanticSubstrateTests] no packer shards on disk (gitignored) — "
                + "run SemanticVectorsGenerator to exercise the adoption path")
            return
        }

        try await store.adoptShard(from: source, for: volume.volumeID)
        #expect(await store.volumeIDsOnDisk() == [volume.volumeID])
        let shard = try #require(await store.shard(for: volume.volumeID))
        #expect(shard.documentCount == volume.documentCount)

        // A document is maximally similar to itself: the clearest end-to-end proof that the row
        // keying, the shard's positional rows, and the cosine reconstruction all agree.
        let anchor = try #require(shard.vector(at: 0))
        let selfScore = try #require(
            shard.cosine(row: 0, query: anchor.codes, queryScale: anchor.scale))
        #expect(selfScore > 0.99, "a document should be ~1.0 similar to itself, got \(selfScore)")
    }

    // MARK: - Wiring

    /// The prepare() call is what makes every semantic surface work; without it each reads
    /// `.unavailable(.pending)` forever and the feature looks wired while being permanently dark.
    /// Source-scanned rather than behavioural, on the `KeynessWiringAuditTests` precedent.
    @Test("App start calls BundledSemanticVectors.prepare() and builds the shard store")
    func launchWiringIsPresent() throws {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/App/FRUSExplorerApp.swift")
        let source = try String(contentsOf: app, encoding: .utf8)
        #expect(source.contains("await BundledSemanticVectors.prepare()"))
        // The store is built and assigned. Matched in two parts since the construction gained a
        // `let store = …` binding: the generation purge has to run against the store *before* any
        // surface can reach it through `appState`, so the one-expression assignment this used to
        // pin is no longer the shape. What matters is unchanged — a store is constructed from the
        // bundled provenance and lands on `appState`.
        #expect(source.contains("SemanticShardStore("))
        #expect(source.contains("appState.semanticShardStore = store"))
        #expect(source.contains("makeSemanticVectorsDirectory"))
        // …and the purge runs at boot, or a generation change leaves unusable shards on disk being
        // counted as present and refused one at a time (the 256 -> 512 case).
        #expect(source.contains("await store.purgeIfGenerationChanged()"),
                "boot no longer discards shards from a previous vector generation")
        // Teardown: a shard must not outlive its volume.
        #expect(source.contains("semanticShardStore?.removeShard(for: volumeId)"))

        let reset = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Settings/ResetService.swift")
        let resetSource = try String(contentsOf: reset, encoding: .utf8)
        #expect(resetSource.contains("semanticShardStore?.removeAllShards()"),
                "reset deletes volume XML directly, so it never fires onVolumeDeleted")
    }

    #endif
}
