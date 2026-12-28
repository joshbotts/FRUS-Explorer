// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ArchiveVisitCounts

/// A plan's two summary counts, worded once for the plan editor and the plans list (#1374), and
/// the repository sections the editor draws them over (#1458).
///
/// The list row read "8 targets · 1 repositories" and the editor "8 targets across
/// 1 repositories." while the trip packet built from the same plan said "1 repository"
/// (`TripPacketExporter` branches on the count itself). Both screens now take these, which group
/// and singularise through `CountCopy`.
///
/// Version history:
///   1.0 — 2026-09-25: #1374
///   1.1 — 2026-09-25: #1458 — the editor's sections, its summary line and the list row's summary
///          move here and count repositories by one rule, presidential libraries included
///   1.2 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit, public; what it counts and says
///          is unchanged
///   1.3 — 2026-12-23 (row L175, the owner's answer 816): a section for what the Department of State still holds, and a
///          summary of its own for a plan with no target at a repository, which read "3 targets across 0 repositories."
///   1.4 — 2026-12-28 (row L182, the owner's answer 950): a section for the Central Intelligence Agency's records
public enum ArchiveVisitCounts {

    /// "1 target" / "N targets".
    ///
    /// - Parameter count: How many research targets the plan derives.
    /// - Returns: The phrase.
    public static func targets(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "archiveVisit.count.targets.one", defaultValue: "%@ target"),
                         many: String(localized: "archiveVisit.count.targets.many", defaultValue: "%@ targets"))
    }

    /// "1 repository" / "N repositories".
    ///
    /// - Parameter count: How many distinct repositories hold those targets.
    /// - Returns: The phrase.
    public static func repositories(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "archiveVisit.count.repositories.one",
                                     defaultValue: "%@ repository"),
                         many: String(localized: "archiveVisit.count.repositories.many",
                                      defaultValue: "%@ repositories"))
    }

    // MARK: - Repository sections (#1458)
    //
    // The editor's sections, its summary and the list row used to read two rules: the sections
    // fell back to a target's curated row (`facts?.displayName`) while both counts read
    // `facility.chapterHeading`, which was nil for every presidential library — so a plan read
    // "6 targets across 1 repository." above three repository sections. The fallback now lives in
    // `ResearchFacilityResolver`, and everything here reads `chapterHeading` alone, through
    // `TripPacketModel.repositoryNames(of:)`, the function the packet's header counts with too.

    /// The heading of the Targets list's group for targets no repository can serve. It is a
    /// section, never a repository: nothing here counts it.
    public static var unplacedSectionHeading: String {
        String(localized: "archiveVisit.section.unplaced", defaultValue: "Confirm before you travel")
    }

    /// The heading of the Targets list's group for records the Department of State still holds (row L175), the packet's
    /// section of the same name. Like the unplaced group, it is never counted as a repository.
    public static var stateDepartmentSectionHeading: String {
        String(localized: "archiveVisit.section.stateDepartment", defaultValue: "Still at the Department of State")
    }

    /// What that group says once, in the plan's section as in the packet's: why, and what to do.
    public static var stateDepartmentSectionNote: String {
        String(localized: "archiveVisit.section.stateDepartment.note",
               defaultValue: "NARA says that the Department of State still holds its central files from 1980 on, and NARA sends requests for film numbers from P80 on there too. To see these records, send the Department a request under the Freedom of Information Act.")
    }

    /// The heading of the Targets list's group for the Central Intelligence Agency's records (row L182, the owner's answer 950), the
    /// packet's section of the same name. Like the Department of State's, it is never counted as a repository.
    public static var intelligenceSectionHeading: String {
        String(localized: "archiveVisit.section.intelligence", defaultValue: "At the Central Intelligence Agency")
    }

    /// What that group says once, in the plan's section as in the packet's: where the records are, and how to ask for them.
    public static var intelligenceSectionNote: String {
        String(localized: "archiveVisit.section.intelligence.note",
               defaultValue: "The editors of FRUS found these records at the CIA, not at the National Archives. Look first in its CREST database, at cia.gov/readingroom, which holds declassified CIA documents. For a record that is not there, ask the CIA to review it for release, under the Freedom of Information Act or by mandatory declassification review, and give its job number, box, and folder.")
    }

    /// What a section says once under its heading, or `nil` for a repository's and for the unplaced group's: the Department of State's
    /// and the Central Intelligence Agency's say where the records are and how to ask for them.
    public static func sectionNote(under heading: String) -> String? {
        switch heading {
        case stateDepartmentSectionHeading: return stateDepartmentSectionNote
        case intelligenceSectionHeading: return intelligenceSectionNote
        default: return nil
        }
    }

    /// The Targets-list section a target is drawn under: its repository, the Department of State's group, the Central Intelligence
    /// Agency's, or the unplaced one.
    ///
    /// - Parameter target: A derived research target.
    /// - Returns: The section heading.
    public static func sectionHeading(for target: TripPacketModel.Target) -> String {
        target.facility.chapterHeading ?? (target.isStillAtState ? stateDepartmentSectionHeading
                                           : target.isAtTheCIA ? intelligenceSectionHeading : unplacedSectionHeading)
    }

    /// The Targets list's sections, in drawing order: every repository once, in the model's
    /// facility order, then the Department of State's group, the Central Intelligence Agency's and the unplaced one, each when any
    /// target falls in it.
    ///
    /// - Parameter targets: The plan's derived targets.
    /// - Returns: The section headings.
    public static func sectionHeadings(of targets: [TripPacketModel.Target]) -> [String] {
        var headings = TripPacketModel.repositoryNames(of: targets)
        if targets.contains(where: \.isStillAtState) { headings.append(stateDepartmentSectionHeading) }
        if targets.contains(where: \.isAtTheCIA) { headings.append(intelligenceSectionHeading) }
        if targets.contains(where: \.isUnplaced) { headings.append(unplacedSectionHeading) }
        return headings
    }

    /// How many repositories hold a plan's targets — the repository sections the editor draws,
    /// excluded targets included. The packet's header counts the same rule over the targets the
    /// export includes (`TripPacketExporter.includedRepositories`), so the two differ only by a
    /// repository whose every target is excluded — see `TripPacketModel.repositoryNames(of:)`.
    ///
    /// - Parameter model: The derived plan.
    /// - Returns: The count.
    public static func repositoryCount(of model: TripPacketModel) -> Int {
        model.repositoryNames.count
    }

    /// The plan editor's summary line: "6 targets across 3 repositories.", or, where none is at a repository, that.
    ///
    /// - Parameter model: The derived plan, with a target: the editor says something else of a plan with none.
    /// - Returns: The line.
    public static func editorSummary(of model: TripPacketModel) -> String {
        let targets = model.targets.count
        let repositories = repositoryCount(of: model)
        guard repositories > 0 || targets == 0 else {
            return CountCopy.phrase(
                targets,
                one: String(localized: "archiveVisit.editor.summary.noRepository.one",
                            defaultValue: "The one target isn’t placed at a repository."),
                many: targets == 2
                    ? String(localized: "archiveVisit.editor.summary.noRepository.two",
                             defaultValue: "Neither of the 2 targets is placed at a repository.")
                    : String(localized: "archiveVisit.editor.summary.noRepository.many",
                             defaultValue: "None of the %@ targets is placed at a repository."))
        }
        return String(localized: "archiveVisit.editor.summary.v3",
                      defaultValue: "\(ArchiveVisitCounts.targets(targets)) across \(ArchiveVisitCounts.repositories(repositories)).")
    }

    /// The Archives Visits list row's summary: "6 targets · 3 repositories", or "3 targets" where none is at a repository.
    ///
    /// - Parameter model: The derived plan.
    /// - Returns: The phrase.
    public static func listSummary(of model: TripPacketModel) -> String {
        let targets = model.targets.count
        let repositories = repositoryCount(of: model)
        guard repositories > 0 else { return ArchiveVisitCounts.targets(targets) }
        return String(format: String(
            localized: "archiveVisit.list.summary %@ %@",
            defaultValue: "%1$@ · %2$@"),
            ArchiveVisitCounts.targets(targets), ArchiveVisitCounts.repositories(repositories))
    }
}
