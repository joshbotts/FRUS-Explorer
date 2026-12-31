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

// MARK: - WorkingCorpusResolution

/// What a working corpus amounts to **on this device**.
///
/// The corpus names a fixed set of documents; a device holds whichever of them it has indexed. Both
/// numbers are facts and a researcher needs both: the denominator of any claim is the corpus, while
/// what a query can actually reach is the indexed part.
///
/// This is the pay-off of syncing the key list rather than the query (decision M-1-1). Re-resolving
/// per device would have produced the *indexed* number alone, with nothing to compare it to and no
/// way to know the two devices disagreed.
///
/// Version history:
///   1.0 — M-1: initial implementation
///   1.1 — #1761: the coverage sentence groups both counts, and says "document" when the corpus
///          holds one
///   1.2 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved into FRUSCoreKit from the app's
///          `Models/WorkingCorpusResolver.swift`, public, for the web edition's working corpora
///   1.3 — 2026-12-19 (#2197): `coverageDescription(for:)`, the coverage sentence where the host's volumes are: on a
///          server, as the web edition's are, "indexed on this server"
public struct WorkingCorpusResolution: Equatable, Sendable {

    /// Keys this device can actually query — the ones present in the index.
    public let indexedKeys: [String]
    /// Documents the corpus names, indexed or not.
    public let totalCount: Int
    /// Volumes the corpus spans that this device has not indexed.
    public let missingVolumeIds: [String]

    /// Creates a resolution from its three facts, as ``WorkingCorpusResolver/resolve(documentKeys:)``
    /// finds them.
    public init(indexedKeys: [String], totalCount: Int, missingVolumeIds: [String]) {
        self.indexedKeys = indexedKeys
        self.totalCount = totalCount
        self.missingVolumeIds = missingVolumeIds
    }

    /// Documents reachable here.
    public var indexedCount: Int { indexedKeys.count }
    /// Whether the whole corpus is reachable on this device.
    public var isComplete: Bool { indexedCount == totalCount }

    /// The coverage sentence a scope control shows.
    ///
    /// Always states both numbers, even when complete: "267 of 267" tells a reader the corpus is
    /// whole, where a bare "267 documents" leaves them to wonder whether it was clipped.
    ///
    /// Both counts are grouped, as the corpus's own row prints its size: the `%lld` form read
    /// "10914 of 10914" under a cluster whose row read 10,914 (#1761). The noun follows the
    /// corpus's size, so a corpus of one reads "1 of 1 document".
    public var coverageDescription: String {
        CountCopy.phrase(
            totalCount,
            one: String(localized: "workingCorpus.coverage.one %@ %@",
                        defaultValue: "%2$@ of %1$@ document indexed on this device"),
            many: String(localized: "workingCorpus.coverage.many %@ %@",
                         defaultValue: "%2$@ of %1$@ documents indexed on this device"),
            then: [indexedCount.formatted()])
    }

    /// The coverage sentence where the host's volumes are (#2197): on a server, which holds every volume it serves, as
    /// the web edition's does, "267 of 1,204 documents indexed on this server"; on the reader's device,
    /// ``coverageDescription``. The counts are filled in, and the noun chosen, as in the device's sentence.
    ///
    /// - Parameter place: Where the host's volumes are.
    /// - Returns: The sentence.
    public func coverageDescription(for place: LibraryPlace) -> String {
        guard place == .server else { return coverageDescription }
        return CountCopy.phrase(
            totalCount,
            one: String(localized: "workingCorpus.coverage.one.server %@ %@",
                        defaultValue: "%2$@ of %1$@ document indexed on this server"),
            many: String(localized: "workingCorpus.coverage.many.server %@ %@",
                         defaultValue: "%2$@ of %1$@ documents indexed on this server"),
            then: [indexedCount.formatted()])
    }
}

// MARK: - WorkingCorpusResolver

