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

/// The sources sentence an export carries, built from what the export actually contains.
///
/// **This is the only part of wave PV that reaches a footnote**, which is why PV-1 comes before the
/// on-screen chips: a reader citing something from this app is reading an exported file, not a
/// screen, and a chip cannot travel into a PDF someone else opens. The owner's Q-1 decision keeps
/// the residual here too — the method block is where a method belongs.
///
/// **It states only the sources the export used.** An export that reciting all eight would train a
/// reader to skip the block, which is the failure the method appendix's own caveat note describes;
/// so the set is derived from the content and the sentences follow it.
///
/// Version history:
///   1.0 — PV-1: initial implementation
///   1.1 — PV §5 / Q-1: the parse residual, conditional on an archival-sources block
///   1.2 — Session 2026-10-25 (FRUS Explorer Light, S17b and S18a): moved into FRUSCoreKit, public, unchanged, for the
///          sources blocks of the web edition's method appendix and collection colophon
///   1.3 — L58 (#2005; the Collections design's §3.7): `compilersLinesSentence`, a collection's own sentence for the
///          lines its compiler wrote, which follows the sources where a collection export prints one
///   1.4 — 2026-12-07 (row Copy-3; D1, the owner's answers 284 and 288): `plateSourceLine(for:)`, a short plate's one
///          source line, in the owner's words, for the computed sets the map figures carry
///   1.5 — 2026-12-08 (row Copy-5): the one source line for the volumes alone too, the set Corpus Analytics' plate
///          counts from, and a line of their own for the volumes with the Office's records of people (Person
///          Analytics') and with its subject tags (About the Series' geography)
///   1.6 — 2026-12-23 (row L176, the owner's answer 836): the volumes are "no other source" only where they are the only one,
///          and what the app computed is said once, however many parts of a file call for it
///   1.7 — 2026-12-31 (row L209, the owner's answer 1082): a line of their own for the volumes with the State Department's
///          filing manuals, which a picture of the ranking of central files prints
public enum ProvenanceStatement {

    /// The heading the sources block sits under, in every format that has headings.
    public static var heading: String {
        String(localized: "provenance.block.heading", defaultValue: "Where this came from")
    }

    /// The lines an export prints, ordered from the volumes outward.
    ///
    /// Ordering is by tier and then by the label, so two exports listing the same sources read in
    /// the same sequence — the property `plateCaveatLines` protects for caveats, for the same
    /// reason: a reader comparing two artifacts should not have to re-find the sentence.
    ///
    /// - Parameters:
    ///   - sources: What the exported content actually drew on.
    ///   - includesCuratedResolutions: Whether any archival identifier in it was matched by hand.
    ///   - restsOnSourceNoteParse: Whether it carries a block parsed from the volumes' source notes.
    ///   - printsCompilersLines: Whether it is a collection that prints a line its compiler wrote: a title, a date line
    ///     or a headnote of theirs (L58). Only a collection's export passes it.
    /// - Returns: A sentence for each source, plus the curated disclosure when it applies. The app's model and its word
    ///   lists have one sentence between them, which a file that drew on both gives once. Empty when `sources` is empty,
    ///   so a caller need not guard.
    public static func lines(for sources: Set<ProvenanceSource>,
                             includesCuratedResolutions: Bool = false,
                             restsOnSourceNoteParse: Bool = false,
                             printsCompilersLines: Bool = false) -> [String] {
        guard !sources.isEmpty else { return [] }
        let ordered = sources.sorted { a, b in
            a.tier == b.tier ? a.label < b.label : a.tier < b.tier
        }
        var out: [String] = []
        for source in ordered {
            let sentence = source == .frusText && sources.count > 1
                ? ProvenanceSource.frusTextAmongOthers : source.methodSentence
            if !out.contains(sentence) { out.append(sentence) }
        }
        // Q-3: the owner's own archival judgement is disclosed where it applies, rather than
        // taking a ninth label for twenty lot files. It follows the sources it qualifies.
        if includesCuratedResolutions { out.append(ProvenanceSource.curatedDisclosure) }
        // PV §5 / Q-1: an archival-sources block is a PARSE of the volumes' own source notes, and
        // the parse has a measured residual. Conditional for the reason `parseResidualDisclosure`
        // gives — it belongs to that block type, not to `.frusText`, which every export carries.
        if restsOnSourceNoteParse { out.append(ProvenanceSource.parseResidualDisclosure) }
        // L58 (#2005; the design's §3.7): the compiler's own lines are the outermost of all, so they come last. The
        // two shared sentences stay as the analytics exports, the packet and the method appendix print them.
        if printsCompilersLines { out.append(compilersLinesSentence) }
        return out
    }

