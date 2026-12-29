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

import Testing
import Foundation
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// The kit's half of L66 (plan of record of 2026-11-25, decisions 263 and 265): working corpora combined and divided,
// each result a new corpus whose name and description say how it was made. The rule runs over values, so the package
// holds it here, and a host other than the app makes the same corpus from the same corpora.
//
// Version history:
//   1.0 — 2026-11-29 (L66): initial implementation
//   1.1 — 2026-12-03 (L94, D7 of the owner's Mac sitting): a Meaning search's closest matches leave a corpus made from
//          them whole, and a subtraction takes its truncation from the corpus it keeps
//   1.2 — 2026-12-21 (row L169, the owner's answer 738): each comma and period inside its closing quotation mark

// MARK: - Fixtures

/// Corpora over two small volumes, written out where a test reads a description word for word.
enum DerivationFixture {

    static let locale = Locale(identifier: "en_US")
    static let zone = TimeZone(identifier: "UTC")!
    static let stamp = "Nov 29, 2026 at 10:15 AM"

    /// Noon on `day` (`yyyy-MM-dd`), UTC.
    static func noon(_ day: String) -> Date {
        ISO8601DateFormatter().date(from: "\(day)T12:00:00Z")!
    }

    /// A corpus as a list hands it to the rule.
    static func source(_ name: String, _ keys: [String], captured: String? = "2026-10-03",
                       query: String? = nil, description: String? = "Search results",
                       truncation: CorpusCaptureTruncation = .complete) -> WorkingCorpusSource {
        WorkingCorpusSource(id: UUID(), name: name, documentKeys: keys, capturedAt: captured.map(noon),
                            sourceQuery: query, sourceDescription: description, truncation: truncation)
    }

    /// “Berlin” (3 documents, captured Oct 3, 2026; Search results; from “berlin wall”).
    static let berlin = source("Berlin", ["v1/d1", "v1/d2", "v2/d3"], captured: "2026-10-03", query: "berlin wall")
    /// “Cuba” (2 documents, captured Oct 5, 2026; Chronology, Oct 1 – 31, 1962: every document …).
    static let cuba = source("Cuba", ["v1/d2", "v2/d4"], captured: "2026-10-05",
                             description: "Chronology, Oct 1 – 31, 1962: every document whose dates overlap the range")
    /// “Laos” (2 documents, captured Oct 7, 2026; Cross-reference graph of v1, Doc. 2, at 1 hop).
    static let laos = source("Laos", ["v1/d2", "v3/d9"], captured: "2026-10-07",
                             description: "Cross-reference graph of v1, Doc. 2, at 1 hop")

    static let berlinPhrase = "“Berlin” (3 documents, captured Oct 3, 2026; Search results; from “berlin wall”)"
    static let cubaPhrase = "“Cuba” (2 documents, captured Oct 5, 2026; Chronology, Oct 1 – 31, 1962: every document whose dates overlap the range)"
    static let laosPhrase = "“Laos” (2 documents, captured Oct 7, 2026; Cross-reference graph of v1, Doc. 2, at 1 hop)"

    static func combine(_ sources: [WorkingCorpusSource], limit: Int = SemanticMapPicking.corpusCaptureLimit)
        -> WorkingCorpusDerivation.Outcome {
        WorkingCorpusDerivation.combine(sources, stamp: stamp, limit: limit, locale: locale, timeZone: zone)
    }

    static func inCommon(_ sources: [WorkingCorpusSource]) -> WorkingCorpusDerivation.Outcome {
        WorkingCorpusDerivation.inCommon(sources, stamp: stamp, locale: locale, timeZone: zone)
    }

    static func subtract(_ removed: WorkingCorpusSource, from kept: WorkingCorpusSource)
        -> WorkingCorpusDerivation.Outcome {
        WorkingCorpusDerivation.subtract(removed, from: kept, stamp: stamp, locale: locale, timeZone: zone)
    }

    static func part(_ source: WorkingCorpusSource, chosen: Set<String>,
                     kept: WorkingCorpusDerivation.PartKept) -> WorkingCorpusDerivation.Outcome {
        WorkingCorpusDerivation.part(of: source, chosenKeys: chosen, kept: kept, stamp: stamp,
                                     locale: locale, timeZone: zone)
    }
}

// MARK: - Combine

@Suite("L66 — Combine…: every document any of the corpora holds, each once")
struct WorkingCorpusCombineTests {