/// Resolves a working corpus against the local index.
///
/// Version history:
///   1.0 — M-1: initial implementation
///   1.1 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved into FRUSCoreKit, public, resolving a
///          corpus's keys (``resolve(documentKeys:)``); the app's `resolve(_:)`, which takes a
///          `WorkingCorpus`, passes its keys here
///   1.2 — 2026-12-23 (row L178): each volume is looked up once, for corpora of up to 15,000 documents. The answers are
///          the same
public struct WorkingCorpusResolver: Sendable {

    /// The indexed-volume set, used to explain which parts of a corpus are out of reach.
    public let indexedVolumeIds: Set<String>

    /// Creates a resolver for the volumes a device, or a server, has indexed.
    public init(indexedVolumeIds: Set<String>) {
        self.indexedVolumeIds = indexedVolumeIds
    }

    /// Resolves a corpus, by its `"volumeId/documentId"` keys, against the index.
    ///
    /// Membership is decided **by volume**, not by a per-document index probe. A document key whose
    /// volume is indexed is reachable; one whose volume is not, is not. That is exact rather than
    /// approximate — `IndexingPipeline` indexes a volume's documents as a unit — and it costs a set
    /// lookup per key instead of a query per key, which matters at the several-thousand-key scale a
    /// corpus can reach.
    ///
    /// Each volume is asked about once, and a key's volume is read where it stands in the key rather than copied out of
    /// it (row L178), since a list of corpora resolves each one as it draws its row: 15,000 keys take 1.4 ms on the M5
    /// Mac, where 7,500 took 3.6 ms.
    ///
    /// - Parameter documentKeys: The corpus's `documentKeys`, as the record stores them.
    /// - Returns: What the corpus amounts to against this index.
    public func resolve(documentKeys: [String]) -> WorkingCorpusResolution {
        var indexed: [String] = []
        indexed.reserveCapacity(documentKeys.count)
        var missing: Set<String> = []
        var answers: [Substring: Bool] = [:]
        for key in documentKeys {
            var volumeId = key[..<(key.utf8.firstIndex(of: UInt8(ascii: "/")) ?? key.endIndex)]
            if volumeId.isEmpty {
                // A key that begins with its slash, which no record holds: the first part that isn't empty, if any.
                guard let part = key.split(separator: "/").first else { continue }
                volumeId = part
            }
            let isIndexed: Bool
            if let answer = answers[volumeId] {
                isIndexed = answer
            } else {
                isIndexed = indexedVolumeIds.contains(String(volumeId))
                answers[volumeId] = isIndexed
                if !isIndexed { missing.insert(String(volumeId)) }
            }
            if isIndexed { indexed.append(key) }
        }
        return WorkingCorpusResolution(
            indexedKeys: indexed,
            totalCount: documentKeys.count,
            missingVolumeIds: missing.sorted()
        )
    }
}

// MARK: - DocumentScopeGate

/// Composes the document-grain constraints a search may carry at once.
///
/// A working corpus and a project History scope are both sets of documents the user asked to be
/// inside. Living here rather than in the view model because it is a rule about what a scope
/// *means*, not about how a screen holds state — and because a rule this consequential should be
/// testable without standing up a search service.
///
/// Version history:
///   1.0 — M-1: initial implementation
///   1.1 — #1577 lane 4: `combine(corpus:projectGate:pin:)`, a held base's members as a third set
///   1.2 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved into FRUSCoreKit, public, unchanged, for
///          the web edition's working corpora and History scope
public enum DocumentScopeGate {

    /// Intersects the constraints, preserving the empty-set contract.
    ///
    /// **Intersection, not replacement.** Both constraints were asked for, so a History scope inside
    /// a working corpus means the documents in both.
    ///
    /// An empty result stays an empty **array**, never `nil`: `IndexingPipeline` reads an empty
    /// `documentIds` as "match nothing" and `nil` as "no constraint". Collapsing a disjoint
    /// intersection to `nil` would search the entire corpus while two scope labels sit on screen —
    /// the worst available answer, because it looks like a result rather than an error.
    public static func combine(corpus: [String]?, projectGate: [String]?) -> [String]? {
        guard let corpus else { return projectGate }
        guard let projectGate else { return corpus }
        return Set(corpus).intersection(projectGate).sorted()
    }

