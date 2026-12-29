// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if DEBUG
import Foundation
import SwiftData

// MARK: - The visit's volume (row L175)

/// One side-loaded volume, twelve of whose documents are from one lot, for the UI suite that opens an Archives Visit.
///
/// ## Why no other fixture carries it
/// A plan's targets come from source notes and footnotes, and no other fixture volume has either. A target's rows open on
/// their first eight, so what the button under them does can be seen only where a target has more.
///
/// ## Its shape
/// Twelve documents, `d1` to `d12`. Each has a source note that cites Lot 63 D 351, and one footnote that cites Lot 66 D 95,
/// which FRUS doesn't print. So a plan of the twelve has two targets, one with twelve documents and one with twelve citations.
///
/// Two more, `d13` and `d14`, are of 1915, from the Central Decimal File's class 763.72. NARA has digitized that class from its
/// 72nd paper on, so the first, 763.72/1700, has a digitized copy, and the second, 763.72/40, has none. Their file number stands
/// before the heading, where the volumes of that year print it: the index reads a source note there and not in an `<opener>`.
///
/// Nine more, `d15` to `d23`, are from one collection of the Reagan Library's, whose section of a plan comes after College Park's.
/// Eight are each from another of its files, in a box of its own, and the ninth's note prints no box: a target opens on its first
/// six lines of boxes (row L182).
///
/// ## Contract
/// The bulk volume's (`UITestBulkVolumeSeeder.swift`): `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_VISIT` is `1`. A launch
/// that asks writes the file and indexes it before the pipeline is published, and any launch that doesn't ask removes both.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): initial implementation
///   1.1 — 2026-12-28 (row L182): nine documents from a library's collection, for its boxes
extension UITestVolumeSeeder {

    /// The launch-environment key a UI test sets, to `1`, to request the volume and the plan over it.
    static let visitEnvironmentKey = "FRUS_UI_TEST_SEED_VISIT"

    /// The volume's id. Not a catalogue volume's, so Browse lists it only as a side-load.
    static let visitVolumeId = "uitest-visit-01"

    /// How many of its documents are from the lot: a target's first eight and four more.
    static let visitDocumentCount = 12

    /// The file numbers of the documents after those, one digitized and one not (`digitized-ranges-index.json`).
    static let visitFileNumbers = ["763.72/1700", "763.72/40"]

    /// The files of the library's collection that the next documents are from, one box each: a target's first six lines of boxes and
    /// two more. One document more prints no box.
    static let visitLibraryFiles = ["Agency File", "Country File", "Head of State File", "Meeting File", "Secretariat File", "Subject File",
                                    "Trip File", "VIP Visits"]

    /// How many documents the volume has.
    static var visitTotal: Int { visitDocumentCount + visitFileNumbers.count + visitLibraryFiles.count + 1 }

    /// Whether this launch asked for the visit.
    private static var visitIsRequested: Bool { ProcessInfo.processInfo.environment[visitEnvironmentKey] == "1" }

