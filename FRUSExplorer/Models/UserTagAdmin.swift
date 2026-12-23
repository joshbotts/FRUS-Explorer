// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import CloudKit
import SwiftData

// MARK: - UserTagAdmin

/// Shared, referential-integrity-preserving administration of `UserTag` records.
///
/// ## Why this exists (issue #406)
/// A `UserTag`'s associations live in places that SwiftData cannot see as a relationship:
/// `DocumentTagAssignment.tagId` (a plain `UUID`), `ResearchNote.userTagIds` (a plain `[UUID]`),
/// and — since #377 Phase 3 — `Project.defaultUserTagIds` (a plain `[UUID]` tag-focus). Deleting a
/// tag with a bare `modelContext.delete(tag)` therefore leaves those references dangling — the exact
/// orphaned-association state reported in #406. The two Settings delete affordances used to do
/// exactly that (the macOS delete dialog even *promised* cleanup it never performed). The *merge*
/// path already re-points the note/assignment reference kinds before deleting; deletion never did.
/// `deleteCascading` closes that gap — including the project-focus reference — so tag deletion can
/// never orphan.
///
/// ## Relationship to `OrphanedTagRepair`
/// These are complementary: `deleteCascading` prevents *new* orphans at the delete site;
/// `OrphanedTagRepair` heals any orphan that still slips through (a partial CloudKit import, a
/// legacy record from before this fix). Because a cascading delete removes the assignments, it
/// leaves nothing for the boot-time repair to resurrect — so a deliberate delete stays deleted
/// and does not turn into an un-deletable "Recovered Tag" that reappears every launch.
///
/// Version history:
///   1.0 — issue #406: initial implementation — cascading (orphan-free) user-tag deletion
///   1.1 — Session 2026-10-09: #1591 — `deleteCascading` rewrites the index's tag column for the
///          documents it touched, and returns them
///   1.2 — 2026-10-19: #1689 — `merge` does too, for the documents whose assignment it re-pointed
///   1.3 — 2026-12-22: L174 (the owner's answer 787) — `merge` re-points the saved searches that filter by the merged tag
@MainActor
enum UserTagAdmin {

    /// Deletes `tag` and removes every dangling reference to it, so the deletion can never
    /// leave an orphaned `DocumentTagAssignment` row or a stale id inside a
    /// `ResearchNote.userTagIds` array. Saves the context.
    ///
    /// **The index's copy (`document_cache.user_tag_ids`) is rewritten here, for the documents
    /// whose assignment was deleted (#1591).** It used to be left "for the next launch", on the
    /// reasoning that the launch pass rebuilds the column and that a deleted tag's id is
    /// unreachable until then. Neither held. The launch pass visited only documents that still
    /// had an assignment, so a document whose only tag this was kept the id for good; and both
    /// search result rows printed an id they could not name, as a 36-character chip that on
    /// iPhone and iPad filtered by it. The launch sweep cannot be left to do it either: its floor
    /// refuses to clear when the store holds no assignment at all, which is the state deleting a
    /// reader's only tag leaves. `merge` rewrites the rows it touched too, since #1689.
    ///
    /// **A saved search that filters by it keeps the id** (L174, the owner's answer 787). Search then says that the tag
    /// was deleted, and offers to run without it (``DeletedSearchTags``): with the id gone, the search would quietly find
    /// more than the reader had asked for.
    ///
    /// - Parameters:
    ///   - tag: The `UserTag` to delete.
    ///   - context: The SwiftData context owning `tag`.
    ///   - pipeline: The index whose tag column to rewrite, or `nil` when there is none to write
    ///     (the app has not finished launching, or a test has no index). It has no default, so a
    ///     caller says which.
    /// - Returns: The documents whose assignment to `tag` was deleted, each once.
    @discardableResult
    static func deleteCascading(_ tag: UserTag, context: ModelContext,
                                pipeline: IndexingPipeline?) -> [DocumentTagAssignment.DocumentKey] {
        let id = tag.id

        // Strip the id from every note that carries it. In-memory filter, NOT a `#Predicate`
        // on `userTagIds` — `array.contains` on the transformable `[UUID]` column traps in
        // SwiftData (see the same note on `merge`).
        //
        // Reassigns the array rather than calling `removeAll` in place. An in-place mutation of an
        // `@Model` array property does not fire its `didSet`, so `ResearchNote.lastModified` never
        // moved — leaving the note looking untouched to CloudKit's last-writer-wins, which could
        // resurrect the deleted tag id from another device. `stripTagFromProjectFocus` below has
        // always been careful about exactly this; this line was not (fixed in S-3a).
        let notes = (try? context.fetch(FetchDescriptor<ResearchNote>())) ?? []
        for note in notes where note.userTagIds.contains(id) {
            note.userTagIds = note.userTagIds.filter { $0 != id }
        }

        // Delete every direct-tag assignment referencing it, keeping which documents they were on.
        let assignments = (try? context.fetch(FetchDescriptor<DocumentTagAssignment>())) ?? []
        var touched: [DocumentTagAssignment.DocumentKey] = []
        var seen: Set<String> = []
        for assignment in assignments where assignment.tagId == id {
            if seen.insert("\(assignment.volumeId)/\(assignment.documentId)").inserted {
                touched.append((volumeId: assignment.volumeId, documentId: assignment.documentId))
            }
            context.delete(assignment)
        }

        // Remove the id from every project's tag focus (#377 Phase 3), so a deleted tag can't linger
        // as a dead focus id (which would silently stop contributing to that project's leads seed).
        stripTagFromProjectFocus(id, in: context)

        context.delete(tag)
        try? context.save()

        // After the save: the rewrite re-reads each document's remaining assignments from the
        // store, in a context of its own, and an unsaved delete would still be there.
        if let pipeline, !touched.isEmpty {
            let container = context.container
            let documents = touched
            Task.detached(priority: .utility) {
                await DocumentTagAssignment.reindexTagColumn(
                    documents: documents, container: container, pipeline: pipeline)
            }
        }
        return touched
    }