    /// Intersects the constraints with a held base's members as a third set (#1577 lane 4): a search
    /// inside a held list is also inside the corpus and the History scope the list was found in.
    ///
    /// The same contract as ``combine(corpus:projectGate:)``: `nil` is no constraint, and an empty
    /// result stays an empty array, which matches nothing. A base whose members fall wholly outside a
    /// corpus applied since gives a layer that finds nothing, never one that searches the series.
    ///
    /// - Parameters:
    ///   - corpus: The applied working corpus's keys, or `nil`.
    ///   - projectGate: The project's History scope, or `nil`.
    ///   - pin: The held base's member keys, or `nil` when no base is held.
    /// - Returns: The intersection, or `nil` when no constraint is set.
    public static func combine(corpus: [String]?, projectGate: [String]?, pin: [String]?) -> [String]? {
        let scoped = combine(corpus: corpus, projectGate: projectGate)
        guard let pin else { return scoped }
        guard let scoped else { return pin }
        return Set(scoped).intersection(pin).sorted()
    }
}

// MARK: - SearchParameters + working corpus

extension SearchParameters {

    /// These parameters as a hand-off or a recalled search runs them on a screen whose applied
    /// working corpus is `corpus`: inside that corpus, and under no other document gate (#1646).
    ///
    /// A snapshot's own gates are never inherited here. Its `documentIds` and `excludeDocumentIds` carry
    /// the project's History and Focus scopes, which are live, manual choices (#377 Phase 2), or a
    /// corpus as it stood when the search was saved. The applied working corpus is the screen's own
    /// state and stays applied: its banner goes on naming it, so the search runs inside it.
    ///
    /// A saved search does run inside the set it was saved in, since row L195. Its host reads that set from the
    /// search's own list (``SavedSearchGates``), applies it so that a line names it, and passes it here as the corpus.
    ///
    /// iPhone and iPad have always run a hand-off this way, because `SearchViewModel` composes the
    /// gate from the corpus it holds each time it builds parameters. The Mac's window holds whole
    /// parameters, and until #1646 it dropped the corpus with the project's gates while its banner
    /// went on saying the search was inside it. `MacSearchViewModel.applyParameters(_:)` asks this.
    ///
    /// Moved here from the app's `Search/SearchModels.swift` in S17b (FRUS Explorer Light), public and
    /// unchanged, beside the gate it composes with, for the web edition's saved searches.
    ///
    /// - Parameter corpus: The applied working corpus's indexed keys, or `nil` when none is applied.
    /// - Returns: These parameters, with that corpus as their only document gate.
    public func runningInside(workingCorpus corpus: [String]?) -> SearchParameters {
        var parameters = self
        parameters.documentIds = DocumentScopeGate.combine(corpus: corpus, projectGate: nil)
        parameters.excludeDocumentIds = nil
        return parameters
    }
}

// MARK: - CorpusCaptureTruncation

/// What is known about whether a working corpus's capture was the whole answer to its query (#607).
///
/// Three states, not two. `unrecorded` is not a synonym for `complete`: it is the honest
/// description of every corpus captured before the fields existed, and a consumer that
/// collapses it into `complete` re-tells the lie the fields were added to stop.
///
/// Version history:
///   1.0 — #607: initial implementation, as `WorkingCorpus.CaptureTruncation`
///   1.1 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved into FRUSCoreKit, public, with the
///          reading of a corpus's two fields (``init(wasTruncated:totalMatchCount:)``) and the
///          truncation line (``line(documentCount:isMeaningCapture:locale:)``) the corpus lists and the
///          method appendix print, which were `CorporaAxis.truncationLine(_:documentCount:isMeaningCapture:)`;
///          `WorkingCorpus.CaptureTruncation` names it
///   1.2 — 2026-12-03 (L94, D7 of the owner's Mac sitting): the line of a corpus made from others says it was made from
///          a capture cut short, or not recorded, where it said its own capture was (`isDerived`)
///   1.3 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
public enum CorpusCaptureTruncation: Equatable, Sendable {
    /// The fetch stopped short. `total` is the whole-query count where the device had one.
    case truncated(total: Int?)
    /// The capture was every matching document.
    case complete
    /// Captured before the app recorded this. Nothing can be concluded either way.
    case unrecorded

