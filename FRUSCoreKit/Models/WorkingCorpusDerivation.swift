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

// MARK: - WorkingCorpusSource

/// A working corpus as a new corpus made from it names it (L66, decision 265): its documents, and what stays true of
/// it after it is renamed or deleted.
///
/// A corpus is fixed once captured (`WorkingCorpus`): nothing edits its documents, its capture's date, its query or its
/// description, and only a rename changes its name. So a new corpus names each source by its name when the new one was
/// made, its count, its capture's date, its description and its query. Those still find the source after a rename, and
/// make its set again by hand after a delete, as its own description makes it.
///
/// Version history:
///   1.0 — 2026-11-29 (L66): initial implementation
public struct WorkingCorpusSource: Equatable, Sendable, Identifiable {

    /// The record's id, which tells two corpora of one name apart. A description never prints it.
    public let id: UUID
    /// The name the corpus has when the new one is made, as the lists show it.
    public let name: String
    /// Its `"volumeId/documentId"` keys, as the record stores them.
    public let documentKeys: [String]
    /// When it was captured.
    public let capturedAt: Date?
    /// The query it was captured from, where words produced it.
    public let sourceQuery: String?
    /// Where it came from, as it records that.
    public let sourceDescription: String?
    /// What its two truncation fields say (`CorpusCaptureTruncation.init(wasTruncated:totalMatchCount:)`).
    public let truncation: CorpusCaptureTruncation

    /// A source from a corpus's fields.
    ///
    /// - Parameters:
    ///   - id: The record's id.
    ///   - name: Its name now, as the lists show it (an unnamed corpus's placeholder included).
    ///   - documentKeys: Its keys.
    ///   - capturedAt: When it was captured.
    ///   - sourceQuery: The query it was captured from.
    ///   - sourceDescription: Where it came from.
    ///   - truncation: What its truncation fields say.
    public init(id: UUID, name: String, documentKeys: [String], capturedAt: Date?, sourceQuery: String?,
                sourceDescription: String?, truncation: CorpusCaptureTruncation) {
        self.id = id
        self.name = name
        self.documentKeys = documentKeys
        self.capturedAt = capturedAt
        self.sourceQuery = sourceQuery
        self.sourceDescription = sourceDescription
        self.truncation = truncation
    }

    /// How many documents it holds, each once.
    public var documentCount: Int { Set(documentKeys).count }

    /// Whether it is a Meaning search's closest matches, as its description says (`WorkingCorpusProvenance`).
    public var isMeaningCapture: Bool { WorkingCorpusProvenance.isMeaningCapture(sourceDescription) }
}

// MARK: - WorkingCorpusDerivation

/// The rule that makes a working corpus from others (L66, decisions 263 and 265): every document any of them holds
/// (*Combine…*), the documents all of them hold (*Documents in Common…*), one's documents without another's
/// (*Subtract…*), and a part of one chosen by hand, or the rest of it.
///
/// **Each makes a new corpus and leaves its sources as they were**, since a corpus stays fixed and reproducible once
/// captured (the owner's words, decision 265). The new one is the record a capture writes (``WorkingCorpusCapture``):
/// the keys, no query, since no words produced the set, and a description. The description and the name say how it was
/// made, the action and the corpora it came from, and name each source by what stays true of it
/// (``sourcePhrase(_:locale:timeZone:)``), so the set can be made again after a source is renamed or deleted.
///
/// **The two truncation fields say of the new corpus what its sources say of themselves** (``truncation(of:)``): cut
/// short where any source was, not recorded where one records nothing and none was cut short, and whole only where
/// every source was. A capture's own rule records *whole* unless the budget cut it, which written over a source that
/// was not whole is the statement the fields were made optional to prevent. Since L94 a Meaning search's closest
/// matches count as whole, since nothing was cut from them, and *Subtract…* takes the kept corpus's state alone. A list
/// says of a corpus made from others that it was made from a capture cut short, not that its own capture was
/// (``isDerivation(_:)``; `CorpusCaptureTruncation.line(documentCount:isMeaningCapture:isDerived:locale:)`).
///
/// **Over the record's budget a derivation is refused**, saying both numbers (the owner's answer of 2026-11-29: "Refuse,
/// say both numbers"). A union has no order of its own, so a cut at the budget would keep an arbitrary part of its
/// sources. Only a union can pass it, since each source is within it; the rule checks every action alike.
///
/// Foundation alone, so a host other than the app (FRUS Explorer Light) makes the same corpus from the same corpora.
///
/// Version history:
///   1.0 — 2026-11-29 (L66): initial implementation
///   1.1 — 2026-12-03 (L94; D7 and D9 of the owner's Mac sitting): a Meaning search's closest matches leave a corpus
///          made from them whole, a subtraction takes its truncation from the corpus it keeps, a corpus made from others
///          is told by its description (``isDerivation(_:)``), and a part chosen by hand names a volume as a reader
///          cites it, "FRUS, 1961–1963, vol. VI", where it named its id (``volumeName(_:)``)
///   1.2 — 2026-12-21 (row L169, the owner's answer 738): the question's note and its refusals set a period or a comma
///          inside the quotation marks of the name before it
public enum WorkingCorpusDerivation {

