// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CryptoKit
import Foundation
import SwiftData

// MARK: - CloudKitSchemaInventory

/// The checked-in inventory of everything this build mirrors into CloudKit, plus the marker
/// recording how much of it has been promoted to the **Production** schema (Wave R-7).
///
/// ## Why this exists
/// `Planning/Completed/188-189-Tester-Feedback-Build28-Plan.md:158` specified "a startup log line if the
/// installed model set is newer than a known-deployed marker, so a future undeployed-schema
/// regression is caught before shipping." It was never built. Issue #488 **is** that regression:
/// build 35 added four CloudKit identifiers — `CD_ProjectLeadEntry`,
/// `CD_Project.CD_leadAxisWeights`, `CD_Project.CD_defaultUserTagIds`,
/// `CD_Collection.CD_includeProjectProvenance` — the Production schema was never promoted, and
/// CloudKit export failed for every user on that build. The owner had to diagnose it from the
/// CloudKit Console because the app could not describe its own failure.
///
/// ## What an "identifier" is
/// The strings here are CloudKit's own vocabulary, exactly as the CloudKit Console shows them and
/// exactly as #488 was eventually described: `CD_<RecordType>` for a mirrored `@Model`, and
/// `CD_<RecordType>.CD_<field>` for one of its mirrored properties. SwiftData's
/// `NSPersistentCloudKitContainer` derives both from the Core Data entity/attribute names, which
/// is what ``mirroredIdentifiers(of:)`` reads back out of a live `Schema`.
///
/// **Fields, not just record types.** Three of #488's four identifiers were *new fields on
/// existing types*, so a record-type-only inventory would have caught one quarter of it. That is
/// the whole reason this list is property-grained and therefore long.
///
/// ## The two halves, and why they are separate
/// - ``installedIdentifiers`` is a *machine-checkable* fact about this build.
///   `FRUSExplorerTests/CloudKitSchemaInventoryTests` rebuilds it from
///   `ModelContainer.frusModelTypes` and fails — with the deploy checklist in the message — the
///   moment the two disagree. Adding or removing a `@Model`, or a stored property on one, cannot
///   pass the suite silently.
/// - The deploy marker (``deployedThroughBuild`` … ``identifiersAwaitingDeploy``) is an
///   *owner-attested* fact about the CloudKit container. No test can verify it: nothing in this
///   process can see the Production schema. What the test *can* do — and does — is make the claim
///   impossible to skip, by pinning `installed − awaiting` to a count and a digest. Add an
///   identifier and you must either list it in ``identifiersAwaitingDeploy`` (honest: not
///   deployed yet) or restate the baseline (a claim that you deployed it). Both are explicit acts
///   in the diff; neither happens by accident. Since #1531 the claim is also CHECKED, outside the
///   app: `Scripts/check_cloudkit_schema.py` reads Production's schema with a CloudKit management
///   token, and every archive runs it as the archive-only "Check CloudKit schema" phase, which
///   fails until a read of Production has shown every identifier this build can write.
///
/// ## Cost at launch
/// The runtime check is `identifiersAwaitingDeploy.isEmpty` — one already-materialised array
/// literal. Nothing is hashed, no `Schema` is walked, and ``installedIdentifiers`` is not touched
/// unless something is pending. The expensive comparison against the real schema happens in the
/// test suite, once, on a developer's machine.
///
/// Version history:
///   1.0 — Wave R-7: initial implementation
///   1.1 — Wave R-2a: `ExportHistoryEntry`'s seven identifiers added to the inventory **and** to
///          ``identifiersAwaitingDeploy`` — the gate fired on the model change, as designed, and
///          the deploy has not happened yet. The baseline count and digest are unchanged, which
///          is the point: `installed − awaiting` still describes Production.
///   1.2 — Archive Visits Phase 2: the three plan record types' 32 identifiers added to the
///          inventory **and** to ``identifiersAwaitingDeploy`` (boarding the reserved W-4+W-5
///          promotion). Baseline count and digest unchanged — `installed − awaiting` still
///          describes Production.
///   1.3 — W-4 (#279): `DocumentClassificationOverride`'s 7 identifiers added to the inventory
///          **and** to ``identifiersAwaitingDeploy`` (the same reserved promotion). Baseline
///          count and digest unchanged — `installed − awaiting` still describes Production.
///   1.4 — W-5 (#266): `CD_SavedSearch.CD_freshnessData` + `CD_SavedSearch.CD_lastModified`
///          added to the inventory **and** to ``identifiersAwaitingDeploy`` — the promotion
///          block this reservation was named for is now complete (32 + 7 + 2 = 41
///          identifiers awaiting one deploy). Baseline count and digest unchanged.
///   1.5 — The EIGHTH promotion ran (2026-08-26): the owner deployed the whole 41-identifier
///          block to Production in one Dashboard step, after exercising each new type/field
///          on a Development build. ``identifiersAwaitingDeploy`` cleared; baseline restated
///          219 → 260 with the digest the suite printed; `deployedThroughBuild` 40 → 43,
///          `deployedOn` 2026-08-08 → 2026-08-26. Production once again matches this build.
///   1.6 — R-5 P3b-2: the NINTH promotion is opened — `CD_AnnotationReview` (the cross-device
///          review ledger, design §8.2 Q-3/Q-6) and `CD_GeneratedSummary.CD_sourceContentHash`
///          (Q-8 d-cloud, riding the same Dashboard visit). Listed in
///          ``identifiersAwaitingDeploy``; the baseline is deliberately NOT restated.
///   1.7 — The NINTH promotion ran (2026-09-03, build 44): the owner exercised the review
///          ledger and the summary's source hash on a Development build and deployed. NINE of
///          the ten identifiers were attested; `CD_AnnotationReview.CD_annotationId` stays in
///          ``identifiersAwaitingDeploy`` because no build has written a non-nil value, so
///          CloudKit never created the field to promote. Baseline 260 → 269 with the digest
///          the suite printed; `deployedThroughBuild` 43 → 44, `deployedOn` → 2026-09-03.
///          **Corrected at 1.9: the promotion carried eight, not nine.** The summary's source
///          hash was not in it; Production first accepted it on 2026-09-28 (#1531).
///   1.8 — The TENTH promotion ran (2026-09-13, build 47): the owner deployed #1275's
///          `CD_ResearchNote.CD_richText` and `CD_SyncedPreferences.CD_listOrderJSON`, and
///          ``identifiersAwaitingDeploy`` is empty again. Baseline 269 → 271 with the digest the
///          suite printed; `deployedThroughBuild` 44 → 47, `deployedOn` → 2026-09-13.
///   1.9 — **1.7's attestation was wrong for one identifier, and #1531 is what it cost.**
///          `CD_GeneratedSummary.CD_sourceContentHash` was NOT in Production after the 2026-09-03
///          promotion: Production rejected it with "Cannot create or modify field
///          'CD_sourceContentHash' in record 'CD_GeneratedSummary' in production schema" on
///          2026-09-27 and 09-28 (the owner's Mac's system log), and every build since 45 writes it
///          on each summary of an indexed document. So the 09-03 promotion carried EIGHT of the ten
///          identifiers, not nine. The owner deployed the field on 2026-09-28 (build 48 current).
///          What showed it took: exports that had failed on that field succeeded afterwards, on the
///          Mac by its system log and on the iPhone by its Sync Log. That shows Production now
///          holds this one field. It does not show that Production holds every other identifier
///          in the baseline, or what else the 09-28 deploy carried: Production's schema was not
///          read, because no CloudKit management token was saved. So the baseline — count and
///          digest — is unchanged and is still the owner's attestation, now with this one
///          correction; `deployedThroughBuild` 47 → 48, `deployedOn` → 2026-09-28. The lesson is
///          the gate: `Scripts/check_cloudkit_schema.py` reads Production's schema and compares
///          it with this inventory, and every archive — from Xcode as well as notarize.sh — fails
///          at its "Check CloudKit schema" phase until a read has passed.
///          ``identifiersNotStoredAsFields`` is new for that script.
///   2.0 — **The gate's first read found fifteen more, and the TWELFTH promotion (2026-10-02,
///          build 49) deployed them.** The first `Scripts/check_cloudkit_schema.py` run against
///          Production, after the owner saved a management token on 2026-10-02, failed: fifteen
///          identifiers this inventory attested as deployed were in neither Production nor
///          Development — the ten `CD_Collection`, `CD_CollectionEntry`, `CD_DocumentHighlight`
///          and `CD_SavedSearch` fields here since the inventory began (2026-07-26) and five
///          Archive Visit fields here since the eighth promotion (2026-08-26). The two exports
///          were byte-identical, which is what a Development environment reset to Production
///          looks like, so no deploy could have carried them. The fifteen were imported into
///          Development with `cktool import-schema` (each typed as the mirror types its analogues:
///          `String`/`UUID` STRING, `Data` BYTES, `Bool` INT64, `Date` TIMESTAMP; `cktool
///          validate-schema` passed first), the owner deployed them to Production, and the gate's
///          next read passed: Production holds all 268 identifiers this build can write (310 in
///          all). The baseline count and digest do not move — they were right about the code and
///          wrong only about Production — and for the first time the attestation is checked:
///          `deployedThroughBuild` 48 → 49, `deployedOn` → 2026-10-02.
///   2.1 — L43: the seven fields of 1.1's Collections facts added to the inventory **and** to
///          ``identifiersAwaitingDeploy``: a collection's citation style, opening, wording and See also default, an
///          entry's date line and a section's headnote default, and a headnote's writer's name. The baseline count
///          and digest are unchanged, so `installed − awaiting` still describes Production; the deploy is R11's,
///          once, with the rest of 1.1's.
///   2.2 — L48: the page's two choices a collection keeps, `CD_Collection.CD_documentBreak` and
///          `CD_Collection.CD_pageNumbersInWord`, added to the inventory **and** to ``identifiersAwaitingDeploy`` for
///          R11's one promotion. The paper size is the device's and adds nothing. The baseline is unchanged again.
///   2.3 — L47: one record type, `CD_CollectionTemplate`, and its eleven fields (a template the reader saves: step 1's
///          seven settings under a name, decision 195), added to the inventory **and** to ``identifiersAwaitingDeploy``
///          for the same promotion: 293 identifiers, 24 record types. The baseline is unchanged again.
///   2.4 — **The THIRTEENTH promotion ran (2026-11-29), before build 1863 was archived: R8b's, not R11's** (the plan of
///          record's decision 311). A TestFlight build talks to Production, so 1.1's 21 identifiers went there before the
///          second early build. A Debug build signed into iCloud wrote each once to Development, and the owner deployed.
///          The live read of Production after it passed (2026-11-29T18:18:37Z): Production holds all 21, and
///          `CD_CollectionTemplate.CD_entityName`, which Core Data puts on every record type it creates and this inventory
///          leaves out with the system fields. ``identifiersAwaitingDeploy`` cleared; baseline 271 → 292, with its digest;
///          `deployedThroughBuild` 49 → 1863, `deployedOn` → 2026-11-29. Production is append-only, so these names and
///          types are fixed from here: a change to one is a new field.
///   2.5 — L193: one field of the version after 1.1.1, `CD_Collection.CD_numbersDocuments`, a Boolean (whether the
///          collection's exports number its documents), added to the inventory **and** to ``identifiersAwaitingDeploy`` for
///          that version's one promotion, which L207's names for the highlight colors share: 294 identifiers, 24 record
///          types. The baseline count and digest are unchanged, so `installed − awaiting` still describes Production.
///   2.6 — L207: the other field of that promotion, `CD_SyncedPreferences.CD_highlightNamesJSON`, a text (what the reader
///          calls the highlight colors), added to the inventory **and** to ``identifiersAwaitingDeploy``: 295 identifiers, 24
///          record types. The baseline is unchanged again.
///   2.7 — **The FOURTEENTH promotion ran (2027-01-01), for the version after 1.1.1: the two fields of 2.5 and 2.6, in one
///          deploy.** No record had written either. They were added to Development with `cktool import-schema`, as the
///          twelfth promotion's fifteen were, each typed as the mirror types its analogues: the `Bool` INT64, the `String`
///          STRING. The owner then deployed. Production, read at 13:10 UTC that day, holds both, gained nothing else, and is
///          Development's schema byte for byte; `Scripts/check_cloudkit_schema.py` passes on that read.
///          ``identifiersAwaitingDeploy`` cleared; baseline 292 → 294, with its digest; `deployedThroughBuild` 1863 → 1867,
///          `deployedOn` → 2027-01-01. The number is the project's own on the day, as at every promotion before it: 1867 is
///          1.1.1's, which has neither field, and no build of the next version had a number yet.
enum CloudKitSchemaInventory {