    /// The truncation a corpus's two fields record — the only supported way to read them, which
    /// `WorkingCorpus.truncationAtCapture` reads them by.
    ///
    /// - Parameters:
    ///   - wasTruncated: The corpus's `wasTruncatedAtCapture`: `nil` when not recorded.
    ///   - totalMatchCount: The corpus's `totalMatchCountAtCapture`.
    public init(wasTruncated: Bool?, totalMatchCount: Int?) {
        switch wasTruncated {
        case .some(true): self = .truncated(total: totalMatchCount)
        case .some(false): self = .complete
        case nil: self = .unrecorded
        }
    }

    /// The truncation disclosure line, or `nil` when the capture was complete.
    ///
    /// A Meaning search's capture is recorded as cut short with no total (`ResultSetScope.isCapturePartial`), the
    /// value every reader of the flag treats with care, and until #1688 it read "The capture stopped short of every
    /// match", the words written for a keyword fetch. A ranking has no "every match": the line names what the set
    /// is instead, with the corpus's own count, and is drawn quiet (`CorporaAxis.drawsTruncationLineInAmber`).
    ///
    /// **A corpus made from others has no capture of its own** (L94; D7 of the owner's Mac sitting of 2026-12-03): it
    /// records its sources' state (`WorkingCorpusDerivation.truncation(of:)`), so its line says it was made from a
    /// capture cut short, or from one whose completeness is not recorded, where the sitting read *The capture stopped
    /// short of every match* under a combination.
    ///
    /// - Parameters:
    ///   - documentCount: The corpus's `documentCount`.
    ///   - isMeaningCapture: The corpus's `isMeaningCapture`.
    ///   - isDerived: Whether the corpus was made from others (`WorkingCorpusDerivation.isDerivation(_:)`).
    ///   - locale: The locale that groups the counts; the user's own unless a host or a test passes one.
    /// - Returns: The amber line for a truncated capture, the quiet line for an
    ///   unrecorded one or a Meaning search's, `nil` for a complete one.
    public func line(documentCount: Int, isMeaningCapture: Bool = false, isDerived: Bool = false,
                     locale: Locale = .autoupdatingCurrent) -> String? {
        switch self {
        case .truncated where isMeaningCapture:
            return documentCount == 1
                ? String(localized: "browser.corpora.meaning.one",
                         defaultValue: "The closest match of a Meaning search")
                : String(format: String(localized: "browser.corpora.meaning %@",
                                        defaultValue: "The %@ closest matches of a Meaning search"),
                         documentCount.formatted(.number.locale(locale)))
        case .truncated where isDerived:
            return String(localized: "browser.corpora.derived.truncated",
                          defaultValue: "Made from a truncated capture of a set of results that was too large to hold")
        case .truncated(let total?):
            return CountCopy.phrase(total,
                                    one: String(localized: "browser.corpora.truncated.one",
                                                defaultValue: "Saved %2$@ of %1$@ match"),
                                    many: String(localized: "browser.corpora.truncated.many",
                                                 defaultValue: "Saved %2$@ of %1$@ matches"),
                                    then: [documentCount.formatted(.number.locale(locale))], locale: locale)
        case .truncated(nil):
            return String(localized: "browser.corpora.truncated.noTotal",
                          defaultValue: "The capture stopped short of every match")
        case .complete:
            return nil
        case .unrecorded where isDerived:
            return String(localized: "browser.corpora.derived.unrecorded",
                          defaultValue: "Made from a capture whose completeness is not recorded")
        case .unrecorded:
            return String(localized: "browser.corpora.unrecorded",
                          defaultValue: "Capture completeness not recorded")
        }
    }
}

// MARK: - WorkingCorpusProvenance