    @Test("Two corpora: their documents each once, the name by rule, and a description that names both")
    func twoCorpora() throws {
        let outcome = DerivationFixture.combine([DerivationFixture.berlin, DerivationFixture.cuba])
        let capture = try #require(outcome.capture, "two corpora that fit the budget are combined")
        #expect(capture.documentKeys == ["v1/d1", "v1/d2", "v2/d3", "v2/d4"])
        #expect(capture.total == 4, "v1/d2 is in both and counts once")
        #expect(capture.name == "Berlin and Cuba, combined — \(DerivationFixture.stamp)")
        #expect(capture.sourceDescription == "Combined from 2 working corpora, each document once: "
                + "\(DerivationFixture.berlinPhrase) and \(DerivationFixture.cubaPhrase)")
        #expect(capture.truncationAtCapture == .complete)
        #expect(capture.recordedWasTruncated == false)
        #expect(capture.recordedTotalMatchCount == 4)
        #expect(outcome.refusal(locale: DerivationFixture.locale) == nil)
        if case .saves(_, let notes) = outcome { #expect(notes.isEmpty) }
    }

    @Test("Three corpora, given in any order, are named oldest first")
    func threeCorporaOldestFirst() throws {
        let given = [DerivationFixture.laos, DerivationFixture.berlin, DerivationFixture.cuba]
        let capture = try #require(DerivationFixture.combine(given).capture)
        #expect(capture.documentKeys == ["v1/d1", "v1/d2", "v2/d3", "v2/d4", "v3/d9"])
        #expect(capture.name == "Berlin, Cuba, and Laos, combined — \(DerivationFixture.stamp)")
        #expect(capture.sourceDescription == "Combined from 3 working corpora, each document once: "
                + "\(DerivationFixture.berlinPhrase), \(DerivationFixture.cubaPhrase), and \(DerivationFixture.laosPhrase)")
        let reversed = try #require(DerivationFixture.combine(Array(given.reversed())).capture)
        #expect(reversed == capture, "one set of corpora is named alike from whichever list it was chosen in")
    }

    @Test("A source cut short at its capture is named as cut short, and so is the new corpus, with no total")
    func sourceCutShort() throws {
        let cut = DerivationFixture.source("Cut", ["v1/d1", "v1/d7"], captured: "2026-10-04",
                                           description: "Search results — the highest-scoring 2 of 40 matches",
                                           truncation: .truncated(total: 40))
        let capture = try #require(DerivationFixture.combine([DerivationFixture.berlin, cut]).capture)
        #expect(capture.sourceDescription.contains(
            "“Cut” (2 documents, captured Oct 4, 2026; Search results — the highest-scoring 2 of 40 matches; cut short at its capture)"))
        #expect(capture.truncationAtCapture == .truncated(total: nil))
        #expect(capture.recordedWasTruncated == true)
        #expect(capture.recordedTotalMatchCount == nil,
                "no whole count exists for a set made from a corpus cut short")
        #expect(!capture.isTruncated, "the budget did not cut it, so the save says nothing of the budget")
        #expect(capture.truncationLine() == nil)
    }

    @Test("A source that records nothing makes a corpus that records nothing, where none was cut short")
    func sourceRecordsNothing() throws {
        let legacy = DerivationFixture.source("Legacy", ["v2/d5"], captured: "2026-09-01", truncation: .unrecorded)
        let capture = try #require(DerivationFixture.combine([DerivationFixture.berlin, legacy]).capture)
        #expect(capture.sourceDescription.contains(
            "“Legacy” (1 document, captured Sep 1, 2026; Search results; whether its capture was whole is not recorded)"))
        #expect(capture.truncationAtCapture == .unrecorded)
        #expect(capture.recordedWasTruncated == nil)
        #expect(capture.recordedTotalMatchCount == nil)
    }

    @Test("Cut short wins over not recorded, and whole needs every source whole")
    func truncationStates() {
        let cut = DerivationFixture.source("Cut", ["v1/d1"], truncation: .truncated(total: nil))
        let legacy = DerivationFixture.source("Legacy", ["v1/d2"], truncation: .unrecorded)
        let whole = DerivationFixture.source("Whole", ["v1/d3"])
        #expect(WorkingCorpusDerivation.truncation(of: [cut, legacy, whole]) == .truncated(total: nil))
        #expect(WorkingCorpusDerivation.truncation(of: [legacy, whole]) == .unrecorded)
        #expect(WorkingCorpusDerivation.truncation(of: [whole, DerivationFixture.berlin]) == .complete)
    }

    /// L94 (D7 of the sitting of 2026-12-03): a Meaning search's closest matches are recorded as cut short, the value
    /// every reader of the flag treats with care, but nothing was cut from them: they are the whole of what the corpus
    /// is. Until L94 a corpus made with one was recorded as cut short, and its row read *The capture stopped short of
    /// every match* where it held exactly Berlin's documents.
    @Test("A Meaning search's closest matches are not called cut short, and leave the new corpus whole")
    func meaningSource() throws {
        let meaning = DerivationFixture.source("Meaning", ["v2/d6", "v2/d7"], captured: "2026-10-06",
                                               description: "Meaning search — the 2 closest matches",
                                               truncation: .truncated(total: nil))
        #expect(meaning.isMeaningCapture)
        let capture = try #require(DerivationFixture.combine([DerivationFixture.berlin, meaning]).capture)
        #expect(capture.sourceDescription.contains(
            "“Meaning” (2 documents, captured Oct 6, 2026; Meaning search — the 2 closest matches)"))
        #expect(!capture.sourceDescription.contains("cut short"))
        #expect(capture.truncationAtCapture == .complete,
                "the new corpus holds every document of its sources, and nothing was cut from a Meaning list")
        #expect(!WorkingCorpusProvenance.isMeaningCapture(capture.sourceDescription),
                "the app tells a Meaning capture by its description's first words, which a new corpus's are not")
    }

    @Test("Over the budget the combination is refused, saying both numbers")
    func overTheBudget() {
        let outcome = DerivationFixture.combine([DerivationFixture.berlin, DerivationFixture.cuba], limit: 3)
        #expect(outcome == .overBudget(count: 4, limit: 3))
        #expect(outcome.capture == nil)
        #expect(outcome.refusal(locale: DerivationFixture.locale)
                == "The new corpus would hold 4 documents, more than the 3 a working corpus keeps. Nothing was saved.")
    }

    /// The limit is 15,000 since row L178. Over it, *Combine…* still saves nothing and says both numbers (decision 302).
    @Test("At the record's own budget, 14,999 and 15,000 keys are saved and 15,001 are refused")
    func atTheRecordsBudget() throws {
        let first = DerivationFixture.source("First", (1...8_000).map { "v1/d\($0)" })
        let second = DerivationFixture.source("Second", (7_001...14_999).map { "v1/d\($0)" })
        let third = DerivationFixture.source("Third", ["v9/d1"])
        let under = try #require(DerivationFixture.combine([first, second]).capture)
        #expect(under.documentKeys.count == 14_999 && !under.isTruncated)
        let fits = try #require(DerivationFixture.combine([first, second, third]).capture)
        #expect(fits.documentKeys.count == 15_000 && !fits.isTruncated)
        let fourth = DerivationFixture.source("Fourth", ["v9/d1", "v9/d2"])
        let over = DerivationFixture.combine([first, second, third, fourth])
        #expect(over == .overBudget(count: 15_001, limit: 15_000))
        #expect(over.refusal(locale: DerivationFixture.locale)
                == "The new corpus would hold 15,001 documents, more than the 15,000 a working corpus keeps. Nothing was saved.")
    }

    @Test("A combination that holds just one source's documents says so before the save")
    func sameDocumentsAsASource() {
        let part = DerivationFixture.source("Part", ["v1/d1", "v1/d2"], captured: "2026-10-08")
        guard case .saves(let capture, let notes) = DerivationFixture.combine([DerivationFixture.berlin, part]) else {
            Issue.record("the combination was refused")
            return
        }
        #expect(capture.documentKeys == DerivationFixture.berlin.documentKeys.sorted())
        #expect(notes == ["It holds the same documents as “Berlin.”"])
    }

    @Test("One corpus is not a combination")
    func oneCorpus() {
        let outcome = DerivationFixture.combine([DerivationFixture.berlin])
        #expect(outcome == .tooFewSources(needed: 2))
        #expect(outcome.refusal(locale: DerivationFixture.locale) != nil)
    }
}

