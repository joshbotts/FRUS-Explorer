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
public enum CollectionScreenCopy {

    // MARK: The list

    /// The list's banner while it shows every project's collections.
    ///
    /// - Parameter projectName: The active project's name as the app shows it.
    /// - Returns: The sentence.
    public static func filterBannerShowingAll(projectName: String) -> String {
        String(localized: "collections.filterBanner.showingAll",
               defaultValue: "Showing collections from every project, including ones outside “\(projectName)”.")
    }

    /// The list's banner while it shows the active project's collections alone.
    ///
    /// - Parameters:
    ///   - projectName: The active project's name as the app shows it.
    ///   - hidden: The collections of other projects the list hides.
    /// - Returns: The sentence.
    public static func filterBannerFiltered(projectName: String, hidden: Int) -> String {
        hidden > 0
            ? String(localized: "collections.filterBanner.filtered.withHidden",
                     defaultValue: "Showing collections for “\(projectName)” — \(hidden) other collection\(hidden == 1 ? "" : "s") hidden.")
            : String(localized: "collections.filterBanner.filtered.noHidden",
                     defaultValue: "Showing collections for “\(projectName)”.")
    }

    /// A list row's count: documents, not entries, since headings and prose blocks are not documents (#1358).
    ///
    /// - Parameter count: The collection's documents.
    /// - Returns: The count.
    public static func listRowCount(_ count: Int) -> String {
        String(localized: "collections.row.count",
               defaultValue: "\(count) document\(count == 1 ? "" : "s")")
    }

    // MARK: The preview

    /// The preview's bar over documents whose volumes are not on the device.
    ///
    /// - Parameter count: The volumes not downloaded.
    /// - Returns: The line.
    public static func previewMissingVolumes(_ count: Int) -> String {
        String(localized: "collection.preview.missingVolumes",
               defaultValue: "\(count) volume\(count == 1 ? "" : "s") not downloaded")
    }

    /// Under that bar, the volumes the catalogue cannot download.
    ///
    /// - Parameter unavailable: The volumes not available for download.
    /// - Returns: The line.
    public static func previewVolumesUnavailable(_ unavailable: Int) -> String {
        String(localized: "collection.preview.volumesUnavailable",
               defaultValue: "\(unavailable) volume\(unavailable == 1 ? " is" : "s are") not available for download")
    }

    /// The preview's bar over a collection past the document cap. The total is the true document count: for a smart
    /// collection, the full search-result count, though only the capped prefix was resolved.
    ///
    /// - Parameters:
    ///   - cap: The documents the preview resolves.
    ///   - total: The collection's documents.
    /// - Returns: The line.
    public static func previewCapNotice(_ cap: Int, of total: Int) -> String {
        String(localized: "collection.preview.capNotice",
               defaultValue: "Showing first \(cap) of \(total) documents")
    }

    // MARK: Add Documents

    /// The confirmation toast after documents are added, shared by both editors (Composer redesign 5).
    ///
    /// - Parameter count: The documents added.
    /// - Returns: The message.
    public static func addedToast(_ count: Int) -> String {
        if count == 1 {
            return String(localized: "collection.addDocs.addedToast.one",
                          defaultValue: "Added 1 document")
        }
        return String(format: String(localized: "collection.addDocs.addedToast %lld",
                              defaultValue: "Added %lld documents"), Int64(count))
    }

    /// The Add Documents sheet's button.
    ///
    /// - Parameter count: The documents chosen.
    /// - Returns: The button's title.
    public static func addButton(_ count: Int) -> String {
        String(
            format: String(localized: "collection.addDocs.add %lld",
                           defaultValue: "Add %lld Document(s)"),
            Int64(count))
    }

    /// The pasted citations' tally: how many resolved to a document.
    ///
    /// - Parameters:
    ///   - resolved: The citations that resolved.
    ///   - total: The citations pasted.
    /// - Returns: The line.
    public static func citationsResolved(_ resolved: Int, of total: Int) -> String {
        String(format: String(localized: "collection.addDocs.citations.resolvedHeader %1$lld %2$lld",
                              defaultValue: "%1$lld of %2$lld resolved"),
               Int64(resolved), Int64(total))
    }

    /// Beside the tally, the citations that matched more than one document.
    ///
    /// - Parameter ambiguous: The citations to review.
    /// - Returns: The clause.
    public static func citationsToReview(_ ambiguous: Int) -> String {
        String(format: String(localized: "collection.addDocs.citations.needReview %lld",
                              defaultValue: "· %lld to review"),
               Int64(ambiguous))
    }
}
