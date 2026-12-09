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

// MARK: - ChecklistCopy

/// The checklist strip's words, apart from the view so that a test can read them off the main
/// actor (#1576 lane 1).
///
/// Version history:
///   1.0 — #1576 lane 1: initial implementation
public enum ChecklistCopy {

    /// "12 reviewed hidden": how many results Checklist Mode is hiding.
    ///
    /// The count is grouped (#1683): through `%lld` it read "1852 reviewed hidden" beside the
    /// selection's "1,852 results marked reviewed".
    ///
    /// - Parameters:
    ///   - count: Results hidden as reviewed.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func hidden(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.checklist.hiddenBanner.v2 %@",
                              defaultValue: "%@ reviewed hidden"),
               count.formatted(.number.locale(locale)))
    }

    /// The strip's line while the mode is on and hides nothing in this list. It says nothing of
    /// what has been reviewed: after a re-run that loaded none of a marked page, marks stand and
    /// nothing here is hidden.
    public static var nothingHidden: String {
        String(localized: "search.checklist.nothingHidden", defaultValue: "Nothing hidden")
    }

    /// The button that hides every result on the page.
    public static var markPage: String {
        String(localized: "search.checklist.markPage", defaultValue: "Mark Page Reviewed")
    }

    /// What Mark Page Reviewed does, for a pointer's tooltip and VoiceOver's hint.
    public static var markPageHelp: String {
        String(localized: "search.checklist.markPage.help",
               defaultValue: "Hide every result on this page as reviewed")
    }

    /// The button that takes the last Mark Page Reviewed back.
    public static var undo: String {
        String(localized: "search.checklist.undo", defaultValue: "Undo")
    }

    /// What Undo does, for a pointer's tooltip and VoiceOver's hint.
    public static var undoHelp: String {
        String(localized: "search.checklist.undo.help",
               defaultValue: "Bring back the results the last Mark Page Reviewed hid")
    }

    /// What VoiceOver is told after Mark Page Reviewed: "25 results marked reviewed".
    ///
    /// - Parameters:
    ///   - count: Rows the mark took out of the list.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The announcement.
    public static func markedAnnouncement(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "search.checklist.marked.one",
                        defaultValue: "%@ result marked reviewed"),
            many: String(localized: "search.checklist.marked.many",
                         defaultValue: "%@ results marked reviewed"),
            locale: locale)
    }

    /// What VoiceOver is told after Undo: "25 results are back in the list".
    ///
    /// - Parameters:
    ///   - count: Rows the undo brought back to the list, which a re-run since the mark can make
    ///     fewer than the mark hid.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The announcement.
    public static func undoneAnnouncement(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "search.checklist.undone.one",
                        defaultValue: "%@ result is back in the list"),
            many: String(localized: "search.checklist.undone.many",
                         defaultValue: "%@ results are back in the list"),
            locale: locale)
    }
}
