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

// MARK: - UserTagPickerCopy

/// The words and the one count of the tag picker's adding mode, apart from the view so that a
/// test can read them off the main actor (#1576 lane 5).
///
/// Version history:
///   1.0 — #1576 lane 5: initial implementation
///   1.1 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit word for word; a failure's two messages are read here
///         from values (``addFailureOverLimit(count:limit:locale:)``, ``addFailureSave``), and the app's
///         `addFailure(_:locale:)` and `carriedCounts(of:in:)`, which take its types, stay in the app
public enum UserTagPickerCopy {

    /// The adding mode's title: "Tag 37 Documents", and "Tag 1 Document" for one.
    ///
    /// - Parameters:
    ///   - count: The documents the command carries.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func addingTitle(count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "tags.picker.adding.title.one %@", defaultValue: "Tag %@ Document"),
            many: String(localized: "tags.picker.adding.title.many %@", defaultValue: "Tag %@ Documents"),
            locale: locale)
    }

    /// The line under the adding mode's tags: who adds what to which documents (row 1.1's copy pass, answer 421).
    public static var addingFooter: String {
        String(localized: "tags.picker.adding.footer",
               defaultValue: "The tags you choose are added to every document, and each keeps the tags it already has.")
    }

    /// Beside a tag in the adding mode: how many of the documents carry it already. Nothing when
    /// none does, so that the common case is a plain list.
    ///
    /// - Parameters:
    ///   - carried: Documents of the command that carry the tag.
    ///   - total: Documents the command carries.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The words, or `nil` when no document carries the tag.
    public static func carried(_ carried: Int, of total: Int, locale: Locale = .autoupdatingCurrent) -> String? {
        guard carried > 0, total > 0 else { return nil }
        if total == 1 {
            return String(localized: "tags.picker.adding.carried.single", defaultValue: "Already has it")
        }
        if carried >= total {
            return String(format: String(localized: "tags.picker.adding.carried.all %@",
                                         defaultValue: "All %@ have it"),
                          total.formatted(.number.locale(locale)))
        }
        return CountCopy.phrase(
            carried,
            one: String(localized: "tags.picker.adding.carried.one %@ %@", defaultValue: "%1$@ of %2$@ has it"),
            many: String(localized: "tags.picker.adding.carried.many %@ %@", defaultValue: "%1$@ of %2$@ have it"),
            then: [total.formatted(.number.locale(locale))], locale: locale)
    }

    /// The title of the alert a failed adding-mode Done shows.
    public static var addFailedTitle: String {
        String(localized: "tags.picker.addFailed.title", defaultValue: "Not Tagged")
    }

    /// What a failed adding-mode Done says when more documents were chosen than one command tags.
    ///
    /// - Parameters:
    ///   - count: The documents chosen.
    ///   - limit: The most one command tags.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The alert's message.
    public static func addFailureOverLimit(count: Int, limit: Int, locale: Locale = .autoupdatingCurrent) -> String {
        // The reader's choice first, then the limit (row *1.1's copy pass*, answer 411).
        String(format: String(
            localized: "tags.picker.addFailed.overLimit %@ %@",
            defaultValue: "You chose %1$@, but you can tag only %2$@ at a time."),
            CountCopy.documents(count, locale: locale),
            limit.formatted(.number.locale(locale)))
    }

    /// What a failed adding-mode Done says when the store could not be read or saved. The system's own description of
    /// the error is left out, since it names nothing the reader can act on (row *1.1's copy pass*, answer 410).
    public static var addFailureSave: String {
        String(localized: "tags.picker.addFailed.save.v2",
               defaultValue: "The app couldn’t read or save the tags, so no document was tagged. Try again in a moment.")
    }
}
