// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ArchivesClassAxis

/// The Archives axis's third lens: the central-file classes, divided by FILING ERA (#1255).
///
/// ## Why an era division rather than one flat list
/// A class key does not mean one thing. The Department renumbered the decimal file in 1950 —
/// class 7 is *Political Relations of States* before and *Internal Political and National Defense
/// Affairs* after, and Iran moves from 91 to 88 — and replaced it outright with the
/// subject-numeric system in 1963, whose own 1965 edition renumbers again: `POL 24` is
/// *SUBVERSION. ESPIONAGE.* under the 1963 arrangement and *SANCTIONS* under the one effective
/// January 1964.
///
/// A single list of class keys would therefore have to pick one reading per key and be wrong for
/// the other era, or print none and be a list of numbers. Dividing by era is not a convenience:
/// it is the only arrangement in which every row can carry a true reading, and it puts the same
/// designator in two sections saying two different things, which is the fact a reader most needs.
///
/// ## The eras are the schedules', not a second opinion
/// They are read from the two bundled label tables' own coverage blocks, so a schedule added or
/// respanned there moves this lens with it and cannot disagree with the glosses beneath.
///
/// Version history:
///   1.0 — #1255: initial implementation
///   1.1 — 2026-09-10: `rows(inEra:)` uncapped, so the lens's sort controls order the whole era
///   1.2 — 2026-10-12: #1643 — the drill's accessory is `ArchivesAxis.volumeAccessory`
///   1.3 — 2026-10-20 (A16): `governs` clamps a span at the subject-numeric file's ceiling as the
///          label store does, so a volume running past 1973 is placed in the 1964–1973 era
///   1.4 — 2026-12-23 (row L175, the owner's answer 820): `unlisted(usage:coverage:)` counts what no section lists, for the
///          caption, which said that a volume spanning two schedules is in neither; and a class's page says what its
///          percentages are
///   1.5 — 2026-12-29 (row L188, the owner's answer 947): `pages(forKey:usage:coverage:)`, the pages of one class, which
///          Archival Analytics' Flows opens for a central file
///   1.6 — 2026-12-31 (row L209, from L187's find 17): a row's identity has its era, so that the Mac's list no longer takes a class of two
///          eras for one row
///   1.7 — 2026-12-31 (row L214, the owner's answer 1102): a row has the number that its other places are filed under
///   1.8 — 2026-12-31 (row L215, the owner's answer 1113): a row is named by the years of its own volumes within the era, since the
///          Department's manuals of 1950 and 1955 share the section for 1950–1959 (``name(of:era:citedIn:)``)
///   1.9 — 2026-12-31 (row L215, the owner's answer 1122): a file whose number had two meanings has the pages and the volumes of its own
///          years alone (``pages(forKey:years:usage:coverage:)``, ``volumes(ofFileIn:coverage:)``)
enum ArchivesClassAxis {

    // MARK: Types

    /// Which filing system an era belongs to.
    enum FilingSystem: String, Sendable {
        case decimal, subjectNumeric
    }

    /// One filing era: a schedule's span, and the system it belongs to.
    struct FilingEra: Identifiable, Sendable, Equatable {
        /// Stable identity, e.g. `"decimal:1910-1949"`.
        let id: String
        /// The schedule's own id.
        let scheduleId: String
        /// Which filing system.
        let system: FilingSystem
        /// First and last year the schedule governs.
        let span: ClosedRange<Int>

        /// Section heading — `Decimal file · 1910–1949`. A schedule that governs one year prints
        /// it once: the 1963 handbook's is `Subject-numeric file · 1963`, which read
        /// `1963–1963` until #1543.
        var title: String {
            let years = span.lowerBound == span.upperBound
                ? "\(span.lowerBound)"
                : "\(span.lowerBound)–\(span.upperBound)"
            switch system {
            case .decimal:
                return String(format: String(localized: "browser.archives.era.decimal %@",
                                             defaultValue: "Decimal file · %@"), years)
            case .subjectNumeric:
                return String(format: String(localized: "browser.archives.era.subjectNumeric %@",
                                             defaultValue: "Subject-numeric file · %@"), years)
            }
        }
    }