/// What a working corpus's stored provenance sentence says about its capture (#1688).
///
/// A corpus records no route, and a field for one would be a CloudKit schema change, so the sentence the capture
/// stored (`WorkingCorpus.sourceDescription`, which the app's `ResultSetScope.captureProvenanceDescription` writes)
/// is what says the set was a Meaning search's. The corpus lists and the method appendix then say "The 100 closest
/// matches of a Meaning search" of it (``CorpusCaptureTruncation/line(documentCount:isMeaningCapture:locale:)``),
/// where a keyword capture cut short is said to have stopped short of every match.
///
/// Version history:
///   1.0 — #1688: initial implementation, as `ResultSetScope.meaningProvenance` and
///          `isMeaningCaptureProvenance(_:)` in the app's `Search/ResultSetScope.swift`
///   1.1 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved into FRUSCoreKit, public and unchanged, for the
///          coverage block of the web edition's method appendix; `ResultSetScope` keeps both names, and the
///          singular sentence it writes for a capture of one
public enum WorkingCorpusProvenance {

    /// A Meaning search's provenance sentence, with `%@` where the count of its closest matches goes.
    public static var meaningSearch: String {
        String(localized: "corpus.save.source.meaning %@",
               defaultValue: "Meaning search — the %@ closest matches")
    }

    /// Whether `description` is the provenance a capture stores for a Meaning search.
    ///
    /// Both of its forms, "Meaning search — the 100 closest matches" and "Meaning search — the closest match",
    /// begin with the words the plural form prints before its count, and no other capture's sentence does: a
    /// keyword list's is "Search results", words found in a Meaning list's "Words found in…", a lasso's and a
    /// cluster's the semantic map's. A corpus saved from a Meaning list before #1598 was recorded as "Search
    /// results" and is not recognised, since nothing on its record tells it from a keyword capture.
    ///
    /// - Parameter description: `WorkingCorpus.sourceDescription`.
    /// - Returns: `true` for a Meaning search's provenance.
    public static func isMeaningCapture(_ description: String?) -> Bool {
        guard let description,
              let stem = meaningSearch.components(separatedBy: "%@").first,
              !stem.isEmpty else { return false }
        return description.hasPrefix(stem)
    }
}

// MARK: - WorkingCorpusCapture

/// A set of documents a screen saves as a working corpus, resolved by that screen's own rule: the keys
/// the record keeps, the whole count beside them, and the name and the source description it is saved
/// under (#1990, L42).
///
/// The record a capture writes is the one the Clusters index and the semantic map's lasso write
/// (`ClustersBrowseView`, `SemanticMapSpikeView`): the keys written out, cut at the record's budget of
/// ``SemanticMapPicking/corpusCaptureLimit`` with the whole count beside them; no query, since no words
/// produced the set; a description that is enough to make the set again by hand; the volumes indexed at
/// capture; and the two truncation fields, recorded whether or not the budget cut the set. A screen that
/// saves one builds its capture through its own rule (the cross-reference graph's is
/// `CrossReferenceGraphCapture`) and writes it through the app's one helper, which says what the save
/// holds before it and what it did after it. Chronology's save of a range (L56) is the second screen.
///
/// A corpus made from others (L66, `WorkingCorpusDerivation`) records what its sources say of their own truncation
/// (``truncationAtCapture``), where a screen's capture records whether the budget cut it.
///
/// Version history:
///   1.0 — 2026-11-27 (#1990, L42): initial implementation, for the cross-reference graph's save
///   1.1 — 2026-11-29 (L66): ``truncationAtCapture``, which a corpus made from others takes from its sources
///          (``init(name:keys:sourceDescription:truncation:)``), and the two fields the record is written with
///          (``recordedWasTruncated``, ``recordedTotalMatchCount``); a screen's capture records what it recorded before
///   1.2 — 2026-12-19 (#2197): `statement(coverage:notes:place:locale:)`, the statement where the host's volumes are: on
///          a server, as the web edition's are, its documents "indexed on this server"
///   1.3 — 2026-12-31 (row L195): ``sourceQuery``, the words of a saved search kept as a corpus, and the statement's first
///          line sets its period inside the quotation marks of a set's name
public struct WorkingCorpusCapture: Equatable, Sendable {