    /// Which side of a choice a part keeps.
    public enum PartKept: Equatable, Sendable {
        /// The documents chosen.
        case chosen
        /// The documents not chosen.
        case rest
    }

    /// What a derivation gives: a corpus to save, or why nothing is saved.
    public enum Outcome: Equatable, Sendable {
        /// The corpus to save, and what the question before the save says after the coverage.
        case saves(WorkingCorpusCapture, notes: [String])
        /// The new corpus would hold `count` documents, more than the `limit` a corpus keeps.
        case overBudget(count: Int, limit: Int)
        /// The corpora, named, hold no document in common.
        case nothingInCommon(names: [String])
        /// Nothing is left of `kept` without the documents of `removed`.
        case nothingLeft(kept: String, removed: String)
        /// No document of the corpus is chosen.
        case nothingChosen
        /// Every document of the corpus, named, is chosen, so nothing is left of it.
        case allChosen(name: String)
        /// The action takes more corpora than were given.
        case tooFewSources(needed: Int)

        /// The corpus to save, or `nil` when nothing is saved.
        public var capture: WorkingCorpusCapture? {
            if case .saves(let capture, _) = self { return capture }
            return nil
        }

        /// The sentence that says why nothing is saved, or `nil` when the outcome saves.
        ///
        /// - Parameter locale: The locale that groups the counts and joins the names.
        /// - Returns: The sentence, or `nil`.
        public func refusal(locale: Locale = .autoupdatingCurrent) -> String? {
            switch self {
            case .saves:
                return nil
            case .overBudget(let count, let limit):
                return String(format: String(localized: "workingCorpus.derive.refused.overBudget %@ %@",
                                             defaultValue: "The new corpus would hold %1$@ documents, more than the %2$@ a working corpus keeps. Nothing was saved."),
                              count.formatted(.number.locale(locale)), limit.formatted(.number.locale(locale)))
            case .nothingInCommon(let names):
                return String(format: String(localized: "workingCorpus.derive.refused.nothingInCommon %@",
                                             defaultValue: "%@ have no document in common. Nothing was saved."),
                              WorkingCorpusDerivation.quotedList(names, locale: locale))
            case .nothingLeft(let kept, let removed):
                // The comma goes inside the second name's quotation marks (the owner's answer 738).
                return SemanticMapPlateScope.insideQuotes(String(format: String(
                    localized: "workingCorpus.derive.refused.nothingLeft %@ %@",
                    defaultValue: "Every document of %1$@ is in %2$@, so nothing would be left. Nothing was saved."),
                    WorkingCorpusDerivation.quoted(kept), WorkingCorpusDerivation.quoted(removed)))
            case .nothingChosen:
                return String(localized: "workingCorpus.derive.refused.nothingChosen",
                              defaultValue: "No document is chosen. Nothing was saved.")
            case .allChosen(let name):
                return String(format: String(localized: "workingCorpus.derive.refused.allChosen %@",
                                             defaultValue: "Every document of %@ is chosen, so nothing would be left. Nothing was saved."),
                              WorkingCorpusDerivation.quoted(name))
            case .tooFewSources:
                return String(localized: "workingCorpus.derive.refused.tooFew",
                              defaultValue: "Choose the working corpora to make the new one from. Nothing was saved.")
            }
        }
    }