    /// One class within an era.
    ///
    /// Its identity is the era and the key together, since a class can stand in two sections with two readings and two counts:
    /// `792.00` is Siam's until 1949 and Thailand's after. By the key alone the Mac's list drew whichever section came first in
    /// both, 142 of the 2,289 rows of 1950–1959 among them.
    struct ClassRow: Identifiable, Sendable, Equatable {
        /// The era the row is listed under, by its id.
        let eraId: String
        /// The class key as source notes write it.
        let key: String
        /// Its reading under THIS era's schedule, or `nil` when that schedule cannot say.
        let gloss: String?
        /// The other places this key's country code also names under THIS era's schedule (#1257).
        let glossAlternates: [String]
        /// The country's number that they are filed under, or `nil` where there are none (row L214).
        var countryNumber: String? = nil
        /// Documents this class supplies from volumes in the era.
        let documents: Int
        /// The citing volumes, heaviest first — the drill's members.
        let volumeIds: [String]

        var id: String { "\(eraId)|\(key)" }
    }

    /// The page a class has in one era: what its row in that era's section opens.
    struct ClassPage: Identifiable, Sendable, Equatable {
        /// The era the row is listed under.
        let era: FilingEra
        /// The row.
        let row: ClassRow

        var id: String { era.id }
    }

    /// The documents that cite a class and that no era lists.
    struct Unlisted: Equatable, Sendable {
        /// How many documents.
        var documents = 0
        /// How many volumes they are in.
        var volumes = 0
    }

    // MARK: Eras

    /// The filing eras, earliest first, from the bundled schedules' own spans.
    ///
    /// - Returns: The eras, or an empty list when neither label table is bundled — in which case
    ///   the lens has nothing true to say and the caller withholds it.
    static func eras() -> [FilingEra] {
        var out: [FilingEra] = []
        for schedule in DecimalClassLabelStore.shared?.schedules ?? [] {
            out.append(FilingEra(id: "decimal:\(schedule.id)", scheduleId: schedule.id,
                                 system: .decimal,
                                 span: schedule.startYear...schedule.endYear))
        }
        for schedule in SubjectNumericLabelStore.shared?.schedules ?? [] {
            out.append(FilingEra(id: "subject:\(schedule.id)", scheduleId: schedule.id,
                                 system: .subjectNumeric,
                                 span: schedule.startYear...schedule.endYear))
        }
        return out.sorted {
            $0.span.lowerBound == $1.span.lowerBound
                ? $0.span.upperBound < $1.span.upperBound
                : $0.span.lowerBound < $1.span.lowerBound
        }
    }

    /// The volumes an era speaks for.
    ///
    /// A volume belongs to the era whose schedule governs its coverage span — the SAME test the
    /// glosses are chosen by, so a row can never appear under an era whose schedule would refuse
    /// to read it. A volume straddling two schedules belongs to neither and is counted as
    /// unplaced rather than assigned to the nearer one; the caption says how many.
    ///
    /// - Parameters:
    ///   - era: The era.
    ///   - coverage: Volume coverage spans.
    /// - Returns: The member volume ids.
    static func volumes(inEra era: FilingEra,
                        coverage: [String: ArchivalVolumeCoverage]) -> Set<String> {
        var out: Set<String> = []
        for (volumeId, span) in coverage where governs(era, span.firstYear...span.lastYear) {
            out.insert(volumeId)
        }
        return out
    }

