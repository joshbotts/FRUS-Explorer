// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - ArchiveVisitCopy

/// The sentences of an Archives Visit's screens whose words follow the plan's state, each with the rule that chooses it: how much
/// of a plan this device has indexed, what a target the plan no longer leads to is called, and what is being added to a plan.
///
/// They were private to `ArchiveVisitEditorView` and `PlanPickerSheet` until row L175, where no test could ask for a form. The
/// packet's own sentences are `TripPacketExporter`'s, in the packet's English.
///
/// Version history:
///   1.0 — 2026-12-23: row L175 (the owner's answers 816 to 818)
public enum ArchiveVisitCopy {

    // MARK: - How much of a plan is on this device

    /// How many of a plan's documents this device has indexed, and that targets from the rest may be missing; `nil` where it has
    /// indexed them all, and nothing needs saying.
    ///
    /// The packet's words for the same fact (`TripPacketExporter.deviceCoverageLine(indexed:of:)`), with the contraction a screen
    /// takes and an export doesn't.
    ///
    /// - Parameters:
    ///   - indexed: How many of the plan's documents are in a volume this device has indexed.
    ///   - seeded: How many documents the plan is built from.
    public static func coverage(indexed: Int, of seeded: Int) -> String? {
        guard indexed < seeded else { return nil }
        guard indexed > 0 else {
            return CountCopy.phrase(
                seeded,
                one: String(localized: "archiveVisit.editor.coverage.none.one",
                            defaultValue: "The one document this plan is built from isn’t indexed on this device, so its targets may be missing."),
                many: String(localized: "archiveVisit.editor.coverage.none.many",
                             defaultValue: "None of the %@ documents this plan is built from are indexed on this device, so their targets may be missing."))
        }
        let read = CountCopy.phrase(
            indexed,
            one: String(localized: "archiveVisit.editor.coverage.some.one",
                        defaultValue: "Of the %2$@ documents this plan is built from, %1$@ is indexed on this device."),
            many: String(localized: "archiveVisit.editor.coverage.some.many",
                         defaultValue: "Of the %2$@ documents this plan is built from, %1$@ are indexed on this device."),
            then: [seeded.formatted()])
        let missing = CountCopy.phrase(
            seeded - indexed,
            one: String(localized: "archiveVisit.editor.coverage.missing.one",
                        defaultValue: "Targets from the other document may be missing."),
            many: String(localized: "archiveVisit.editor.coverage.missing.many",
                         defaultValue: "Targets from the other %@ may be missing."))
        return "\(read) \(missing)"
    }

    // MARK: - Every document behind a target

    /// The button that lists every document published from a target's file. The plan opens on the first eight
    /// (`TripPacketExporter.seedingRowLimit`), which is all that the packet lists, so the button is never drawn for one.
    public static func showAllDocuments(_ count: Int) -> String {
        String(format: String(localized: "archiveVisit.seedings.showAll %@", defaultValue: "Show all %@"), CountCopy.documents(count))
    }

    /// The button that lists every citation of the file in a footnote. It counts citations, since each has a row of its own, while
    /// the heading over them counts the footnotes they are in.
    public static func showAllCitations(_ count: Int) -> String {
        String(format: String(localized: "archiveVisit.seedings.showAll %@", defaultValue: "Show all %@"),
               CountCopy.phrase(count,
                                one: String(localized: "archiveVisit.seedings.citations.one", defaultValue: "%@ citation"),
                                many: String(localized: "archiveVisit.seedings.citations.many", defaultValue: "%@ citations")))
    }

    // MARK: - A digitized copy

    /// The line under a document in a plan whose own file NARA has digitized or filmed. The target's line says that some of its
    /// records are, and what NARA requires; this says which.
    public static var digitized: String {
        String(localized: "archiveVisit.seeding.digitized", defaultValue: "⇄ Digitized or on microfilm")
    }

    /// `line` as VoiceOver reads it: its words, without the ⇄ that marks it for the eye.
    public static func spoken(_ line: String) -> String {
        line.hasPrefix("⇄ ") ? String(line.dropFirst(2)) : line
    }

