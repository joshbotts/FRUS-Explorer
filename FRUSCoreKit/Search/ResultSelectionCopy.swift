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

// MARK: - ResultSelectionCopy

/// The words of selection: the bar, its two menus, the commands and their outcomes, apart from
/// the views so that a test can read them off the main actor (#1576 lane 3).
///
/// Version history:
///   1.0 — #1576 lane 3: initial implementation
///   1.1 — #1683: `overLimit` is said beside the two commands it dims, and says only what to do
///   1.2 — 2026-12-21 (row L169, the owner's answer 728): a period after a collection's or a tag's name goes inside its
///         closing quotation mark, and none is added to a name that ends in a mark of its own
public enum ResultSelectionCopy {

    /// The More menu's item that enters selection.
    public static var selectResults: String {
        String(localized: "search.selection.enter", defaultValue: "Select Results")
    }

    /// A row menu's item that enters selection with that row picked.
    public static var selectRow: String {
        String(localized: "search.selection.enter.row", defaultValue: "Select")
    }

    /// The Mac toolbar's toggle that enters and leaves selection, beside Checklist.
    public static var selectToggle: String {
        String(localized: "search.selection.toggle", defaultValue: "Select")
    }

    /// The toggle's help while selection is off.
    public static var selectToggleOnHelp: String {
        String(localized: "search.selection.toggle.on.help",
               defaultValue: "Select results to add several to a collection or mark them reviewed at once")
    }

    /// The toggle's help while selection is on.
    public static var selectToggleOffHelp: String {
        String(localized: "search.selection.toggle.off.help",
               defaultValue: "Leave selection and clear the checkboxes")
    }