    /// The block with its heading, for a format that wants one.
    public static func block(for sources: Set<ProvenanceSource>,
                             includesCuratedResolutions: Bool = false,
                             restsOnSourceNoteParse: Bool = false,
                             printsCompilersLines: Bool = false) -> [String] {
        let body = lines(for: sources, includesCuratedResolutions: includesCuratedResolutions,
                         restsOnSourceNoteParse: restsOnSourceNoteParse,
                         printsCompilersLines: printsCompilersLines)
        return body.isEmpty ? [] : [heading] + body
    }

    /// The one source line a short plate prints in the credit's place (row Copy-3; D1, the owner's answers 284 and
    /// 288), or `nil` for a set of sources that has no one-line form yet, whose plate prints ``lines(for:…)`` and the
    /// credit.
    ///
    /// It names the volumes and their publisher, in the owner's words. It is given for the volumes alone and for the
    /// volumes with FRUS Explorer's own computation (the set the series maps and the semantic map pass), because the
    /// plates' paragraphs say what the app and its model did, so the line need not say it again. The volumes alone
    /// were given it by row Copy-5, whose plates say what FRUS Explorer counted (Corpus Analytics': "A term counts in
    /// every form FRUS Explorer’s search matches"); their sentence's "this app did the reading" stays in the CSV.
    ///
    /// The volumes joined to the Office of the Historian's records of people, Person Analytics' set, have a line of
    /// their own since Copy-5, which names both, and whose plates say that FRUS Explorer made the match; the join's
    /// sentence, which says what a record it could not match does, stays in the CSV. So do the volumes with the
    /// Office's subject tags, About the Series' geography, whose plates say the regions and places come from those
    /// tags. Each of the two lines names the Office of the Historian once, as the publisher of both sources (row 1.1's
    /// copy pass, the owner's answers 434 and 435).
    ///
    /// The volumes with the State Department's filing manuals have one too (row L209, the owner's answer 1082): a ranking of
    /// central files, whose picture shows what each file's number means. Its line says that this is what the manuals are for,
    /// since no paragraph of its plate does. Any other partner, or your own reading, keeps its sentences.
    ///
    /// - Parameter sources: What the figure drew on.
    /// - Returns: The line, or `nil`.
    public static func plateSourceLine(for sources: Set<ProvenanceSource>) -> String? {
        if sources == [.frusText, .ohPeopleRegister] {
            return String(localized: "provenance.plate.source.ohPeople",
                          defaultValue: "Sources: Foreign Relations of the United States (public domain) and records of people, both from the Office of the Historian, U.S. Department of State.")
        }
        if sources == [.frusText, .ohSubjects] {
            return String(localized: "provenance.plate.source.ohSubjects",
                          defaultValue: "Sources: Foreign Relations of the United States (public domain) and subject tags, both from the Office of the Historian, U.S. Department of State.")
        }
        if sources == [.frusText, .stateDeptSchedule] {
            return String(localized: "provenance.plate.source.filingManuals",
                          defaultValue: "Sources: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain), and the Department’s filing manuals, for what each number means.")
        }
        let computed: Set<ProvenanceSource> = [.appModel, .appWordLists]
        guard sources.contains(.frusText), sources.isSubset(of: computed.union([.frusText])) else { return nil }
        return String(localized: "provenance.plate.source",
                      defaultValue: "Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).")
    }

    /// A collection's own sentence for the lines its compiler wrote (L58; #2005; the Collections design's §3.7): that
    /// a title, a date line or a headnote of theirs stands apart from the volumes' text and is named. A collection's
    /// export prints it after its sources wherever it prints such a line, so the statement no longer reads as though the
    /// volumes and the app's model had written every word.
    public static var compilersLinesSentence: String {
        String(localized: "provenance.collection.compilersLines",
               defaultValue: "Titles, date lines and headnotes set by the collection’s author are distinguished from the volumes’ text: a title and the date line under it stand above the words “As published:”, and a headnote names its writer.")
    }
}