    /// Whether an era's schedule governs a coverage span.
    ///
    /// Mirrors the label stores' own clamps: a volume opening before its filing system existed is
    /// still governed by the first schedule, because it holds no keys from before then to
    /// mislabel, and since A16 a volume closing after the subject-numeric file did (1973, when
    /// the Central Foreign Policy File replaced it) is governed by its last schedule for the same
    /// reason (the owner's decision of 2026-10-20): the 30 volumes running from 1969 or later to
    /// 1974–1980 belong to the 1964–1973 era, where they were unplaced. The decimal file's ceiling
    /// is not clamped, as the decimal table's is not: a volume running past 1963 crosses into
    /// the subject-numeric years, where its central-file keys are the other system's.
    ///
    /// - Parameters:
    ///   - era: The era.
    ///   - span: A volume's coverage years.
    /// - Returns: Whether the era speaks for the span.
    static func governs(_ era: FilingEra, _ span: ClosedRange<Int>) -> Bool {
        let floor = era.system == .decimal ? decimalFloor : subjectNumericFloor
        guard span.upperBound >= floor else { return false }
        var upperBound = span.upperBound
        if era.system == .subjectNumeric {
            guard span.lowerBound <= subjectNumericCeiling else { return false }
            upperBound = min(upperBound, subjectNumericCeiling)
        }
        return max(span.lowerBound, floor) >= era.span.lowerBound
            && upperBound <= era.span.upperBound
    }

    /// The year the decimal file opens, from its own coverage block.
    static var decimalFloor: Int {
        DecimalClassLabelStore.shared?.schedules.map(\.startYear).min() ?? 1910
    }

    /// The year the subject-numeric file opens, from its own coverage block.
    static var subjectNumericFloor: Int {
        SubjectNumericLabelStore.shared?.coverage.systemOpensIn ?? 1963
    }

    /// The year the subject-numeric file closes, from its last schedule.
    static var subjectNumericCeiling: Int {
        SubjectNumericLabelStore.shared?.systemClosesIn ?? 1973
    }

    // MARK: Rows

    /// Every class an era carries, heaviest first.
    ///
    /// **Uncapped since the sort controls.** This took a `limit` of 200, which bound in EVERY era
    /// — measured over the shipped corpus the eras carry 6,118 / 1,922 / 548 / 249 / 1,071 classes,
    /// so the lens showed 1,000 of 9,908 rows — and the screen never said so. That was a silent
    /// truncation while the list was heaviest-first; once a reader can reorder it, it becomes a
    /// wrong answer: "fewest documents first" would have shown the 200 heaviest classes reversed,
    /// and class-number order would have filed those same 200 — a list that reads as the 1910–49
    /// file and omits 5,918 of its classes. Lifting it costs nothing to
    /// BUILD — the sweep below always constructed every row and the cap only discarded 8,908 of
    /// them afterwards (0.10 s for all five eras on the simulator) — only more rows to render, and
    /// `List` renders lazily.
    ///
    /// Only keys of the era's OWN filing system are admitted. The two vocabularies live in one
    /// column of the usage index and are told apart by `CollectionKeying.isSubjectNumericClass` —
    /// without the test a decimal number would list under a subject-numeric era, where no schedule
    /// can read it, and the section would fill with unglossed rows that look like a failure of the
    /// labels rather than a category error.
    ///
    /// - Parameters:
    ///   - era: The era.
    ///   - usage: The bundled usage index.
    ///   - coverage: Volume coverage spans.
    /// - Returns: The rows.
    static func rows(inEra era: FilingEra, usage: CollectionUsageIndex,
                     coverage: [String: ArchivalVolumeCoverage]) -> [ClassRow] {
        let members = volumes(inEra: era, coverage: coverage)
        guard !members.isEmpty else { return [] }
        var out: [ClassRow] = []
        for key in usage.classKeys {
            if let listed = row(forKey: key, era: era, members: members, usage: usage, coverage: coverage) { out.append(listed) }
        }
        // Heaviest first, then by key: a total order, so the list is the same on every launch.
        out.sort { $0.documents == $1.documents ? $0.key < $1.key : $0.documents > $1.documents }
        return out
    }

