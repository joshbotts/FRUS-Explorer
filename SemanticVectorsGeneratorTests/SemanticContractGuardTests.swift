// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import CryptoKit
import Foundation
import SemanticVectorsKit
import WordCloudKit
@testable import SemanticVectorsGeneratorCore

// MARK: - SemanticContractGuardTests

/// The two packer-side halves of R-2 (release plan §4.2): `EXPECT_DIGEST`, and the per-volume
/// contract check `head.json` now makes possible.
///
/// **The hazard both guard against:** the harvester rewrites `run-manifest.json` from its current
/// invocation at the end of every run, and until R-2 a per-volume head recorded only `model` and
/// `dim`. A resume that forgot `PREFIX` therefore packed cleanly under a different family digest,
/// and every installed device would refuse its shards and re-fetch 162 MB of vectors that mixed
/// two prompts. Nothing in the pipeline could say so.
///
/// The digest test drives the **real** `run()` against a two-kilobyte store, because a unit test
/// of `verifyExpectedDigest` alone would pass with the call site deleted — which is the mutation
/// that matters. Serialized: `run()` reads `ProcessInfo.environment`, which is process-global.
///
/// Version history:
///   1.0 — R-2 (release plan §4.2, W-1): initial implementation
///   1.1 — B4 (2026-10-15): the fixture store names EmbeddingGemma 2, a model the run will pack
@Suite("SemanticVectors — R-2 contract guards", .serialized)
struct SemanticContractGuardTests {

    // MARK: - verifyExpectedDigest

    @Test("Unset passes; a match passes; a mismatch refuses")
    func digestVerification() throws {
        let digest = String(repeating: "ab", count: 32)
        try SemanticVectorsRunner.verifyExpectedDigest(nil, actual: digest)
        try SemanticVectorsRunner.verifyExpectedDigest(digest, actual: digest)
        // Case- and whitespace-insensitive, since the value is pasted from a log line.
        try SemanticVectorsRunner.verifyExpectedDigest(" " + digest.uppercased() + "\n", actual: digest)
        #expect(throws: SemanticVectorsRunner.RunError.self) {
            try SemanticVectorsRunner.verifyExpectedDigest(String(repeating: "cd", count: 32),
                                                           actual: digest)
        }
    }

    /// An operator who set the variable and mistyped it must not be told the pack was verified —
    /// so a malformed value is an error, never a silent pass.
    @Test("A malformed EXPECT_DIGEST is an error, not a pass")
    func malformedDigestRefused() {
        let digest = String(repeating: "ab", count: 32)
        for bad in ["", "abc", String(repeating: "zz", count: 32), String(repeating: "ab", count: 31)] {
            #expect(throws: SemanticVectorsRunner.RunError.self, "\(bad.count) chars passed") {
                try SemanticVectorsRunner.verifyExpectedDigest(bad, actual: digest)
            }
        }
    }

    // MARK: - The store's per-volume contract

    /// A pre-R-2 head (no contract keys) is trusted; a head whose recorded prefix disagrees with
    /// the manifest is refused with the field named. Driven through `pooledDocuments`, the real
    /// reader, so a check that was never wired in would fail here.
    @Test("A head that records a different prefix is refused; one that records none is trusted")
    func perVolumeContract() throws {
        let store = try Fixture.makeStore()
        defer { store.remove() }
        let manifest = try SemanticRawStore.runManifest(at: store.url)

        // The shipped shape: no contract keys at all.
        _ = try SemanticRawStore.pooledDocuments(for: Fixture.volume, at: store.url, manifest: manifest)

        // Now a head that carries the contract, and carries it WRONG.
        try store.rewriteHead(extra: ["prefix": "", "chunk_chars": 3200, "overlap_chars": 480])
        let thrown = #expect(throws: SemanticRawStore.StoreError.self) {
            _ = try SemanticRawStore.pooledDocuments(for: Fixture.volume, at: store.url,
                                                     manifest: manifest)
        }
        if case .contractMismatch(_, let field, _, _)? = thrown {
            #expect(field == "prefix")
        } else {
            Issue.record("expected contractMismatch, got \(String(describing: thrown))")
        }

        // …and one that carries it RIGHT is accepted.
        try store.rewriteHead(extra: ["prefix": Fixture.prefix, "chunk_chars": 3200, "overlap_chars": 480])
        _ = try SemanticRawStore.pooledDocuments(for: Fixture.volume, at: store.url, manifest: manifest)
    }

    // MARK: - The real run()

    /// **The test this suite exists for.** With `EXPECT_DIGEST` set to the wrong value, `run()`
    /// must throw `unexpectedDigest` and write **nothing** — the previous artifacts survive a
    /// refused pack untouched. With the right value it packs. The right value is computed through
    /// the same `Provenance` the runner builds, so this cannot drift from the runner's own digest.
    @Test("run() refuses a wrong EXPECT_DIGEST before writing, and packs under the right one")
    func runHonoursExpectedDigest() throws {
        let store = try Fixture.makeStore()
        defer { store.remove() }
        let out = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-guard-out-\(UUID().uuidString)")
        let shards = out.appendingPathComponent("shards")
        let manifestPath = store.url.appendingPathComponent("manifest.json").path
        defer { try? FileManager.default.removeItem(at: out) }

        Env.set(["STORE": store.url.path, "MANIFEST": manifestPath, "OUTPUT_DIR": out.path,
                 "SHARDS_DIR": shards.path, "DIMS": "512", "GENERATED_DATE": "2026-09-01",
                 "LAYOUT_DIR": out.appendingPathComponent("no-layout").path])
        defer { Env.clear(["STORE", "MANIFEST", "OUTPUT_DIR", "SHARDS_DIR", "DIMS",
                           "GENERATED_DATE", "LAYOUT_DIR", "EXPECT_DIGEST"]) }

        // Wrong digest: refuse, and leave no trace.
        Env.set(["EXPECT_DIGEST": String(repeating: "cd", count: 32)])
        let thrown = #expect(throws: SemanticVectorsRunner.RunError.self) {
            try SemanticVectorsRunner.run()
        }
        if case .unexpectedDigest? = thrown {} else {
            Issue.record("expected unexpectedDigest, got \(String(describing: thrown))")
        }
        #expect(!FileManager.default.fileExists(atPath: out.path),
                "a refused pack must not have created its output directory")

        // Right digest: the same Provenance the runner assembles, from the fixture's manifest.
        let manifest = try SemanticRawStore.runManifest(at: store.url)
        let expected = SemanticVectorsArtifacts.Provenance(
            model: manifest.model, modelFileSHA256: manifest.modelFileSHA256,
            nativeDims: manifest.dim, shippingDims: 512,
            chunkChars: manifest.chunkChars, overlapChars: manifest.overlapChars,
            prefix: manifest.prefix,
            pooling: "char-length-weighted mean of unit-norm chunk vectors, L2-renormalized",
            quantization: "Matryoshka cut then L2-renormalize; int8 per-vector symmetric "
                + "(scale = max|x|/127, rint half-to-even, clip ±127); binary = sign bit, "
                + "MSB-first, zero packs as 1").digestHex
        Env.set(["EXPECT_DIGEST": expected])
        try SemanticVectorsRunner.run()
        #expect(FileManager.default.fileExists(
            atPath: out.appendingPathComponent("semantic-vectors-index.json").path),
                "the correctly-expected pack must have written its index")
    }
}

