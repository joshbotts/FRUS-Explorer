// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - NewVolumeWatch

/// When the app looks again for what the Office of the Historian has published, after the look it takes as it opens (row L205):
/// each time the app comes to the front, and as a day begins while it stays there.
///
/// A Mac app can stay open for weeks, and an iPhone or an iPad can keep one in memory for days, so the look at the launch alone would
/// miss a volume's day. What a look does is ``AppState/lookForNewVolumes()``'s: it lists a volume whose day has come, which asks
/// nothing of the network, and reads the Office's list again when that was last asked for a day ago or more.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
@MainActor
final class NewVolumeWatch {

    /// Where the app's moves and the days are heard: the default center, or a test's own.
    private let center: NotificationCenter

    /// What a look does.
    private let look: @MainActor () -> Void

    /// What hears them.
    private var observers: [any NSObjectProtocol] = []

    /// Begins to watch.
    ///
    /// - Parameters:
    ///   - center: Where the app's moves and the days are posted.
    ///   - look: What a look does.
    init(center: NotificationCenter = .default, look: @escaping @MainActor () -> Void) {
        self.center = center
        self.look = look
        // Both arrive on the main queue: the day's change can be posted from any thread.
        observers = [LanguageAnalysisLifecycle.becameActive, .NSCalendarDayChanged].map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.look() }
            }
        }
    }

    /// Stops watching.
    func stop() {
        observers.forEach(center.removeObserver)
        observers = []
    }
}

extension AppState {

    /// Lists a volume whose day has come since the app last looked, and reads the Office's list again, at most once a day, while
    /// the device is online (`ManifestStore.asksAgain`).
    ///
    /// An app that opened offline has asked for the list not at all, so it asks as soon as it's online.
    func lookForNewVolumes() {
        manifestStore.listNewVolumesDue()
        guard isOnline, manifestStore.asksAgain else { return }
        Task { await manifestStore.refresh() }
    }
}
