// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - KeptByWindow

/// What a window keeps for its return, as the string that `@SceneStorage` takes (row L196; the owner's answers 946 and 1036):
/// what Chronology lists, Related Documents' scope and weights, and Archival Neighbors' scope.
///
/// The system saves it with the window. So it comes back when the window does, after iPadOS has closed the app, or on a Mac
/// that keeps an app's windows when it quits, and a window that the reader closed takes it along. The value the window was
/// opened with stays as it was, since `openWindow(value:)` finds a window by it, and one document has one window (#357): what was
/// kept wins over it. Until this row such a window came back as it had first opened.
///
/// **It is there the first time the window's content is built,** so a view's own state can start from it. Measured on macOS
/// 27.3 with a program of three windows, for the one window of a `Window` scene and for one opened on a value.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
struct KeptByWindow<Value: Codable & Equatable>: RawRepresentable, Equatable {

    /// What is kept.
    let value: Value

    /// Keeps `value`.
    init(_ value: Value) { self.value = value }

    /// What a string kept, or `nil` where it isn't a value of this kind, as one that an earlier version kept may not be.
    init?(rawValue: String) {
        guard let value = try? JSONDecoder().decode(Value.self, from: Data(rawValue.utf8)) else { return nil }
        self.value = value
    }

    /// The value as a string. A value that JSON can't hold gives an empty one, which reads as nothing kept.
    var rawValue: String {
        (try? JSONEncoder().encode(value)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }
}

// MARK: - What each window keeps

/// What a Chronology window lists: the days last shown, their order, and whether the chart is shown. Days that were picked
/// without pressing Show aren't among it.
struct ChronologyAsLeft: Codable, Equatable {
    /// The first day shown, as `yyyy-MM-dd`.
    var startDay: String
    /// The last day shown, as `yyyy-MM-dd`.
    var endDay: String
    /// Whether the oldest come first.
    var isAscending: Bool
    /// Whether the chart is shown.
    var showsChart: Bool
}

/// How a Related Documents window ranks its list.
struct RelatedDocumentsAsLeft: Codable, Equatable {
    /// The weight of each way of being related.
    var weights: AxisWeights
    /// The volumes that are looked in.
    var scope: NeighborScope
}