    /// Writes the volume when this launch asks for it, and removes it when it doesn't. Called from `bootDownloadManager()`
    /// beside the bulk volume, before the pipeline is built.
    ///
    /// - Parameter volumesDirectory: The app's volumes directory.
    static func prepareVisitVolumeIfRequested(in volumesDirectory: URL) {
        let url = volumesDirectory.appendingPathComponent("\(visitVolumeId).xml")
        if visitIsRequested {
            try? visitVolumeXML().write(to: url, atomically: true, encoding: .utf8)
            print("[UITestVolumeSeeder] Seeded the visit's volume")
        } else if FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
            print("[UITestVolumeSeeder] Removed the visit's volume")
        }
    }

    /// The volume's TEI: a header the side-load catalogue can read a title from, and its documents in one compilation.
    static func visitVolumeXML() -> String {
        let fromTheLot = (1...visitDocumentCount).map { number in
            """
                  <div type="document" xml:id="d\(number)" n="\(number)">
                    <head>\(String(format: "UI Test Visit Document %02d", number))<note n="1" type="source" xml:id="d\(number)fn1">Source: \
            Department of State, S/S–NSC Files: Lot 63 D 351, NSC \(160 + number) Series. Top Secret.</note></head>
                    <opener><dateline>Washington, March \(number), 1953.</dateline></opener>
                    <p>Archives Visit fixture, paragraph \(number).<note n="2" xml:id="d\(number)fn2">Not printed. (Department of State, \
            Lot 66 D 95, folder \(number))</note></p>
                  </div>
            """
        }
        let fromTheDecimalFile = visitFileNumbers.enumerated().map { offset, fileNumber in
            let number = visitDocumentCount + 1 + offset
            return """
                  <div type="document" xml:id="d\(number)" n="\(number)">
                    <note rend="inline" type="source">File No. \(fileNumber)</note>
                    <head>UI Test Visit Document \(number)</head>
                    <opener><dateline>Washington, June \(number), 1915.</dateline></opener>
                    <p>Archives Visit fixture, paragraph \(number).</p>
                  </div>
            """
        }
        let places = visitLibraryFiles.enumerated().map { "\($0.element), Box \($0.offset + 1), folder 1" } + ["Chronological File"]
        let fromTheLibrary = places.enumerated().map { offset, place in
            let number = visitDocumentCount + visitFileNumbers.count + 1 + offset
            return """
                  <div type="document" xml:id="d\(number)" n="\(number)">
                    <head>UI Test Visit Document \(number)<note n="1" type="source" xml:id="d\(number)fn1">Source: \
            Reagan Library, Executive Secretariat Records, \(place). Secret.</note></head>
                    <opener><dateline>Washington, July \(number), 1983.</dateline></opener>
                    <p>Archives Visit fixture, paragraph \(number).</p>
                  </div>
            """
        }
        let documents = (fromTheLot + fromTheDecimalFile + fromTheLibrary).joined(separator: "\n")
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>UI Test Visit Volume</title></titleStmt>
          <publicationStmt><date>1984</date></publicationStmt>
          <sourceDesc><p>UI test fixture — not real FRUS content.</p></sourceDesc></fileDesc></teiHeader>
          <text><body>
            <div type="compilation" xml:id="comp1">
              <head>UI Test Visit Compilation</head>
        \(documents)
            </div>
          </body></text>
        </TEI>
        """
    }

    /// Brings the volume's index rows to what this launch asked for, before `AppState` publishes the pipeline.
    ///
    /// - Parameter pipeline: The pipeline boot just built and has not yet published.
    static func prepareVisitVolumeIndex(pipeline: IndexingPipeline) async {
        let indexed = (try? pipeline.isVolumeIndexed(visitVolumeId)) == true
        switch StorageRowIndexAction.plan(requested: visitIsRequested, indexed: indexed) {
        case .index: try? await pipeline.indexVolume(visitVolumeId)
        case .unindex: try? await pipeline.removeVolume(visitVolumeId)
        case .none: break
        }
    }
}

// MARK: - UITestVisitSeeder

/// Seeds one Archives Visit over the visit's volume (row L175).
///
/// The plan holds the volume's twenty-three documents, two priority tiers, and two stored rows: one gives the lot of the twelve the
/// first tier, and the other is for a lot that none of them leads to, with a tier and a note, so the plan lists it under
/// *Stored targets*. A second plan, empty, gives the list of plans another row.
///
/// ## Contract
/// The other seeders': `#if DEBUG`, and inert unless `FRUS_UI_TEST_SEED_VISIT` is `1`. The UI-test store is in memory, so the
/// plan is new at every launch. Runs at the top of the boot path, beside `UITestScopeSeeder`, for the reason given there.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): initial implementation
enum UITestVisitSeeder {

    /// The plan's name.
    static let planName = "UI Test Archives Visit"

    /// The name of the empty plan listed with it.
    static let otherPlanName = "Another Archives Visit"

    /// The names of the plan's two tiers.
    static let tierNames = ["Read first", "If time allows"]

    /// The note on the stored target that no document leads to.
    static let storedNote = "UI test note on a stored target"

    /// Seeds both plans if this launch asked for them.
    @MainActor
    static func seedIfRequested(context: ModelContext) {
        guard ProcessInfo.processInfo.environment[UITestVolumeSeeder.visitEnvironmentKey] == "1" else { return }
        seed(in: context)
    }

    /// Seeds both plans, once in a store.
    @MainActor
    static func seed(in context: ModelContext) {
        let name = planName
        guard ((try? context.fetchCount(FetchDescriptor<ArchiveVisitPlan>(predicate: #Predicate { $0.name == name }))) ?? 0) == 0
        else { return }
        context.insert(ArchiveVisitPlan.make(name: otherPlanName, activeProject: nil))
        let plan = ArchiveVisitPlan.make(name: planName, activeProject: nil)
        context.insert(plan)
        let tiers = tierNames.enumerated().map { ArchiveVisitTier(label: $0.element, order: $0.offset) }
        plan.tiers = tiers
        plan.documents = (1...UITestVolumeSeeder.visitTotal).map {
            ArchiveVisitDocument(planId: plan.id, documentKey: "\(UITestVolumeSeeder.visitVolumeId)/d\($0)")
        }
        let own = ArchiveVisitTarget(planId: plan.id, targetKey: "lot|63D351")
        own.tierId = tiers[0].id
        let stored = ArchiveVisitTarget(planId: plan.id, targetKey: "lot|54D423")
        stored.tierId = tiers[1].id
        stored.userNote = storedNote
        plan.targets = [own, stored]
        try? context.save()
        print("[UITestVisitSeeder] Seeded an Archives Visit of \(plan.documents?.count ?? 0) documents")
    }
}
#endif