    /// "Add 12 Selected to Collection…": a checked row's menu item on the Mac, when more than one
    /// row is checked. One form: it is offered for two or more.
    ///
    /// - Parameters:
    ///   - count: Results checked.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func addSelectedToCollection(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        let form = String(localized: "search.selection.row.addSelected %@",
                          defaultValue: "Add %@ Selected to Collection…")
        return CountCopy.phrase(count, one: form, many: form, locale: locale)
    }

    /// "Add Tags to 12 Selected…": a checked row's menu item on the Mac, when more than one row
    /// is checked (#1576 lane 5). One form: it is offered for two or more.
    ///
    /// - Parameters:
    ///   - count: Results checked.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func addTagsToSelected(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        let form = String(localized: "search.selection.row.tagSelected %@",
                          defaultValue: "Add Tags to %@ Selected…")
        return CountCopy.phrase(count, one: form, many: form, locale: locale)
    }

    /// The selection bar's button that leaves selection.
    public static var done: String {
        String(localized: "search.selection.done", defaultValue: "Done")
    }

    /// "37 selected": the bar's count.
    ///
    /// - Parameters:
    ///   - count: Results picked.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func selected(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        // One form: "selected" does not change with the number.
        let form = String(localized: "search.selection.count %@", defaultValue: "%@ selected")
        return CountCopy.phrase(count, one: form, many: form, locale: locale)
    }

    /// The Select menu's label.
    public static var selectMenu: String {
        String(localized: "search.selection.menu", defaultValue: "Select")
    }

    /// The Select menu's item that picks the page on screen.
    public static var thisPage: String {
        String(localized: "search.selection.menu.page", defaultValue: "This Page")
    }

    /// "All 975 Shown": the Select menu's item that picks every result the list shows.
    ///
    /// - Parameters:
    ///   - count: Results shown: the loaded results less those Checklist Mode hides.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func allShown(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        let form = String(localized: "search.selection.menu.allShown %@", defaultValue: "All %@ Shown")
        return CountCopy.phrase(count, one: form, many: form, locale: locale)
    }

    /// The Select menu's item that un-picks everything.
    public static var none: String {
        String(localized: "search.selection.menu.none", defaultValue: "None")
    }

    /// The name of the menu that holds the commands on a selection. The menu is drawn as a
    /// glyph, so this is what VoiceOver and the Large Content Viewer say. Its first item, the one
    /// that opens the collection picker, is a result row's own (`BulkResultCopy.addToCollection`).
    public static var actions: String {
        String(localized: "search.selection.actions", defaultValue: "Actions")
    }

    /// The command that hides the picked results as reviewed, in Checklist Mode.
    public static var markReviewed: String {
        String(localized: "search.selection.markReviewed", defaultValue: "Mark Reviewed")
    }

    /// The outcome line's button.
    public static var undo: String {
        String(localized: "search.selection.undo", defaultValue: "Undo")
    }

    /// A row's VoiceOver hint while the list is in selection. It says what activating the row
    /// does and names no gesture: the row is compiled for the Mac too, where it is not a tap.
    public static var rowHint: String {
        String(localized: "search.selection.row.hint", defaultValue: "Selects or deselects this result")
    }

    /// The row menu's item that opens the document while the row's tap is picking.
    public static var open: String {
        String(localized: "search.selection.row.open", defaultValue: "Open")
    }

    /// Why Add to Collection and Add Tags are dimmed: more results are picked than one of them
    /// takes. Shown beside each of the two, under its name (decision 69, #1683): in the Actions menu on
    /// iPhone and iPad and a checked row's menu on the Mac, and under the Mac strip's two buttons. It
    /// was a line above the results, away from the commands it explained, and said what they were for;
    /// re-keyed when it lost those words. Re-keyed in #1576 lane 5 too, when it came to speak for two
    /// commands.
    ///
    /// - Parameters:
    ///   - limit: The most documents one command takes (`CollectionDocumentDiscovery.bulkDocumentLimit`).
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func overLimit(_ limit: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.selection.overLimit.v3 %@",
                              defaultValue: "Select %@ or fewer"),
               CountCopy.documents(limit, locale: locale))
    }

    /// What an Add Tags did: "Added “Chile” to 31 documents. 6 already had it." With more than
    /// one tag the tags are counted and not named: "Added 3 tags to 31 documents."
    ///
    /// - Parameters:
    ///   - documents: Documents that gained at least one tag.
    ///   - alreadyTagged: Documents that carried every tag asked for already.
    ///   - tagNames: The names of the tags given.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    public static func tagged(_ documents: Int, alreadyTagged: Int, tagNames: [String],
                       locale: Locale = .autoupdatingCurrent) -> String {
        let single = tagNames.count == 1 ? tagNames[0] : nil
        guard documents > 0 else {
            if let single {
                return SemanticMapPlateScope.insideQuotes(CountCopy.phrase(
                    alreadyTagged,
                    one: String(localized: "search.selection.outcome.noneTagged.one %@ %@",
                                defaultValue: "Nothing added: %1$@ document already had “%2$@”."),
                    many: String(localized: "search.selection.outcome.noneTagged.many %@ %@",
                                 defaultValue: "Nothing added: %1$@ documents already had “%2$@”."),
                    then: [single], locale: locale))
            }
            return CountCopy.phrase(
                alreadyTagged,
                one: String(localized: "search.selection.outcome.noneTagged.tags.one %@",
                            defaultValue: "Nothing added: %@ document already had those tags."),
                many: String(localized: "search.selection.outcome.noneTagged.tags.many %@",
                             defaultValue: "Nothing added: %@ documents already had those tags."),
                locale: locale)
        }
        let added: String
        if let single {
            added = String(format: String(localized: "search.selection.outcome.tagged %@ %@",
                                          defaultValue: "Added “%1$@” to %2$@."),
                           single, CountCopy.documents(documents, locale: locale))
        } else {
            added = String(format: String(localized: "search.selection.outcome.tagged.tags %@ %@",
                                          defaultValue: "Added %1$@ tags to %2$@."),
                           tagNames.count.formatted(.number.locale(locale)),
                           CountCopy.documents(documents, locale: locale))
        }
        guard alreadyTagged > 0 else { return added }
        // One form for one and for many: "6 already had it" and "1 already had it".
        let already = single != nil
            ? String(localized: "search.selection.outcome.alreadyTagged %@", defaultValue: "%@ already had it.")
            : String(localized: "search.selection.outcome.alreadyTagged.tags %@",
                     defaultValue: "%@ already had them.")
        return added + " " + CountCopy.phrase(alreadyTagged, one: already, many: already, locale: locale)
    }

    /// What undoing an Add Tags did: "Removed “Chile” from 31 documents."
    ///
    /// - Parameters:
    ///   - documents: Documents a tag was taken back off. Fewer than were tagged when some of
    ///     the tags were removed another way.
    ///   - tagNames: The names of the tags the command gave.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    public static func untagged(_ documents: Int, tagNames: [String],
                         locale: Locale = .autoupdatingCurrent) -> String {
        if tagNames.count == 1 {
            return String(format: String(localized: "search.selection.outcome.untagged %@ %@",
                                         defaultValue: "Removed “%1$@” from %2$@."),
                          tagNames[0], CountCopy.documents(documents, locale: locale))
        }
        return String(format: String(localized: "search.selection.outcome.untagged.tags %@ %@",
                                     defaultValue: "Removed %1$@ tags from %2$@."),
                      tagNames.count.formatted(.number.locale(locale)),
                      CountCopy.documents(documents, locale: locale))
    }

    /// What an Add to Collection did: "Added 31 documents to “Chile.” It already had the other 6."
    ///
    /// - Parameters:
    ///   - inserted: Documents added.
    ///   - alreadyPresent: Documents the collection held already.
    ///   - collectionName: The collection's name as its row shows it.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    public static func added(_ inserted: Int, alreadyPresent: Int, to collectionName: String,
                      locale: Locale = .autoupdatingCurrent) -> String {
        guard inserted > 0 else {
            return SemanticMapPlateScope.insideQuotes(CountCopy.phrase(
                alreadyPresent,
                one: String(localized: "search.selection.outcome.noneAdded.one %@ %@",
                            defaultValue: "Nothing added: %1$@ was already in “%2$@”."),
                many: String(localized: "search.selection.outcome.noneAdded.many %@ %@",
                             defaultValue: "Nothing added: %1$@ were already in “%2$@”."),
                then: [collectionName], locale: locale))
        }
        let added = SemanticMapPlateScope.insideQuotes(String(format: String(
            localized: "search.selection.outcome.added %@ %@",
            defaultValue: "Added %1$@ to “%2$@”."),
            CountCopy.documents(inserted, locale: locale), collectionName))
        guard alreadyPresent > 0 else { return added }
        return added + " " + CountCopy.phrase(
            alreadyPresent,
            one: String(localized: "search.selection.outcome.already.one.v2",
                        defaultValue: "It already had the other one."),
            many: String(localized: "search.selection.outcome.already.many.v2 %@",
                         defaultValue: "It already had the other %@."),
            locale: locale)
    }

    /// What undoing an Add to Collection did: "Removed 31 documents from “Chile.”"
    ///
    /// - Parameters:
    ///   - removed: Entries removed. Fewer than were added when some were removed another way.
    ///   - collectionName: The collection's name.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func removed(_ removed: Int, from collectionName: String,
                        locale: Locale = .autoupdatingCurrent) -> String {
        SemanticMapPlateScope.insideQuotes(String(format: String(
            localized: "search.selection.outcome.removed %@ %@",
            defaultValue: "Removed %1$@ from “%2$@”."),
            CountCopy.documents(removed, locale: locale), collectionName))
    }

    /// What a re-run of the same search dropped: "3 selected results are not in this list now."
    ///
    /// - Parameters:
    ///   - count: Picks the re-run's results did not hold.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    public static func dropped(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "search.selection.outcome.dropped.one %@",
                        defaultValue: "%@ selected result is not in this list now."),
            many: String(localized: "search.selection.outcome.dropped.many %@",
                         defaultValue: "%@ selected results are not in this list now."),
            locale: locale)
    }

    /// What an Undo that threw says in the outcome line. It does not say that nothing changed:
    /// a removal whose save failed has taken the entries out of the collection in memory, and
    /// they go for good with the next save that succeeds. The system's own description of the error is left out
    /// (row *1.1's copy pass*, answer 410). It says "read or save", since an Undo can fail as it reads the entries
    /// back, before it saves (answer 472).
    public static var undoFailed: String {
        String(localized: "search.selection.outcome.undoFailed.v2",
               defaultValue: "Undo didn’t finish, because the app couldn’t read or save the change.")
    }
}