// MARK: - Documents in common

@Suite("L66 — Documents in Common…: the documents every chosen corpus holds")
struct WorkingCorpusInCommonTests {

    @Test("Two corpora: the documents both hold, named and described as in common")
    func twoCorpora() throws {
        let capture = try #require(DerivationFixture.inCommon([DerivationFixture.cuba, DerivationFixture.berlin]).capture)
        #expect(capture.documentKeys == ["v1/d2"])
        #expect(capture.name == "Berlin and Cuba, in common — \(DerivationFixture.stamp)")
        #expect(capture.sourceDescription == "In common to 2 working corpora, the documents that each of them holds: "
                + "\(DerivationFixture.berlinPhrase) and \(DerivationFixture.cubaPhrase)")
        #expect(capture.truncationAtCapture == .complete)
    }

    @Test("Three corpora: only what all three hold")
    func threeCorpora() throws {
        let capture = try #require(DerivationFixture.inCommon(
            [DerivationFixture.berlin, DerivationFixture.cuba, DerivationFixture.laos]).capture)
        #expect(capture.documentKeys == ["v1/d2"])
        #expect(capture.sourceDescription.hasPrefix("In common to 3 working corpora"))
    }

    @Test("Corpora that share no document make nothing, and say so")
    func nothingInCommon() {
        let other = DerivationFixture.source("Other", ["v4/d1"], captured: "2026-10-09")
        let outcome = DerivationFixture.inCommon([other, DerivationFixture.berlin])
        #expect(outcome == .nothingInCommon(names: ["Berlin", "Other"]))
        #expect(outcome.refusal(locale: DerivationFixture.locale)
                == "“Berlin” and “Other” have no document in common. Nothing was saved.")
    }

    /// Row L169 (the owner's answer 738): the list's commas sit outside the closing quotation marks until then.
    @Test("Three corpora that share no document are listed with each comma inside its closing quotation mark")
    func threeWithNothingInCommon() {
        func refusal(_ names: [String], _ locale: Locale = DerivationFixture.locale) -> String? {
            DerivationFixture.inCommon(names.enumerated().map { place, name in
                DerivationFixture.source(name, ["v\(place)/d1"], captured: "2026-10-0\(place + 1)")
            }).refusal(locale: locale)
        }
        #expect(refusal(["Berlin", "Cuba", "Laos"])
                == "“Berlin,” “Cuba,” and “Laos” have no document in common. Nothing was saved.")
        // The list's comma stays after a question, which a sentence's one name would drop.
        #expect(refusal(["Who lost China?", "Cuba", "Laos"])
                == "“Who lost China?,” “Cuba,” and “Laos” have no document in common. Nothing was saved.")
        // A mark inside a name is the reader's own, and a name may hold another's.
        #expect(refusal(["The “Berlin”, 1961", "Berlin", "Cuba"])
                == "“The “Berlin”, 1961,” “Berlin,” and “Cuba” have no document in common. Nothing was saved.")
        // A name with an Arabic or a Hebrew letter in it, which `Foundation` puts between two invisible marks: the comma
        // stood outside the quotation mark after it until row L198 (issue 2435).
        #expect(refusal(["The Shah (شاه)", "Letter to Eden", "Note"])
                == "\u{2068}“The Shah (شاه),”\u{2069} “Letter to Eden,” and “Note” have no document in common. Nothing was saved.")
        #expect(refusal(["Berlin", "כנסת", "Cuba"])
                == "“Berlin,” \u{2068}“כנסת,”\u{2069} and “Cuba” have no document in common. Nothing was saved.")
        // A locale that writes no comma before the last name, and one that writes another mark.
        #expect(refusal(["Berlin", "Cuba", "Laos"], Locale(identifier: "en_GB"))
                == "“Berlin,” “Cuba” and “Laos” have no document in common. Nothing was saved.")
    }

    @Test("The documents a Meaning search's closest matches hold in common with a whole corpus are whole (L94)")
    func meaningSource() throws {
        let meaning = DerivationFixture.source("Meaning", ["v1/d2", "v2/d6"], captured: "2026-10-06",
                                               description: "Meaning search — the 2 closest matches",
                                               truncation: .truncated(total: nil))
        let capture = try #require(DerivationFixture.inCommon([DerivationFixture.berlin, meaning]).capture)
        #expect(capture.documentKeys == ["v1/d2"])
        #expect(capture.truncationAtCapture == .complete)
    }

    @Test("A source cut short makes the documents in common cut short")
    func sourceCutShort() throws {
        let cut = DerivationFixture.source("Cut", ["v1/d2"], captured: "2026-10-04", truncation: .truncated(total: 9))
        let capture = try #require(DerivationFixture.inCommon([DerivationFixture.berlin, cut]).capture)
        #expect(capture.truncationAtCapture == .truncated(total: nil))
    }
}