    /// One class's row in an era, or `nil` where the class is the other filing system's or no volume of the era cites it.
    ///
    /// - Parameters:
    ///   - key: The class key.
    ///   - era: The era.
    ///   - members: The era's volumes.
    ///   - usage: The bundled usage index.
    ///   - coverage: Volume coverage spans.
    /// - Returns: The row.
    private static func row(forKey key: String, era: FilingEra, members: Set<String>, usage: CollectionUsageIndex,
                            coverage: [String: ArchivalVolumeCoverage]) -> ClassRow? {
        guard CollectionKeying.isSubjectNumericClass(key) == (era.system == .subjectNumeric) else { return nil }
        let byVolume = usage.documentsByVolume(forClassKey: key).filter { members.contains($0.key) }
        let documents = byVolume.values.reduce(0, +)
        guard documents > 0 else { return nil }
        let ordered = byVolume.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
        var years = FileYears()
        for (volumeId, count) in byVolume {
            if let span = coverage[volumeId] { years.add(count, in: span.firstYear...span.lastYear) }
        }
        let named = name(of: key, era: era, citedIn: years)
        return ClassRow(eraId: era.id, key: key, gloss: named.name, glossAlternates: named.otherNames, countryNumber: named.countryNumber,
                        documents: documents, volumeIds: ordered.map(\.key))
    }

    /// The pages a class has on this axis, one for each era with a volume that cites it, earliest first: `893.00` has one
    /// under 1910–1949 and one under 1950–1959, and a class cited only in volumes whose years cross two eras has none.
    ///
    /// - Parameters:
    ///   - key: The class key.
    ///   - years: A central file's own years, where its number had two meanings: the pages of the other are left out. `nil` for all.
    ///   - usage: The bundled usage index.
    ///   - coverage: Volume coverage spans.
    /// - Returns: The pages.
    static func pages(forKey key: String, years: ClosedRange<Int>? = nil, usage: CollectionUsageIndex,
                      coverage: [String: ArchivalVolumeCoverage]) -> [ClassPage] {
        eras().filter { years?.overlaps($0.span) ?? true }.compactMap { era in
            row(forKey: key, era: era, members: volumes(inEra: era, coverage: coverage), usage: usage, coverage: coverage)
                .map { ClassPage(era: era, row: $0) }
        }
    }

    /// The volumes that a file with years of its own can have documents in, where its number had two meanings (row L215, the owner's
    /// answer 1122): each volume by its middle year, since one can cover both.
    ///
    /// A volume from before the decimal file opened, or from after it closed, counts with the first meaning or the last, as in the
    /// Collections ranking.
    ///
    /// - Parameters:
    ///   - years: The file's years.
    ///   - coverage: Volume coverage spans.
    /// - Returns: The volumes' ids.
    static func volumes(ofFileIn years: ClosedRange<Int>, coverage: [String: ArchivalVolumeCoverage]) -> Set<String> {
        let closes = DecimalClassLabelStore.shared?.schedules.map(\.endYear).max() ?? 1963
        return Set(coverage.filter { years.contains(min(max($0.value.midpointYear, decimalFloor), closes)) }.keys)
    }

    /// What no era lists: the documents that cite a class of a filing system none of whose schedules governs their volume.
    ///
    /// Counted by document, not by volume. *FRUS*, 1961–1963, Volume XXII opens in 1958, so it is in the section for 1963
    /// alone, and its documents that cite decimal classes are in none.
    ///
    /// - Parameters:
    ///   - usage: The bundled usage index.
    ///   - coverage: Volume coverage spans.
    /// - Returns: The documents, and the volumes they are in.
    static func unlisted(usage: CollectionUsageIndex, coverage: [String: ArchivalVolumeCoverage]) -> Unlisted {
        var listed: [FilingSystem: Set<String>] = [:]
        for era in eras() { listed[era.system, default: []].formUnion(volumes(inEra: era, coverage: coverage)) }
        var documents = 0, volumes: Set<String> = []
        for key in usage.classKeys {
            let members = listed[CollectionKeying.isSubjectNumericClass(key) ? .subjectNumeric : .decimal] ?? []
            for (volumeId, count) in usage.documentsByVolume(forClassKey: key) where count > 0 && !members.contains(volumeId) {
                documents += count
                volumes.insert(volumeId)
            }
        }
        return Unlisted(documents: documents, volumes: volumes.count)
    }

