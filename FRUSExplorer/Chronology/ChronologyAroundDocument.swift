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

/// The days the Research rail opens Chronology on for a document (row L147, #2276): the document's
/// own days, and a week either side of them.
///
/// **The days are the index's, which Chronology itself reads** (`date_iso`, and `date_iso_max` for a
/// span), so the document the rail stands on is always in the list it opens. A document the index
/// holds no date for, because it is undated or its volume is not indexed yet, has no range, and the
/// rail says so rather than opening Chronology on days it would have to guess.
///
/// **A document dated to a span keeps its whole span** (decision 1049). Measured on R12's full
/// index (version 78, 553 volumes), 15,247 of the 319,459 dated documents outside front matter are
/// dated to a span rather than a day, and a week either side of the first day alone would leave the
/// rest of each one's dates out of the list. Most long spans are not a document's own date: of the
/// 8,275 documents spanning a year or more, 7,141 are editorial notes, which the corpus dates by
/// their volume's years, and 8,230 carry the index's `range` certainty. A span and a week either side
/// reaches Chronology's cap (`ChronologyGrouping.loadLimit`) for 9,164 documents, almost all of those;
/// there Chronology's list shows the first documents and says so, as for any range a reader picks.
/// A single day and a week either side never reaches it: at most 2,123 documents, measured over the
/// 40,903 days the index dates a document to.
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2276): initial implementation
enum ChronologyAroundDocument {

    /// The days added before a document's first day and after its last: a week.
    static let marginDays: Int32 = 7

    /// Chronology's range for a document's days.
    ///
    /// - Parameters:
    ///   - firstISO: The document's first day, `yyyy-MM-dd` (or a longer stamp, read to its tenth
    ///     character).
    ///   - lastISO: Its last day, or `nil` when it is dated to one day. A last day that is not a day is
    ///     read as the first.
    /// - Returns: From a week before the earlier day to a week after the later one, or `nil` when the
    ///   first day is not a day.
    static func parameters(firstISO: String, lastISO: String?) -> ChronologyParameters? {
        guard let first = SeriesSelection.dayNumber(fromISO: firstISO) else { return nil }
        let last = lastISO.flatMap(SeriesSelection.dayNumber(fromISO:)) ?? first
        let days = SeriesSelection.isoDays((min(first, last) - marginDays)...(max(first, last) + marginDays))
        return ChronologyParameters(startDay: days.start, endDay: days.end)
    }

    /// Chronology's range for a document, read from the device's index.
    ///
    /// One read of the index's dates (`dateMetadataByDocumentKey`), by the document's key since row L172:
    /// 0.2 ms over a full index on a Mac, where it read every row and took about 20 ms with the index's
    /// pages in memory, and 270 ms without. It runs on the index's own actor, off the main thread, once for
    /// each document the rail shows.
    ///
    /// - Parameters:
    ///   - volumeID: The document's volume.
    ///   - documentID: The document's id within it.
    ///   - pipeline: The device's index.
    /// - Returns: The range, or `nil` when the index holds no date for the document, or cannot be read.
    static func parameters(volumeID: String, documentID: String,
                           in pipeline: IndexingPipeline) async -> ChronologyParameters? {
        let dates: [String: DocumentDateMetadata]
        do {
            dates = try await pipeline.dateMetadataByDocumentKey([(volumeId: volumeID, documentId: documentID)])
        } catch {
            #if DEBUG
            print("[ChronologyAroundDocument] The index's dates could not be read for \(volumeID)/\(documentID): \(error)")
            #endif
            return nil
        }
        guard let date = dates["\(volumeID)/\(documentID)"] else { return nil }
        return parameters(firstISO: date.dateISO, lastISO: date.dateISOMax)
    }
}