// MARK: - Subtract

@Suite("L66 — Subtract…: one corpus's documents without another's")
struct WorkingCorpusSubtractTests {

    @Test("The kept corpus's documents the other does not hold, named and described as one without the other")
    func subtract() throws {
        let capture = try #require(DerivationFixture.subtract(DerivationFixture.cuba, from: DerivationFixture.berlin).capture)
        #expect(capture.documentKeys == ["v1/d1", "v2/d3"])
        #expect(capture.name == "Berlin without Cuba — \(DerivationFixture.stamp)")
        #expect(capture.sourceDescription == "Subtracted: the documents of \(DerivationFixture.berlinPhrase) "
                + "that \(DerivationFixture.cubaPhrase) does not hold")
    }

    @Test("Which is which matters")
    func order() throws {
        let other = try #require(DerivationFixture.subtract(DerivationFixture.berlin, from: DerivationFixture.cuba).capture)
        #expect(other.documentKeys == ["v2/d4"])
        #expect(other.name == "Cuba without Berlin — \(DerivationFixture.stamp)")
    }

    @Test("A subtraction that leaves nothing makes nothing, and says so")
    func leavesNothing() {
        let inside = DerivationFixture.source("Inside", ["v1/d1", "v1/d2"], captured: "2026-10-08")
        let outcome = DerivationFixture.subtract(DerivationFixture.berlin, from: inside)
        #expect(outcome == .nothingLeft(kept: "Inside", removed: "Berlin"))
        #expect(outcome.refusal(locale: DerivationFixture.locale)
                == "Every document of “Inside” is in “Berlin,” so nothing would be left. Nothing was saved.")
        // A name that ends in a question mark takes no comma: the sentence's helper drops it.
        let asked = DerivationFixture.source("Who lost China?", ["v1/d1", "v1/d2", "v1/d3"], captured: "2026-10-02")
        #expect(DerivationFixture.subtract(asked, from: inside).refusal(locale: DerivationFixture.locale)
                == "Every document of “Inside” is in “Who lost China?” so nothing would be left. Nothing was saved.")
    }

    @Test("A subtraction that takes nothing away says it holds the kept corpus's documents")
    func takesNothingAway() {
        let elsewhere = DerivationFixture.source("Elsewhere", ["v4/d1"], captured: "2026-10-09")
        guard case .saves(let capture, let notes) = DerivationFixture.subtract(elsewhere, from: DerivationFixture.berlin)
        else {
            Issue.record("the subtraction was refused")
            return
        }
        #expect(capture.documentKeys == DerivationFixture.berlin.documentKeys.sorted())
        #expect(notes == ["It holds the same documents as “Berlin.”"])
    }

    /// L94 (D7): a corpus cut short takes away fewer documents than a whole capture of its query would, so what is left
    /// of the other can only hold more, never fewer. The description names it as cut short at its capture.
    @Test("The removed corpus cut short leaves the result as whole as the kept one")
    func removedCutShort() throws {
        let cut = DerivationFixture.source("Cut", ["v1/d1"], captured: "2026-10-04", truncation: .truncated(total: 12))
        let capture = try #require(DerivationFixture.subtract(cut, from: DerivationFixture.berlin).capture)
        #expect(capture.truncationAtCapture == .complete)
        #expect(capture.sourceDescription.contains("cut short at its capture"))
        let legacy = DerivationFixture.source("Legacy", ["v1/d2"], captured: "2026-09-01", truncation: .unrecorded)
        #expect(try #require(DerivationFixture.subtract(legacy, from: DerivationFixture.berlin).capture)
            .truncationAtCapture == .complete, "nor does a removed corpus that records nothing")
    }

    @Test("The kept corpus cut short, or recording nothing, makes the result so")
    func keptCutShort() throws {
        let cut = DerivationFixture.source("Cut", ["v1/d1", "v1/d7"], captured: "2026-10-04",
                                           truncation: .truncated(total: 12))
        #expect(try #require(DerivationFixture.subtract(DerivationFixture.berlin, from: cut).capture)
            .truncationAtCapture == .truncated(total: nil))
        let legacy = DerivationFixture.source("Legacy", ["v1/d1", "v1/d8"], captured: "2026-09-01",
                                              truncation: .unrecorded)
        #expect(try #require(DerivationFixture.subtract(DerivationFixture.berlin, from: legacy).capture)
            .truncationAtCapture == .unrecorded)
    }

    @Test("A Meaning search's closest matches, kept or taken away, leave the result whole (L94)")
    func meaningSubtracted() throws {
        let meaning = DerivationFixture.source("Meaning", ["v1/d1", "v2/d6"], captured: "2026-10-06",
                                               description: "Meaning search — the 2 closest matches",
                                               truncation: .truncated(total: nil))
        #expect(try #require(DerivationFixture.subtract(meaning, from: DerivationFixture.berlin).capture)
            .truncationAtCapture == .complete)
        #expect(try #require(DerivationFixture.subtract(DerivationFixture.berlin, from: meaning).capture)
            .truncationAtCapture == .complete)
    }
}

