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

/// Loader for the bundled Tier-0 map: where every document sits, and what the regions are called.
///
/// Follows `BundledSemanticVectors` — `@MainActor` enum, idempotent `async prepare()`, work off the
/// main actor, never first-touched on a render path — and loads **only when a map surface asks for
/// it**. The map is 1.89 MB of placements plus a 24 KB index that nothing on the launch path needs,
/// so unlike the vector tiers this is not prepared at start-up.
///
/// It refuses a map whose provenance digest disagrees with the loaded vectors. That is not
/// pedantry: coordinates are computed *from* vectors, so a map from one generation drawn against
/// another places documents where different vectors put them, and every region would be subtly wrong
/// in a way no reader could detect.
///
/// Version history:
///   1.0 — V-4: initial implementation
///   1.1 — 2026-11-24: FRUS Explorer Light's S28a — the load and its refusals are SemanticVectorsKit's,
///          by URL (`SemanticBundledMap`); this keeps the bundle's lookup, the vectors' gate and the
///          statics
///   1.2 — 2026-12-18 (row L147, #2272): a second caller of ``prepare()`` waits for the load in flight; a test may
///          load the map again keeping what was loaded (`reloadForTesting()`), and count the loads finished
///   1.3 — 2026-12-22 (row L166, #2320): `reloadForTesting()` waits for a load in flight, so that two suites may use it
///          at once, and the reset that emptied the loader is gone
@MainActor
public enum BundledSemanticMap {

    /// The decoded cluster roster and layout provenance.
    private static var loadedIndex: SemanticMapArtifacts.MapIndex?
    /// The mapped placements.
    private static var loadedVectors: SemanticMapVectors?
    /// Set before the first load so a failed load is not retried on every appearance.
    private static var loadStarted = false
    /// Why the load failed, when it did.
    private static var failure: SemanticUnavailable?
    /// The load running now, which a second caller waits for.
    private static var inFlight: Task<Void, Never>?

    /// Whether the map is ready to draw.
    public static var isAvailable: Bool { loadedIndex != nil && loadedVectors != nil }

    /// Why the map is not available, when it is not.
    public static var unavailableReason: SemanticUnavailable? {
        isAvailable ? nil : (failure ?? .pending)
    }

    /// The cluster roster and layout metadata.
    public static var index: SemanticMapArtifacts.MapIndex? { loadedIndex }

    /// The mapped placements.
    public static var vectors: SemanticMapVectors? { loadedVectors }

    /// Loads the map once.
    ///
    /// Requires `BundledSemanticVectors` to have loaded first, because the vectors carry the
    /// provenance the map is checked against and the row keying every placement is indexed by.
    ///
    /// **A second caller waits for a load in flight** (row L147, #2272), as `BundledSemanticVectors`' (L125) and
    /// `BundledSeriesMaps`' (L97) do. It returned at once until then, to a loader that still held nothing. A map's
    /// window loads the map and the series maps at once when it opens on Timeline or Cross-References, as a document's
    /// *On the Map* menu opens it, and the series maps need the map's index: whichever load asked second went without,
    /// and its view said it was loading and never drew.
    public static func prepare() async {
        if let inFlight {
            await inFlight.value
            return
        }
        guard !loadStarted else { return }
        let task = Task { await load() }
        inFlight = task
        await task.value
        inFlight = nil
    }

    /// The load itself, which ``prepare()`` runs one at a time.
    private static func load() async {
        #if DEBUG
        defer { loadsFinishedForTesting += 1 }
        #endif
        await BundledSemanticVectors.prepare()
        guard let vectorIndex = BundledSemanticVectors.index else {
            failure = BundledSemanticVectors.availability == .available ? .noArtifact : .pending
            return
        }
        loadStarted = true

        let loaded = await Task.detached(priority: .utility) {
            () -> Result<SemanticBundledMap, SemanticUnavailable> in
            guard let indexURL = Bundle.main.url(
                    forResource: "semantic-map-index", withExtension: "json"),
                  let binaryURL = Bundle.main.url(
                    forResource: "semantic-map", withExtension: "bin")
            else {
                #if DEBUG
                print("[BundledSemanticMap] map artifacts not in bundle")
                #endif
                return .failure(.noArtifact)
            }
            // The load and its refusals are SemanticVectorsKit's, by URL (`SemanticBundledMap`), so a
            // host outside the app refuses a map as this does. `throws(_)` on the `do`: without
            // FullTypedThrows a plain `do` would catch `any Error`.
            do throws(SemanticUnavailable) {
                return .success(try SemanticBundledMap(
                    indexAt: indexURL, binaryAt: binaryURL, vectorIndex: vectorIndex))
            } catch {
                #if DEBUG
                print("[BundledSemanticMap] refused: \(error)")
                #endif
                return .failure(error)
            }
        }.value

        switch loaded {
        case .success(let map):
            loadedIndex = map.index
            loadedVectors = map.vectors
            failure = nil
        case .failure(let reason):
            failure = reason
        }
    }

    #if DEBUG
    /// How many loads have finished, so a test can tell a caller that waited for a load from one that returned before
    /// it (row L147).
    public private(set) static var loadsFinishedForTesting = 0

    /// Lets the next ``prepare()`` load the map again, keeping what was loaded (row L147). It empties nothing under the
    /// suites that read the map meanwhile, since Swift Testing runs suites side by side, and the map's model reads the
    /// loaded map at each step.
    ///
    /// It returns when no load is in flight (row L166, #2320). Two suites use it, and one that let go of the load the
    /// other had begun would leave the next caller of ``prepare()`` nothing to wait for.
    public static func reloadForTesting() async {
        while let running = inFlight {
            await running.value
            // Whoever began that load clears `inFlight` when it goes on, so let it.
            await Task.yield()
        }
        loadStarted = false
    }
    #endif
}
