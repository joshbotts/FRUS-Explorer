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

// MARK: - ReaderCopy

/// The reader's sentences that a state or a count builds: a document whose volume is not on the device, a
/// cross-reference into a volume that is not downloaded, and a person's mentions (row Copy-6m).
///
/// The sentences of the app's `DocumentView`, which reads them here. Its titles and buttons stay in the view.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged from `DocumentView`
public enum ReaderCopy {

    /// What the reader says in place of a document whose volume is not on the device (F-19).
    ///
    /// - Parameter volumeId: The volume's identifier.
    /// - Returns: The sentence.
    public static func volumeMissingDetail(volumeId: String) -> String {
        String(localized: "document.volumeMissing.detail",
               defaultValue: "This document is in \(volumeId), which isn’t on this device. Download the volume in Browse to read it.")
    }

    /// The message of the alert a cross-reference into a volume that is not downloaded shows.
    ///
    /// - Parameter volumeTitle: The volume's title, or its identifier where the manifest has no entry for it.
    /// - Returns: The message.
    public static func crossReferenceDownloadMessage(volumeTitle: String) -> String {
        String(format: String(localized: "document.crossref.download.message %@",
                              defaultValue: "The linked document is in “%@”, which isn’t downloaded yet. Download it to open the document, or view how it connects to this one."),
               volumeTitle)
    }

    /// A person's line in the person sheet: how many indexed documents mention them.
    ///
    /// - Parameter mentionCount: The indexed documents that mention the person.
    /// - Returns: The line.
    public static func personMentionCount(_ mentionCount: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(mentionCount,
                         one: String(localized: "document.persons.mentionCount.one",
                                     defaultValue: "Mentioned in %@ indexed document"),
                         many: String(localized: "document.persons.mentionCount.many",
                                      defaultValue: "Mentioned in %@ indexed documents"),
                         locale: locale)
    }
}