    // MARK: - The installed model set (pinned by CloudKitSchemaInventoryTests)

    /// Every CloudKit identifier the model set in `ModelContainer.frusModelTypes` mirrors, sorted.
    ///
    /// Do not hand-edit. When the schema changes, `CloudKitSchemaInventoryTests` prints the
    /// replacement list; paste it wholesale so the diff shows exactly what CloudKit gained or lost.
    static let installedIdentifiers: [String] = [
        "CD_AnnotationReview",
        "CD_AnnotationReview.CD_annotationId",
        "CD_AnnotationReview.CD_annotationType",
        "CD_AnnotationReview.CD_changeKind",
        "CD_AnnotationReview.CD_contentHash",
        "CD_AnnotationReview.CD_documentId",
        "CD_AnnotationReview.CD_id",
        "CD_AnnotationReview.CD_reviewedAt",
        "CD_AnnotationReview.CD_volumeId",
        "CD_ArchiveVisitDocument",
        "CD_ArchiveVisitDocument.CD_createdAt",
        "CD_ArchiveVisitDocument.CD_documentKey",
        "CD_ArchiveVisitDocument.CD_id",
        "CD_ArchiveVisitDocument.CD_includeExternalRefs",
        "CD_ArchiveVisitDocument.CD_includeSource",
        "CD_ArchiveVisitDocument.CD_lastModified",
        "CD_ArchiveVisitDocument.CD_plan",
        "CD_ArchiveVisitDocument.CD_planId",
        "CD_ArchiveVisitDocument.CD_stateData",
        "CD_ArchiveVisitPlan",
        "CD_ArchiveVisitPlan.CD_createdAt",
        "CD_ArchiveVisitPlan.CD_deliverableTogglesData",
        "CD_ArchiveVisitPlan.CD_documents",
        "CD_ArchiveVisitPlan.CD_id",
        "CD_ArchiveVisitPlan.CD_inquiryText",
        "CD_ArchiveVisitPlan.CD_lastModified",
        "CD_ArchiveVisitPlan.CD_name",
        "CD_ArchiveVisitPlan.CD_projectIds",
        "CD_ArchiveVisitPlan.CD_targets",
        "CD_ArchiveVisitPlan.CD_tiersData",
        "CD_ArchiveVisitTarget",
        "CD_ArchiveVisitTarget.CD_createdAt",
        "CD_ArchiveVisitTarget.CD_id",
        "CD_ArchiveVisitTarget.CD_included",
        "CD_ArchiveVisitTarget.CD_lastModified",
        "CD_ArchiveVisitTarget.CD_plan",
        "CD_ArchiveVisitTarget.CD_planId",
        "CD_ArchiveVisitTarget.CD_stateData",
        "CD_ArchiveVisitTarget.CD_targetKey",
        "CD_ArchiveVisitTarget.CD_tierId",
        "CD_ArchiveVisitTarget.CD_userNote",
        "CD_Collection",
        "CD_Collection.CD_applyHighlights",
        "CD_Collection.CD_authorLine",
        "CD_Collection.CD_citationStyle",
        "CD_Collection.CD_createdAt",
        "CD_Collection.CD_defaultBodyDepth",
        "CD_Collection.CD_defaultIncludeHeadnote",
        "CD_Collection.CD_defaultIncludeRelatedDocuments",
        "CD_Collection.CD_documentBreak",
        "CD_Collection.CD_documentEntries",
        "CD_Collection.CD_footnoteStyle",
        "CD_Collection.CD_id",
        "CD_Collection.CD_includeColophon",
        "CD_Collection.CD_includeFootnotes",
        "CD_Collection.CD_includeMethodAppendix",
        "CD_Collection.CD_includeNotes",
        "CD_Collection.CD_includeProjectProvenance",
        "CD_Collection.CD_includeSourceNote",
        "CD_Collection.CD_includeWordCloud",
        "CD_Collection.CD_introductionRichText",
        "CD_Collection.CD_introductionText",
        "CD_Collection.CD_labelsJSON",
        "CD_Collection.CD_lastModified",
        "CD_Collection.CD_name",
        "CD_Collection.CD_note",
        "CD_Collection.CD_numbersDocuments",
        "CD_Collection.CD_opening",
        "CD_Collection.CD_pageNumbersInWord",
        "CD_Collection.CD_projectIds",
        "CD_Collection.CD_savedSearchId",
        "CD_Collection.CD_subtitle",
        "CD_Collection.CD_summaryPromptId",
        "CD_Collection.CD_tocStyle",
        "CD_CollectionEntry",
        "CD_CollectionEntry.CD_applyHighlightsOverride",
        "CD_CollectionEntry.CD_bodyDepthOverride",
        "CD_CollectionEntry.CD_collection",
        "CD_CollectionEntry.CD_collectionId",
        "CD_CollectionEntry.CD_createdAt",
        "CD_CollectionEntry.CD_dateLine",
        "CD_CollectionEntry.CD_documentId",
        "CD_CollectionEntry.CD_excerptColorTag",
        "CD_CollectionEntry.CD_excerptEnd",
        "CD_CollectionEntry.CD_excerptRenderingVersion",
        "CD_CollectionEntry.CD_excerptStart",
        "CD_CollectionEntry.CD_generatedBlockType",
        "CD_CollectionEntry.CD_headnoteDefault",
        "CD_CollectionEntry.CD_headnoteSummaryId",
        "CD_CollectionEntry.CD_id",
        "CD_CollectionEntry.CD_includeFootnotesOverride",
        "CD_CollectionEntry.CD_includeHeadnote",
        "CD_CollectionEntry.CD_includeNotesOverride",
        "CD_CollectionEntry.CD_includeRelatedDocuments",
        "CD_CollectionEntry.CD_includeSourceNoteOverride",
        "CD_CollectionEntry.CD_kind",
        "CD_CollectionEntry.CD_lastModified",
        "CD_CollectionEntry.CD_level",
        "CD_CollectionEntry.CD_researchNoteId",
        "CD_CollectionEntry.CD_richText",
        "CD_CollectionEntry.CD_selectedHighlightIds",
        "CD_CollectionEntry.CD_selectedNoteIds",
        "CD_CollectionEntry.CD_sortOrder",
        "CD_CollectionEntry.CD_summaryPromptIdOverride",
        "CD_CollectionEntry.CD_text",
        "CD_CollectionEntry.CD_titleOverride",
        "CD_CollectionEntry.CD_volumeId",
        "CD_CollectionTemplate",
        "CD_CollectionTemplate.CD_applyHighlights",
        "CD_CollectionTemplate.CD_bodyDepth",
        "CD_CollectionTemplate.CD_createdAt",
        "CD_CollectionTemplate.CD_id",
        "CD_CollectionTemplate.CD_includeFootnotes",
        "CD_CollectionTemplate.CD_includeHeadnotes",
        "CD_CollectionTemplate.CD_includeNotes",
        "CD_CollectionTemplate.CD_includeSourceNote",
        "CD_CollectionTemplate.CD_lastModified",
        "CD_CollectionTemplate.CD_name",
        "CD_CollectionTemplate.CD_opening",
        "CD_CustomVolumeScope",
        "CD_CustomVolumeScope.CD_createdAt",
        "CD_CustomVolumeScope.CD_id",
        "CD_CustomVolumeScope.CD_lastModified",
        "CD_CustomVolumeScope.CD_name",
        "CD_CustomVolumeScope.CD_volumeIds",
        "CD_DocumentClassificationOverride",
        "CD_DocumentClassificationOverride.CD_createdAt",
        "CD_DocumentClassificationOverride.CD_documentId",
        "CD_DocumentClassificationOverride.CD_id",
        "CD_DocumentClassificationOverride.CD_isEditorialNote",
        "CD_DocumentClassificationOverride.CD_parsedIsEditorialNote",
        "CD_DocumentClassificationOverride.CD_volumeId",
        "CD_DocumentHighlight",
        "CD_DocumentHighlight.CD_colorTag",
        "CD_DocumentHighlight.CD_createdAt",
        "CD_DocumentHighlight.CD_documentId",
        "CD_DocumentHighlight.CD_endOffset",
        "CD_DocumentHighlight.CD_id",
        "CD_DocumentHighlight.CD_noteId",
        "CD_DocumentHighlight.CD_renderingVersion",
        "CD_DocumentHighlight.CD_selectedText",
        "CD_DocumentHighlight.CD_startOffset",
        "CD_DocumentHighlight.CD_volumeId",
        "CD_DocumentTagAssignment",
        "CD_DocumentTagAssignment.CD_createdAt",
        "CD_DocumentTagAssignment.CD_documentId",
        "CD_DocumentTagAssignment.CD_id",
        "CD_DocumentTagAssignment.CD_tagId",
        "CD_DocumentTagAssignment.CD_volumeId",
        "CD_ExportHistoryEntry",
        "CD_ExportHistoryEntry.CD_collectionName",
        "CD_ExportHistoryEntry.CD_documentCount",
        "CD_ExportHistoryEntry.CD_exportedAt",
        "CD_ExportHistoryEntry.CD_format",
        "CD_ExportHistoryEntry.CD_id",
        "CD_ExportHistoryEntry.CD_projectId",
        "CD_GeneratedSummary",
        "CD_GeneratedSummary.CD_authorship",
        "CD_GeneratedSummary.CD_createdAt",
        "CD_GeneratedSummary.CD_documentId",
        "CD_GeneratedSummary.CD_id",
        "CD_GeneratedSummary.CD_isHeadnoteDraft",
        "CD_GeneratedSummary.CD_lastModified",
        "CD_GeneratedSummary.CD_projectId",
        "CD_GeneratedSummary.CD_promptId",
        "CD_GeneratedSummary.CD_responseFormat",
        "CD_GeneratedSummary.CD_responseText",
        "CD_GeneratedSummary.CD_sourceContentHash",
        "CD_GeneratedSummary.CD_volumeId",
        "CD_GeneratedSummary.CD_wasChunked",
        "CD_GeneratedSummary.CD_writerName",
        "CD_PersonClusterOverride",
        "CD_PersonClusterOverride.CD_createdAt",
        "CD_PersonClusterOverride.CD_id",
        "CD_PersonClusterOverride.CD_kind",
        "CD_PersonClusterOverride.CD_refA",
        "CD_PersonClusterOverride.CD_refB",
        "CD_PersonClusterOverride.CD_volumeIdA",
        "CD_PersonClusterOverride.CD_volumeIdB",
        "CD_Project",
        "CD_Project.CD_createdAt",
        "CD_Project.CD_defaultCountryTagIds",
        "CD_Project.CD_defaultDateRangeEnd",
        "CD_Project.CD_defaultDateRangeStart",
        "CD_Project.CD_defaultSubjectTagIds",
        "CD_Project.CD_defaultUserTagIds",
        "CD_Project.CD_id",
        "CD_Project.CD_lastModified",
        "CD_Project.CD_leadAxisWeights",
        "CD_Project.CD_name",
        "CD_Project.CD_researchQuestion",
        "CD_ProjectLeadEntry",
        "CD_ProjectLeadEntry.CD_aggregateScore",
        "CD_ProjectLeadEntry.CD_contributingSeedKeys",
        "CD_ProjectLeadEntry.CD_dismissed",
        "CD_ProjectLeadEntry.CD_documentId",
        "CD_ProjectLeadEntry.CD_documentNumber",
        "CD_ProjectLeadEntry.CD_firstSurfacedAt",
        "CD_ProjectLeadEntry.CD_header",
        "CD_ProjectLeadEntry.CD_id",
        "CD_ProjectLeadEntry.CD_isEditorialNote",
        "CD_ProjectLeadEntry.CD_lastComputedAt",
        "CD_ProjectLeadEntry.CD_projectId",
        "CD_ProjectLeadEntry.CD_volumeId",
        "CD_ReadingHistoryEntry",
        "CD_ReadingHistoryEntry.CD_accessedAt",
        "CD_ReadingHistoryEntry.CD_displayTitle",
        "CD_ReadingHistoryEntry.CD_documentId",
        "CD_ReadingHistoryEntry.CD_id",
        "CD_ReadingHistoryEntry.CD_projectId",
        "CD_ReadingHistoryEntry.CD_volumeId",
        "CD_ResearchNote",
        "CD_ResearchNote.CD_bodyText",
        "CD_ResearchNote.CD_createdAt",
        "CD_ResearchNote.CD_documentId",
        "CD_ResearchNote.CD_id",
        "CD_ResearchNote.CD_lastModified",
        "CD_ResearchNote.CD_projectIds",
        "CD_ResearchNote.CD_richText",
        "CD_ResearchNote.CD_selectedSummaryIds",
        "CD_ResearchNote.CD_userTagIds",
        "CD_ResearchNote.CD_volumeId",
        "CD_SavedSearch",
        "CD_SavedSearch.CD_booleanModeRaw",
        "CD_SavedSearch.CD_createdAt",
        "CD_SavedSearch.CD_dateRangeEnd",
        "CD_SavedSearch.CD_dateRangeStart",
        "CD_SavedSearch.CD_documentTypeFilterRaw",
        "CD_SavedSearch.CD_excludedTermsCSV",
        "CD_SavedSearch.CD_freshnessData",
        "CD_SavedSearch.CD_id",
        "CD_SavedSearch.CD_lastModified",
        "CD_SavedSearch.CD_name",
        "CD_SavedSearch.CD_parametersData",
        "CD_SavedSearch.CD_personRef",
        "CD_SavedSearch.CD_phraseText",
        "CD_SavedSearch.CD_prefixWildcard",
        "CD_SavedSearch.CD_queryText",
        "CD_SavedSearch.CD_scopeFlags",
        "CD_SavedSearch.CD_sortOrder",
        "CD_SavedSearch.CD_subjectTagIdsCSV",
        "CD_SearchHistoryEntry",
        "CD_SearchHistoryEntry.CD_appliedCorpusId",
        "CD_SearchHistoryEntry.CD_executedAt",
        "CD_SearchHistoryEntry.CD_fetchLimit",
        "CD_SearchHistoryEntry.CD_id",
        "CD_SearchHistoryEntry.CD_indexedVolumeCount",
        "CD_SearchHistoryEntry.CD_loadedCount",
        "CD_SearchHistoryEntry.CD_matchCount",
        "CD_SearchHistoryEntry.CD_projectId",
        "CD_SearchHistoryEntry.CD_queryText",
        "CD_SearchHistoryEntry.CD_renderedExpression",
        "CD_SearchHistoryEntry.CD_resultCount",
        "CD_SearchHistoryEntry.CD_scopeSignature",
        "CD_SummarizationPrompt",
        "CD_SummarizationPrompt.CD_createdAt",
        "CD_SummarizationPrompt.CD_id",
        "CD_SummarizationPrompt.CD_isStandard",
        "CD_SummarizationPrompt.CD_lastModified",
        "CD_SummarizationPrompt.CD_name",
        "CD_SummarizationPrompt.CD_promptText",
        "CD_SummarizationPrompt.CD_responseFormat",
        "CD_SummarizationPrompt.CD_schema",
        "CD_SyncedPreferences",
        "CD_SyncedPreferences.CD_citationStyleRaw",
        "CD_SyncedPreferences.CD_createdAt",
        "CD_SyncedPreferences.CD_defaultDocumentModeRaw",
        "CD_SyncedPreferences.CD_highlightNamesJSON",
        "CD_SyncedPreferences.CD_listOrderJSON",
        "CD_SyncedPreferences.CD_researchLoggingEnabled",
        "CD_SyncedPreferences.CD_updatedAt",
        "CD_SyncedPreferences.CD_wcExcludeBoilerplate",
        "CD_SyncedPreferences.CD_wcFilterMarkings",
        "CD_SyncedPreferences.CD_wcFoldPlurals",
        "CD_SyncedPreferences.CD_wcGlobalStopwordsJSON",
        "CD_SyncedPreferences.CD_wcLensStopwordsJSON",
        "CD_SyncedPreferences.CD_wcMinCount",
        "CD_SyncedPreferences.CD_wcMinLength",
        "CD_UserTag",
        "CD_UserTag.CD_createdAt",
        "CD_UserTag.CD_id",
        "CD_UserTag.CD_lastModified",
        "CD_UserTag.CD_name",
        "CD_WorkingCorpus",
        "CD_WorkingCorpus.CD_capturedAt",
        "CD_WorkingCorpus.CD_createdAt",
        "CD_WorkingCorpus.CD_documentKeys",
        "CD_WorkingCorpus.CD_id",
        "CD_WorkingCorpus.CD_indexedVolumeCountAtCapture",
        "CD_WorkingCorpus.CD_lastModified",
        "CD_WorkingCorpus.CD_name",
        "CD_WorkingCorpus.CD_sourceDescription",
        "CD_WorkingCorpus.CD_sourceQuery",
        "CD_WorkingCorpus.CD_totalMatchCountAtCapture",
        "CD_WorkingCorpus.CD_wasTruncatedAtCapture",
    ]

