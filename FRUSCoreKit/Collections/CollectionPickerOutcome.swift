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

// MARK: - CollectionPickerOutcome (L19, A11Y-3)

/// What one tap in the Add to Collection picker did (L19, #1919, A11Y-3).
///
/// Version history:
///   1.0 — L19 (#1919, A11Y-3): initial implementation
///   1.1 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged, for `CollectionPickerCopy.announcement`
public enum CollectionPickerOutcome: Equatable, Sendable {
    /// The document, the excerpt, or at least one of the documents went into the collection.
    case added
    /// The collection held the document, or every one of the documents, already; nothing was added.
    case alreadyIn

    /// Documents mode's outcome: already in when the add inserted nothing.
    ///
    /// - Parameter insertedCount: The entries the add inserted.
    public init(insertedCount: Int) {
        self = insertedCount == 0 ? .alreadyIn : .added
    }

    /// How long, in seconds, the sheet stays after the tap: 0.6, and 0.8 for a collection that already
    /// held the document, the pause the picker has always given a duplicate.
    public var pause: Double { self == .alreadyIn ? 0.8 : 0.6 }
}
