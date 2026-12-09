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

// MARK: - CollectionPickerCopy

/// The picker's words that a rule chooses, apart from the view so that a test can read them off
/// the main actor (#1576 lane 2).
///
/// Version history:
///   1.0 — #1576 lane 2: initial implementation
///   1.1 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit word for word; a failure's three messages are read here
///         from values (``addFailureSmartCollection``, ``addFailureOverLimit(count:limit:locale:)``,
///         ``addFailureSave(_:)``), and the app's `addFailure(_:locale:)`, which takes its refusal, stays in the app
public enum CollectionPickerCopy {

    /// The picker's title for one document.
    public static var title: String {
        String(localized: "collection.picker.nav.title", defaultValue: "Add to Collection")
    }

    /// The picker's title in documents mode: "Add to Collection" for one document, which is what
    /// the document's own picker says, and "Add 37 Documents to Collection" for several.
    ///
    /// - Parameters:
    ///   - count: The documents the command carries.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The title.
    public static func documentsTitle(count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        // The singular form is the plain title, which has no place for a count: one document
        // reads here as it does in the document's own picker.
        CountCopy.phrase(
            count,
            one: title,
            many: String(localized: "collection.picker.title.documents.many",
                         defaultValue: "Add %@ Documents to Collection"),
            locale: locale)
    }

    /// What VoiceOver is told after a tap (L19, A11Y-3): "Added to “Cold War Readers”", or "Already in
    /// “Cold War Readers”" when the collection held the document already.
    ///
    /// - Parameters:
    ///   - outcome: What the tap did.
    ///   - collectionName: The collection's name as its row shows it.
    public static func announcement(_ outcome: CollectionPickerOutcome, collectionName: String) -> String {
        switch outcome {
        case .added:
            String(localized: "collection.picker.announce.added", defaultValue: "Added to “\(collectionName)”")
        case .alreadyIn:
            String(localized: "collection.picker.announce.alreadyIn", defaultValue: "Already in “\(collectionName)”")
        }
    }

    /// The words beside the mark of a collection that held the document already (L19, A11Y-3).
    public static var alreadyInMark: String {
        String(localized: "collection.picker.alreadyIn.mark", defaultValue: "Already here")
    }

    /// That mark's VoiceOver name (L19, A11Y-3).
    public static var alreadyInMarkLabel: String {
        String(localized: "collection.picker.alreadyIn.a11y", defaultValue: "Already in this collection")
    }

    /// The title of the alert a failed documents-mode add shows.
    public static var addFailedTitle: String {
        String(localized: "collection.picker.addFailed.title", defaultValue: "Not Added")
    }

    /// What a failed documents-mode add says of a smart collection, whose documents come from its saved search.
    public static var addFailureSmartCollection: String {
        String(localized: "collection.picker.addFailed.smart",
               defaultValue: "This is a smart collection. Its documents come from its saved search, so nothing can be added to it by hand.")
    }

    /// What a failed documents-mode add says when more documents were chosen than a collection takes at a time.
    ///
    /// - Parameters:
    ///   - count: The documents chosen.
    ///   - limit: The most a collection takes at a time.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The alert's message.
    public static func addFailureOverLimit(count: Int, limit: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(
            localized: "collection.picker.addFailed.overLimit %@ %@",
            defaultValue: "A collection takes up to %2$@ at a time, and %1$@ were chosen."),
            CountCopy.documents(count, locale: locale),
            CountCopy.documents(limit, locale: locale))
    }

    /// What a failed documents-mode add says when the collection could not be saved.
    ///
    /// - Parameter errorDescription: The error's own description, which the message ends with.
    /// - Returns: The alert's message.
    public static func addFailureSave(_ errorDescription: String) -> String {
        String(format: String(
            localized: "collection.picker.addFailed.save %@",
            defaultValue: "The app couldn’t save the collection, so nothing was added. %@"),
            errorDescription)
    }
}