    /// Merges `source` into `target`: every reference to `source` is re-pointed at `target`, then
    /// `source` is deleted. Saves the context.
    ///
    /// ## Why this is here rather than in the views
    /// Before S-3a this exact four-step sequence existed **twice**, hand-copied into
    /// `UserTagsView.mergeTag` (iOS) and `SettingsTagsPane.mergeTag` (macOS). The two copies had
    /// already drifted once — only one of them logged — and a merge that misses a reference kind is
    /// precisely how #406's orphaned assignments happened. One copy, both platforms.
    ///
    /// Every array write reassigns rather than mutating in place, so each record's `didSet` fires
    /// and CloudKit sees a genuinely modified row.
    ///
    /// **The index's copy (`document_cache.user_tag_ids`) is rewritten here, for the documents
    /// whose assignment was re-pointed (#1689)**, as `deleteCascading` rewrites it for the ones it
    /// deleted. It used to be left to the next `DocumentTagAssignment.reconcileTagColumn`, at launch
    /// or after a settled iCloud import, and until then the index named the merged tag for those
    /// documents and not the one that survived: a search filtered by the surviving tag missed
    /// them, and their result rows showed no chip for it.
    ///
    /// - Parameters:
    ///   - source: The tag being absorbed. Deleted at the end.
    ///   - target: The tag that survives.
    ///   - context: The SwiftData context owning both.
    ///   - pipeline: The index whose tag column to rewrite, or `nil` when there is none to write
    ///     (the app has not finished launching, or a test has no index). It has no default, so a
    ///     caller says which.
    /// - Returns: The documents whose assignment to `source` now names `target`, each once.
    @discardableResult
    static func merge(_ source: UserTag, into target: UserTag, context: ModelContext,
                      pipeline: IndexingPipeline?) -> [DocumentTagAssignment.DocumentKey] {
        // Capture ids before any modification — `source` is deleted below.
        let sourceId = source.id
        let targetId = target.id
        guard sourceId != targetId else { return [] }

        // 1. Re-tag research notes. In-memory filter, not a `#Predicate`: `array.contains` on the
        //    transformable `[UUID]` column traps in SwiftData.
        let notes = (try? context.fetch(FetchDescriptor<ResearchNote>())) ?? []
        var noteCount = 0
        for note in notes where note.userTagIds.contains(sourceId) {
            var ids = note.userTagIds.filter { $0 != sourceId }
            if !ids.contains(targetId) { ids.append(targetId) }
            note.userTagIds = ids
            noteCount += 1
        }

        // 2. Re-tag direct document assignments. Omitting this was #406's orphaned-assignment bug.
        //    Keeping which documents they were on, for the index below.
        let assignments = (try? context.fetch(FetchDescriptor<DocumentTagAssignment>())) ?? []
        var assignmentCount = 0
        var touched: [DocumentTagAssignment.DocumentKey] = []
        var seen: Set<String> = []
        for assignment in assignments where assignment.tagId == sourceId {
            if seen.insert("\(assignment.volumeId)/\(assignment.documentId)").inserted {
                touched.append((volumeId: assignment.volumeId, documentId: assignment.documentId))
            }
            assignment.tagId = targetId
            assignmentCount += 1
        }

        // 3. Re-point any project tag focus (#377 Phase 3), so a merged tag doesn't strand a
        //    project's focus on the now-deleted source id.
        repointTagInProjectFocus(from: sourceId, to: targetId, in: context)

        // 4. Re-point the saved searches that filter by it (L174, answer 787). The index filters by the tag's id, so each
        //    found nothing once the tag was gone, and so did a smart collection linked to one.
        SavedSearch.repointTag(from: sourceId, to: targetId, in: context)

        // 5. Delete the source last, after every reference has been updated.
        context.delete(source)
        try? context.save()

        #if DEBUG
        print("[UserTagAdmin] Merged '\(source.name)' → '\(target.name)': "
              + "\(noteCount) notes, \(assignmentCount) assignments updated")
        #endif

        // 6. After the save, as in `deleteCascading`: the rewrite re-reads each document's
        //    assignments from the store, in a context of its own, and the re-pointed ones must be
        //    there. A document that carried both tags keeps the surviving one once.
        if let pipeline, !touched.isEmpty {
            let container = context.container
            let documents = touched
            Task.detached(priority: .utility) {
                await DocumentTagAssignment.reindexTagColumn(
                    documents: documents, container: container, pipeline: pipeline)
            }
        }
        return touched
    }