    /// The name the corpus is saved under (``name(subject:stamp:)``).
    public let name: String
    /// The `"volumeId/documentId"` keys the record keeps, each once and in the capture's order: at most
    /// ``SemanticMapPicking/corpusCaptureLimit``.
    public let documentKeys: [String]
    /// Every document the capture held, kept or not.
    public let total: Int
    /// Where the set came from, for the corpus lists and the exports.
    public let sourceDescription: String
    /// The words that found the set, or `nil` where no words did (row L195). A saved search has them; a graph, a range of
    /// dates or a part of a map has none.
    public let sourceQuery: String?
    /// What the record's two truncation fields say of the set: cut short where the budget cut it, and otherwise
    /// whole for a screen's capture, or what the sources say of themselves for a corpus made from others (L66).
    public let truncationAtCapture: CorpusCaptureTruncation

    /// A capture of `keys`, each once and in their order, cut at the record's budget: recorded as cut short, with
    /// its whole count, where the budget cut it, and as whole where it did not.
    ///
    /// - Parameters:
    ///   - name: The name it is saved under.
    ///   - keys: Every document it holds, as `"volumeId/documentId"` keys, in the order the budget keeps
    ///     them; a key given twice counts once.
    ///   - sourceDescription: Where the set came from.
    public init(name: String, keys: [String], sourceDescription: String) {
        self.init(name: name, keys: keys, sourceDescription: sourceDescription, truncation: .complete)
    }

    /// A capture of `keys` whose truncation its sources decide (L66): a corpus made from others records what they say
    /// of themselves (`WorkingCorpusDerivation.truncation(of:)`). A cut at the record's budget is recorded over it, as
    /// cut short with the whole count.
    ///
    /// - Parameters:
    ///   - name: The name it is saved under.
    ///   - keys: Every document it holds, each once and in the order the budget keeps them.
    ///   - sourceDescription: Where the set came from.
    ///   - truncation: What the record says of the set where the budget keeps all of it.
    ///   - sourceQuery: The words that found the set, or `nil` where no words did.
    public init(name: String, keys: [String], sourceDescription: String, truncation: CorpusCaptureTruncation,
                sourceQuery: String? = nil) {
        var seen = Set<String>()
        let unique = keys.filter { seen.insert($0).inserted }
        self.name = name
        self.documentKeys = Array(unique.prefix(SemanticMapPicking.corpusCaptureLimit))
        self.total = unique.count
        self.sourceDescription = sourceDescription
        self.sourceQuery = sourceQuery
        self.truncationAtCapture = unique.count > SemanticMapPicking.corpusCaptureLimit
            ? .truncated(total: unique.count) : truncation
    }

    /// Whether the record keeps fewer documents than the capture held.
    public var isTruncated: Bool { total > documentKeys.count }

    /// The record's `wasTruncatedAtCapture`: `nil` where the set's completeness is not recorded, the inverse of
    /// `CorpusCaptureTruncation.init(wasTruncated:totalMatchCount:)`.
    public var recordedWasTruncated: Bool? {
        switch truncationAtCapture {
        case .truncated: return true
        case .complete: return false
        case .unrecorded: return nil
        }
    }

    /// The record's `totalMatchCountAtCapture`: the whole count where it is known, which for a set recorded as whole
    /// is ``total``.
    public var recordedTotalMatchCount: Int? {
        switch truncationAtCapture {
        case .truncated(let total): return total
        case .complete: return total
        case .unrecorded: return nil
        }
    }

    /// The name a capture is saved under: what it is, and when, in the semantic map's form
    /// (`SemanticMapCapture.corpusName(regionNames:stamp:)`). The app looks a corpus up by its name, and
    /// names are not unique, so two saves of one set must not share one: the stamp tells them apart.
    ///
    /// - Parameters:
    ///   - subject: What the set is.
    ///   - stamp: When it was taken (``stamp(for:locale:timeZone:)``).
    /// - Returns: The name.
    public static func name(subject: String, stamp: String) -> String {
        "\(subject) — \(stamp)"
    }