    // MARK: - The deploy marker (owner-attested)

    /// The build at which the Production CloudKit schema was last promoted.
    ///
    /// Build 1867. Every promotion since #488 is recorded here. Issue #488's closing comment — *"Resolved by
    /// deploying the missing CloudKit schema"* (2026-07-26) — brought Production level with the
    /// build-35 additions. The second, the same day, promoted `CD_ExportHistoryEntry` and its six
    /// fields for Wave R-2a. The third (2026-07-31) promoted `CD_WorkingCorpus` and its nine fields
    /// for M-1 — again after a Development build saved a real record, since CloudKit creates a
    /// record type only when one is first written, the trap that made #488 possible. The fourth
    /// (also 2026-07-31) promoted `CD_WorkingCorpus`'s two typed capture-truncation fields, which
    /// are what let four corpus-scoped sentences stop asserting completeness they could not know —
    /// a `String` cannot be tested in a `guard`, and parsing one to recover a boolean fails open.
    /// The fifth (2026-08-01, build 37) promoted M-2's seven `CD_SearchHistoryEntry` fields, which
    /// are what let a recorded search be reproduced: the expression it executed, the scope it ran
    /// under, the indexed-volume denominator, and a count that distinguishes a total from a floor.
    /// The sixth (2026-08-01, build 37) promoted `CD_Collection.CD_includeMethodAppendix`. The
    /// seventh (2026-08-08, build 40) promoted `CD_SavedSearch.CD_parametersData` — one field that
    /// ends the SavedSearch field-drop class outright (#756), rather than the eight columns an
    /// enumerate-the-fields fix would have cost and re-cost. The eighth (2026-08-26, build 43
    /// line) promoted the reserved batch in one step — 41 identifiers: Archive Visits Phase 2's
    /// three plan record types (32), W-4's `CD_DocumentClassificationOverride` (7), and W-5's two
    /// `CD_SavedSearch` fields — the deliberate one-Dashboard-visit block the owner reserved when
    /// Phase 2 shipped its schema ahead of its deploy. The ninth (2026-09-03, build 44) promoted
    /// eight of R-5 P3b-2's ten identifiers — it was recorded as nine, and #1531 found the one it
    /// missed — and the tenth (2026-09-13, build 47) promoted #1275's rich-text note body and the
    /// reader's synced tag and project order. The eleventh (2026-09-28, build 48 current)
    /// deployed `CD_GeneratedSummary.CD_sourceContentHash`, the identifier the ninth had missed,
    /// and ended the #1531 outage; what else it carried was not read. It changed nothing in the
    /// inventory, so the baseline below did not move. The twelfth (2026-10-02, build 49) deployed
    /// fifteen fields the inventory had attested since 2026-07-26 and 2026-08-26 and Production
    /// had never held, found by the first read of `Scripts/check_cloudkit_schema.py`; that read
    /// has passed since, so from build 49 this marker is checked rather than only attested. The
    /// thirteenth (2026-11-29, build 1863) deployed 1.1's 21 identifiers, L43's, L48's and L47's,
    /// before the second early build was archived, since a TestFlight build talks to Production;
    /// the live read after it passed. The fourteenth (2027-01-01) deployed the two fields of the
    /// version after 1.1.1, L193's `CD_Collection.CD_numbersDocuments` and L207's
    /// `CD_SyncedPreferences.CD_highlightNamesJSON`, and the read after it passed too. The project's
    /// build number was still 1867 that day, 1.1.1's, so a build that can write them has a higher one.
    static let deployedThroughBuild = "1867"

