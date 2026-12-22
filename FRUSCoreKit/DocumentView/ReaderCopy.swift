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
///   1.1 — L173 (the owner's answer 747): `volumeNotListedDetail`, for a volume the app can't download
///   1.2 — L173: `crossReferenceNotListedMessage(volume:)`, for a cross-reference into one
public enum ReaderCopy {

    /// A volume as the reader's sentences name it: its short citation, "FRUS, 1961–1963, vol. XIV", or its identifier
    /// where the catalogue doesn't list it (row *1.1's copy pass*, answer 413).
    ///
    /// - Parameters:
    ///   - volumeId: The volume's identifier.
    ///   - entry: The catalogue's entry for the volume, or `nil` where it has none.
    /// - Returns: The name.
    public static func volumeName(_ volumeId: String, entry: VolumeManifestEntry?) -> String {
        entry.map { CitationPlainText.plain(FRUSShortCitation($0).volume(in: .historyAtState)) } ?? volumeId
    }

    /// What the reader says in place of a document whose volume is not on the device (F-19).
    ///
    /// - Parameter volume: The volume's name (``volumeName(_:entry:)``).
    /// - Returns: The sentence.
    public static func volumeMissingDetail(volume: String) -> String {
        String(localized: "document.volumeMissing.detail",
               defaultValue: "This document is in \(volume), which isn’t on this device. Download the volume in Browse to read it.")
    }

    /// What the reader says in place of a document whose volume is not on the device and is not in the catalogue, so
    /// that the app has no address to download it from: most often a volume the reader added from their own file and
    /// has since removed (L173, the owner's answer 747). No button goes with it.
    ///
    /// The app's `VolumeRemovedCopy` says the same of the volume's own page, in words of its own.
    public static let volumeNotListedDetail = String(
        localized: "document.volumeMissing.notListed",
        defaultValue: "The app can’t download this document’s volume, because its catalog doesn’t list it. If you added the volume from your own file, add that file again in Settings → Volumes & Storage.")

    /// The message of the alert a cross-reference into a volume that is not downloaded shows.
    ///
    /// - Parameter volume: The volume's name (``volumeName(_:entry:)``).
    /// - Returns: The message.
    public static func crossReferenceDownloadMessage(volume: String) -> String {
        String(format: String(localized: "document.crossref.download.message %@",
                              defaultValue: "The linked document is in %@, which isn’t downloaded yet. Download the volume to open the document, or view how the two documents connect."),
               volume)
    }

    /// The message of the same alert where the catalogue doesn't list the volume, so that the app has no address to
    /// download it from (L173). The alert offers no download with it, on iPhone, iPad or the Mac.
    ///
    /// - Parameter volume: The volume's name (``volumeName(_:entry:)``), which is its identifier here.
    /// - Returns: The message.
    public static func crossReferenceNotListedMessage(volume: String) -> String {
        String(localized: "document.crossref.notListed.message",
               defaultValue: "The app can’t download the linked document’s volume, \(volume), because its catalog doesn’t list it. If you added the volume from your own file, add that file again in Settings → Volumes & Storage.")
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