    // MARK: The actions

    /// *Combine…*: every document any of `sources` holds, each once.
    ///
    /// - Parameters:
    ///   - sources: Two corpora or more, in any order: the description names them oldest first (``ordered(_:)``).
    ///   - stamp: When the corpus is made (``WorkingCorpusCapture/stamp(for:locale:timeZone:)``).
    ///   - limit: The record's budget.
    ///   - locale: The reader's locale, which writes the days and the counts and joins the names.
    ///   - timeZone: The reader's time zone, which writes the days.
    /// - Returns: The corpus to save, or why nothing is saved.
    public static func combine(_ sources: [WorkingCorpusSource], stamp: String,
                               limit: Int = SemanticMapPicking.corpusCaptureLimit,
                               locale: Locale = .autoupdatingCurrent,
                               timeZone: TimeZone = .autoupdatingCurrent) -> Outcome {
        let sources = ordered(sources)
        guard sources.count >= 2 else { return .tooFewSources(needed: 2) }
        var union = Set<String>()
        for source in sources { union.formUnion(source.documentKeys) }
        guard union.count <= limit else { return .overBudget(count: union.count, limit: limit) }
        let description = String(format: DescriptionFormat.combine,
                                 sources.count.formatted(.number.locale(locale)),
                                 phrases(sources, locale: locale, timeZone: timeZone))
        let subject = String(format: String(localized: "workingCorpus.derive.combine.name %@",
                                             defaultValue: "%@, combined"), names(sources, locale: locale))
        return outcome(keys: union, subject: subject, stamp: stamp, description: description,
                       truncation: truncation(of: sources), sameAs: sources)
    }

    /// *Documents in Common…*: the documents every one of `sources` holds.
    ///
    /// - Parameters:
    ///   - sources: Two corpora or more, in any order: the description names them oldest first.
    ///   - stamp: When the corpus is made.
    ///   - limit: The record's budget.
    ///   - locale: The reader's locale.
    ///   - timeZone: The reader's time zone.
    /// - Returns: The corpus to save, or why nothing is saved: ``Outcome/nothingInCommon(names:)`` where they share none.
    public static func inCommon(_ sources: [WorkingCorpusSource], stamp: String,
                                limit: Int = SemanticMapPicking.corpusCaptureLimit,
                                locale: Locale = .autoupdatingCurrent,
                                timeZone: TimeZone = .autoupdatingCurrent) -> Outcome {
        let sources = ordered(sources)
        guard sources.count >= 2, var shared = sources.first.map({ Set($0.documentKeys) }) else {
            return .tooFewSources(needed: 2)
        }
        for source in sources.dropFirst() { shared.formIntersection(source.documentKeys) }
        guard !shared.isEmpty else { return .nothingInCommon(names: sources.map(\.name)) }
        guard shared.count <= limit else { return .overBudget(count: shared.count, limit: limit) }
        let description = String(format: DescriptionFormat.inCommon,
                                 sources.count.formatted(.number.locale(locale)),
                                 phrases(sources, locale: locale, timeZone: timeZone))
        let subject = String(format: String(localized: "workingCorpus.derive.inCommon.name %@",
                                             defaultValue: "%@, in common"), names(sources, locale: locale))
        return outcome(keys: shared, subject: subject, stamp: stamp, description: description,
                       truncation: truncation(of: sources), sameAs: sources)
    }