// MARK: - MapPassRefusesBeforeTheVectorsTests

/// #1439: **a map pass that will refuse, refuses before the vector artifacts are written.**
///
/// The map pass runs after the vector pass, because it keys its rows through the index that pass
/// builds. Before #1439 it also made its refusals there, so a run in a process with no lemmatiser
/// (#1373) wrote the new `semantic-vectors-*` artifacts and then stopped, leaving them beside the
/// previous `semantic-map*` ones. `run` now makes every one of those refusals first, through
/// `SemanticMapPacker.preflight`, when `LAYOUT_DIR/layout.bin` exists.
///
/// Each test drives the real `run(environment:languageAnalysis:)` over the two-kilobyte store and a
/// six-byte layout, and requires the refusal AND an output directory never created. One fixture per
/// refusal, failing when its own check leaves the pre-write block (measured 2026-10-01, macOS host):
/// `preflight` for six, the heads loop for the missing volume, `loadVolumeEras` for the `dateRange`.
///
/// Not serialized, and it needs no `setenv`: the environment is passed in.
///
/// Version history:
///   1.0 — #1439 (lane HYG): initial implementation
///   1.1 — #1439 review, round 1: a manifest `dateRange` that does not decode refuses before any
///         write, with a no-layout control; the no-lemmatiser refusal's message is pinned
///   1.2 — #2023 (row L61): the fixture's layouts name the store they were laid out over and their
///         `layout.bin`, as `build_layout.py`'s do since, and `run` and `expectNothingWritten` are
///         shared with `LayoutStoreTests`
@Suite("SemanticVectors — the map pass refuses before the vectors are written (#1439)")
struct MapPassRefusesBeforeTheVectorsTests {

    /// A tagger verdict with no lemmatiser — the #1373 state the map pass refuses on.
    private static let noLemmatiser = NaturalLanguageHealth(
        lemmatizes: false, classifiesWords: true, recognizesNames: true)

    /// Runs the packer over `sandbox` and returns what it threw, if anything.
    fileprivate static func run(
        _ sandbox: Fixture.Sandbox, health: NaturalLanguageHealth = .fullyWorking,
        overriding overrides: [String: String] = [:]
    ) -> (any Error)? {
        var environment = sandbox.environment
        for (key, value) in overrides { environment[key] = value }
        do {
            try SemanticVectorsRunner.run(environment: environment, languageAnalysis: { health })
            return nil
        } catch {
            return error
        }
    }

