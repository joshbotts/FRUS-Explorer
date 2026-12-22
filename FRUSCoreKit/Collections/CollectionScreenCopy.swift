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

// MARK: - CollectionScreenCopy

/// The Collections screens' sentences that a count or a state builds: the list's project banner and row count, the
/// preview's bars, and the Add Documents sheet's button, toast and citation tally (row Copy-6m).
///
/// The sentences of the app's `CollectionListView`, `CollectionPreviewView` and `CollectionAddDocumentsSheet`, which
/// read them here. Their titles and buttons without a count stay in the views.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged from the three views
///   1.1 — 2026-12-21 (row L169, the owner's answer 728): the banner's period goes inside the closing quotation mark after
///         the project's name, and none is added to a name that ends in a mark of its own
public enum CollectionScreenCopy {

    // MARK: The list

    /// The list's banner while it shows every project's collections.
    ///
    /// - Parameter projectName: The active project's name as the app shows it.
    /// - Returns: The sentence.
    public static func filterBannerShowingAll(projectName: String) -> String {
        SemanticMapPlateScope.insideQuotes(String(
            localized: "collections.filterBanner.showingAll",
            defaultValue: "Showing collections from every project, including ones outside “\(projectName)”."))
    }

    /// The list's banner while it shows the active project's collections alone.
    ///
    /// - Parameters:
    ///   - projectName: The active project's name as the app shows it.
    ///   - hidden: The collections of other projects the list hides.
    /// - Returns: The sentence.
    public static func filterBannerFiltered(projectName: String, hidden: Int,
                                            locale: Locale = .autoupdatingCurrent) -> String {
        guard hidden > 0 else {
            return SemanticMapPlateScope.insideQuotes(String(
                localized: "collections.filterBanner.filtered.noHidden",
                defaultValue: "Showing collections for “\(projectName)”."))
        }
        return SemanticMapPlateScope.insideQuotes(CountCopy.phrase(
            hidden,
            one: String(localized: "collections.filterBanner.filtered.withHidden.one %1$@ %2$@",
                        defaultValue: "Showing collections for “%2$@”. %1$@ other collection is hidden."),
            many: String(localized: "collections.filterBanner.filtered.withHidden.many %1$@ %2$@",
                         defaultValue: "Showing collections for “%2$@”. %1$@ other collections are hidden."),
            then: [projectName], locale: locale))
    }

    /// A list row's count: documents, not entries, since headings and prose blocks are not documents (#1358).
    ///
    /// - Parameter count: The collection's documents.
    /// - Returns: The count.
    public static func listRowCount(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.documents(count, locale: locale)
    }

    // MARK: The preview

    /// The preview's bar over documents whose volumes are not on the device.
    ///
    /// - Parameter count: The volumes not downloaded.
    /// - Returns: The line.
    public static func previewMissingVolumes(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "collection.preview.missingVolumes.one %@",
                                     defaultValue: "%@ volume not downloaded"),
                         many: String(localized: "collection.preview.missingVolumes.many %@",
                                      defaultValue: "%@ volumes not downloaded"),
                         locale: locale)
    }

    /// Under that bar, the volumes the catalogue cannot download.
    ///
    /// - Parameter unavailable: The volumes not available for download.
    /// - Returns: The line.
    public static func previewVolumesUnavailable(_ unavailable: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(unavailable,
                         one: String(localized: "collection.preview.volumesUnavailable.one %@",
                                     defaultValue: "%@ volume isn’t available for download"),
                         many: String(localized: "collection.preview.volumesUnavailable.many %@",
                                      defaultValue: "%@ volumes aren’t available for download"),
                         locale: locale)
    }

    /// The preview's bar over a collection past the document cap. The total is the true document count: for a smart
    /// collection, the full search-result count, though only the capped prefix was resolved.
    ///
    /// - Parameters:
    ///   - cap: The documents the preview resolves.
    ///   - total: The collection's documents.
    /// - Returns: The line.
    public static func previewCapNotice(_ cap: Int, of total: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "collection.preview.capNotice %1$@ %2$@",
                              defaultValue: "Showing the first %1$@ of %2$@ documents"),
               cap.formatted(.number.locale(locale)), total.formatted(.number.locale(locale)))
    }

    // MARK: Add Documents

    /// The confirmation toast after documents are added, shared by both editors (Composer redesign 5).
    ///
    /// - Parameter count: The documents added.
    /// - Returns: The message.
    public static func addedToast(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "collection.addDocs.addedToast.one %@",
                                     defaultValue: "Added %@ document"),
                         many: String(localized: "collection.addDocs.addedToast.many %@",
                                      defaultValue: "Added %@ documents"),
                         locale: locale)
    }

    /// The Add Documents sheet's button.
    ///
    /// - Parameter count: The documents chosen.
    /// - Returns: The button's title.
    public static func addButton(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        guard count > 0 else {
            return String(localized: "collection.addDocs.add.none", defaultValue: "Add Documents")
        }
        return CountCopy.phrase(count,
                                one: String(localized: "collection.addDocs.add.one %@",
                                            defaultValue: "Add %@ Document"),
                                many: String(localized: "collection.addDocs.add.many %@",
                                             defaultValue: "Add %@ Documents"),
                                locale: locale)
    }

    /// The pasted citations' tally: how many matched a document, "9 of 12 matched" (row 1.1's copy pass, answer 422).
    ///
    /// - Parameters:
    ///   - resolved: The citations that matched a document.
    ///   - total: The citations pasted.
    /// - Returns: The line.
    public static func citationsResolved(_ resolved: Int, of total: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "collection.addDocs.citations.resolvedHeader %1$@ %2$@",
                              defaultValue: "%1$@ of %2$@ matched"),
               resolved.formatted(.number.locale(locale)), total.formatted(.number.locale(locale)))
    }

    /// Beside the tally, the citations that matched more than one document.
    ///
    /// - Parameter ambiguous: The citations to review.
    /// - Returns: The clause.
    public static func citationsToReview(_ ambiguous: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "collection.addDocs.citations.needReview %@",
                              defaultValue: "· %@ to review"),
               ambiguous.formatted(.number.locale(locale)))
    }
}