// MARK: - A part chosen by hand

@Suite("L66 — part of a corpus saved as a new one: the documents chosen, or the rest")
struct WorkingCorpusPartTests {

    /// Two documents in `v1` and three in `v2`.
    static let corpus = DerivationFixture.source("Ostpolitik", ["v1/d1", "v1/d2", "v2/d3", "v2/d4", "v2/d5"],
                                                 captured: "2026-10-03", description: "Search results (years 1970)")
    static let phrase = "“Ostpolitik” (5 documents, captured Oct 3, 2026; Search results (years 1970))"

    @Test("The documents chosen, named for how many and the corpus they came from")
    func chosen() throws {
        let capture = try #require(DerivationFixture.part(Self.corpus, chosen: ["v2/d3"], kept: .chosen).capture)
        #expect(capture.documentKeys == ["v2/d3"])
        #expect(capture.name == "1 document of Ostpolitik — \(DerivationFixture.stamp)")
        #expect(capture.sourceDescription == "Chosen by hand from \(Self.phrase): 1 document")
    }

    @Test("The rest of a choice, named for the corpus and what was set aside")
    func rest() throws {
        let capture = try #require(DerivationFixture.part(Self.corpus, chosen: ["v2/d3", "v2/d4"], kept: .rest).capture)
        #expect(capture.documentKeys == ["v1/d1", "v1/d2", "v2/d5"])
        #expect(capture.name == "Ostpolitik without its 2 chosen documents — \(DerivationFixture.stamp)")
        #expect(capture.sourceDescription == "Chosen by hand from \(Self.phrase): all but 2 documents")
    }

