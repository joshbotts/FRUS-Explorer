// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - PresidentialHandoversStore

/// Loads and caches the bundled `presidential-handovers.json` (row L168): the days the presidency changed and the
/// documents dated on them, by which a collection's Chronology and the semantic map's scope by president place each one
/// under the president in office when it was written.
///
/// Decoded once, **lazily**, on first access, as ``VolumeAnnotationsStore`` is. `shared` is `nil` only when the resource
/// is missing or malformed (logged in DEBUG), and then both go by a document's days alone. The type it decodes,
/// `PresidentialHandovers`, is FRUSCoreKit's, which never reads a bundle, so the store is the app's.
/// `AdministrationProfilesIndexGenerator` reads the same file, so the Administration Profiles agree with both.
///
/// Version history:
///   1.0 — 2026-12-22: L168 — initial implementation
enum PresidentialHandoversStore {

    /// The bundled list, or `nil` if unavailable. Loaded once.
    static let shared: PresidentialHandovers? = load()

    /// Decodes the bundled list, or returns `nil` on any failure.
    private static func load() -> PresidentialHandovers? {
        guard let url = Bundle.main.url(forResource: "presidential-handovers", withExtension: "json") else {
            #if DEBUG
            print("[PresidentialHandoversStore] presidential-handovers.json not found in bundle.")
            #endif
            return nil
        }
        do {
            return try PresidentialHandovers(contentsOf: url)
        } catch {
            #if DEBUG
            print("[PresidentialHandoversStore] failed to decode presidential-handovers.json — \(error)")
            #endif
            return nil
        }
    }
}
