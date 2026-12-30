// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import FRUSExplorer

// MARK: - VolumeUpdateReviewTests

/// The per-volume arithmetic behind the storage hubs' post-update summary (design §5.5), and the
/// mount-parity scan that keeps the section shared between the two hand-maintained hubs.
///
/// Version history:
///   1.0 — R-5 P2: initial implementation
///   1.1 — #1915 (L24): P3b-1's scan follows the launch's summary push into
///          `GeneratedSummary.reconcileSummaryText`, which Import from JSON runs too
///   1.2 — 2026-12-18 (row L139, #2229): the summary and the volume line agree with each count at one, and the summary
///          says none of the reader's documents in words (the owner's answers 668 and 669)
///   1.3 — 2026-12-28 (row L186, #2356): what an update added is in no count of what changed, and what the section says of it
@Suite("Volume update review — the hub's per-volume change set")
struct VolumeUpdateReviewTests {

    private func row(_ volumeId: String, _ documentId: String, kind: String?,
                     stamped: Bool = true, reviewed: Bool = false) -> IndexingPipeline.DocumentRevision {
        IndexingPipeline.DocumentRevision(
            volumeId: volumeId, documentId: documentId, contentHash: "c", bodyHash: "b",
            changedAt: stamped ? "2026-09-03T12:00:00Z" : nil, changeKind: kind,
            reviewedAt: reviewed ? "2026-09-03T13:00:00Z" : nil)
    }

