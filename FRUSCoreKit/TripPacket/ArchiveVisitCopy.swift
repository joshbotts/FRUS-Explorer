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
///   1.1 — 2026-12-28: row L182 (the owner's answer 930) — a target's boxes, which the packet prints in the same words, and what
///          is said of a stored target whose documents are now in several; and, of a target that FRUS cites at the Washington
///          National Records Center, that it does
///   1.2 — 2026-12-28: row L182 (the owner's answer 949) — how many lines of boxes a plan opens on, and the button for the rest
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

    // MARK: - A target's boxes (row L182, the owner's answer 930)

    /// Boxes numbered together, under what their notes print before them: "1950–1952, classified general records: boxes 10, 24,
    /// and 25", or "Box 63" where the notes print nothing. The plan and the packet both say it, so the two can't differ.
    ///
    /// - Parameters:
    ///   - line: The boxes and their words.
    ///   - locale: The locale that lists them; the packet passes its own.
    public static func boxes(_ line: TripPacketModel.BoxLine, locale: Locale = .autoupdatingCurrent) -> String {
        let one = line.boxes.count == 1, numbers = line.boxes.formatted(.list(type: .and).locale(locale))
        guard !line.words.isEmpty else {
            return String(format: one ? String(localized: "archiveVisit.boxes.one %@", defaultValue: "Box %@")
                                      : String(localized: "archiveVisit.boxes.many %@", defaultValue: "Boxes %@"), numbers)
        }
        // The notes' words stand in the middle of a citation there, and open a line here.
        let words: String = line.words.prefix(1).uppercased() + String(line.words.dropFirst())
        return String(format: one ? String(localized: "archiveVisit.boxes.words.one %@ %@", defaultValue: "%1$@: box %2$@")
                                  : String(localized: "archiveVisit.boxes.words.many %@ %@", defaultValue: "%1$@: boxes %2$@"),
                      words, numbers)
    }

    /// How many of a target's documents have a note that prints no box, where others print one: "FRUS gives no box for 3
    /// documents." `nil` where every note prints one, or none does, and nothing needs saying.
    ///
    /// - Parameters:
    ///   - target: A derived research target.
    ///   - locale: The locale that groups the count; the packet passes its own.
    public static func withoutBox(_ target: TripPacketModel.Target, locale: Locale = .autoupdatingCurrent) -> String? {
        guard target.listsBoxes, target.documentsWithoutBox > 0 else { return nil }
        return String(format: String(localized: "archiveVisit.boxes.none %@", defaultValue: "FRUS gives no box for %@."),
                      CountCopy.documents(target.documentsWithoutBox, locale: locale))
    }

    /// How many lines of boxes a plan's target opens on (the owner's answer 949): the packet prints them all. In a visit of a whole
    /// volume, nine in ten of the libraries' collections that list boxes have no more.
    public static let boxLineLimit = 6

    /// The button under a target's first lines of boxes, which lists the rest. It gives no number: a line can hold one box or many,
    /// and one box can stand on two lines.
    public static var showAllBoxes: String { String(localized: "archiveVisit.boxes.showAll", defaultValue: "Show all boxes") }

    // MARK: - Records that FRUS cites in Suitland (row L182)

    /// What is said of a target whose documents' notes put them at the Washington National Records Center, in the plan and in the
    /// packet; `nil` where none does. A visit lists such records under College Park, where the National Archives' staff can say
    /// what became of them: a records center passes its boxes on. So the line says where FRUS found them, and asks nothing else.
    ///
    /// - Parameters:
    ///   - target: A derived research target.
    ///   - locale: The locale that groups the counts; the packet passes its own.
    public static func recordsCenter(_ target: TripPacketModel.Target, locale: Locale = .autoupdatingCurrent) -> String? {
        let there = target.documentsAtRecordsCenter, all = target.drawnFrom.count
        guard there > 0 else { return nil }
        guard there < all else {
            return String(localized: "archiveVisit.recordsCenter.all",
                          defaultValue: "FRUS cites these records at the Washington National Records Center in Suitland, Maryland. Ask staff where they are now.")
        }
        return String(format: String(localized: "archiveVisit.recordsCenter.some %@ %@",
                                     defaultValue: "FRUS cites %1$@ of these %2$@ documents at the Washington National Records Center in Suitland, Maryland. Ask staff where they are now."),
                      there.formatted(.number.locale(locale)), all.formatted(.number.locale(locale)))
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

    /// What is said of a stored target whose documents are now in several targets, as "Box 70"'s are in two accessions: what they
    /// are, three of them by name where there are more than four, and that they don't show its tier or note, since the app can't tell
    /// which the reader meant. Of two it says "neither shows".
    ///
    /// - Parameters:
    ///   - names: What the targets are called.
    ///   - locale: The locale that lists them.
    public static func dividedCaption(into names: [String], locale: Locale = .autoupdatingCurrent) -> String {
        var listed = names.prefix(names.count > 4 ? 3 : names.count).map { "“\($0)”" }
        if listed.count < names.count {
            listed.append(String(format: String(localized: "archiveVisit.divided.more %@", defaultValue: "%@ more"),
                                 (names.count - listed.count).formatted(.number.locale(locale))))
        }
        let targets = SemanticMapPlateScope.quotedList(listed, locale: locale)
        if names.count == 2 {
            return SemanticMapPlateScope.insideQuotes(String(
                format: String(localized: "archiveVisit.divided.caption.two %@",
                               defaultValue: "The documents behind this target are now in 2 targets: %@. The app can’t tell which one you meant, so neither shows the tier, note, or exclusion you gave it. The app keeps it here until you remove it."),
                targets))
        }
        return SemanticMapPlateScope.insideQuotes(String(
            format: String(localized: "archiveVisit.divided.caption %@ %@",
                           defaultValue: "The documents behind this target are now in %1$@ targets: %2$@. The app can’t tell which one you meant, so none of them shows the tier, note, or exclusion you gave it. The app keeps it here until you remove it."),
            names.count.formatted(.number.locale(locale)), targets))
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