    // MARK: - A target the plan no longer leads to

    /// What a stored target is called on a device that derives none for it: the name its key gives.
    ///
    /// A row the reader set a tier, a note or an exclusion on is kept by its target's key alone, so on a device without the
    /// target's volume the key is all there is to name it by. It was shown as it stands, "54D423", less the word that says what
    /// kind of key it is.
    ///
    /// - Parameter key: The target's key (`TripPacketBuilder.targetKey(for:category:parsed:)`).
    public static func storedTargetName(forKey key: String) -> String {
        guard let bar = key.firstIndex(of: "|") else { return key }
        let identity = String(key[key.index(after: bar)...])
        switch key[..<bar] {
        case "class": return TripPacketModel.Target.classLabel(identity)
        case "rg256": return TripPacketModel.Target.parisPeaceConferenceLabel(identity)
        case "nf": return TripPacketModel.Target.numericalFileCaseLabel(identity)
        case "lot": return "Lot \(SourceNoteParser.printedLotNumber(ofKey: identity))"
        case "coll":
            // The collection, then where it is, as a derived target's label runs.
            let parts = identity.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            let repository = parts.first ?? "", series = parts.count > 1 ? parts[1] : ""
            return CollectionGeneratedBlocks.tripPacketLabel(for: .init(
                volumeId: "", documentId: "", repository: repository.isEmpty ? nil : repository, recordGroup: nil,
                lotFile: nil, seriesName: series.isEmpty ? nil : series, rawText: identity))
        default: return identity
        }
    }

    /// What removing a stored target deletes, and what stays: the plan may still lead to the target on another device, and one that
    /// became part of another target leaves that one as it is.
    ///
    /// - Parameter name: What the target it became part of is called, or `nil` for a target the plan leads to nowhere here.
    public static func removeStoredMessage(nowPartOf name: String?) -> String {
        guard let name else {
            return String(localized: "archiveVisit.orphan.remove.message",
                          defaultValue: "This deletes its tier, note, or exclusion, from your other devices too, after sync. If the plan still leads to this target on another device, it stays there without them.")
        }
        return String(format: String(localized: "archiveVisit.superseded.remove.message %@",
                                     defaultValue: "This deletes its tier, note, or exclusion, from your other devices too, after sync. “%@” keeps its own."),
                      name)
    }

    // MARK: - Adding documents to a plan

    /// The line at the top of Add to Archives Visit: how many documents are being added, which of their annotations with them,
    /// and where they come from.
    ///
    /// - Parameters:
    ///   - count: How many documents.
    ///   - includeSource: Whether each document's own source note comes with it.
    ///   - includeReferences: Whether its footnotes' unprinted references do.
    ///   - basis: Where the documents come from, as the surface that adds them says it: "from Source Explorer".
    public static func adding(_ count: Int, includeSource: Bool, includeReferences: Bool, basis: String) -> String {
        switch (includeSource, includeReferences) {
        case (true, true):
            return CountCopy.phrase(
                count,
                one: String(localized: "archiveVisit.picker.adding.both.one",
                            defaultValue: "Adding %1$@ document: its archival source and unprinted references, %2$@"),
                many: String(localized: "archiveVisit.picker.adding.both.many",
                             defaultValue: "Adding %1$@ documents: their archival sources and unprinted references, %2$@"),
                then: [basis])
        case (true, false):
            return CountCopy.phrase(
                count,
                one: String(localized: "archiveVisit.picker.adding.source.one",
                            defaultValue: "Adding %1$@ document: its archival source, %2$@"),
                many: String(localized: "archiveVisit.picker.adding.source.many",
                             defaultValue: "Adding %1$@ documents: their archival sources, %2$@"),
                then: [basis])
        default:
            return CountCopy.phrase(
                count,
                one: String(localized: "archiveVisit.picker.adding.refs.one",
                            defaultValue: "Adding %1$@ document: its unprinted references, %2$@"),
                many: String(localized: "archiveVisit.picker.adding.refs.many",
                             defaultValue: "Adding %1$@ documents: their unprinted references, %2$@"),
                then: [basis])
        }
    }
}