    @Test("Counts split annotated documents by kind, against the volume's whole change set")
    func countsPerVolume() {
        let revisions = [
            row("v1", "d1", kind: "body"),
            row("v1", "d2", kind: "apparatus"),
            row("v1", "d3", kind: "vanished"),
            row("v1", "d4", kind: "body"),          // not annotated: counts in changed only
            row("v1", "d5", kind: "apparatus"),     // not annotated
        ]
        let summaries = VolumeUpdateReview.summaries(
            revisions: revisions, annotatedKeys: ["v1/d1", "v1/d2", "v1/d3", "v9/d1"])
        #expect(summaries == [
            .init(volumeId: "v1", changedDocuments: 5, annotatedDocuments: 3,
                  body: 1, apparatus: 1, vanished: 1)
        ])
        #expect(VolumeUpdateReview.totals(of: summaries)
                == .init(changedDocuments: 5, volumes: 1, annotatedDocuments: 3))
    }

    @Test("Unstamped and reviewed rows are not changes")
    func unstampedAndReviewedAreSilent() {
        let revisions = [
            row("v1", "d1", kind: nil, stamped: false),
            row("v1", "d2", kind: "body", reviewed: true),
            row("v2", "d1", kind: "body"),
        ]
        let summaries = VolumeUpdateReview.summaries(revisions: revisions,
                                                     annotatedKeys: ["v1/d1", "v1/d2", "v2/d1"])
        #expect(summaries.map(\.volumeId) == ["v2"])
        #expect(summaries[0].annotatedDocuments == 1)
    }

    /// The rows as the table holds them, where the pipeline's own read has left the added ones out already.
    @Test("A document an update added is counted among no volume's changes, with the reader's research on it or without")
    func addedDocumentsAreNoChange() {
        let revisions = [row("v1", "d1", kind: "body"), row("v1", "d2", kind: "added"), row("v1", "d3", kind: "added"),
                         row("v2", "d1", kind: "added")]
        #expect(revisions.map(\.recordsAddition) == [false, true, true, true])
        #expect(!row("v1", "d2", kind: "added", stamped: false).recordsAddition)
        #expect(row("v1", "d2", kind: "added", reviewed: true).recordsAddition, "a review doesn't take it out of the volume")
        let summaries = VolumeUpdateReview.summaries(revisions: revisions, annotatedKeys: ["v1/d1", "v1/d2", "v2/d1"])
        #expect(summaries == [.init(volumeId: "v1", changedDocuments: 1, annotatedDocuments: 1, body: 1, apparatus: 0, vanished: 0)],
                "v2 only gained a document, so nothing in it changed")
    }

    @Test("The new documents' lines agree with their count, and group a count past 999")
    func newDocumentsLines() {
        #expect(NewDocumentsCopy.count(1) == "1 new document")
        #expect(NewDocumentsCopy.count(47) == "47 new documents")
        #expect(NewDocumentsCopy.count(1_078) == "\(1_078.formatted()) new documents")
        #expect(NewDocumentsCopy.added(1) == "A volume update added this document.")
        #expect(NewDocumentsCopy.added(47) == "A volume update added these 47 documents.")
        #expect(NewDocumentsCopy.added(50, by: 2) == "Volume updates added these 50 documents.")
    }

    /// The fixture is built so that ONLY the full three-key order yields it: `vA` has the most
    /// annotated documents but the fewest changed; `vB` and `vC` tie on annotated and differ on
    /// changed; `vC` and `vD` tie on both and differ only by id — and every id-only sort would
    /// put `vA` first by accident, so the ids are chosen to sort the other way.
    @Test("Ordering is annotated desc, then changed desc, then volume id — a total order")
    func totalOrder() {
        let revisions = [
            row("vD", "d1", kind: "body"), row("vD", "d2", kind: "body"),
            row("vC", "d1", kind: "body"), row("vC", "d2", kind: "body"),
            row("vB", "d1", kind: "body"), row("vB", "d2", kind: "body"), row("vB", "d3", kind: "body"),
            row("vA", "d1", kind: "body"),
        ]
        let annotated: Set<String> = ["vA/d1", "vB/d1", "vC/d1", "vD/d1"]
        // vA: annotated 1, changed 1. vB: 1, 3. vC: 1, 2. vD: 1, 2.
        // Make vA win on annotated by giving it a second annotated change.
        let more = revisions + [row("vA", "d2", kind: "apparatus")]
        let summaries = VolumeUpdateReview.summaries(revisions: more,
                                                     annotatedKeys: annotated.union(["vA/d2"]))
        #expect(summaries.map(\.volumeId) == ["vA", "vB", "vC", "vD"])
        #expect(summaries.map(\.annotatedDocuments) == [2, 1, 1, 1])
        #expect(summaries.map(\.changedDocuments) == [2, 3, 2, 2])
    }

    @Test("A volume whose changes touch nothing annotated is listed last, not dropped")
    func unannotatedVolumeIsListedLast() {
        let summaries = VolumeUpdateReview.summaries(
            revisions: [row("v1", "d1", kind: "body"), row("v2", "d1", kind: "body")],
            annotatedKeys: ["v2/d1"])
        #expect(summaries.map(\.volumeId) == ["v2", "v1"])
        #expect(summaries[1].annotatedDocuments == 0)
        #expect(summaries[1].changedDocuments == 1)
    }

    @Test("Nothing in, nothing out")
    func empty() {
        #expect(VolumeUpdateReview.summaries(revisions: [], annotatedKeys: ["v1/d1"]).isEmpty)
        #expect(VolumeUpdateReview.totals(of: []) == .init(changedDocuments: 0, volumes: 0, annotatedDocuments: 0))
    }

    // MARK: - The section's sentences (statics on a View, hence main-actor)

    @Test("The volume line omits zero parts rather than printing them")
    @MainActor
    func volumeDetailOmitsZeroParts() {
        let onlyApparatus = VolumeUpdateReview.VolumeSummary(
            volumeId: "v1", changedDocuments: 5, annotatedDocuments: 2, body: 0, apparatus: 2, vanished: 0)
        #expect(VolumeUpdateReviewSection.volumeDetail(onlyApparatus)
                == "2 of 5 changed documents carry your research: 2 with changed footnotes, source note, or heading.")
        let allThree = VolumeUpdateReview.VolumeSummary(
            volumeId: "v1", changedDocuments: 4, annotatedDocuments: 3, body: 1, apparatus: 1, vanished: 1)
        #expect(VolumeUpdateReviewSection.volumeDetail(allThree)
                == "3 of 4 changed documents carry your research: 1 with changed text, 1 with changed footnotes, source note, or heading, 1 no longer in the volume.")
        let unknownKind = VolumeUpdateReview.VolumeSummary(
            volumeId: "v1", changedDocuments: 2, annotatedDocuments: 1, body: 0, apparatus: 0, vanished: 0)
        #expect(VolumeUpdateReviewSection.volumeDetail(unknownKind)
                == "1 of 2 changed documents carries your research.", "one document agrees with its verb (row L139)")
    }

    @Test("The summary sentence carries the three totals in order")
    @MainActor
    func summaryDetailCarriesTotals() {
        let t = VolumeUpdateReview.Totals(changedDocuments: 12, volumes: 3, annotatedDocuments: 4)
        #expect(VolumeUpdateReviewSection.summaryDetail(t)
                == "12 documents changed in 3 updated volumes. 4 of them carry your research.")
    }

    /// Row L139 (#2229): "1 documents changed in 1 updated volumes. 1 of them carry your research." At one, each count's
    /// noun and verb agree with it and one changed document is "it" (the owner's answer 668); none of the reader's is
    /// said in words rather than "0 of them" (answer 669).
    @Test("The summary sentence agrees with each count at one, and says none in words")
    @MainActor
    func summaryDetailAtOneAndNone() {
        typealias Totals = VolumeUpdateReview.Totals
        #expect(VolumeUpdateReviewSection.summaryDetail(Totals(changedDocuments: 1, volumes: 1, annotatedDocuments: 1))
                == "1 document changed in 1 updated volume. It carries your research.")
        #expect(VolumeUpdateReviewSection.summaryDetail(Totals(changedDocuments: 1, volumes: 1, annotatedDocuments: 0))
                == "1 document changed in 1 updated volume. It doesn’t carry your research.")
        #expect(VolumeUpdateReviewSection.summaryDetail(Totals(changedDocuments: 12, volumes: 3, annotatedDocuments: 0))
                == "12 documents changed in 3 updated volumes. None of them carry your research.")
        #expect(VolumeUpdateReviewSection.summaryDetail(Totals(changedDocuments: 12, volumes: 3, annotatedDocuments: 1))
                == "12 documents changed in 3 updated volumes. 1 of them carries your research.")
        let big = 12_067.formatted()
        #expect(VolumeUpdateReviewSection.summaryDetail(Totals(changedDocuments: 12_067, volumes: 1, annotatedDocuments: 12_067))
                == "\(big) documents changed in 1 updated volume. \(big) of them carry your research.")
    }

    // MARK: - Mount parity (a source scan, and it says so)

    private static func source(_ relative: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("FRUSExplorer/\(relative)"), encoding: .utf8)
    }

    @Test("Both hubs mount VolumeUpdateReviewSection, and neither re-declares its copy")
    func bothHubsMountTheSharedSection() throws {
        for hub in ["Settings/VolumesStorageHubView.swift", "Settings/MacVolumesStorageHub.swift"] {
            let s = try Self.source(hub)
            #expect(s.contains("VolumeUpdateReviewSection()"),
                    "\(hub) must mount the shared section — a per-hub copy is the drift #900 exists to prevent")
            #expect(!s.contains("settings.updateReview."), "\(hub) must not carry the section's strings")
        }
    }

    /// The Research filter's three arms — the sidebar row, the document list, the empty state —
    /// each switch on `.updated`. A scan, not a behaviour test: the aggregation and the change line
    /// are pinned above through the real functions; this only says the case reaches every arm.
    @Test("ResearchView wires the .updated case through its sidebar, list, and empty state")
    func researchViewWiresUpdated() throws {
        let s = try Self.source("Research/ResearchView.swift")
        #expect(s.contains("sidebarRow(.updated)"), "the sidebar row")
        #expect(s.contains("\"research.sidebar.updated\""), "the sidebar row's label")
        #expect(s.contains("\"research.list.updated\""), "the list title")
        #expect(s.contains("\"research.empty.noDocs.updated\""), "the empty state")
        #expect(s.contains("unreviewedDocumentRevisions()"), "the filter reads the pipeline's unreviewed rows")
        #expect(s.contains("allAnnotatedKeys.intersection(unreviewedRevisions.keys)"), "the filter is the intersection")
    }

    /// R-5 P3's mounts: the review sheet from both twins' banners and from the Research row, the
    /// hub's per-volume stamp, and the widened repaint signature. A scan, and it says so.
    @Test("P3 mounts: both twins open the review sheet, Research offers it, the hub stamps, the web view compares signatures")
    func p3Mounts() throws {
        for twin in ["DocumentView/DocumentView.swift", "App/MacDocumentView.swift"] {
            let s = try Self.source(twin)
            #expect(s.contains("DocumentChangeReviewSheet(volumeId: entry.volumeId"), "\(twin) must present the shared sheet")
            #expect(s.contains("onReview:"), "\(twin) must give the banner its Review control")
            #expect(s.contains("appState.revisionReviewToken"), "\(twin) must reload on a review write")
        }
        let research = try Self.source("Research/ResearchView.swift")
        #expect(research.contains("\"research.action.reviewChanges\""))
        #expect(research.contains("DocumentChangeReviewSheet(volumeId: entry.volumeId"))
        #expect(research.contains("appState.revisionReviewToken"))
        let hub = try Self.source("Settings/VolumeUpdateReviewSection.swift")
        #expect(hub.contains("markVolumeRevisionsReviewed(volumeId:"))
        #expect(hub.contains(".confirmationDialog("), "the volume-grain stamp must confirm first")
        let web = try Self.source("TEI/FRUSDocumentWebView.swift")
        #expect(web.contains("lastHighlightSignature") && !web.contains("lastHighlightIds"))
    }

    /// P3b-1's wiring, as a scan: the Erase-only clear, the vanished-row routing, the two FTS pushes
    /// through the selection, and the export sheet's revision lookup.
    @Test("P3b-1 wiring: Erase-only clear, vanished rows route to the sheet, both pushes select, export consults revisions")
    func p3b1Wiring() throws {
        // The Erase-only clear: inside performReset's body, on a live line, AFTER resetLocalData.
        let settings = try Self.source("Settings/SettingsView.swift")
        let bodyStart = try #require(settings.range(of: "private func performReset()")).upperBound
        let bodyEnd = settings.range(of: "\n    }\n", range: bodyStart..<settings.endIndex)?.upperBound ?? settings.endIndex
        let liveLines = settings[bodyStart..<bodyEnd].split(separator: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
        let resetLine = try #require(liveLines.firstIndex { $0.contains("ResetService.resetLocalData(") })
        let clearLine = try #require(liveLines.firstIndex { $0.contains("clearDocumentRevisions()") })
        #expect(clearLine > resetLine, "the clear must follow the index wipe")
        let reset = try Self.source("Settings/ResetService.swift")
        #expect(!reset.contains("clearDocumentRevisions"), "Reset This Device must keep the baselines")
        let research = try Self.source("Research/ResearchView.swift")
        #expect(research.contains("case .reviewSheet:\n            reviewEntry = entry\n            return"))
        #expect(research.contains("vanishedDocumentKeys()"))
        let app = try Self.source("App/FRUSExplorerApp.swift")
        // Both pushes select. The library's is `GeneratedSummary.reconcileSummaryText` since L24 (#1915):
        // the launch and, since L173, a settled iCloud import run it here, and Import from JSON runs it
        // too. A volume's is the pass's own since L173, by the selection `StoredUserContent` makes beside
        // the pipeline's initialiser; until then a download's hook made it here.
        #expect(!app.contains("GeneratedSummary.newestNonDraftPerDocument("))
        #expect(!app.contains("GeneratedSummary.draftOnlyDocuments("))
        #expect(app.components(separatedBy: "GeneratedSummary.reconcileSummaryText(").count - 1 == 2,
                "the launch's push and a settled import's must run the shared pass")
        let stored = try Self.source("Search/IndexingPipeline+App.swift")
        #expect(stored.contains("in GeneratedSummary.newestNonDraftPerDocument(summaries)"),
                "a pass must put back a document's newest summary that is not a draft")
        let summary = try Self.source("Models/GeneratedSummary.swift")
        let passStart = try #require(summary.range(of: "static func reconcileSummaryText(")).upperBound
        let pass = summary[passStart...].prefix(1_600)
        #expect(pass.contains("newestNonDraftPerDocument(all)") && pass.contains("draftOnlyDocuments(all)"),
                "the shared pass must push the newest non-draft summary and clear draft-only documents")
        let importer = try Self.source("Export/ResearchDataImporter.swift")
        #expect(importer.contains("GeneratedSummary.reconcileSummaryText("),
                "an import that writes summaries must run the same pass")
        // Through `markVolumeUnindexed` since #1526, so a re-read of the index in flight keeps it.
        #expect(app.contains("appState.markVolumeUnindexed(volumeId)\n                        // R-5 P3b-1"), "removal must signal the readers")
        let export = try Self.source("Collections/CollectionExportSheet.swift")
        #expect(export.contains("ExcerptVerifier.upgradingVanished(outcomes, changeKinds: changeKinds)"))
    }

    /// R-5 P3b-4. Every claim here is about a CALL the sheet makes, not about a string in the
    /// file: the pure rules are pinned by `ExcerptReviewTests`, and a sheet that computed the right
    /// answer and never called them would pass every one of those tests.
    ///
    /// The `upgradingVanished` line is the one that matters most. Without it a quotation on a
    /// document an update removed reads "this volume is not on this device" — the exact Q-7 (g)
    /// misreport P3b-1 fixed on the export path, and this sheet is the only route a vanished
    /// document has.
    @Test("P3b-4 wiring: the sheet checks quotations through the shipped rules, and the parse gate admits them")
    func p3b4Wiring() throws {
        let sheet = try Self.source("DocumentView/DocumentChangeReviewSheet.swift")
        // The verifier, then the vanished upgrade, then the sentences — through the shipped types.
        #expect(sheet.contains("ExcerptVerifier.verify(pairs.map(\\.1), bodyTexts: bodies)"),
                "the sheet must run the export check, not a private comparison")
        // The ARGUMENT, not just the call: `upgradingVanished(outcomes, changeKinds: [:])` compiles,
        // reads as wired, and re-opens the exact Q-7 (g) misreport. The sibling pin on the export
        // sheet at the top of this file has always named its arguments for the same reason.
        #expect(sheet.contains("""
        let upgraded = ExcerptVerifier.upgradingVanished(
            outcomes, changeKinds: ["\\(volumeId)/\\(documentId)": revision?.changeKind ?? ""])