    /// The refusal left no trace: neither output directory was created.
    fileprivate static func expectNothingWritten(_ sandbox: Fixture.Sandbox, _ what: String) {
        #expect(!FileManager.default.fileExists(atPath: sandbox.output.path),
                "\(what): the run created its output directory before the map pass refused")
        #expect(!FileManager.default.fileExists(atPath: sandbox.shards.path),
                "\(what): the run wrote shards before the map pass refused")
    }

    /// **The issue's own case.** No lemmatiser, a layout present: the run refuses with the
    /// labeller's error and writes nothing.
    @Test("No lemmatiser and a layout present: the run refuses and writes nothing")
    func noLemmatiserRefusesBeforeAnyWrite() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout()

        let thrown = Self.run(sandbox, health: Self.noLemmatiser)
        guard case ClusterLabeller.LabelError.languageAnalysisUnavailable? = thrown else {
            Issue.record("expected languageAnalysisUnavailable, got \(String(describing: thrown))")
            return
        }
        Self.expectNothingWritten(sandbox, "no lemmatiser")
        // What the operator reads. Until the review of #1439 it said "refusing to write the map.
        // The vector artifacts do not read the tagger", as though the vectors had been packed.
        let message = String(describing: thrown)
        #expect(message.contains("Nothing was written"),
                "the refusal does not say the run wrote nothing: \(message)")
        #expect(message.contains("LAYOUT_DIR"),
                "the refusal does not say how to pack the vectors alone: \(message)")
    }

    /// The layout's metadata is unreadable.
    @Test("An unreadable layout-meta.json refuses before any write")
    func unreadableMetaRefusesBeforeAnyWrite() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout(documents: nil)

        let thrown = Self.run(sandbox)
        guard case SemanticMapPacker.PackError.unreadableMeta? = thrown else {
            Issue.record("expected unreadableMeta, got \(String(describing: thrown))")
            return
        }
        Self.expectNothingWritten(sandbox, "unreadable meta")
    }

    /// The layout places a different number of documents than the store's heads add up to.
    @Test("A layout built over another corpus refuses before any write, naming both counts")
    func countMismatchRefusesBeforeAnyWrite() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout(documents: 2, clusters: [0, 0])

        let thrown = Self.run(sandbox)
        guard case SemanticMapPacker.PackError.storeCountMismatch(let layout, let store)? = thrown else {
            Issue.record("expected storeCountMismatch, got \(String(describing: thrown))")
            return
        }
        #expect(layout == 2)
        #expect(store == 1)
        Self.expectNothingWritten(sandbox, "count mismatch")
    }

    /// The metadata agrees with the store, and `layout.bin` is not that many rows.
    @Test("A layout.bin of the wrong length refuses before any write")
    func sizeMismatchRefusesBeforeAnyWrite() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout(documents: 1, clusters: [0, 0])

        let thrown = Self.run(sandbox)
        guard case SemanticMapPacker.PackError.layoutSizeMismatch(let expected, let actual)? = thrown else {
            Issue.record("expected layoutSizeMismatch, got \(String(describing: thrown))")
            return
        }
        #expect(expected == 6)
        #expect(actual == 12)
        Self.expectNothingWritten(sandbox, "size mismatch")
    }

    /// Every row is unclustered, so there is nothing to label.
    @Test("A layout with no clusters refuses before any write")
    func noClustersRefusesBeforeAnyWrite() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout(clusters: [SemanticMapArtifacts.unclustered])

        let thrown = Self.run(sandbox)
        guard case SemanticMapPacker.PackError.noClusters? = thrown else {
            Issue.record("expected noClusters, got \(String(describing: thrown))")
            return
        }
        Self.expectNothingWritten(sandbox, "no clusters")
    }

    /// The labeller's payloads: a missing stopword file and a missing lexicon file, one each.
    @Test("A missing stopword or lexicon payload refuses before any write",
          arguments: ["STOPWORDS", "LEXICONS"])
    func missingPayloadRefusesBeforeAnyWrite(variable: String) throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout()

        let missing = sandbox.root.appendingPathComponent("no-such-payload.json").path
        let thrown = Self.run(sandbox, overriding: [variable: missing])
        #expect(thrown != nil, "a run with no \(variable) payload packed anyway")
        Self.expectNothingWritten(sandbox, "missing \(variable)")
    }

    /// The store lacks a volume the manifest lists. With a layout present the heads are read
    /// before anything is written, so this too stops before the first shard.
    @Test("A manifest volume the store lacks refuses before any write when a layout is present")
    func missingVolumeRefusesBeforeAnyWrite() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout()
        try #"[{"volumeId":"frus1861","subseries":"1861"},{"volumeId":"frus1862","subseries":"1862"}]"#
            .write(to: sandbox.store.url.appendingPathComponent("manifest.json"),
                   atomically: true, encoding: .utf8)

        let thrown = Self.run(sandbox)
        guard case SemanticVectorsRunner.RunError.volumeMissingFromStore(let volume)? = thrown else {
            Issue.record("expected volumeMissingFromStore, got \(String(describing: thrown))")
            return
        }
        #expect(volume == "frus1862")
        Self.expectNothingWritten(sandbox, "missing volume")
    }

    /// **A manifest whose coverage dates do not decode** (review of #1439). The map's era
    /// histograms read `dateRange`'s two ends as strings; the volume list the vector pass reads does
    /// not read it at all. So an entry whose ends are numbers passed the first read and threw at the
    /// second, which ran after every vector artifact and shard was on disk — #1439's own symptom,
    /// by a throw `SemanticMapPacker.preflight` does not make. The eras are now read before the
    /// first write.
    ///
    /// The second half is the control: the same manifest with no layout packs the vectors, because
    /// a run with no map never reads the dates. Without it the refusal could be the volume list's.
    @Test("A manifest dateRange that does not decode refuses before any write when a layout is present")
    func undecodableDateRangeRefusesBeforeAnyWrite() throws {
        // An entry with one end alone decodes since row L176: a volume's years need neither (`VolumeYears`).
        let undecodable = #"[{"volumeId":"frus1861","subseries":"1861","dateRange":{"earliest":1861}}]"#

        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout()
        try undecodable.write(to: sandbox.store.url.appendingPathComponent("manifest.json"),
                           atomically: true, encoding: .utf8)
        let thrown = Self.run(sandbox)
        #expect(thrown is DecodingError,
                "expected the manifest's dateRange to fail to decode, got \(String(describing: thrown))")
        Self.expectNothingWritten(sandbox, "undecodable dateRange")

        let noLayout = try Fixture.makeSandbox()
        defer { noLayout.remove() }
        try undecodable.write(to: noLayout.store.url.appendingPathComponent("manifest.json"),
                           atomically: true, encoding: .utf8)
        let packed = Self.run(noLayout)
        #expect(packed == nil, """
            with no layout the same manifest must pack the vectors, which never read the dates: \
            \(String(describing: packed))
            """)
        #expect(FileManager.default.fileExists(
            atPath: noLayout.output.appendingPathComponent("semantic-vectors-index.json").path),
                "the no-layout control wrote no vector index, so the refusal above proves nothing")
    }

    /// **The control, without which every refusal above could be a run that cannot pack at all.**
    /// The same store and the same layout, a working verdict: the vectors and the map are written.
    /// `pack` re-checks this process's own tagger, which lemmatises on the macOS host these
    /// package tests run on (CLAUDE.md, `CloudVectorsGenerator`).
    @Test("With a working tagger and a sound layout the run writes the vectors and the map")
    func soundLayoutPacksTheMap() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout()

        let thrown = Self.run(sandbox)
        #expect(thrown == nil, "the sound run refused: \(String(describing: thrown))")
        for name in ["semantic-vectors-index.json", "semantic-vectors-binary.bin",
                     "semantic-shards-manifest.json", "semantic-map.bin", "semantic-map-index.json"] {
            #expect(FileManager.default.fileExists(
                atPath: sandbox.output.appendingPathComponent(name).path),
                    "the sound run did not write \(name)")
        }
    }

    /// The vector pack never reads the tagger, so a run with no layout must not ask for the
    /// verdict — asking blocks on the tagger's warm-up, and on a host with no lemmatiser it would
    /// refuse a pack that needs none.
    @Test("With no layout the tagger verdict is never asked for, and a failed one does not stop the vectors")
    func noLayoutNeverAsksTheTagger() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }

        var asked = 0
        try SemanticVectorsRunner.run(environment: sandbox.environment, languageAnalysis: {
            asked += 1
            return Self.noLemmatiser
        })
        #expect(asked == 0, "the run asked for the tagger verdict \(asked) time(s) with no layout to label")
        #expect(FileManager.default.fileExists(
            atPath: sandbox.output.appendingPathComponent("semantic-vectors-index.json").path))
        #expect(!FileManager.default.fileExists(
            atPath: sandbox.output.appendingPathComponent("semantic-map.bin").path),
                "a run with no layout wrote a map")
    }
}

// MARK: - LayoutStoreTests

/// #2023: **a layout laid out over another store's vectors is refused, before anything is written.**
///
/// EmbeddingGemma 300m's store and EmbeddingGemma 2's both hold 314,616 documents of 768
/// dimensions, and the map's two layout scripts defaulted to the 300m's store and pool. The
/// preflight checked a layout's document count, its length and that a row is clustered, never
/// which vectors it was laid out over, so a map laid out and labelled over the 300m's vectors would
/// have packed beside EmbeddingGemma 2's with every count agreeing. L28 read it in the code and the
/// scripts (2026-11-26) and did not run the wrong pack. And a gitignored `layout.bin` can outlive
/// the metadata committed beside it: the root checkout held the 300m's beside EmbeddingGemma 2's
/// `layout-meta.json` until that evening.
///
/// Since the fix `layout-meta.json` names the store its pool was made from (`store`, the run
/// manifest `pool_docs.py` read) and the `layout.bin` written with it (`layoutSHA256`), and the
/// preflight compares both. Each refusal is driven through `run(environment:languageAnalysis:)`
/// over the suite's two-kilobyte stores, one under each model with the same width, chunking and
/// prefix, and requires the refusal and no output directory; a copy of the store at another path is
/// the control that packs, and `pack` is driven on its own once, after a sound run.
///
/// Version history:
///   1.0 — #2023 (row L61): initial implementation
@Suite("SemanticVectors — the map pass refuses a layout made from another store's vectors (#2023)")
struct LayoutStoreTests {

    /// The 300m's id as its store's run manifest names it.
    static let model300m = "text-embedding-embeddinggemma-300m-qat"

    /// A store under EmbeddingGemma 300m: another model's weights over the same documents.
    private static func store300m() throws -> Fixture.Store {
        try Fixture.makeStore(model: model300m,
                              modelFileSHA256: SemanticVectorsRunner.embeddingGemma300mSHA256)
    }

    /// The fields a refusal names, each difference's text before its first colon.
    static func fields(_ differences: [String]) -> [String] {
        differences.map { String($0.prefix { $0 != ":" }) }
    }

    /// **The issue's own case**, both ways round: a layout made from one model's store refuses a
    /// pack of the other's, naming the model and its weights.
    @Test("A layout made from the other model's store refuses before any write, naming the model and its weights",
          arguments: [false, true])
    func aLayoutFromAnotherModelsStoreRefuses(packs300m: Bool) throws {
        let eg2 = try Fixture.makeStore()
        let m300 = try Self.store300m()
        defer { eg2.remove(); m300.remove() }
        let sandbox = try Fixture.makeSandbox(store: packs300m ? m300 : eg2)
        defer { try? FileManager.default.removeItem(at: sandbox.root) }
        try sandbox.writeLayout(source: .store(packs300m ? eg2 : m300))

        let thrown = MapPassRefusesBeforeTheVectorsTests.run(sandbox)
        guard case SemanticMapPacker.PackError.layoutFromAnotherStore(let differences)? = thrown else {
            Issue.record("expected layoutFromAnotherStore, got \(String(describing: thrown))")
            return
        }
        #expect(Self.fields(differences) == ["model", "model_file_sha256"], "\(differences)")
        MapPassRefusesBeforeTheVectorsTests.expectNothingWritten(sandbox, "another model's layout")
        let message = String(describing: try #require(thrown))
        for words in ["Nothing was written", "pool_docs.py", "LAYOUT_DIR"] {
            #expect(message.contains(words), "the refusal does not say \"\(words)\": \(message)")
        }
    }

    /// The model is not the only field: a store of the same weights under another document prompt
    /// holds other vectors, and its layout refuses too, naming the prompt alone.
    @Test("A layout made from a store of the same model under another prefix refuses, naming the prefix")
    func aLayoutUnderAnotherPrefixRefuses() throws {
        let other = try Fixture.makeStore(prefix: "task: search result | query: ")
        defer { other.remove() }
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout(source: .store(other))

        let thrown = MapPassRefusesBeforeTheVectorsTests.run(sandbox)
        guard case SemanticMapPacker.PackError.layoutFromAnotherStore(let differences)? = thrown else {
            Issue.record("expected layoutFromAnotherStore, got \(String(describing: thrown))")
            return
        }
        #expect(Self.fields(differences) == ["prefix"], "\(differences)")
        MapPassRefusesBeforeTheVectorsTests.expectNothingWritten(sandbox, "another prefix's layout")
    }

    /// **The control for the two above:** a store is its vectors, not its folder. A layout made
    /// from a copy of the store at another path packs, map and all.
    @Test("A layout made from a copy of the store at another path packs")
    func aLayoutFromACopyOfTheStorePacks() throws {
        let copy = try Fixture.makeStore()
        defer { copy.remove() }
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout(source: .store(copy))

        let thrown = MapPassRefusesBeforeTheVectorsTests.run(sandbox)
        #expect(thrown == nil, "a copy of the store's layout refused: \(String(describing: thrown))")
        #expect(FileManager.default.fileExists(
            atPath: sandbox.output.appendingPathComponent("semantic-map.bin").path))
    }

    /// **What a layout written before the fix gets** (the session's to settle, L61's brief): it is
    /// refused. It cannot say which store's vectors it was laid out over, the committed
    /// `layout-meta.json` of 2026-10-15 among them until L181 wrote both entries in, and the scripts
    /// that make a new one reproduced the shipped layout byte for byte (L28). Taking it would leave the
    /// gitignored-`layout.bin` road open, since a metadata file that names no layout cannot refuse one.
    @Test("A layout whose metadata names no store, as every layout before #2023, refuses before any write")
    func aLayoutWrittenBeforeTheFixRefuses() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout(source: .unrecorded)

        let thrown = MapPassRefusesBeforeTheVectorsTests.run(sandbox)
        guard case SemanticMapPacker.PackError.unattributedLayout(let missing)? = thrown else {
            Issue.record("expected unattributedLayout, got \(String(describing: thrown))")
            return
        }
        #expect(missing == ["store", "layoutSHA256"])
        MapPassRefusesBeforeTheVectorsTests.expectNothingWritten(sandbox, "a layout written before #2023")
    }

    /// **The issue's second road:** metadata of this store's layout, beside a `layout.bin` of the
    /// same length that is not the one written with it.
    @Test("A layout.bin that is not the file its metadata describes refuses before any write")
    func aLayoutBinOfAnotherRunRefuses() throws {
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout()
        let bin = sandbox.layout.appendingPathComponent("layout.bin")
        var bytes = try Data(contentsOf: bin)
        bytes[0] ^= 0x01
        try bytes.write(to: bin)

        let thrown = MapPassRefusesBeforeTheVectorsTests.run(sandbox)
        guard case SemanticMapPacker.PackError.layoutFileMismatch(let recorded, let actual)? = thrown else {
            Issue.record("expected layoutFileMismatch, got \(String(describing: thrown))")
            return
        }
        #expect(recorded != actual)
        #expect(actual == SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined())
        MapPassRefusesBeforeTheVectorsTests.expectNothingWritten(sandbox, "another run's layout.bin")
    }

    /// `pack` makes the same check itself, against the provenance of the vector artifact it keys its
    /// rows through, as it repeats the preflight's other refusals: driven directly, after a sound run
    /// has written that artifact, it refuses the other model's layout.
    @Test("pack refuses the other model's layout against the vector artifact's own provenance")
    func packRefusesAnotherModelsLayoutItself() throws {
        let m300 = try Self.store300m()
        defer { m300.remove() }
        let sandbox = try Fixture.makeSandbox()
        defer { sandbox.remove() }
        try sandbox.writeLayout()
        let sound = MapPassRefusesBeforeTheVectorsTests.run(sandbox)
        try #require(sound == nil, "the sound run refused: \(String(describing: sound))")

        try sandbox.writeLayout(source: .store(m300))
        let indexData = try Data(contentsOf: sandbox.output.appendingPathComponent("semantic-vectors-index.json"))
        let index = try JSONDecoder().decode(SemanticVectorsArtifacts.Index.self, from: indexData)
        let environment = sandbox.environment
        do {
            _ = try SemanticMapPacker.pack(
                layoutDir: sandbox.layout, index: SemanticVectorIndex(file: index),
                storeURL: sandbox.store.url, eraForVolume: { _ in "0" },
                lexiconsPath: try #require(environment["LEXICONS"]),
                stopwordsPath: try #require(environment["STOPWORDS"]),
                generated: "2026-10-01")
            Issue.record("pack packed a layout made from the 300m's store over EmbeddingGemma 2's vectors")
        } catch SemanticMapPacker.PackError.layoutFromAnotherStore(let differences) {
            #expect(Self.fields(differences) == ["model", "model_file_sha256"], "\(differences)")
        }
    }
}

// MARK: - RunWriteOrderTests

/// The order #1439 depends on, pinned where it is written.
///
/// `MapPassRefusesBeforeTheVectorsTests` drives the run, so it sees a refusal that comes late. What
/// it cannot see is the public `run()` handing the driven function something other than this
/// process's own tagger verdict — a constant, say — because the tests supply that argument
/// themselves. Both are read from `SemanticVectorsRunner.swift`, comments removed, each inside the
/// balanced braces of the function it belongs to.
///
/// Version history:
///   1.0 — #1439 (lane HYG): initial implementation
///   1.1 — #1439 review, round 1: after the vectors are written the map block may throw only from
///         the pack and its two writes, and the manifest's coverage dates are read before any write
@Suite("SemanticVectors — run order (#1439)")
struct RunWriteOrderTests {

    /// `SemanticVectorsRunner.swift` with every `//` comment removed, so a comment naming a call
    /// is not the call.
    private static func runnerSource() throws -> String {
        let path = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("SemanticVectorsGeneratorCore/SemanticVectorsRunner.swift")
        return try String(contentsOf: path, encoding: .utf8)
            .components(separatedBy: "\n")
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
            .joined(separator: "\n")
    }

    /// The body of the function whose declaration begins with `declaration`, braces balanced.
    private static func body(of declaration: String, in source: String) throws -> Substring {
        let start = try #require(source.range(of: declaration),
                                 "\(declaration) is no longer declared as expected")
        let open = try #require(source[start.upperBound...].firstIndex(of: "{"))
        var depth = 0
        var close = open
        for index in source[open...].indices {
            if source[index] == "{" { depth += 1 }
            if source[index] == "}" { depth -= 1 }
            if depth == 0 { close = index; break }
        }
        try #require(close > open, "\(declaration)'s body never closes")
        return source[open..<close]
    }

    @Test("run() hands the driven run this process's environment and its own tagger verdict")
    func publicRunPassesTheProcessVerdict() throws {
        let body = try Self.body(of: "public static func run() throws", in: Self.runnerSource())
        #expect(body.contains("ProcessInfo.processInfo.environment"))
        #expect(body.contains("languageAnalysis: { NaturalLanguageReadiness.health }"),
                "run() no longer hands the map preflight this process's tagger verdict")
    }

    @Test("The map preflight comes before every write in the run")
    func preflightPrecedesEveryWrite() throws {
        let body = try Self.body(of: "static func run(\n        environment env:", in: Self.runnerSource())
        let preflight = try #require(body.range(of: "try SemanticMapPacker.preflight("),
                                     "the run no longer makes the map pass's refusals first")
        // Every way this function touches the disk. The counts are the function's own, so a new
        // write must be added here, and a scan that stops matching fails instead of passing.
        let writes: [(call: String, count: Int)] = [
            ("createDirectory(", 2), (".write(", 6), ("removeItem(", 1),
        ]
        for (call, count) in writes {
            var sites = 0
            var searched = body[...]
            while let site = searched.range(of: call) {
                sites += 1
                #expect(preflight.upperBound <= site.lowerBound,
                        "the run reaches \(call) before the map pass has made its refusals")
                searched = searched[site.upperBound...]
            }
            #expect(sites == count, "the run has \(sites) \(call) call(s), and this test knows \(count)")
        }
    }

    /// **Nothing in the map block can throw after the vectors are written but the pack and its
    /// two writes** (review of #1439). ``preflightPrecedesEveryWrite()`` proves the writes follow
    /// the preflight; it said nothing about a `try` that follows the writes, and there was one:
    /// `try loadVolumeEras(manifestPath)` opened the block, decoding the manifest's `dateRange`,
    /// which the pre-write read of the volume list never touches. So this requires that the eras
    /// are read once, before the first write, and that the block which runs after the vectors —
    /// the last `if packsMap {` in the run — holds exactly three `try`s, the ones named here.
    /// `MapPassRefusesBeforeTheVectorsTests.undecodableDateRangeRefusesBeforeAnyWrite` drives it.
    @Test("After the vectors are written the map block throws only from pack and its two writes")
    func mapBlockThrowsOnlyFromThePackAndItsWrites() throws {
        let body = try Self.body(of: "static func run(\n        environment env:", in: Self.runnerSource())
        let eras = try #require(body.range(of: "try loadVolumeEras("),
                                "the run no longer reads the manifest's coverage dates")
        let firstWrite = try #require(body.range(of: "createDirectory("))
        #expect(eras.upperBound <= firstWrite.lowerBound,
                "the run decodes the manifest's dateRange after it has started writing")
        #expect(body.components(separatedBy: "loadVolumeEras(").count - 1 == 1,
                "the run reads the manifest's coverage dates more than once")

        let gate = try #require(body.range(of: "if packsMap {", options: .backwards))
        #expect(firstWrite.upperBound <= gate.lowerBound,
                "the last `if packsMap {` is not the block that follows the writes — re-derive this test")
        // `body(of:in:)` opens at the first brace AFTER what it is given, so it is given no brace.
        let block = try Self.body(of: "if packsMap", in: String(body[gate.lowerBound...]))
        let attempt = try NSRegularExpression(pattern: #"(?<![A-Za-z0-9_])try[?!]?\s+([A-Za-z0-9_.]+)"#)
        let text = String(block)
        let attempts = attempt.matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap { Range($0.range(at: 1), in: text).map { String(text[$0]) } }
        #expect(attempts == ["SemanticMapPacker.pack", "packed.binary.write", "encoder.encode"], """
            After the vectors are written the map block makes these throwing calls: \(attempts). \
            Each one beyond the pack and its two writes is a refusal that leaves new vectors beside \
            the previous map (#1439): make it before the first write, beside the preflight.
            """)
    }
}

// MARK: - Fixture

/// A two-kilobyte raw store: one volume, one document, one chunk at the shipping width.
private enum Fixture {
    static let volume = "frus1861"
    static let model = "embeddinggemma-2-Q8_0"
    static let prefix = "title: none | text: "
    static let dim = 512

    struct Store {
        let url: URL
        func remove() { try? FileManager.default.removeItem(at: url) }

        /// The store's run manifest, as `pool_docs.py` reads it.
        func runManifest() throws -> [String: Any] {
            let data = try Data(contentsOf: url.appendingPathComponent("run-manifest.json"))
            guard let manifest = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return manifest
        }

        /// Rewrites the volume's head with extra keys — the harvester's post-R-2 shape.
        func rewriteHead(extra: [String: Any]) throws {
            var head: [String: Any] = ["volume": Fixture.volume, "model": Fixture.model,
                                       "dim": Fixture.dim, "docs": 1, "chunks": 1,
                                       "chars": 100, "secs": 0.1]
            for (key, value) in extra { head[key] = value }
            let data = try JSONSerialization.data(withJSONObject: head)
            try data.write(to: url.appendingPathComponent("vectors/\(Fixture.volume).head.json"))
        }
    }

    /// A store, plus the directories a run writes to and reads its layout from. Neither output
    /// directory is created here: a refused run must leave them absent.
    struct Sandbox {
        let root: URL
        let store: Store
        var output: URL { root.appendingPathComponent("out") }
        var shards: URL { root.appendingPathComponent("shards") }
        var layout: URL { root.appendingPathComponent("layout") }

        func remove() {
            store.remove()
            try? FileManager.default.removeItem(at: root)
        }

        /// The environment a run over this sandbox reads. The labeller's payloads are the
        /// repository's own, by absolute path, so the run does not depend on the working directory.
        var environment: [String: String] {
            let resources = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/Resources")
            return [
                "STORE": store.url.path,
                "MANIFEST": store.url.appendingPathComponent("manifest.json").path,
                "OUTPUT_DIR": output.path,
                "SHARDS_DIR": shards.path,
                "LAYOUT_DIR": layout.path,
                "LEXICONS": resources.appendingPathComponent("word-cloud-lexicons.json").path,
                "STOPWORDS": resources.appendingPathComponent("word-cloud-stopwords.json").path,
                "DIMS": "512",
                "GENERATED_DATE": "2026-10-01",
            ]
        }

        /// Which store a layout's metadata names (#2023).
        enum LayoutSource {
            /// The sandbox's own: a layout `build_layout.py` laid out over a pool of this store.
            case thisStore
            /// Another store's.
            case store(Store)
            /// None, as in every layout written before #2023: no `store`, no `layoutSHA256`.
            case unrecorded
        }

        /// Writes a layout: `layout.bin` with one six-byte row per entry of `clusters`, and a
        /// `layout-meta.json` saying it places `documents` documents (`nil` writes no metadata)
        /// and, unless `source` is `.unrecorded`, naming the store it was laid out over and the
        /// `layout.bin` written with it, as `build_layout.py` does since #2023. The defaults are a
        /// sound layout for the one-document store.
        func writeLayout(documents: Int? = 1, clusters: [UInt16] = [0],
                         source: LayoutSource = .thisStore) throws {
            try FileManager.default.createDirectory(at: layout, withIntermediateDirectories: true)
            var bin = Data(capacity: clusters.count * 6)
            for (row, cluster) in clusters.enumerated() {
                for value in [UInt16(truncatingIfNeeded: row * 10), UInt16(truncatingIfNeeded: row * 20),
                              cluster] {
                    var little = value.littleEndian
                    withUnsafeBytes(of: &little) { bin.append(contentsOf: $0) }
                }
            }
            try bin.write(to: layout.appendingPathComponent("layout.bin"))
            guard let documents else { return }
            var meta: [String: Any] = [
                "documents": documents, "projectedFromDims": 256, "seed": 18_610_810,
                "umap": ["nNeighbors": 15, "minDist": 0.1, "metric": "cosine"],
                "hdbscan": ["minClusterSize": 250, "clusters": 1, "unclustered": 0],
                "grid": ["extent": 30_000.0],
            ]
            switch source {
            case .thisStore: try meta.merge(Self.attribution(store, layout: bin)) { $1 }
            case .store(let other): try meta.merge(Self.attribution(other, layout: bin)) { $1 }
            case .unrecorded: break
            }
            try JSONSerialization.data(withJSONObject: meta)
                .write(to: layout.appendingPathComponent("layout-meta.json"))
        }

        /// The two fields `build_layout.py` writes since #2023: `store`, the run manifest of the
        /// store the pool was made from with its path, and `layoutSHA256`.
        static func attribution(_ store: Store, layout: Data) throws -> [String: Any] {
            var record = try store.runManifest()
            record["path"] = store.url.path
            let digest = SHA256.hash(data: layout).map { String(format: "%02x", $0) }.joined()
            return ["store": record, "layoutSHA256": digest]
        }
    }

    static func makeSandbox(store: Store? = nil) throws -> Sandbox {
        Sandbox(root: FileManager.default.temporaryDirectory
                    .appendingPathComponent("frus-guard-run-\(UUID().uuidString)"),
                store: try store ?? makeStore())
    }

    /// A one-volume store under EmbeddingGemma 2 unless told otherwise. Both models it is asked
    /// for are measured ones, which the run packs; the store's vectors are the same either way.
    static func makeStore(model: String = Fixture.model,
                          modelFileSHA256: String = SemanticVectorsRunner.embeddingGemma2SHA256,
                          prefix: String = Fixture.prefix) throws -> Store {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-guard-store-\(UUID().uuidString)")
        let vectors = root.appendingPathComponent("vectors")
        try FileManager.default.createDirectory(at: vectors, withIntermediateDirectories: true)
        let store = Store(url: root)

        let runManifest: [String: Any] = [
            // A measured model's digest, since B4: the run packs only a model whose funnel the
            // corpus gates measured (`SemanticVectorsRunner.funnelMeasurements`), and refuses any
            // other at every width before it reads the store.
            "model": model, "model_file_sha256": modelFileSHA256,
            "dim": dim, "chunk_chars": 3200, "overlap_chars": 480, "prefix": prefix,
            "generated": "2026-09-01T00:00:00", "script_sha256": String(repeating: "cd", count: 32),
        ]
        try JSONSerialization.data(withJSONObject: runManifest)
            .write(to: root.appendingPathComponent("run-manifest.json"))
        try store.rewriteHead(extra: ["model": model])   // the shipped, pre-R-2 shape

        // One non-degenerate chunk vector, little-endian Float32.
        var bin = Data(capacity: dim * 4)
        for i in 0..<dim {
            var v = Float32(0.01 * Float(i % 7 + 1))
            withUnsafeBytes(of: &v) { bin.append(contentsOf: $0) }
        }
        try bin.write(to: vectors.appendingPathComponent("\(volume).bin"))
        try #"{"d":"d1","o":0,"c0":0,"c1":100}"#.write(
            to: vectors.appendingPathComponent("\(volume).meta.jsonl"), atomically: true, encoding: .utf8)
        try #"[{"volumeId":"frus1861","subseries":"1861"}]"#.write(
            to: root.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        return store
    }
}

/// Process-environment helpers for driving `run()`, which reads `ProcessInfo.environment`.
private enum Env {
    static func set(_ values: [String: String]) {
        for (key, value) in values { setenv(key, value, 1) }
    }
    static func clear(_ keys: [String]) {
        for key in keys { unsetenv(key) }
    }
}