    @Test("A volume chosen whole is named, alone and with documents besides")
    func wholeVolumes() throws {
        let volume = try #require(DerivationFixture.part(Self.corpus, chosen: ["v1/d1", "v1/d2"], kept: .chosen).capture)
        #expect(volume.sourceDescription == "Chosen by hand from \(Self.phrase): 2 documents (every one it holds in v1)")
        let more = try #require(DerivationFixture.part(Self.corpus, chosen: ["v1/d1", "v1/d2", "v2/d4"],
                                                       kept: .rest).capture)
        #expect(more.documentKeys == ["v2/d3", "v2/d5"])
        #expect(more.sourceDescription
                == "Chosen by hand from \(Self.phrase): all but 3 documents (every one it holds in v1, and 1 more)")
        let both = try #require(DerivationFixture.part(Self.corpus, chosen: Set(Self.corpus.documentKeys.dropLast()),
                                                       kept: .rest).capture)
        #expect(both.documentKeys == ["v2/d5"])
        #expect(both.sourceDescription.hasSuffix("all but 4 documents (every one it holds in v1, and 2 more)"))
    }

    @Test("A choice of nothing, or of documents the corpus does not hold, makes nothing")
    func nothingChosen() {
        #expect(DerivationFixture.part(Self.corpus, chosen: [], kept: .chosen) == .nothingChosen)
        #expect(DerivationFixture.part(Self.corpus, chosen: ["v9/d1"], kept: .rest) == .nothingChosen)
        #expect(DerivationFixture.part(Self.corpus, chosen: [], kept: .chosen)
            .refusal(locale: DerivationFixture.locale) == "No document is chosen. Nothing was saved.")
    }

    @Test("The rest of a choice of every document is nothing, and says so")
    func everyDocumentChosen() {
        let outcome = DerivationFixture.part(Self.corpus, chosen: Set(Self.corpus.documentKeys), kept: .rest)
        #expect(outcome == .allChosen(name: "Ostpolitik"))
        #expect(outcome.refusal(locale: DerivationFixture.locale)
                == "Every document of “Ostpolitik” is chosen, so nothing would be left. Nothing was saved.")
    }

    @Test("A part of a corpus cut short is cut short")
    func partOfACutCorpus() throws {
        let cut = DerivationFixture.source("Cut", ["v1/d1", "v1/d2"], truncation: .truncated(total: 80))
        let capture = try #require(DerivationFixture.part(cut, chosen: ["v1/d1"], kept: .chosen).capture)
        #expect(capture.truncationAtCapture == .truncated(total: nil))
        #expect(capture.sourceDescription.contains("cut short at its capture"))
    }
}

// MARK: - The labels

@Suite("L66 — the labels: each source named by what stays true of it")
struct WorkingCorpusDerivationLabelTests {

    @Test("A source's phrase: its name, its count and its day, then its description and its query, quoted once")
    func sourcePhrase() {
        let phrase = WorkingCorpusDerivation.sourcePhrase(DerivationFixture.berlin, locale: DerivationFixture.locale,
                                                          timeZone: DerivationFixture.zone)
        #expect(phrase == DerivationFixture.berlinPhrase)
        let quoted = DerivationFixture.source("Phrase", ["v1/d1"], query: "\"wheat shipments\"", description: "  ")
        #expect(WorkingCorpusDerivation.sourcePhrase(quoted, locale: DerivationFixture.locale,
                                                     timeZone: DerivationFixture.zone)
                == "“Phrase” (1 document, captured Oct 3, 2026; from “wheat shipments”)",
                "a query that is one phrase is quoted once, and an empty description is left out")
        let undated = DerivationFixture.source("Undated", ["v1/d1", "v1/d2"], captured: nil, description: nil)
        #expect(WorkingCorpusDerivation.sourcePhrase(undated, locale: DerivationFixture.locale,
                                                     timeZone: DerivationFixture.zone)
                == "“Undated” (2 documents)")
    }

    /// The owner's rule (decision 265): the labels sustain the set's reproducibility. Each description, read against
    /// its sources, names each one by its count, its capture's day, its description and its query, which find it
    /// after a rename and make its set again after a delete.
    @Test("Each action's description names every source by what stays true of it", arguments: [
        "combine", "inCommon", "subtract", "chosen", "rest",
    ])
    func descriptionsReadAgainstTheirSources(action: String) throws {
        let berlin = DerivationFixture.berlin
        let cuba = DerivationFixture.cuba
        let outcome: WorkingCorpusDerivation.Outcome
        let sources: [WorkingCorpusSource]
        switch action {
        case "combine": (outcome, sources) = (DerivationFixture.combine([berlin, cuba]), [berlin, cuba])
        case "inCommon": (outcome, sources) = (DerivationFixture.inCommon([berlin, cuba]), [berlin, cuba])
        case "subtract": (outcome, sources) = (DerivationFixture.subtract(cuba, from: berlin), [berlin, cuba])
        case "chosen": (outcome, sources) = (DerivationFixture.part(berlin, chosen: ["v1/d1"], kept: .chosen), [berlin])
        default: (outcome, sources) = (DerivationFixture.part(berlin, chosen: ["v1/d1"], kept: .rest), [berlin])
        }
        let description = try #require(outcome.capture?.sourceDescription)
        for source in sources {
            let facts = [
                "“\(source.name)”",
                CountCopy.documents(source.documentCount, locale: DerivationFixture.locale),
                "captured " + source.capturedAt!.formatted(Date.FormatStyle(
                    date: .abbreviated, time: .omitted, locale: DerivationFixture.locale,
                    timeZone: DerivationFixture.zone)),
                source.sourceDescription!,
            ] + (source.sourceQuery.map { ["from “\($0)”"] } ?? [])
            for fact in facts {
                #expect(description.contains(fact), "the \(action) description does not name \(fact): \(description)")
            }
        }
        #expect(!WorkingCorpusProvenance.isMeaningCapture(description))
        // A source renamed after the save leaves the description as it was: it names the source as it was then.
        let renamed = WorkingCorpusSource(id: berlin.id, name: "Berlin, renamed", documentKeys: berlin.documentKeys,
                                          capturedAt: berlin.capturedAt, sourceQuery: berlin.sourceQuery,
                                          sourceDescription: berlin.sourceDescription, truncation: berlin.truncation)
        #expect(!description.contains(renamed.name))
    }
}