    /// *Subtract…*: the documents of `kept` that `removed` does not hold.
    ///
    /// - Parameters:
    ///   - removed: The corpus whose documents are taken away.
    ///   - kept: The corpus they are taken from.
    ///   - stamp: When the corpus is made.
    ///   - limit: The record's budget.
    ///   - locale: The reader's locale.
    ///   - timeZone: The reader's time zone.
    /// - Returns: The corpus to save, or ``Outcome/nothingLeft(kept:removed:)`` where `removed` holds all of `kept`.
    public static func subtract(_ removed: WorkingCorpusSource, from kept: WorkingCorpusSource, stamp: String,
                                limit: Int = SemanticMapPicking.corpusCaptureLimit,
                                locale: Locale = .autoupdatingCurrent,
                                timeZone: TimeZone = .autoupdatingCurrent) -> Outcome {
        let left = Set(kept.documentKeys).subtracting(removed.documentKeys)
        guard !left.isEmpty else { return .nothingLeft(kept: kept.name, removed: removed.name) }
        guard left.count <= limit else { return .overBudget(count: left.count, limit: limit) }
        let description = String(format: DescriptionFormat.subtract,
                                 sourcePhrase(kept, locale: locale, timeZone: timeZone),
                                 sourcePhrase(removed, locale: locale, timeZone: timeZone))
        let subject = String(format: String(localized: "workingCorpus.derive.subtract.name %@ %@",
                                             defaultValue: "%1$@ without %2$@"), kept.name, removed.name)
        // L94: the kept corpus's truncation alone. A removed corpus cut short takes away fewer documents than a whole
        // capture would, so what is left can only hold more, and its phrase says it was cut short.
        return outcome(keys: left, subject: subject, stamp: stamp, description: description,
                       truncation: truncation(of: [kept]), sameAs: [kept])
    }

    /// A part of `source` chosen by hand, or the rest of it.
    ///
    /// Where the choice takes every document the corpus holds in a volume, the description names the volume: the
    /// screen lists a corpus by volume, and a volume's whole run is chosen at once. It names it as a reader cites it,
    /// by `volumeNames` (``volumeName(_:)``), and by its id only where the host knows no name for it (L94).
    ///
    /// - Parameters:
    ///   - source: The corpus the documents are chosen in.
    ///   - chosenKeys: The documents chosen; a key the corpus does not hold is no part of the choice.
    ///   - kept: Whether the new corpus holds the chosen documents or the rest.
    ///   - stamp: When the corpus is made.
    ///   - limit: The record's budget.
    ///   - volumeNames: Each volume's name as the description gives it, by its id (``volumeName(_:)``): the host's
    ///     catalogue, which the kit does not read. A volume it leaves out is named by its id.
    ///   - locale: The reader's locale.
    ///   - timeZone: The reader's time zone.
    /// - Returns: The corpus to save, or ``Outcome/nothingChosen`` or ``Outcome/allChosen(name:)``.
    public static func part(of source: WorkingCorpusSource, chosenKeys: Set<String>, kept: PartKept, stamp: String,
                            limit: Int = SemanticMapPicking.corpusCaptureLimit,
                            volumeNames: [String: String] = [:],
                            locale: Locale = .autoupdatingCurrent,
                            timeZone: TimeZone = .autoupdatingCurrent) -> Outcome {
        let all = Set(source.documentKeys)
        let chosen = all.intersection(chosenKeys)
        guard !chosen.isEmpty else { return .nothingChosen }
        let keys = kept == .chosen ? chosen : all.subtracting(chosen)
        guard !keys.isEmpty else { return .allChosen(name: source.name) }
        guard keys.count <= limit else { return .overBudget(count: keys.count, limit: limit) }
        let choice = choicePhrase(chosen: chosen, in: source, volumeNames: volumeNames, locale: locale)
        let description = String(
            format: kept == .chosen ? DescriptionFormat.chosen : DescriptionFormat.rest,
            sourcePhrase(source, locale: locale, timeZone: timeZone), choice)
        let subject = CountCopy.phrase(
            chosen.count,
            one: kept == .chosen
                ? String(localized: "workingCorpus.derive.part.chosen.name.one %@ %@",
                         defaultValue: "%1$@ document of %2$@")
                : String(localized: "workingCorpus.derive.part.rest.name.one %@ %@",
                         defaultValue: "%2$@ without its %1$@ chosen document"),
            many: kept == .chosen
                ? String(localized: "workingCorpus.derive.part.chosen.name.many %@ %@",
                         defaultValue: "%1$@ documents of %2$@")
                : String(localized: "workingCorpus.derive.part.rest.name.many %@ %@",
                         defaultValue: "%2$@ without its %1$@ chosen documents"),
            then: [source.name], locale: locale)
        return outcome(keys: keys, subject: subject, stamp: stamp, description: description,
                       truncation: truncation(of: [source]), sameAs: [])
    }