    /// A capture's time as its name carries it: the semantic map's stamp
    /// (`SemanticMapCapture.stamp(for:locale:timeZone:)`), the date abbreviated and the time short.
    ///
    /// - Parameters:
    ///   - date: When the capture was taken.
    ///   - locale: The reader's locale; the app passes its current one.
    ///   - timeZone: The reader's time zone; the app passes its current one.
    /// - Returns: The stamp.
    public static func stamp(for date: Date, locale: Locale = .autoupdatingCurrent,
                             timeZone: TimeZone = .autoupdatingCurrent) -> String {
        SemanticMapCapture.stamp(for: date, locale: locale, timeZone: timeZone)
    }

    /// The line that says a save keeps fewer documents than its capture held, or `nil` when it keeps
    /// them all: the lasso's words (`semanticMap.lasso.truncated %lld %lld`), with both counts grouped.
    ///
    /// - Parameter locale: The locale that groups the counts.
    /// - Returns: The line, or `nil`.
    public func truncationLine(locale: Locale = .autoupdatingCurrent) -> String? {
        guard isTruncated else { return nil }
        return String(format: String(localized: "workingCorpus.capture.truncated %@ %@",
                                     defaultValue: "Saving the first %1$@ of %2$@."),
                      documentKeys.count.formatted(.number.locale(locale)),
                      total.formatted(.number.locale(locale)))
    }

    /// What the save holds, said before it: where the set comes from, how many of its documents this
    /// device has indexed (``WorkingCorpusResolution/coverageDescription``, as the lasso's card says it),
    /// the budget's cut when it makes one, and whatever the screen adds about what it leaves out.
    ///
    /// The coverage comes first after the source because the save may hold documents in volumes this
    /// device has not indexed: applying the corpus narrows to the indexed ones, and one with none is
    /// refused, so the reader hears it at capture rather than in Search.
    ///
    /// - Parameters:
    ///   - coverage: The capture's kept keys resolved against this device's index.
    ///   - notes: Sentences the screen adds, in order.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The statement, one sentence to a line.
    public func statement(coverage: WorkingCorpusResolution, notes: [String] = [],
                          locale: Locale = .autoupdatingCurrent) -> String {
        var lines = [sourceSentence, "\(coverage.coverageDescription)."]
        if let truncation = truncationLine(locale: locale) { lines.append(truncation) }
        lines.append(contentsOf: notes)
        return lines.joined(separator: "\n")
    }

    /// What the save holds, where the host's volumes are (#2197): on a server, which holds every volume it serves, as
    /// the web edition's does, its coverage says how many of the documents are indexed on this server
    /// (``WorkingCorpusResolution/coverageDescription(for:)``); on the reader's device,
    /// ``statement(coverage:notes:locale:)``'s.
    ///
    /// - Parameters:
    ///   - coverage: The capture's kept keys resolved against the host's index.
    ///   - notes: Sentences the screen adds, in order.
    ///   - place: Where the host's volumes are.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The statement, one sentence to a line.
    public func statement(coverage: WorkingCorpusResolution, notes: [String] = [], place: LibraryPlace,
                          locale: Locale = .autoupdatingCurrent) -> String {
        guard place == .server else { return statement(coverage: coverage, notes: notes, locale: locale) }
        var lines = [sourceSentence, "\(coverage.coverageDescription(for: .server))."]
        if let truncation = truncationLine(locale: locale) { lines.append(truncation) }
        lines.append(contentsOf: notes)
        return lines.joined(separator: "\n")
    }

    /// The description as the statement's first sentence, with its period inside the quotation marks of a name that ends it:
    /// The tag “Containment.” (row L195).
    private var sourceSentence: String { SemanticMapPlateScope.insideQuotes("\(sourceDescription).") }

    /// What the save did, said after it: the name it was saved under, or that it failed.
    ///
    /// - Parameter savedName: The name the corpus was saved under, or `nil` when the save failed.
    /// - Returns: The sentence the screen shows and VoiceOver hears.
    public static func outcome(savedName: String?) -> String {
        guard let savedName else {
            return String(localized: "workingCorpus.capture.failed",
                          defaultValue: "The working corpus could not be saved.")
        }
        return String(format: String(localized: "workingCorpus.capture.saved %@",
                                     defaultValue: "Saved as the working corpus “%@”"), savedName)
    }
}