// MARK: - The capture's record

@Suite("L66 — what a capture's record says of its truncation")
struct WorkingCorpusCaptureTruncationTests {

    /// One document more than a corpus holds.
    private let tooMany = SemanticMapPicking.corpusCaptureLimit + 1

    @Test("A screen's capture records what it recorded before L66: whole, or cut short at the budget with its count")
    func screenCapture() {
        let whole = WorkingCorpusCapture(name: "Whole", keys: ["v1/d1", "v1/d1", "v1/d2"], sourceDescription: "S")
        #expect(whole.truncationAtCapture == .complete)
        #expect(whole.recordedWasTruncated == false)
        #expect(whole.recordedTotalMatchCount == 2)
        let over = WorkingCorpusCapture(name: "Over", keys: (1...tooMany).map { "v1/d\($0)" }, sourceDescription: "S")
        #expect(over.isTruncated)
        #expect(over.truncationAtCapture == .truncated(total: tooMany))
        #expect(over.recordedWasTruncated == true)
        #expect(over.recordedTotalMatchCount == tooMany)
    }

    @Test("A corpus made from others records its sources' state, and a cut at the budget over it")
    func derivedCapture() {
        let unrecorded = WorkingCorpusCapture(name: "U", keys: ["v1/d1"], sourceDescription: "S", truncation: .unrecorded)
        #expect(unrecorded.recordedWasTruncated == nil)
        #expect(unrecorded.recordedTotalMatchCount == nil)
        let cut = WorkingCorpusCapture(name: "C", keys: ["v1/d1"], sourceDescription: "S", truncation: .truncated(total: nil))
        #expect(cut.recordedWasTruncated == true)
        #expect(cut.recordedTotalMatchCount == nil)
        let over = WorkingCorpusCapture(name: "O", keys: (1...tooMany).map { "v1/d\($0)" }, sourceDescription: "S",
                                        truncation: .unrecorded)
        #expect(over.truncationAtCapture == .truncated(total: tooMany))
    }
}

// MARK: - L94: what a corpus made from others says of itself

/// The owner's Mac sitting of 2026-12-03 found a combined corpus captioned *The capture stopped short of every match*,
/// though it held exactly its other source's documents (D7), and a part chosen by hand naming its volume by its id,
/// "every one it holds in frus1961-63v06" (D9). A corpus made from others is told by its description, and its lists say
/// it was made from a capture cut short rather than that its own capture was; a part names a volume as a reader cites
/// it.
///
/// Version history:
///   1.0 — 2026-12-03 (L94): initial implementation
@Suite("L94 — a corpus made from others says what it was made from, and names its volumes as a reader cites them")
struct WorkingCorpusDerivationL94Tests {

    @Test("Every action's description reads as a corpus made from others, and no capture's does")
    func isDerivation() throws {
        let berlin = DerivationFixture.berlin, cuba = DerivationFixture.cuba
        let made = [DerivationFixture.combine([berlin, cuba]), DerivationFixture.inCommon([berlin, cuba]),
                    DerivationFixture.subtract(cuba, from: berlin),
                    DerivationFixture.part(berlin, chosen: ["v1/d1"], kept: .chosen),
                    DerivationFixture.part(berlin, chosen: ["v1/d1"], kept: .rest)]
        for outcome in made {
            let description = try #require(outcome.capture?.sourceDescription)
            #expect(WorkingCorpusDerivation.isDerivation(description), "\(description)")
        }
        for capture in ["Search results", "Search results — the highest-scoring 2 of 40 matches",
                        "Meaning search — the 46 closest matches",
                        "Chronology, Oct 1 – 31, 1962: every document whose dates overlap the range",
                        "Cross-reference graph of v1, Doc. 2, at 1 hop", ""] {
            #expect(!WorkingCorpusDerivation.isDerivation(capture), "\(capture)")
        }
        #expect(!WorkingCorpusDerivation.isDerivation(nil))
    }