    // MARK: The labels

    /// A source as a new corpus's description names it: its name in quotation marks, then its count and its capture's
    /// date, its own description, its query and, where it was not whole, what it records of that:
    /// “Berlin crisis” (267 documents, captured Oct 3, 2026; Search results (years 1961); from “Berlin wall”).
    ///
    /// A Meaning search's closest matches are recorded as cut short, and its own description says what they are, so
    /// nothing is added for one.
    ///
    /// - Parameters:
    ///   - source: The source.
    ///   - locale: The locale that writes the day and groups the count.
    ///   - timeZone: The time zone that writes the day.
    /// - Returns: The phrase.
    public static func sourcePhrase(_ source: WorkingCorpusSource, locale: Locale = .autoupdatingCurrent,
                                    timeZone: TimeZone = .autoupdatingCurrent) -> String {
        var head = CountCopy.documents(source.documentCount, locale: locale)
        if let captured = source.capturedAt {
            head = String(format: String(localized: "workingCorpus.derive.source.captured %@ %@",
                                         defaultValue: "%1$@, captured %2$@"),
                          head, captured.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted,
                                                                    locale: locale, timeZone: timeZone)))
        }
        var parts = [head]
        if let description = source.sourceDescription?.trimmingCharacters(in: .whitespacesAndNewlines),
           !description.isEmpty {
            parts.append(description)
        }
        if let query = source.sourceQuery?.trimmingCharacters(in: .whitespacesAndNewlines), !query.isEmpty {
            parts.append(String(format: String(localized: "workingCorpus.derive.source.query %@",
                                               defaultValue: "from “%@”"), PinnedResultBase.quotable(query)))
        }
        switch source.truncation {
        case .truncated where source.isMeaningCapture:
            break
        case .truncated:
            parts.append(String(localized: "workingCorpus.derive.source.cutShort",
                                defaultValue: "cut short at its capture"))
        case .unrecorded:
            parts.append(String(localized: "workingCorpus.derive.source.unrecorded",
                                defaultValue: "whether its capture was whole is not recorded"))
        case .complete:
            break
        }
        return String(format: String(localized: "workingCorpus.derive.source %@ %@", defaultValue: "%1$@ (%2$@)"),
                      quoted(source.name), parts.joined(separator: "; "))
    }

    /// What a new corpus's two truncation fields say, from its sources' (L66): cut short where any source was, not
    /// recorded where one records nothing and none was cut short, and whole only where every source was.
    ///
    /// A corpus cut short records the whole count of its own capture's match where it had one. No such count exists
    /// for a set made from such a corpus, so the new one records none.
    ///
    /// **A Meaning search's closest matches count as whole** (L94; D7 of the owner's Mac sitting of 2026-12-03). They
    /// are recorded as cut short, which every reader of the flag treats with care, but nothing was cut from them: a
    /// ranking has no "every match" (`CorpusCaptureTruncation.line(documentCount:isMeaningCapture:isDerived:locale:)`),
    /// and they are the whole of what their corpus is, as ``sourcePhrase(_:locale:timeZone:)`` already said. Until L94
    /// a combination with one was recorded as cut short, and its row read *The capture stopped short of every match*
    /// where it held exactly its other source's documents. *Subtract…* passes the kept corpus alone
    /// (``subtract(_:from:stamp:limit:locale:timeZone:)``).
    ///
    /// - Parameter sources: The corpora whose truncation the new one takes.
    /// - Returns: The truncation.
    public static func truncation(of sources: [WorkingCorpusSource]) -> CorpusCaptureTruncation {
        if sources.contains(where: { source in
            if case .truncated = source.truncation { !source.isMeaningCapture } else { false }
        }) {
            return .truncated(total: nil)
        }
        if sources.contains(where: { $0.truncation == .unrecorded }) { return .unrecorded }
        return .complete
    }

    /// The order a description and a name list their sources in: the oldest capture first, then by name, then by id,
    /// so one set of corpora is named alike from whichever list it was chosen in.
    ///
    /// - Parameter sources: The corpora.
    /// - Returns: The corpora, ordered.
    public static func ordered(_ sources: [WorkingCorpusSource]) -> [WorkingCorpusSource] {
        sources.sorted { a, b in
            switch (a.capturedAt, b.capturedAt) {
            case let (x?, y?) where x != y: return x < y
            case (.some, nil): return true
            case (nil, .some): return false
            default: break
            }
            if a.name != b.name { return a.name < b.name }
            return a.id.uuidString < b.id.uuidString
        }
    }

    /// The note the question says when the new corpus holds just the documents of one of its sources.
    ///
    /// - Parameter name: That source's name.
    /// - Returns: The sentence, its period inside the name's quotation marks (the owner's answer 738).
    public static func sameDocumentsNote(as name: String) -> String {
        SemanticMapPlateScope.insideQuotes(String(format: String(
            localized: "workingCorpus.derive.note.same %@",
            defaultValue: "It holds the same documents as %@."), quoted(name)))
    }

    /// Whether `description` is one this rule writes, so that its corpus was made from others (L94; D7 of the owner's
    /// Mac sitting of 2026-12-03): it begins with the words one of the actions' descriptions begins with, before the
    /// first source it names (``DescriptionFormat``). No capture's description begins so: a search's begins *Search
    /// results* or *Meaning search*, and Chronology's, the graph's, the semantic map's and a cluster's each name their
    /// screen.
    ///
    /// A corpus records no route, and a field for one would be a CloudKit schema change, so its description says what it
    /// is, as it says a Meaning search's closest matches (`WorkingCorpusProvenance.isMeaningCapture(_:)`). A list then
    /// says of such a corpus that it was made from a capture cut short, not that its own capture stopped short
    /// (`CorpusCaptureTruncation.line(documentCount:isMeaningCapture:isDerived:locale:)`).
    ///
    /// - Parameter description: The corpus's `sourceDescription`.
    /// - Returns: `true` for a corpus made from others.
    public static func isDerivation(_ description: String?) -> Bool {
        guard let description else { return false }
        return DescriptionFormat.all.contains { format in
            guard let stem = format.components(separatedBy: "%").first, !stem.isEmpty else { return false }
            return description.hasPrefix(stem)
        }
    }

    /// A volume as a part's description names it (L94; D9 of the owner's Mac sitting): its short citation, "FRUS,
    /// 1961–1963, vol. VI", as History at State prints it and a collection names a volume again
    /// (`FRUSShortCitation`), without the marks that italicize *FRUS* in an export. No two volumes of the manifest
    /// share one. Until L94 the description named the volume by its id, "frus1961-63v06".
    ///
    /// - Parameter entry: The volume, as the catalogue describes it.
    /// - Returns: The name.
    public static func volumeName(_ entry: VolumeManifestEntry) -> String {
        FRUSShortCitation(entry).volume(in: .historyAtState).replacingOccurrences(of: "_", with: "")
    }

    /// The actions' descriptions, as formats: what each says before the sources it names, which ``isDerivation(_:)``
    /// reads a description's first words by.
    enum DescriptionFormat {
        /// *Combine…*'s: the count of corpora, then their phrases.
        static var combine: String {
            String(localized: "workingCorpus.derive.combine.source %@ %@",
                   defaultValue: "Combined from %1$@ working corpora, each document once: %2$@")
        }
        /// *Documents in Common…*'s: the count of corpora, then their phrases.
        static var inCommon: String {
            String(localized: "workingCorpus.derive.inCommon.source %@ %@",
                   defaultValue: "In common to %1$@ working corpora, the documents that each of them holds: %2$@")
        }
        /// *Subtract…*'s: the kept corpus's phrase, then the removed one's.
        static var subtract: String {
            String(localized: "workingCorpus.derive.subtract.source %@ %@",
                   defaultValue: "Subtracted: the documents of %1$@ that %2$@ does not hold")
        }
        /// A chosen part's: the corpus's phrase, then the choice.
        static var chosen: String {
            String(localized: "workingCorpus.derive.part.chosen.source %@ %@",
                   defaultValue: "Chosen by hand from %1$@: %2$@")
        }
        /// The rest of a choice's: the corpus's phrase, then the choice.
        static var rest: String {
            String(localized: "workingCorpus.derive.part.rest.source %@ %@",
                   defaultValue: "Chosen by hand from %1$@: all but %2$@")
        }
        /// The five.
        static var all: [String] { [combine, inCommon, subtract, chosen, rest] }
    }

    // MARK: Helpers

    /// The capture, or the refusal of a set the record cannot keep.
    private static func outcome(keys: Set<String>, subject: String, stamp: String, description: String,
                                truncation: CorpusCaptureTruncation, sameAs candidates: [WorkingCorpusSource]) -> Outcome {
        let capture = WorkingCorpusCapture(name: WorkingCorpusCapture.name(subject: subject, stamp: stamp),
                                           keys: keys.sorted(), sourceDescription: description,
                                           truncation: truncation)
        var notes: [String] = []
        if let same = candidates.first(where: { Set($0.documentKeys) == keys }) {
            notes.append(sameDocumentsNote(as: same.name))
        }
        return .saves(capture, notes: notes)
    }

    /// What a part of a corpus says of its choice: how many documents, and the volumes whose every document the corpus
    /// holds in them was chosen: "43 documents (every one it holds in FRUS, 1961–1963, vol. XIV, and 3 more)". Each
    /// volume is named by `volumeNames`, else by its id, in the order of their ids, which is the volumes' order on the
    /// corpus's screen.
    private static func choicePhrase(chosen: Set<String>, in source: WorkingCorpusSource,
                                     volumeNames: [String: String], locale: Locale) -> String {
        var byVolume: [String: Int] = [:]
        for key in Set(source.documentKeys) { byVolume[volumeId(of: key), default: 0] += 1 }
        var chosenByVolume: [String: Int] = [:]
        for key in chosen { chosenByVolume[volumeId(of: key), default: 0] += 1 }
        let wholeVolumes = chosenByVolume.filter { byVolume[$0.key] == $0.value }.keys.sorted()
        let count = CountCopy.documents(chosen.count, locale: locale)
        guard !wholeVolumes.isEmpty else { return count }
        let inWhole = wholeVolumes.reduce(0) { $0 + (byVolume[$1] ?? 0) }
        let others = chosen.count - inWhole
        let volumes = wholeVolumes.map { volumeNames[$0] ?? $0 }.formatted(.list(type: .and).locale(locale))
        if others == 0 {
            return String(format: String(localized: "workingCorpus.derive.part.volumes %@ %@",
                                         defaultValue: "%1$@ (every one it holds in %2$@)"), count, volumes)
        }
        return String(format: String(localized: "workingCorpus.derive.part.volumesAndMore %@ %@ %@",
                                     defaultValue: "%1$@ (every one it holds in %2$@, and %3$@ more)"),
                      count, volumes, others.formatted(.number.locale(locale)))
    }

    /// The volume of a `"volumeId/documentId"` key.
    private static func volumeId(of key: String) -> String {
        key.split(separator: "/", maxSplits: 1).first.map(String.init) ?? key
    }

    /// The sources' phrases, joined as a list.
    private static func phrases(_ sources: [WorkingCorpusSource], locale: Locale, timeZone: TimeZone) -> String {
        sources.map { sourcePhrase($0, locale: locale, timeZone: timeZone) }
            .formatted(.list(type: .and).locale(locale))
    }

    /// The sources' names, joined as a list, as a name begins.
    private static func names(_ sources: [WorkingCorpusSource], locale: Locale) -> String {
        sources.map(\.name).formatted(.list(type: .and).locale(locale))
    }

    /// The names in quotation marks, joined as a list, its commas inside the marks (the owner's answer 738).
    fileprivate static func quotedList(_ names: [String], locale: Locale) -> String {
        SemanticMapPlateScope.quotedList(names.map(quoted), locale: locale)
    }

    /// A name in quotation marks.
    fileprivate static func quoted(_ name: String) -> String {
        String(format: String(localized: "workingCorpus.derive.quoted %@", defaultValue: "“%@”"), name)
    }
}
