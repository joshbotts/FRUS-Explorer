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

/// Loader for the bundled series maps (#2119, row L76): each document's days, the series' links and
/// the cross-reference graph's layout, which the chronology and the graph beside the semantic map
/// draw.
///
/// Follows `BundledSemanticMap`, its pin: `@MainActor` enum, idempotent `async prepare()`, the work
/// off the main actor, and loaded **only when a series view asks for it**. The files are in the
/// map's row order, so they load after the map and are held to it: beside another map every row
/// would be another document's, and the set is refused and reported as the map reports itself
/// (``unavailableReason``). The load and its refusals are SemanticVectorsKit's, by URL
/// (`SeriesBundledMaps`); this keeps the bundle's lookup and the statics.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-04 (row L97, #2157): a second caller waits for a load in flight, since a president's scope on the
///          map reads the days too
///   1.2 — 2026-12-22 (row L166, #2320): the test reset, which nothing called, is gone
///   1.3 — 2026-12-25 (row L179): `isPending`, which a slice and a request that names dates ask before they wait; and a
///          slice and the map's range of dates read the days too
@MainActor
public enum BundledSeriesMaps {

    /// The loaded set.
    private static var loaded: SeriesBundledMaps?
    /// Set before the first load so a failed load is not retried on every appearance.
    private static var loadStarted = false
    /// Why the load failed, when it did.
    private static var failure: SemanticUnavailable?
    /// The load running now, which a second caller waits for.
    private static var inFlight: Task<Void, Never>?

    /// Whether the series maps are ready to draw.
    public static var isAvailable: Bool { loaded != nil }

    /// Why the series maps are not available, when they are not.
    public static var unavailableReason: SemanticUnavailable? {
        isAvailable ? nil : (failure ?? .pending)
    }

    /// Whether the set is neither loaded nor refused, so that a caller who needs the days waits for ``prepare()`` rather than
    /// taking their absence for a refusal.
    public static var isPending: Bool { unavailableReason == .pending }

    /// The loaded set: the index, the days, the links and the layout.
    public static var maps: SeriesBundledMaps? { loaded }

    /// Loads the set once.
    ///
    /// Requires `BundledSemanticMap` to have loaded first, because its index is the identity the
    /// files must name and its rows are the rows they are in.
    ///
    /// **A second caller waits for a load in flight** (row L97). The series views ask, and since L97
    /// a president's scope on the map asks for the days; a caller that returned at once while the
    /// other's load ran would read neither the set nor a refusal, only `.pending`, and the series
    /// views would say so and never draw.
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
        await BundledSemanticMap.prepare()
        guard let mapIndex = BundledSemanticMap.index else {
            // The map's own reason stands for the series maps': without the map no row has a document.
            failure = BundledSemanticMap.unavailableReason
            return
        }
        loadStarted = true

        let result = await Task.detached(priority: .utility) {
            () -> Result<SeriesBundledMaps, SemanticUnavailable> in
            let bundle = Bundle.main
            guard let indexURL = bundle.url(forResource: SeriesMapArtifacts.Resource.index, withExtension: "json"),
                  let datesURL = bundle.url(forResource: SeriesMapArtifacts.Resource.dates, withExtension: "bin"),
                  let linksURL = bundle.url(forResource: SeriesMapArtifacts.Resource.links, withExtension: "bin"),
                  let layoutURL = bundle.url(forResource: SeriesMapArtifacts.Resource.layout, withExtension: "bin")
            else {
                #if DEBUG
                print("[BundledSeriesMaps] series maps' files not in bundle")
                #endif
                return .failure(.noArtifact)
            }
            // `throws(_)` on the `do`: without FullTypedThrows a plain `do` would catch `any Error`.
            do throws(SemanticUnavailable) {
                return .success(try SeriesBundledMaps(
                    indexAt: indexURL, datesAt: datesURL, linksAt: linksURL, layoutAt: layoutURL,
                    mapIndex: mapIndex))
            } catch {
                #if DEBUG
                print("[BundledSeriesMaps] refused: \(error)")
                #endif
                return .failure(error)
            }
        }.value

        switch result {
        case .success(let maps):
            loaded = maps
            failure = nil
        case .failure(let reason):
            failure = reason
        }
    }
}