    /// The date of that promotion, for the Settings row and for anyone reading the CloudKit
    /// Console's history alongside this file.
    static let deployedOn = "2027-01-01"

    /// ``deployedOn`` as a reader reads a date, "January 1, 2027" (L174), for the Settings row and its screen. The sync
    /// log and the copied report keep the marker's own form.
    ///
    /// - Parameter locale: The locale to write it in; the user's own unless a test passes one.
    /// - Returns: The date, or the marker itself if it's no date.
    static func deployedDay(locale: Locale = .autoupdatingCurrent) -> String {
        guard let day = try? Date(deployedOn, strategy: .iso8601.year().month().day()) else { return deployedOn }
        return day.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: locale, timeZone: .gmt))
    }

    /// How many identifiers **this build mirrors that are attested deployed**. Pinned by the
    /// test against `installedIdentifiers.count - identifiersAwaitingDeploy.count`, so the
    /// baseline cannot drift from the inventory unnoticed.
    ///
    /// ## R-2b changed what this number is a claim ABOUT, and the difference matters
    /// It fell 234 → 219 without a Production deploy, which every previous change to it
    /// implied. That is correct, because **CloudKit Production schema is append-only**: a
    /// record type cannot be deleted from it. Retiring `ResearchSession`/`SessionEvent` stops
    /// the app mirroring them; the 15 identifiers stay in Production for ever, orphaned and
    /// harmless, carrying whatever rows users' devices already pushed.
    ///
    /// So this is a SUBSET claim — every identifier this build mirrors is deployed — not an
    /// equality claim about Production's contents. A future ADDITION still needs the full R-7
    /// checklist; a future removal needs only this number and the digest, and must NOT bump
    /// `deployedThroughBuild`, which would assert a promotion that never happened.
    static let deployedIdentifierCount = 294

    /// SHA-256 (hex) of the newline-joined deployed baseline. The count alone would not catch a
    /// rename, an add-and-remove in the same change, or a paste that dropped one line and gained
    /// another.
    static let deployedIdentifierDigest =
        "b04797ef29b320c71a5f9272fc32467582175f57b3595bc01b8a3f6892f1f9a9"

    /// Identifiers present in this build that have **not** been promoted to Production.
    ///
    /// Empty means the Production schema matches this build. Non-empty means CloudKit will reject
    /// records carrying them — the #488 failure mode — and the app says so at launch and in
    /// Settings ▸ Data & Recovery.
    ///
    /// **This list is also an interlock, not only a notice.** `ResearchTrailMigration` — retired in
    /// R-2b (PR #981) — consulted it before running, because that pass wrote replacements and
    /// deleted their sources in one call: CloudKit would take the deletions and reject the writes,
    /// and the data would be gone on the next device. No pass in the tree does that today, and
    /// anything that both writes an undeployed type and destroys its source must consult this the
    /// same way. R-5 P3b-2's review reconcile deliberately does not qualify: it writes a ledger row
    /// and destroys nothing, so an undeployed row costs a failed upload and no data.
    ///
    /// Populated by the developer who changes the schema; cleared by whoever runs
    /// CloudKit Dashboard → Schema → **Deploy Schema Changes to Production**.
    ///
    /// **Wave R-2b** removed `ResearchSession`/`SessionEvent` — 15 identifiers — and added
    /// nothing, so this list is untouched by it. A removal cannot await a deploy: there is no
    /// Production change to promote (the schema is append-only), and the two types' identifiers
    /// remain in Production unmirrored. See `deployedIdentifierCount` for what that does to the
    /// baseline's meaning.
    static let identifiersAwaitingDeploy: [String] = [
        // Empty since the FOURTEENTH promotion (2027-01-01), which carried the two of the version after 1.1.1: L193's
        // `CD_Collection.CD_numbersDocuments` and L207's `CD_SyncedPreferences.CD_highlightNamesJSON`.
        // The THIRTEENTH (2026-11-29, build 1863) carried 1.1's twenty-one before the second
        // early build was archived: L43's seven Collections facts (`CD_Collection`'s citationStyle,
        // defaultIncludeRelatedDocuments, labelsJSON and opening, `CD_CollectionEntry`'s dateLine and headnoteDefault, and
        // `CD_GeneratedSummary.CD_writerName`), L48's two page choices (`CD_Collection`'s documentBreak and
        // pageNumbersInWord), and L47's `CD_CollectionTemplate` with its eleven fields.
        // The TENTH (2026-09-13, build 47) carried #1275's two identifiers: `CD_ResearchNote.CD_richText` and
        // `CD_SyncedPreferences.CD_listOrderJSON`.
        // The NINTH (2026-09-03, build 44) was recorded as carrying nine of R-5 P3b-2's ten
        // identifiers and carried eight: `CD_GeneratedSummary.CD_sourceContentHash` reached
        // Production only with the ELEVENTH (2026-09-28), after #1531. It was never listed here in
        // between, which is why nothing in the app said so. The tenth of those ten moved to
        // ``identifiersAwaitingWriter`` below, because no deploy is possible for it.
    ]

    /// Identifiers this build mirrors that **cannot be deployed yet, because nothing writes them**.
    ///
    /// ## Why this is a separate list, and not a footnote on the one above
    /// CloudKit materialises a field from the **first record that carries a non-nil value**. An
    /// optional property no code path ever populates therefore cannot appear in the Development
    /// schema, and cannot be promoted: there is nothing to press the button on. Listing such an
    /// identifier as *awaiting deploy* produced a launch warning whose own remedy — "CloudKit
    /// Dashboard → Schema → Deploy Schema Changes to Production" — the owner could not follow, on
    /// every launch, indefinitely.
    ///
    /// That is worse than untidy. #488's whole value is that the warning means **act now**; a
    /// permanent instance nobody can act on teaches the reader to scroll past it, including on the
    /// day a genuinely deployable identifier appears. Four phases (P3b-4 through P3b-7) shipped with
    /// this one pending, each declining to mint a writer because doing so costs a Production
    /// promotion — so it was the steady state, not a transient one.
    ///
    /// ## The obligation this list carries
    /// An entry here is still a schema commitment. Whichever phase adds the first writer must
    /// exercise it on a Development build and promote it **before shipping** — at which point the
    /// identifier moves to ``identifiersAwaitingDeploy`` and then into the baseline, by the usual
    /// checklist. `deployedBaseline` subtracts this list too, so nothing here is ever counted as
    /// deployed.
    ///
    /// No test can catch a missing writer: the identifier is a real member of the inventory either
    /// way. What the split does is stop the report from claiming an action exists when it does not.
    static let identifiersAwaitingWriter: [String] = [
        // R-5 P3b-2's tenth identifier. Every writer in this build records a `document`-grain row
        // whose `annotationId` is nil — verified at R-1g: `AnnotationReview.annotationId` is
        // `UUID? = nil` and the two call sites (`VolumeUpdateReviewSection`,
        // `DocumentChangeReviewSheet`) both pass `kind: .document` without it.
        "CD_AnnotationReview.CD_annotationId",
    ]

    /// Inventory identifiers that name the TO-MANY side of a relationship, which CloudKit is not
    /// expected to hold as a field (#1531's release gate).
    ///
    /// `NSPersistentCloudKitContainer` stores a one-to-many relationship on its to-one side: each
    /// `ArchiveVisitDocument` record carries `CD_plan`, naming its plan's record, and the plan's own
    /// record has no `CD_documents` to carry. ``mirroredIdentifiers(of:)`` lists every stored
    /// property, relationships included, so these three are in ``installedIdentifiers`` all the same.
    /// `Scripts/check_cloudkit_schema.py` reads this list so that it does not REQUIRE them of
    /// Production (it reports them either way), and `CloudKitSchemaInventoryTests` derives the list
    /// from the live `Schema`, so a new to-many relationship cannot be missed. Not measured against
    /// an exported Production schema: no management token was saved on the machine that wrote it.
    static let identifiersNotStoredAsFields: [String] = [
        "CD_ArchiveVisitPlan.CD_documents",
        "CD_ArchiveVisitPlan.CD_targets",
        "CD_Collection.CD_documentEntries",
    ]

    // MARK: - Derived state

    /// `true` when nothing in this build is waiting for a Production deploy.
    ///
    /// ``identifiersAwaitingWriter`` deliberately does **not** count against this. Those identifiers
    /// cannot be deployed at all until something writes them, so treating them as an outstanding
    /// deploy reports a failure against an action nobody can take. They are surfaced by
    /// ``logDeployStateIfNeeded()`` on their own line, without the #488 remedy.
    static var isProductionSchemaCurrent: Bool { identifiersAwaitingDeploy.isEmpty }

    /// The identifiers the Production schema is attested to carry: the installed set minus
    /// whatever is still awaiting a deploy **and** whatever is awaiting a writer.
    ///
    /// **Both subtractions are load-bearing.** Splitting the pending list at R-1g would otherwise
    /// have moved an identifier out of the subtrahend and into the baseline — silently converting
    /// "not deployed" into a claim that it was, which is exactly the attestation this file exists to
    /// make explicit. The count and digest are unchanged by the split, and a test asserts that.
    static var deployedBaseline: [String] {
        let pending = Set(identifiersAwaitingDeploy).union(identifiersAwaitingWriter)
        return installedIdentifiers.filter { !pending.contains($0) }
    }

    /// How many `@Model` types this build mirrors — the count the version-history block in
    /// `ModelContainer+FRUS.swift` used to carry by hand, and got wrong (it said 16 for a list of
    /// 18). Derived from the inventory so it can no longer drift.
    static var recordTypeCount: Int {
        installedIdentifiers.filter { !$0.contains(".") }.count
    }

    /// How many mirrored **fields** this build carries — the inventory minus its record-type
    /// rows. Kept distinct from `installedIdentifiers.count`, which counts both and would
    /// overstate the field total by the number of record types.
    static var fieldCount: Int { installedIdentifiers.count - recordTypeCount }

    // MARK: - Reading a live schema

    /// The CloudKit identifiers a `Schema` mirrors: one `CD_<Entity>` per entity plus one
    /// `CD_<Entity>.CD_<property>` per stored, non-transient property, sorted.
    ///
    /// Prefers each property's `originalName` — the persisted Core Data name, which is what
    /// CloudKit mirrors — so a future `@Attribute(originalName:)` rename reports the name the
    /// server actually holds rather than the Swift one. **Measured, not assumed:** SwiftData
    /// leaves `originalName` an empty string unless a rename is declared, so an empty value falls
    /// back to `name`. Without that fallback every field in this app reads as `CD_`.
    ///
    /// Called by the test suite, not at launch; see the type's "Cost at launch" note.
    static func mirroredIdentifiers(of schema: Schema) -> [String] {
        var identifiers: [String] = []
        for entity in schema.entities {
            let recordType = "CD_\(entity.name)"
            identifiers.append(recordType)
            for property in entity.properties where !property.isTransient {
                let field = property.originalName.isEmpty ? property.name : property.originalName
                identifiers.append("\(recordType).CD_\(field)")
            }
        }
        return identifiers.sorted()
    }

    /// SHA-256 hex digest of a newline-joined identifier list. Stable across runs and platforms,
    /// which is what makes it usable as a checked-in baseline.
    static func digest(of identifiers: [String]) -> String {
        let joined = identifiers.joined(separator: "\n")
        let hash = SHA256.hash(data: Data(joined.utf8))
        return hash.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - The startup signal

    /// The startup line specified in the build-28 plan and never built until Wave R-7.
    ///
    /// Called from `makeFRUSContainer()` on the CloudKit-enabled path only — a local-only or
    /// test-host container never talks to CloudKit, so its deploy state is not a fact about
    /// anything. Deliberately **not** `#if DEBUG` in the pending case: an undeployed schema is a
    /// release defect, and the console of a TestFlight device is where it would otherwise have to
    /// be noticed.
    static func logDeployStateIfNeeded() {
        guard !isProductionSchemaCurrent else {
            #if DEBUG
            print("[CloudKitSchema] Production schema current — deployed through build "
                  + "\(deployedThroughBuild) (\(deployedOn))")
            // Reported at a lower key and DEBUG-only, because there is no action to take: these
            // cannot be promoted until something writes them. Saying so beats saying nothing —
            // the commitment is still outstanding — but it is not the #488 warning.
            if !identifiersAwaitingWriter.isEmpty {
                print("[CloudKitSchema] Reserved, awaiting a first writer (no deploy possible): "
                      + identifiersAwaitingWriter.joined(separator: ", "))
            }
            #endif
            return
        }
        print("[CloudKitSchema] ⚠️  The installed model set is NEWER than the deployed CloudKit "
              + "schema. Last deploy: build \(deployedThroughBuild) (\(deployedOn)).")
        print("[CloudKitSchema] ⚠️  Awaiting Production deploy: "
              + identifiersAwaitingDeploy.joined(separator: ", "))
        print("[CloudKitSchema] ⚠️  Records carrying these will fail to sync (this is #488). "
              + "CloudKit Dashboard → Schema → Deploy Schema Changes to Production.")
    }
}