"""),
                "the vanished upgrade must be fed this document's own recorded change kind")
        // ONE call, not two: composing the finding and the capture line in the view is what
        // produced a vanished row saying "nothing to check against" above "captured from an
        // earlier version". `ExcerptReview.lines` owns the pairing and is tested on it.
        #expect(sheet.contains("ExcerptReview.lines(outcome: $0,"),
                "the row must compose through the tested entry point")
        #expect(sheet.contains("storedVersion: entry.excerptRenderingVersion,"),
                "design Q-7 (f): the stored version must be READ, which nothing did before P3b-4")
        #expect(!sheet.contains("ExcerptReview.captureLine("),
                "the view must not pair the two sentences itself")
        #expect(sheet.contains("ExcerptReview.isWarning(outcome)"),
                "only a genuine miss may colour as a warning")
        // The section is mounted, and the task runs the check.
        #expect(sheet.contains("if !excerpts.isEmpty { excerptsSection }"))
        #expect(sheet.contains("await verifyExcerpts()"))
        // The parse gate: without excerpts in it, `searchedVersion` is never computed for a
        // document carrying only quotations, so on the Research route — where `currentVersion` is
        // nil — the capture would be judged against the revision row's `bodyHash`, the INDEX's
        // copy, which can predate a re-download that has not been re-indexed yet.
        #expect(sheet.contains("guard !isVanished, !highlights.isEmpty || !excerpts.isEmpty else { return }"))
        // The rows are READS. A write here would be the first writer of the ledger's annotationId
        // and would cost a tenth CloudKit promotion against the design's "No deploy".
        let excerptSection = try #require(sheet.range(of: "// MARK: - Quotations (R-5 P3b-4)"))
        let sectionEnd = sheet.range(of: "/// The other annotations on the document",
                                     range: excerptSection.upperBound..<sheet.endIndex)?.lowerBound
            ?? sheet.endIndex
        let body = String(sheet[excerptSection.upperBound..<sectionEnd])
        #expect(!body.isEmpty, "the Quotations section must exist for this scan to mean anything")
        #expect(!body.contains("AnnotationReviewStore.record"), "an excerpt row must not write a ledger row")
        #expect(!body.contains("modelContext.delete"), "deletion belongs to the collection editor")
        #expect(!body.contains("HighlightReview.move"), "nothing renders from the anchors; a move would be invisible")

        // The rider, scoped to the control rather than the file: the Research sidebar's
        // per-collection number counts DISTINCT DOCUMENTS under the same kind rule, so it equals
        // the length of the list the row opens. It used to be `documentEntries.count` — every
        // entry of every kind — which counted headings and prose blocks as documents, and after
        // P3b-4 would additionally have counted an excerpt and its own document entry as two.
        let research = try Self.source("Research/ResearchView.swift")
        let countStart = try #require(research.range(of: "private var sortedCollectionsWithCounts:")).upperBound
        let countEnd = research.range(of: "\n    }\n", range: countStart..<research.endIndex)?.upperBound
            ?? research.endIndex
        let counter = String(research[countStart..<countEnd])
        // The behaviour is pinned by `ResearchDocumentAggregationTests.sidebarCountIsDistinctDocuments`;
        // this only checks the view reaches it, since a private computed property on a View cannot
        // be called from a test.
        #expect(counter.contains("ResearchDocumentAggregation.distinctDocumentKeys(in:"),
                "the sidebar count must go through the tested rule")
        #expect(!counter.contains("(collection.documentEntries ?? []).count"),
                "counting every entry of every kind names headings and prose blocks as documents")
    }

    /// R-5 P3b-5, design Q-11 (b) and (i). Both halves are CALLS, scoped to the control rather
    /// than to the file: the note-row title has its own pure test, and the rail's live-parse
    /// preference cannot be called from a test at all (a private computed property on a `View`),
    /// so a scan of the two sites it must reach is the only pin available.
    @Test("P3b-5 wiring: the sheet opens notes and tags, and the rail prefers the live parse")
    func p3b5Wiring() throws {
        let sheet = try Self.source("DocumentView/DocumentChangeReviewSheet.swift")
        // The editors are presented from INSIDE this sheet. Declaring them on any of the three
        // mounts would be a no-op that ghost-presents later: SwiftUI will not present an
        // ancestor's sheet over a descendant's.
        #expect(sheet.contains(".sheet(item: $noteToOpen) { request in"))
        #expect(sheet.contains("ResearchNoteEditorView("))
        #expect(sheet.contains("noteToEdit: request.note,"),
                "the editor must be handed the note carried by the item, never one re-derived")
        #expect(sheet.contains(".sheet(isPresented: $editingTags)"))
        #expect(sheet.contains("UserTagPickerSheet("))
        #expect(sheet.contains("initialTagIds: Set(tagAssignments.map(\\.tagId))"),
                "the picker must open on the tags this document already carries")
        // The rows that reach them.
        #expect(sheet.contains("noteToOpen = NoteEditorRequest(note: note)"))
        #expect(sheet.contains("editingTags = true"))
        // The plan route. One row per PLAN, resolved through `planId` rather than the back-
        // reference the model says is managed by its parent, and labelled only "open" — the editor
        // takes a whole plan and opens on its Targets tab with no way to focus a seed.
        #expect(sheet.contains(".sheet(item: $planToOpen) { plan in"))
        #expect(sheet.contains("ArchiveVisitEditorView(plan: plan)"))
        #expect(sheet.contains("FetchDescriptor<ArchiveVisitPlan>(predicate: #Predicate { $0.id == id })"),
                "the plan must be resolved by id, not read off the seed's parent back-reference")
        #expect(sheet.contains("document.review.other.openPlan %@"))
        // Scoped to the SHIPPED strings, not the file: the rationale comment three lines above the
        // control uses the same words to explain why the label may not say them, and a file-wide
        // scan matched that instead of a label.
        let shippedCopy = sheet.split(separator: "\n")
            .filter { $0.contains("defaultValue:") }
            .joined(separator: "\n")
        #expect(!shippedCopy.contains("show this document"),
                "no shipped label may promise the editor will focus the seeded document")
        #expect(shippedCopy.contains("Open the plan"))
        // The reworded footer is a NEW key: no String Catalog ships, so editing the old one in
        // place would have silently changed shipped copy.
        // Re-keyed again at P3b-7: the footer said the app "can only take you to them", which a
        // Summarize Again control makes false. Each re-key is a NEW key because no String Catalog
        // ships, so a defaultValue IS the shipped string.
        #expect(sheet.contains("document.review.other.footer.v3"))
        #expect(!sheet.contains("\"document.review.other.footer\","),
                "the superseded key must not still be emitted")
        #expect(!sheet.contains("\"document.review.other.footer.v2\","),
                "nor the one P3b-7 supersedes")

        let rail = try Self.source("DocumentView/ResearchRailView.swift")
        // Q-11 (i): the sentence and BOTH writes prefer the live parse. Fixing only the sentence
        // would leave a correct claim above a button that writes the stale value into the index.
        #expect(rail.contains("parsedIsEditorialNote: displayedParsedIsEditorialNote,"),
                "the FRUS-tags-this-as sentence must read the live parse")
        #expect(rail.contains("parsedIsEditorialNote: displayedParsedIsEditorialNote ?? override.parsedIsEditorialNote)"),
                "un-overriding must restore FRUS's CURRENT answer, not the one recorded at override time")
        #expect(rail.contains("parsedIsEditorialNote: displayedParsedIsEditorialNote ?? effective,"),
                "creating an override must freeze the live observation")
        #expect(rail.contains("vm.parsedIsEditorialNote ?? parsedIsEditorialNote"),
                "the live parse comes from the view model, never the index: once an override exists the index column IS the override")
        // Not snapshotted in `loadClassification`: that runs from `.task(id: entry.id)`, which does
        // not re-fire when the document finishes loading.
        #expect(!rail.contains("displayedParsedIsEditorialNote = "),
                "the live parse must be computed, not captured into state")

        // The SECOND Undo. Settings has no open document, so it re-derives the parse from the TEI
        // on disk — it cannot read the index, where the override has already been written. Fixing
        // only the rail would leave two buttons labelled "Restore FRUS's Classification" putting
        // back different values.
        let corrections = try Self.source("Settings/ClassificationCorrectionsView.swift")
        #expect(corrections.contains("DocumentClassificationOverrideStore.liveParsedIsEditorialNote("))
        #expect(corrections.contains("parsedIsEditorialNote: live ?? frozen.parsedIsEditorialNote)"))
        #expect(!corrections.contains("let restore = override.snapshot"),
                "the stale snapshot must no longer be the restore value")
        // The parse suspends, and this type's rule is that Undo re-fetches by id at action time —
        // another device can delete the override while the sheet is open. So VALUES cross the
        // await and the model is fetched again after it.
        #expect(corrections.contains("let frozen = override.snapshot"))
        #expect(corrections.contains("guard let current = (try? modelContext.fetch(descriptor))?.first else {"))
        #expect(corrections.contains("DocumentClassificationOverrideStore.remove(current, context: modelContext)"),
                "the removal must act on the RE-FETCHED row, never one held across the parse")
        // And the rule itself reads the TEI. Scoped to the FUNCTION, not the file: this file is
        // heavily doc-commented and a whole-file negative scan matches prose, which is the trap
        // recorded as "match a call, not a window".
        let model = try Self.source("Models/DocumentClassificationOverride.swift")
        let ruleStart = try #require(model.range(of: "static func liveParsedIsEditorialNote(")).lowerBound
        let ruleEnd = model.range(of: "\n    }\n", range: ruleStart..<model.endIndex)?.upperBound
            ?? model.endIndex
        let rule = String(model[ruleStart..<ruleEnd])
        #expect(rule.contains("return ast.isShapedAsEditorialNote"))
        #expect(!rule.contains("effectiveIsEditorialNote"),
                "the live-parse rule must not reach for the index column, which IS the override")
        #expect(!rule.contains("document_cache"))

        // The rail's live value has ONE producer, and it is write-only outside this feature: delete
        // the assignment and `displayedParsedIsEditorialNote` silently returns the frozen snapshot
        // forever while every assertion above still passes.
        let vm = try Self.source("DocumentView/DocumentViewModel.swift")
        #expect(vm.contains("parsedIsEditorialNote = ast.isShapedAsEditorialNote"),
                "the view model must record the RAW parse before the override reshapes the AST")
        let assign = try #require(vm.range(of: "parsedIsEditorialNote = ast.isShapedAsEditorialNote"))
        let reshape = try #require(vm.range(of: "ast = ast.applyingClassificationOverride("))
        #expect(assign.upperBound < reshape.lowerBound,
                "recording it AFTER the reshape would make the parse equal the override")
    }

    /// R-5 P3b-7, design Q-8 (b). The control is one CALL each, and the refusal beside it matters
    /// as much: the sheet states no per-summary standing, because none of the three available
    /// signals supports one.
    @Test("P3b-7 wiring: the sheet can summarize again, through the shared recipe, and judges nothing")
    func p3b7Wiring() throws {
        let sheet = try Self.source("DocumentView/DocumentChangeReviewSheet.swift")
        // L197 (#2422): through the document's run, which says its part and can be stopped, and which goes on to the
        // insert-only path the sheet called by itself until then (`SummaryRunTests.everyPlaceShowsTheRun`).
        #expect(sheet.contains("SummaryRuns.shared.start("),
                "the sheet must go through the shipped insert-only path")
        #expect(sheet.contains("SummarizationService.documentText(from: ast.nodes)"),
                "the input must be the SHARED recipe, not the index's space-joined body text")
        #expect(sheet.contains("SummarizationPrompt.resolve(preferredId: newest.promptId, in: modelContext)"),
                "another summary uses the newest one's own prompt, as both document surfaces do")
        // Its OWN key, not the document surfaces' shipped one: that string names a "Regenerate"
        // control, and this sheet's button says Summarize Again.
        #expect(sheet.contains("document.review.summarizeAgain.fallback %@"),
                "the sheet must warn before substituting a prompt, in its own control's words")
        #expect(!sheet.contains("summary.block.regenerate.fallback"),
                "reusing the document surfaces' key would name a control this sheet does not have")
        // SCOPED to the function: `markReviewed` bumps the same token on the same line, so a
        // file-wide scan matches that instead and the mutation survives. Verified by sweep.
        let againStart = try #require(sheet.range(of: "private func summarizeAgain(")).upperBound
        let againEnd = sheet.range(of: "\n    }\n", range: againStart..<sheet.endIndex)?.upperBound
            ?? sheet.endIndex
        let againBody = String(sheet[againStart..<againEnd])
        #expect(againBody.contains("appState.revisionReviewToken += 1"),
                "without the bump the reader closes the sheet onto a carousel missing the new summary")
        #expect(againBody.contains("SummaryRuns.shared.start("))
        #expect(againBody.contains("SummarizationPromptSnapshot(from: prompt)"),
                "the snapshot must be taken on the main actor: Resolution is not Sendable")

        // The control's own gates, scoped the same way. A vanished document has no text and never
        // will, so the control is absent rather than disabled.
        let gateStart = try #require(sheet.range(of: "private func canSummarizeAgain(")).upperBound
        let gateEnd = sheet.range(of: "\n    }\n", range: gateStart..<sheet.endIndex)?.upperBound
            ?? sheet.endIndex
        let gate = String(sheet[gateStart..<gateEnd])
        #expect(gate.contains("!isVanished"), "a vanished document has no text to summarize")
        #expect(gate.contains("AppleIntelligenceProvider.shared.isAvailable"))
        #expect(gate.contains("appState.summarizationService != nil"))
        #expect(gate.contains("resolution.prompt != nil"))
        #expect(gate.contains("!(summarizerText ?? \"\").isEmpty"))

        // The substitution warning is RENDERED, not merely present as a key.
        let controlStart = try #require(sheet.range(of: "private var summarizeAgainControl")).upperBound
        let controlEnd = sheet.range(of: "\n    }\n", range: controlStart..<sheet.endIndex)?.upperBound
            ?? sheet.endIndex
        let control = String(sheet[controlStart..<controlEnd])
        #expect(control.contains("if case .standardFallback(let p) = resolution {"),
                "the warning must be reachable — a mutation adding a false conjunct survived a key scan")
        // It never claims a per-summary standing, and never READS the field that would look like the
        // way to. Scoped to CODE, not prose: the control's own doc comment names the field four
        // times explaining why it is refused, and a file-wide scan matches that instead — the trap
        // this suite has now hit three phases running.
        let code = sheet.split(separator: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        #expect(!code.contains("sourceContentHash"),
                "P3b-7 refused to read the hash; a reader of it must handle three separate defeats")
        // And it writes no ledger row: that would mint the first non-nil annotationId and cost a
        // tenth Production promotion.
        // Scoped to CODE for the same reason as the scan above it — the doc comment explains at
        // length why no ledger row is written, so a file-wide negative would match the prose.
        #expect(!code.contains("AnnotationReviewStore.record(kind: .summary"))

        // The carousel is a snapshot array, so both twins must reload it when the token moves.
        for twin in ["DocumentView/DocumentView.swift", "App/MacDocumentView.swift"] {
            let s = try Self.source(twin)
            let start = try #require(s.range(of: "onChange(of: appState.revisionReviewToken)")).upperBound
            let end = s.range(of: "\n        }\n", range: start..<s.endIndex)?.upperBound ?? s.endIndex
            #expect(String(s[start..<end]).contains("reloadSummariesPreservingSelection(context: modelContext)"),
                    "\(twin) must reload the carousel, or a summary made in the sheet stays invisible")
            #expect(!String(s[start..<end]).contains("vm.loadSummaries(context: modelContext)"),
                    "the plain reload resets activeSummaryIndex, discarding the reader's position on every review write")
        }

        // A failure must outlive the sheet. Success already does — it signals by bumping a token
        // on `appState` — so without this the two halves are asymmetric and only failure is silent.
        #expect(againBody.contains("appState.summarizeAgainFailure = AppState.SummarizeAgainFailure("),
                "a Summarize Again that fails after Done must still reach the reader")
        for twin in ["DocumentView/DocumentView.swift", "App/MacDocumentView.swift"] {
            let s = try Self.source(twin)
            let start = try #require(s.range(of: "onChange(of: appState.summarizeAgainFailure)")).upperBound
            let end = s.range(of: "\n        }\n", range: start..<s.endIndex)?.upperBound ?? s.endIndex
            let body = String(s[start..<end])
            #expect(body.contains("failure.volumeId == entry.volumeId"),
                    "\(twin) must not show another document's failure")
            #expect(body.contains("failure.documentId == entry.documentId"))
            #expect(body.contains("summarizationError = failure.message"),
                    "\(twin) must route it to the surface Regenerate already uses")
            #expect(body.contains("appState.summarizeAgainFailure = nil"),
                    "\(twin) must clear it, or it re-shows on every later change")
        }

        // The footer does not promise a control the sheet may not be offering.
        #expect(sheet.contains("document.review.other.footer.noSummarizer.v3"),
                "five states hide the control; the footer needs wording for them")
        // Anchored on the footer closure, not on a fallback to the file head: the two wordings
        // must sit in the two arms of ONE gate, or the sheet promises a control it is not showing.
        let footerStart = try #require(sheet.range(of: "} footer: {")).upperBound
        let footerEnd = try #require(sheet.range(of: "document.review.other.footer.noSummarizer.v3",
                                                 range: footerStart..<sheet.endIndex)).upperBound
        let footer = String(sheet[footerStart..<footerEnd])
        #expect(footer.contains("if let resolution = summaryPrompt, canSummarizeAgain(resolution) {"),
                "the summarize-again wording must be behind the same gate as the control")
        #expect(footer.contains("} else {"), "and the other wording must be its else arm")

        // The order the prompt is read from is the order the carousel shows, and that rule is
        // pinned behaviourally where it lives (SummaryCarouselOrderTests).
        #expect(sheet.contains(".sorted(by: GeneratedSummary.ranksAbove)"),
                "liveSummaryRows must use the shared order, or `newest` is not the newest")

        // The text load waits for the revision. Without `loaded` in the key the task fires first,
        // `isVanished` is false because `revision` is nil, and a removed document parses its whole
        // volume for text no control will use.
        let keyStart = try #require(sheet.range(of: "private var summarizerTextKey")).upperBound
        let keyEnd = sheet.range(of: "\n    }\n", range: keyStart..<sheet.endIndex)?.upperBound
            ?? sheet.endIndex
        #expect(String(sheet[keyStart..<keyEnd]).contains("loaded"),
                "the vanished guard is dead unless the load re-runs once the revision arrives")

        // The four sites that build a summariser's input now share one function.
        let service = try Self.source("Summarization/SummarizationService.swift")
        #expect(service.contains("static func documentText(from nodes: [FRUSASTNode]) -> String"))
        for site in ["DocumentView/DocumentViewModel.swift", "Summarization/BackgroundSummarizationService.swift"] {
            let s = try Self.source(site)
            #expect(s.contains("SummarizationService.documentText(from:"), "\(site) must share the recipe")
            #expect(!s.contains(".joined(separator: \"\\n\\n\")"),
                    "\(site) must not keep a private copy of it")
        }
    }

    @Test("Both document-view twins mount DocumentChangeBanner and neither keeps a private banner")
    func bothTwinsMountTheSharedBanner() throws {
        for twin in ["DocumentView/DocumentView.swift", "App/MacDocumentView.swift"] {
            let s = try Self.source(twin)
            #expect(s.contains("DocumentChangeBanner(revision: revision,"), "\(twin) must mount the shared banner")
            #expect(!s.contains("staleHighlightBanner"), "\(twin) must not keep its pre-P2 private banner")
            #expect(!s.contains("highlight.stale.warning"), "\(twin) must not re-declare the banner's copy")
        }
    }

    /// #1510 review round 2. A whole-index pass marks a document it stops emitting `'vanished'` and
    /// stamps no change (`auxMarkVanishedRevisions`): index v63's left-out containers are still in
    /// their volumes' files and open by id. The banner over one says nothing of a removal, but with a
    /// stale highlight its hedge offers Review…, and a sheet that read the kind alone said the
    /// container was "no longer in the volume" and skipped the text load, so it could neither search
    /// for nor move a highlight on a document the reader had open.
    @Test("The review sheet treats a document as removed only where an update stamped the removal (#1510 review round 2)")
    func reviewSheetReadsRemovalFromTheStamp() throws {
        #expect(row("v", "d", kind: "vanished").recordsRemoval)
        #expect(row("v", "d", kind: "vanished", reviewed: true).recordsRemoval,
                "a review of the removal does not bring the document back")
        #expect(!row("v", "d", kind: "vanished", stamped: false).recordsRemoval,
                "a whole-index pass left it out of the index, not out of its file")
        #expect(!row("v", "d", kind: "body").recordsRemoval)
        #expect(!row("v", "d", kind: nil, stamped: false).recordsRemoval)
        // The sheet's one reading of the fact: every gate (the change line, the text loads, the
        // highlight actions, Summarize Again) goes through `isVanished`.
        let sheet = try Self.source("DocumentView/DocumentChangeReviewSheet.swift")
        let start = try #require(sheet.range(of: "private var isVanished: Bool {")).upperBound
        let end = try #require(sheet.range(of: "}", range: start..<sheet.endIndex)).lowerBound
        let reading = sheet[start..<end]
        #expect(reading.contains("recordsRemoval"), "\(reading)")
        #expect(!reading.contains("changeKind"), "the kind alone is the mark, not the removal: \(reading)")
    }
}