    @Test("A corpus made from a capture cut short says so of what it was made from, not of its own capture")
    func derivedLines() {
        let cut = CorpusCaptureTruncation.truncated(total: nil)
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9).
        #expect(cut.line(documentCount: 12, isDerived: true)
                == "Made from a truncated capture of a set of results that was too large to hold")
        #expect(cut.line(documentCount: 12) == "The capture stopped short of every match",
                "a capture's own line is as it was")
        #expect(CorpusCaptureTruncation.unrecorded.line(documentCount: 12, isDerived: true)
                == "Made from a capture whose completeness is not recorded")
        #expect(CorpusCaptureTruncation.unrecorded.line(documentCount: 12) == "Capture completeness not recorded")
        #expect(CorpusCaptureTruncation.complete.line(documentCount: 12, isDerived: true) == nil)
        #expect(cut.line(documentCount: 46, isMeaningCapture: true, locale: DerivationFixture.locale)
                == "The 46 closest matches of a Meaning search", "a Meaning list's own line is as it was")
    }

    @Test("The sitting's combination: Berlin and a Meaning list it holds whole are combined as Berlin's, and say nothing")
    func theSittingsCombination() throws {
        let berlin = DerivationFixture.source("Berlin", (1...20).map { "v1/d\($0)" }, captured: "2026-10-03")
        let meaning = DerivationFixture.source("A9 Meaning walk", ["v1/d3", "v1/d7"], captured: "2026-12-02",
                                               description: "Meaning search — the 2 closest matches",
                                               truncation: .truncated(total: nil))
        guard case .saves(let capture, let notes) = DerivationFixture.combine([berlin, meaning]) else {
            Issue.record("the combination was refused")
            return
        }
        #expect(notes == ["It holds the same documents as “Berlin.”"])
        #expect(capture.truncationAtCapture == .complete)
        #expect(capture.truncationAtCapture.line(documentCount: capture.documentKeys.count,
                                                 isDerived: WorkingCorpusDerivation.isDerivation(capture.sourceDescription))
                == nil, "the row says nothing of a truncation")
    }

    @Test("A volume chosen whole is named by its short citation where the host knows it, and by its id where not")
    func volumeNames() throws {
        let corpus = DerivationFixture.source("A9 Meaning walk",
                                              ["frus1961-63v06/d1", "frus1961-63v06/d2", "frus1961-63v05/d9", "x1/d1"],
                                              captured: "2026-12-02", description: "Search results")
        let names = ["frus1961-63v06": "FRUS, 1961–1963, vol. VI", "frus1961-63v05": "FRUS, 1961–1963, vol. V"]
        func part(_ chosen: Set<String>) -> String? {
            WorkingCorpusDerivation.part(of: corpus, chosenKeys: chosen, kept: .chosen, stamp: DerivationFixture.stamp,
                                         volumeNames: names, locale: DerivationFixture.locale,
                                         timeZone: DerivationFixture.zone).capture?.sourceDescription
        }
        #expect(try #require(part(["frus1961-63v06/d1", "frus1961-63v06/d2"]))
            .hasSuffix(": 2 documents (every one it holds in FRUS, 1961–1963, vol. VI)"))
        #expect(try #require(part(["frus1961-63v06/d1", "frus1961-63v06/d2", "frus1961-63v05/d9"]))
            .hasSuffix(": 3 documents (every one it holds in FRUS, 1961–1963, vol. V and FRUS, 1961–1963, vol. VI)"),
                "in the order of their ids, the volumes' order on the corpus's screen")
        #expect(try #require(part(["x1/d1", "frus1961-63v06/d1"]))
            .hasSuffix(": 2 documents (every one it holds in x1, and 1 more)"), "a volume the host knows no name for")
    }

    @Test("A volume's name is its short citation, as History at State prints it, without the marks for italics")
    func volumeName() {
        let entry = VolumeManifestEntry(
            volumeId: "frus1961-63v06", filename: "frus1961-63v06.xml", subseries: "1961-63",
            title: "Foreign Relations of the United States, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges",
            dateRange: DateRange(earliest: "1961-01-01", latest: "1963-11-22"), publicationDate: "1996",
            status: .published, editors: [], generalEditor: nil, sizeBytes: 0, tags: [])
        #expect(WorkingCorpusDerivation.volumeName(entry) == "FRUS, 1961–1963, vol. VI")
    }
}