    /// The two paragraphs over the list of classes: what a class is and why a period has a section of its own, then where a volume
    /// goes, and how much is in no section.
    ///
    /// - Parameter unlisted: What no section lists; nothing is said of it at zero.
    /// - Returns: The paragraphs.
    static func caption(unlisted: Unlisted) -> [String] {
        let classes = String(localized: "browser.archives.classes.caption",
                             defaultValue: "These are the classes of the Department of State’s central files that FRUS’s source notes cite. The meanings shown are from the Department’s filing manuals. A class can mean different things in different filing periods, so each period has its own section.")
        let placement = String(localized: "browser.archives.classes.placement",
                               defaultValue: "The app puts a volume in the section for the years it covers. One that runs to 1963, when the Department changed systems, can be in two.")
        guard unlisted.documents > 0 else { return [classes, placement] }
        let left = String(format: String(localized: "browser.archives.classes.unlisted %@ %@",
                                         defaultValue: "Not listed: %1$@ in %2$@ whose years don’t fit inside one period."),
                          CountCopy.documents(unlisted.documents), CountCopy.volumes(unlisted.volumes))
        return [classes, "\(placement) \(left)"]
    }

    /// What a key is called in one era, with the other places its country's number names.
    ///
    /// Asked of a decimal class with the years of the ERA'S OWN volumes that cite it. The reader is looking at this era, and a volume is
    /// in it only where the era's schedule governs all of its years (``governs(_:_:)``), so the answer is that schedule's. Its own years,
    /// and not the era's, since two manuals share 1950–1959: `974.7301` is a file on Egypt's rivers and canals by the one of 1955 alone.
    ///
    /// The subject-numeric table is asked with the era's span, and names no other places: it refuses an ambiguous country outright, so a
    /// key that it reads has one answer by construction.
    ///
    /// - Parameters:
    ///   - key: A class key.
    ///   - era: The era.
    ///   - years: The years of the era's volumes that cite it.
    /// - Returns: The name, or none.
    static func name(of key: String, era: FilingEra, citedIn years: FileYears) -> DecimalClassLabelTable.FileName {
        switch era.system {
        case .decimal:
            return DecimalClassLabelStore.shared?.file(key, citedIn: years) ?? .init()
        case .subjectNumeric:
            return .init(name: SubjectNumericLabelStore.shared?.leafGloss(for: key, coveringYears: era.span))
        }
    }

    // MARK: Drill

    /// The volume list behind one class row.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - era: The era it was listed under.
    ///   - usage: The bundled usage index, for the per-volume share denominator.
    /// - Returns: The drill spec.
    static func spec(for row: ClassRow, era: FilingEra,
                     usage: CollectionUsageIndex) -> VolumeListSpec {
        let byVolume = usage.documentsByVolume(forClassKey: row.key)
        var accessories: [String: String] = [:]
        for volumeId in row.volumeIds {
            // #1643: one accessory for both drills, singular at one (`ArchivesAxis`).
            accessories[volumeId] = ArchivesAxis.volumeAccessory(
                documents: byVolume[volumeId] ?? 0,
                sourcedDocuments: usage.noteCount(forVolumeId: volumeId))
        }
        let title = row.gloss.map { "\(row.key) — \($0)" } ?? row.key
        return VolumeListSpec(
            axisKey: "class:\(era.id):\(row.key)",
            title: title,
            volumeIds: row.volumeIds,
            caption: CountCopy.phrase(row.volumeIds.count,
                                      one: String(localized: "browser.archives.class.caption.one",
                                                  defaultValue: "Under %2$@, %1$@ volume cites this class in its source notes. The percentage is the share of the volume’s source notes that cite the class."),
                                      many: String(localized: "browser.archives.class.caption.many",
                                                   defaultValue: "Under %2$@, %1$@ volumes cite this class in their source notes. The volume with the most documents comes first. Each percentage is the share of a volume’s source notes that cite the class."),
                                      then: [era.title]),
            accessories: accessories,
            // Its caption says "this class", and on an iPad nothing else on the page would say which.
            namesItselfInPage: true)
    }
}
