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

// MARK: - ResultSetScope (the app's overload)

/// The app's half of FRUSCoreKit's `ResultSetScope`: the overload that reads a list's narrowing with the app's bundled
/// data files and the reader's locale (row Copy-6m).
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): initial implementation, when `ResultSetScope` moved into FRUSCoreKit
extension ResultSetScope {

    /// What narrowed a list beyond its words (``narrowing(ofRowsSignedBy:resources:locale:)``), read with the app's
    /// bundled data files and the reader's locale.
    ///
    /// - Parameter signature: The rows' filter signature, or `nil` when no rows have arrived.
    /// - Returns: The phrases, or none when nothing narrowed the list or the signature does not decode.
    static func narrowing(ofRowsSignedBy signature: String?) -> [String] {
        narrowing(ofRowsSignedBy: signature, resources: .bundled, locale: .autoupdatingCurrent)
    }
}