    /// Removes `tagId` from every `Project.defaultUserTagIds` (#377 Phase 3 tag focus). Reassigns the
    /// array (not an in-place `removeAll`) so `Project.lastModified` / CloudKit conflict resolution
    /// fires (see `Project.swift`). Does **not** save — the caller batches the save.
    static func stripTagFromProjectFocus(_ tagId: UUID, in context: ModelContext) {
        let projects = (try? context.fetch(FetchDescriptor<Project>())) ?? []
        for project in projects where project.defaultUserTagIds.contains(tagId) {
            project.defaultUserTagIds = project.defaultUserTagIds.filter { $0 != tagId }
        }
    }

    /// Re-points a project tag focus from `sourceId` to `targetId` in every `Project.defaultUserTagIds`
    /// (#377 Phase 3) — the merge counterpart of `stripTagFromProjectFocus`, so merging a tag doesn't
    /// strand a project's focus on the now-deleted source id. Reassigns the array (didSet / CloudKit).
    /// De-duplicates when the project already focuses on the target. Does **not** save.
    static func repointTagInProjectFocus(from sourceId: UUID, to targetId: UUID, in context: ModelContext) {
        let projects = (try? context.fetch(FetchDescriptor<Project>())) ?? []
        for project in projects where project.defaultUserTagIds.contains(sourceId) {
            var ids = project.defaultUserTagIds.filter { $0 != sourceId }
            if !ids.contains(targetId) { ids.append(targetId) }
            project.defaultUserTagIds = ids
        }
    }
}

// MARK: - DeletedSearchTags

/// Which of the tags a search filters by have been deleted (L174, the owner's answer 787).
///
/// A search holds its tags' ids, and one whose tag is gone finds nothing. The test is that **no tag in the store has the
/// id**, never that the tag isn't among those a filter offers, since a project chooses which it offers.
///
/// A tag that another device made and iCloud hasn't delivered looks the same as one that was deleted, so nothing is called
/// deleted before the store has settled (`AppState.hasSettledUserTags`). A merge made before L174, or on a device still
/// running an earlier version, left the merged tag's id in the reader's searches: it reads as deleted, with the same way
/// out.
///
/// `OrphanedTagRepair` doesn't count a saved search as a reference to a tag. If it did, a tag deleted on purpose would come
/// back as "Recovered Tag …".
///
/// Version history:
///   1.0 — L174: initial implementation
enum DeletedSearchTags {

    /// The deleted tags among `tagIds`.
    ///
    /// - Parameters:
    ///   - tagIds: The ids a search filters by, as it stores them (`SearchParameters.userTagIds`).
    ///   - stored: The ids of the tags in the store, or `nil` while it may not hold them all.
    /// - Returns: The ids that no stored tag has; none while `stored` is `nil`.
    static func ids(in tagIds: [String], stored: Set<UUID>?) -> Set<UUID> {
        guard let stored else { return [] }
        return Set(tagIds.compactMap(UUID.init(uuidString:))).subtracting(stored)
    }
}

extension AppState {

    /// Whether the store holds every tag it will, so that one it lacks has been deleted.
    ///
    /// With iCloud off for the store, or no account to bring anything, it always does. Otherwise not until this launch's
    /// first import from iCloud has ended, for the reason `OrphanedTagRepair` waits for it.
    var hasSettledUserTags: Bool {
        if !cloudKitSyncEnabled || hasInitialProjectSyncSettled { return true }
        return cloudKitAccountStatus == .noAccount || cloudKitAccountStatus == .restricted
    }

    /// The ids of `tags`, a live list of every tag in the store, or `nil` while it may not hold them all.
    func settledTagIds(_ tags: [UserTag]) -> Set<UUID>? {
        hasSettledUserTags ? Set(tags.map(\.id)) : nil
    }

    /// Whether `tagIds` holds a tag that has been deleted, asked of the store itself, for a caller with no live list.
    ///
    /// - Parameters:
    ///   - tagIds: The ids a search filters by.
    ///   - context: The context to read the tags from.
    func filtersByDeletedTag(_ tagIds: [String], in context: ModelContext) -> Bool {
        guard !tagIds.isEmpty, let tags = try? context.fetch(FetchDescriptor<UserTag>()) else { return false }
        return !DeletedSearchTags.ids(in: tagIds, stored: settledTagIds(tags)).isEmpty
    }
}
