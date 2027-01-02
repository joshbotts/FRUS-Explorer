// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - CountCopyTests

/// Tests `CountCopy`, the one phrase every count goes through (#1374).
///
/// Two defects, one call: a count of one read as a plural ("1 volumes"), and a count built through
/// `String(format:)` and a `%lld` printed ungrouped ("12067 documents") two screens from a grouped
/// one. Each case below states the exact phrase, so a helper that singularised without grouping,
/// or grouped without singularising, fails on the case that shows it.
///
/// Version history:
///   1.0 — 2026-09-25: #1374, #1382 and #1422
///   1.1 — 2026-09-30: #1478 — the form with a second slot, `phrase(_:one:many:then:locale:)`
///   1.2 — 2026-12-12: L124 (#2210) — `people(_:locale:)`
struct CountCopyTests {

    /// A locale that groups with a comma, so the expected phrases can be written out.
    static let enUS = Locale(identifier: "en_US")

    /// The singular form the phrase cases use.
    static let one = "%@ document"
    /// The plural form beside `one`.
    static let many = "%@ documents"

    /// The four counts the issue names: none, one, two, and one past the grouping threshold.
    @Test("The phrase at 0, 1, 2 and 12,067: singular only at one, grouped past 999")
    func phraseAtTheFourCounts() {
        #expect(CountCopy.phrase(0, one: Self.one, many: Self.many, locale: Self.enUS) == "0 documents")
        #expect(CountCopy.phrase(1, one: Self.one, many: Self.many, locale: Self.enUS) == "1 document")
        #expect(CountCopy.phrase(2, one: Self.one, many: Self.many, locale: Self.enUS) == "2 documents")
        #expect(CountCopy.phrase(12_067, one: Self.one, many: Self.many, locale: Self.enUS)
                == "12,067 documents")
    }

    /// The guard: the shape `CountCopy` replaced really does print ungrouped here, and the
    /// formatter really does group. Without it the 12,067 case could pass because
    /// `String(format:)` had started grouping, which would leave the helper's grouping untested.
    @Test("The %lld shape it replaced prints 12067 on this platform, and the formatter groups")
    func theDefectShapeIsStillUngrouped() {
        #expect(String(format: "%lld documents", Int64(12_067)) == "12067 documents")
        #expect(12_067.formatted(.number.locale(Self.enUS)) == "12,067")
    }

    /// The locale is the one passed, not a fixed separator.
    @Test("The number is grouped for the locale passed")
    func groupsForTheLocalePassed() {
        #expect(CountCopy.phrase(12_067, one: Self.one, many: Self.many,
                                 locale: Locale(identifier: "de_DE")) == "12.067 documents")
    }

    /// With no locale the phrase follows the user's, which is what every screen passes.
    @Test("With no locale passed, the count is grouped for the user's locale")
    func defaultsToTheUsersLocale() {
        #expect(12_067.formatted() != "12067",
                "the host locale does not group; this case would pass for the wrong reason")
        #expect(CountCopy.documents(12_067) == "\(12_067.formatted()) documents")
    }

    /// The five shared nouns, each at one and past 999.
    @Test("documents, volumes, people, docs and vols each say one and group many")
    func theSharedNouns() {
        #expect(CountCopy.documents(1, locale: Self.enUS) == "1 document")
        #expect(CountCopy.documents(12_067, locale: Self.enUS) == "12,067 documents")
        #expect(CountCopy.volumes(1, locale: Self.enUS) == "1 volume")
        #expect(CountCopy.volumes(12_067, locale: Self.enUS) == "12,067 volumes")
        #expect(CountCopy.people(1, locale: Self.enUS) == "1 person")
        #expect(CountCopy.people(18_019, locale: Self.enUS) == "18,019 people")
        #expect(CountCopy.docs(1, locale: Self.enUS) == "1 doc")
        #expect(CountCopy.docs(17_606, locale: Self.enUS) == "17,606 docs")
        #expect(CountCopy.vols(1, locale: Self.enUS) == "1 vol")
        #expect(CountCopy.vols(12_067, locale: Self.enUS) == "12,067 vols")
    }

    /// #1478: a one/many sentence with a slot after its count — the Word Cloud's lens-list
    /// sentence names the lens — takes the count first, grouped, then the rest in order.
    @Test("A form with a second slot: singular only at one, grouped, the other slots filled in order")
    func phraseWithASecondSlot() {
        let one = "%1$@ word from the “%2$@” list"
        let many = "%1$@ words from the “%2$@” list"
        #expect(CountCopy.phrase(0, one: one, many: many, then: ["Concepts"], locale: Self.enUS)
                == "0 words from the “Concepts” list")
        #expect(CountCopy.phrase(1, one: one, many: many, then: ["Concepts"], locale: Self.enUS)
                == "1 word from the “Concepts” list")
        #expect(CountCopy.phrase(12_067, one: one, many: many, then: ["Concepts"], locale: Self.enUS)
                == "12,067 words from the “Concepts” list")
        #expect(CountCopy.phrase(2, one: "%1$@ %2$@ %3$@", many: "%1$@ %3$@ %2$@", then: ["a", "b"],
                                 locale: Self.enUS) == "2 b a",
                "the positional slots after the count are the arguments in the order passed")
    }
}

// MARK: - CountCopySiteTests

/// Drives the real emitters #1374, #1382 and #1422 name, at one and past 999.
///
/// Each emitter is reached through the function its screen calls, so a site that went back to a
/// `%lld` or lost its singular fails here as well as in the count scan. Every expectation is
/// written against `n.formatted()` in the host's locale, which `CountCopyTests` shows groups. The
/// views' own private strings (the section row, the Mac subseries row, the plan picker's banner)
/// have no callable emitter and are held by `CodingStandardsAuditTests.countsGoThroughCountCopy`.
///
/// **The sites the count scan cannot see are here above all** (#1374 review, round 1): a count
/// followed by a word that is not a noun — "+%lld more", "%@ in all years", "%lld in
/// scope", the drawn-term figure — can only be wrong in its grouping, and the scan looks for a
/// noun. Each was lifted off its view onto a nonisolated type so it could be driven here, and
/// `CountCopyWiringTests` pins that the view still calls it.
///
/// Version history:
///   1.0 — 2026-09-25: #1374, #1382 and #1422
///   1.1 — 2026-09-25: #1374 review, round 1 — the Archival ranking caption, its VoiceOver value
///         and the umbrella caveat on screen; the gloss's "and N others"; the glossary's other
///         definitions; Corpus Analytics' full-corpus total; Chronology's "+N more"; the semantic
///         map's region headline; the Word Cloud export's drawn-term figure and Population caveat;
///         and the uncapped Archival export's denominator
///   1.2 — 2026-09-30: lane WB — #1478's dock, era rows and Mac status bar; then the owner's close-out
///         answers for the Word Cloud export's stop-lists sentence and the Archival ranking export's
///         Scope sentence
///   1.3 — 2026-10-09: #1586 — Related Documents' archival chip and its pool-cut footer
///   1.4 — 2026-10-21: #1761 — a working corpus's coverage line
///   1.5 — 2026-11-15: #1905 (L15) — the shared-subjects chip reads *subjects: …*
///   1.6 — 2026-12-05: row L103 of the plan of record from 2026-11-25 — Browse ▸ Subseries' row, as VoiceOver reads it
///   1.7 — 2026-12-05: row L110 of the plan of record from 2026-12-05 — four more rows as VoiceOver reads them (a scope's,
///          a working corpus's, a person's mentions, a source's Archival Neighbors) and the semantic map's region list,
///          on the map and on a slice (#2086)
///   1.8 — 2026-12-06: row Copy-2a of the plan of record from 2026-12-05 — the same two rows' captions, on screen (the
///          owner's answer 259)
///   1.9 — 2026-12-18: row L139 (#2229) — the issue's own strings (History's result count, Volume Scopes' footer and
///          row, Research's summary count) and the zeros the owner gave sentences of their own (answer 669)
struct CountCopySiteTests {

    /// 12,067 as this host groups it.
    static let big = 12_067.formatted()

    /// Browse ▸ Subseries' row, to VoiceOver (row L103, §5's *Found by L101*): "Subseries 1989-92, 1 volumes" on the 40
    /// of the bundled catalogue's 107 subseries that hold one volume, where the row itself prints "1 vol.".
    @Test("A subseries's row tells VoiceOver one volume in the singular, and groups many")
    func subseriesRowSpokenLabel() {
        #expect(SubseriesDirectoryView.spokenRow(subseries: "1989-92", volumes: 1) == "Subseries 1989-92, 1 volume")
        #expect(SubseriesDirectoryView.spokenRow(subseries: "1969-76", volumes: 12_067)
                == "Subseries 1969-76, \(Self.big) volumes")
    }

    /// My Scopes' row, to VoiceOver (row L110, L103's §5): "Berlin, 1 volumes" for a scope of one volume.
    @Test("A scope's row tells VoiceOver one volume in the singular, and groups many")
    func scopeRowSpokenLabel() {
        #expect(ScopeAxis.spokenRow(name: "Berlin", volumes: 1) == "Berlin, 1 volume")
        #expect(ScopeAxis.spokenRow(name: "Berlin", volumes: 12_067) == "Berlin, \(Self.big) volumes")
    }

    /// Working Corpora's row, to VoiceOver (row L110, L103's §5): "Cuba, 1 documents" for a corpus of one document.
    @Test("A working corpus's row tells VoiceOver one document in the singular, and groups many")
    func corpusRowSpokenLabel() {
        #expect(CorporaAxis.spokenRow(name: "Cuba", documents: 1) == "Cuba, 1 document")
        #expect(CorporaAxis.spokenRow(name: "Cuba", documents: 12_067) == "Cuba, \(Self.big) documents")
    }

    /// The day the caption cases below were edited or captured, December 6, 2026 at noon UTC.
    static let edited = Date(timeIntervalSince1970: 1_796_558_400)

    /// My Scopes' row caption, on screen (row Copy-2a, the owner's answer 259; L110's finding): "1 volumes · edited
    /// Dec 6, 2026" under a scope of one volume. A count past 999 was already grouped, as an `Int` interpolated into a
    /// localized default prints it; the case holds it there.
    @Test("A scope's row caption says one volume in the singular, and groups many")
    func scopeRowCaption() {
        let day = Self.edited.formatted(date: .abbreviated, time: .omitted)
        #expect(ScopeAxis.rowCaption(volumes: 1, lastModified: Self.edited) == "1 volume · edited \(day)")
        #expect(ScopeAxis.rowCaption(volumes: 1, lastModified: nil) == "1 volume")
        #expect(ScopeAxis.rowCaption(volumes: 3, lastModified: Self.edited) == "3 volumes · edited \(day)")
        #expect(ScopeAxis.rowCaption(volumes: 12_067, lastModified: Self.edited) == "\(Self.big) volumes · edited \(day)")
        #expect(ScopeAxis.rowCaption(volumes: 12_067, lastModified: nil) == "\(Self.big) volumes")
        #expect(ScopeAxis.rowCaption(volumes: 0, lastModified: Self.edited) == "No volumes yet")
    }

    /// Working Corpora's row caption, on screen (row Copy-2a, the owner's answer 259; L110's finding): "1 documents ·
    /// Search results · Dec 6, 2026" under a corpus of one document. A count past 999 was already grouped; the case
    /// holds it there.
    @Test("A working corpus's row caption says one document in the singular, and groups many")
    func corpusRowCaption() {
        let day = Self.edited.formatted(date: .abbreviated, time: .omitted)
        let one = WorkingCorpus(name: "Cuba", documentKeys: ["frus1961-63v10/d1"], sourceDescription: "Search results")
        one.capturedAt = Self.edited
        #expect(CorporaAxis.rowCaption(one) == "1 document · Search results · \(day)")
        let three = WorkingCorpus(name: "Cuba", documentKeys: (1...3).map { "frus1961-63v10/d\($0)" },
                                  sourceQuery: "Bay of Pigs")
        three.capturedAt = nil
        #expect(CorporaAxis.rowCaption(three) == "3 documents · captured from “Bay of Pigs”")
        let many = WorkingCorpus(name: "Cuba", documentKeys: (1...12_067).map { "frus1961-63v10/d\($0)" },
                                 sourceDescription: "Search results")
        many.capturedAt = Self.edited
        #expect(CorporaAxis.rowCaption(many) == "\(Self.big) documents · Search results · \(day)")
    }

    /// A person's row in People, to VoiceOver (row L110, L103's §5): "1 mentions" for a person mentioned once, and a
    /// count past 999 ungrouped, as `%lld` prints it.
    @Test("A person's row tells VoiceOver one mention in the singular, and groups many")
    func personRowSpokenMentions() {
        // The index counts a document once for each person it names, so the number is of documents (answer 838).
        #expect(PersonIndexView.spokenMentionCount(1) == "1 document")
        #expect(PersonIndexView.spokenMentionCount(12_067) == "\(Self.big) documents")
    }

    /// A source's Archival Neighbors on a volume's page, to VoiceOver (row L110, L103's §5): "1 indexed documents" where
    /// one indexed document cites the collection, and a count past 999 ungrouped.
    @Test("Archival Neighbors tells VoiceOver one indexed document in the singular, and groups many")
    func archivalNeighborsSpokenCount() {
        #expect(VolumeSourcesView.neighborsAccessibilityLabel(count: 1) == "Archival Neighbors, 1 indexed document")
        #expect(VolumeSourcesView.neighborsAccessibilityLabel(count: 12_067)
                == "Archival Neighbors, \(Self.big) indexed documents")
        // The two states with no count to say keep their words.
        #expect(VolumeSourcesView.neighborsAccessibilityLabel(count: nil) == "Archival Neighbors")
        #expect(VolumeSourcesView.neighborsAccessibilityLabel(count: 0) == "Archival Neighbors, 0 indexed documents",
                "none is said as any other count is (row L175)")
    }

    /// The semantic map's region list, to VoiceOver (row L110): its header's three counts went through `%lld`, which
    /// said "1 regions covering 1 documents. 1 more sit" at one and grouped nothing past 999.
    @Test("The semantic map's region list says its counts in the singular at one, and groups many")
    func semanticMapSpokenSummary() {
        // The figure's own sentence on position since row L176 (answer 831), which is under the map on screen as well.
        let position = "Documents near each other are alike in meaning, but distance between far-apart regions means nothing."
        #expect(SemanticMapSpikeView.spokenSummary(regions: 1, covered: 1, between: 1, slice: nil)
                == "Semantic map: 1 region covering 1 document. Not listed: 1 document that sits between regions. \(position)")
        #expect(SemanticMapSpikeView.spokenSummary(regions: 140, covered: 12_067, between: 92_268, slice: nil)
                == "Semantic map: 140 regions covering \(Self.big) documents. Not listed: \(92_268.formatted()) documents that sit between regions. \(position)")
    }

    /// On a slice the region list said *Position shows similarity, not time*, where up and down is each volume's
    /// coverage year (#2086). On a slice it says what the slice's two directions are, as the caveat under it does.
    @Test("On a slice, the region list says what left to right and up and down are")
    func semanticMapSpokenSummaryOnASlice() {
        let spoken = SemanticMapSpikeView.spokenSummary(regions: 140, covered: 12_067, between: 92_268,
                                                        slice: (from: "FRUS, 1961–1963, vol. V", to: "vol. XIV"))
        #expect(spoken == "Semantic map: 140 regions covering \(Self.big) documents. Not listed: \(92_268.formatted()) "
                + "documents that sit between regions. On this slice, left to right is how far each document leans from "
                + "FRUS, 1961–1963, vol. V, toward vol. XIV. Up and down is the middle year each document’s volume "
                + "covers, with later years higher, not the document’s own date.")
        #expect(!spoken.contains("not time"))
        // Since row L179 (the owner's answer 758) up and down is each document's own date, over the years the ticks show a
        // reader who sees them, and the strip below them is said too. The sentence above is the fallback's.
        let days = SeriesMapArtifacts.day(year: 1860, month: 1, day: 1)...SeriesMapArtifacts.day(year: 1991, month: 11, day: 20)
        let byDate = SemanticMapSpikeView.spokenSummary(
            regions: 140, covered: 12_067, between: 92_268, slice: (from: "FRUS, 1961–1963, vol. V", to: "vol. XIV"),
            scale: SemanticMapSlice.Scale(days: days, hasDatedYears: true, earlyCount: 455, undatedCount: 0))
        #expect(byDate.hasSuffix("On this slice, left to right is how far each document leans from FRUS, 1961–1963, vol. V, "
                + "toward vol. XIV. Up and down is each document’s date, from 1860 to 1991, with later dates higher. The strip "
                + "at the bottom holds the 455 dated before 1860."), "\(byDate)")
    }

    /// Corpus Analytics' totals footnote and its VoiceOver value: the `%lld` forms printed
    /// "1 documents matched" and an ungrouped number.
    @Test("Corpus Analytics' totals footnote and its VoiceOver value say one and group many")
    func analyticsValueUnitPhrases() {
        #expect(AnalyticsValueUnit.documents.matchedPhrase(count: 1) == "1 document matched")
        #expect(AnalyticsValueUnit.documents.matchedPhrase(count: 12_067) == "\(Self.big) documents matched")
        #expect(AnalyticsValueUnit.occurrences.matchedPhrase(count: 1) == "1 occurrence")
        #expect(AnalyticsValueUnit.occurrences.matchedPhrase(count: 12_067) == "\(Self.big) occurrences")
        #expect(AnalyticsValueUnit.documents.accessibilityPhrase(count: 1) == "1 document")
        #expect(AnalyticsValueUnit.documents.accessibilityPhrase(count: 12_067) == "\(Self.big) documents")
        #expect(AnalyticsValueUnit.occurrences.accessibilityPhrase(count: 1) == "1 occurrence")
    }

    /// The Word Cloud's provenance line, which the comparison columns share: it read "4591
    /// documents" for #1373's six-volume scope, and "1 terms" for a cloud of one.
    @Test("The Word Cloud's count line says one and groups many")
    func wordCloudCountLine() {
        #expect(WordCloudDisplayState.headerCountLine(for: .terms, shownTerms: 1, documentCount: 1)
                == "1 term from 1 document")
        #expect(WordCloudDisplayState.headerCountLine(for: .terms, shownTerms: 12, documentCount: 12_067)
                == "12 terms from \(Self.big) documents")
    }

    /// Chronology's aggregate line: its subseries count went through a `%lld` (#1422).
    @Test("Chronology's aggregate line groups its subseries count")
    func chronologyAggregateSubseries() {
        #expect(ChronologyAggregateText.line(volumes: 12_067, subseries: 12_067, editorialNotes: 1)
                == "\(Self.big) volumes · \(Self.big) subseries · 1 editorial note")
    }

    /// The storage hubs' counts, which carried the count through a `%lld` behind their two keys.
    @Test("The storage hubs' volume and subseries counts group many")
    func hubCounts() {
        #expect(HubCopy.volumes(1) == "1 volume")
        #expect(HubCopy.volumes(12_067) == "\(Self.big) volumes")
        #expect(HubCopy.subseries(1) == "1 subseries")
        #expect(HubCopy.subseries(12_067) == "\(Self.big) subseries")
    }

    /// The Projects and Tags rows and the Notes pane's header.
    @Test("Note, collection and document tallies say one and group many")
    func researchTallies() {
        #expect(NotesPaneSnapshot.noteCount(1) == "1 note")
        #expect(NotesPaneSnapshot.noteCount(12_067) == "\(Self.big) notes")
        #expect(ResearchItemCounts.TagTally(notes: 12_067, documents: 1).summary
                == "\(Self.big) notes · 1 document")
        #expect(ResearchItemCounts.TagTally(notes: 1, documents: 12_067).summary
                == "1 note · \(Self.big) documents")
        #expect(ResearchItemCounts.ProjectTally(notes: 1, collections: 12_067).summary
                == "1 note · \(Self.big) collections")
        #expect(ResearchItemCounts.ProjectTally(notes: 2, collections: 1).summary
                == "2 notes · 1 collection")
    }

    /// Archival Analytics' export: the withheld Central Files' count and the era's source notes, which
    /// #1374 measured printing "12067 documents" and "59973 source notes".
    @Test("The Archival Analytics export groups the withheld count and the source notes")
    func archivalExportCaveats() {
        let provenance = ArchivalAnalyticsExport.ranking(
            band: ArchivalEraBand.all[1], lens: .namedCollections, weight: .documents,
            hiddenUmbrella: 12_067, unitsReached: 700, bandVolumeCount: 120,
            noteCount: 59_973, shownValue: 5_655)
        #expect(provenance.extraCaveats.contains("Withheld: the Central Files cited without years, which \(Self.big) documents in these volumes name. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection."),
                "\(provenance.extraCaveats)")
        #expect(provenance.extraCaveats.contains { $0.hasPrefix("Of the \(59_973.formatted()) source notes in these volumes, this table’s rows account for \(5_655.formatted()).") },
                "\(provenance.extraCaveats)")

        func withheld(_ hidden: Int, _ weight: ArchivalWeight) -> String? {
            ArchivalAnalyticsExport.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections, weight: weight,
                                            hiddenUmbrella: hidden, unitsReached: 700, bandVolumeCount: 120)
                .extraCaveats.first { $0.hasPrefix("Withheld: ") }
        }
        #expect(withheld(1, .documents)?.contains("which 1 document in these volumes names.") == true)
        #expect(withheld(56, .volumes)?.contains("which 56 of these volumes name.") == true)
        #expect(withheld(1, .volumes)?.contains("which 1 of these volumes names.") == true)
    }

    /// The ranking card's caption: the classes lens read "draw on 5893 classes" in three bands of
    /// five, directly above the grouped denominator, and a lens reaching one unit read "1
    /// collections" (#1374 review, round 1). Since row L176 it says how a volume gets its era, and the colors only where
    /// the bars have more than one (the owner's answer 834).
    @Test("The Archival ranking caption groups both counts, names one of each in the singular, and says how a volume gets its era")
    func archivalRankingCaption() {
        func caption(_ band: Int, volumes: Int, units: Int, _ lens: ArchivalUnitLens, printed: Bool = true) -> String {
            ArchivalCounts.rankingCaption(band: ArchivalEraBand.all[band], bandVolumeCount: volumes, unitsReached: units,
                                          lens: lens, measuresPrintedMaterial: printed)
        }
        let rule = "Each volume counts in one era, by the middle year it covers."
        let colors = "Bars are colored by who holds the records."
        #expect(caption(1, volumes: 1_204, units: 5_893, .centralFileClasses)
                == "The \(1_204.formatted()) volumes for 1948–1960 draw on \(5_893.formatted()) classes. \(rule)")
        #expect(caption(0, volumes: 259, units: 1, .namedCollections)
                == "The 259 volumes for 1947 or earlier draw on 1 collection. \(rule) \(colors)")
        #expect(caption(2, volumes: 1, units: 12, .namedCollections)
                == "The 1 volume for 1961–1968 draws on 12 collections. It counts in this era by the middle year it covers. \(colors)")
        #expect(caption(1, volumes: 122, units: 12_067, .namedCollections, printed: false)
                == "Footnotes in the 122 volumes for 1948–1960 cite unprinted material in \(Self.big) collections. \(rule) \(colors)")
        #expect(caption(2, volumes: 1, units: 1, .centralFileClasses, printed: false)
                == "Footnotes in the 1 volume for 1961–1968 cite unprinted material in 1 class. It counts in this era by the middle year it covers.")
    }

    /// The line above the chart, which printed "59973 source notes in 1948–1960" (#1374) and "in Through 1947" until row L176.
    @Test("The line above the ranking says whose source notes it counts, and what the bars account for")
    func archivalSourceNoteLine() {
        func line(_ band: Int, volumes: Int, notes: Int, bars: Int = 12, share: Double?, scope: String? = nil) -> String {
            ArchivalCounts.sourceNoteLine(band: ArchivalEraBand.all[band], volumeCount: volumes, noteCount: notes,
                                          barCount: bars, share: share, scopeLabel: scope, locale: Locale(identifier: "en_US"))
        }
        #expect(line(1, volumes: 122, notes: 59_736, share: 0.0975)
                == "The volumes for 1948–1960 have 59,736 source notes. The 12 bars below account for 9.8% of them.")
        #expect(line(0, volumes: 259, notes: 150_020, share: nil) == "The volumes for 1947 or earlier have 150,020 source notes.")
        #expect(line(2, volumes: 3, notes: 794, share: 0.32, scope: "Kennedy’s Soviet volumes")
                == "In “Kennedy’s Soviet volumes,” the volumes for 1961–1968 have 794 source notes. The 12 bars below account for 32% of them.")
        #expect(line(2, volumes: 1, notes: 256, bars: 1, share: 0.45)
                == "The 1 volume for 1961–1968 has 256 source notes. The 1 bar below accounts for 45% of them.")
        #expect(line(2, volumes: 1, notes: 1, share: nil, scope: "Mine") == "In “Mine,” the 1 volume for 1961–1968 has 1 source note.")
        #expect(ArchivalCounts.shareText(0.0002) == "under 1%")
    }

    /// A ranking bar's VoiceOver value, which spoke "12067 documents" and "1 volumes".
    @Test("A ranking bar's VoiceOver value says its count in the weight's own words")
    func archivalRankingAccessibilityValue() {
        #expect(ArchivalCounts.rankingAccessibilityValue(12_067, weight: .documents,
                                                         custodian: "Presidential library")
                == "\(Self.big) documents, Presidential library")
        #expect(ArchivalCounts.rankingAccessibilityValue(1, weight: .volumes, custodian: "NARA")
                == "1 volume, NARA")
    }

    /// What the screen says of the hidden Central Files, which #1374 found printing "12067 documents". It gives the reason only
    /// where it holds, and where to include them everywhere (row L176, the owner's answer 834).
    @Test("The hidden Central Files are counted in the weight's own words, with the reason only where it holds")
    func archivalUmbrellaOnScreen() {
        func said(_ hidden: Int?, longest: Int, _ weight: ArchivalWeight) -> String? {
            ArchivalCounts.umbrellaCaveat(
                ArchivalRanking(rows: [ArchivalRankingRow(id: "a", label: "A", name: "A", category: .lotFile, value: longest)],
                                hiddenUmbrellaValue: hidden, unitsReached: 9, bandVolumeCount: 9),
                weight: weight)
        }
        let include = " To include them, set **Central Files** to **Shown**."
        #expect(said(12_067, longest: 1_640, .documents)
                == "The ranking leaves out the Central Files cited without years, since a bar of \(Self.big) documents would flatten the scale." + include)
        // Twice the longest bar is enough, and less isn't.
        #expect(said(200, longest: 100, .documents)?.contains("would flatten the scale") == true)
        #expect(said(199, longest: 100, .documents)
                == "The ranking leaves out the Central Files cited without years, which 199 documents name." + include)
        #expect(said(1, longest: 100, .documents)?.contains("which 1 document names.") == true)
        #expect(said(56, longest: 93, .volumes)?.contains("which 56 of these volumes name.") == true)
        #expect(said(nil, longest: 100, .documents) == nil)
    }

    /// Row L176 (the owner's answer 834): the full list was "Every Unit", its button said "units", and a group "52 in family".
    @Test("The full list and a group's files are counted by name")
    func archivalFullListAndGroups() {
        #expect(ArchivalCounts.showAll(698, lens: .namedCollections) == "Show all 698 collections in this era")
        #expect(ArchivalCounts.showAll(1, lens: .centralFileClasses) == "Show the 1 class in this era")
        #expect(ArchivalCounts.showAll(3_643, lens: .centralFileClasses) == "Show all \(3_643.formatted()) classes in this era")
        #expect(ArchivalUnitLens.allCases.map(ArchivalCounts.fullListTitle(lens:)) == ["All Collections", "All Classes"])
        #expect(ArchivalCounts.fullListFooter(weight: .documents, leavesOutUmbrella: false) == "Ranked by documents, as in the chart.")
        #expect(ArchivalCounts.fullListFooter(weight: .volumes, leavesOutUmbrella: true)
                == "Ranked by volumes, as in the chart. This list leaves out the Central Files cited without years, as the chart does.")
        #expect(ArchivalCounts.files(1) == "1 file" && ArchivalCounts.files(52) == "52 files")
        #expect(ArchivalCounts.groupsCaption(weight: .unprintedPointers) == ArchivalCounts.groupsCaption(weight: .documents))
        #expect(ArchivalCounts.groupsCaption(weight: .volumes).contains("don’t add up"))
    }

    /// Until row L214 a file whose country's number is several places' said "and 1 other" after its name. Once names had a subject at their
    /// end it read as one more of those: "Cuba — Financial conditions and 1 other" (the owner's answer 1102). Now the line says whose number it
    /// is, and names the place where there is one.
    @Test("A shared number says what else it names, by the place's name at one and by a count at more, on screen, to VoiceOver and in the CSV")
    func glossAlternates() {
        #expect(ArchivalCounts.alsoNames(number: "61", places: ["Russia"]) == "61 also names Russia")
        #expect(ArchivalCounts.alsoNames(number: "11F", places: ["Culebra Island", "Flamenco Island", "Naos Island", "Perico Island"])
                == "11F also names 4 other places")
        #expect(ArchivalCounts.exportReading(gloss: "Union of Soviet Socialist Republics — Railway", others: "61 also names Russia")
                == "Union of Soviet Socialist Republics — Railway (61 also names Russia)")
        #expect(ArchivalCounts.exportReading(gloss: "Bahamas", others: nil) == "Bahamas")
    }

    /// The glossary's expand link under a term with two definitions read "1 other definitions".
    @Test("The glossary's expand link says one other definition")
    func glossaryOtherDefinitions() {
        #expect(GlossaryLookupCopy.otherDefinitions(1) == "1 other definition")
        #expect(GlossaryLookupCopy.otherDefinitions(29) == "29 other definitions")
    }

    /// Corpus Analytics' count of every year, named by #1374 ("16227 total in full corpus"), which says
    /// "in all years" since row L176 (answer 836). No noun follows the count, so no scan can see it; this
    /// is its guard.
    @Test("Corpus Analytics' count of every year is grouped")
    func analyticsAllYearsTotal() {
        #expect(AnalyticsValueUnit.allYearsTotal(16_273) == "\(16_273.formatted()) in all years")
    }

    /// Chronology's magnifier overflow, one of #1422's six counts. No noun follows it either.
    @Test("Chronology's magnifier overflow is grouped")
    func chronologyMagnifierMore() {
        #expect(ChronologyMagnifierText.more(12_067) == "+\(Self.big) more")
        #expect(ChronologyMagnifierText.more(1) == "+1 more")
    }

    /// The semantic map's region headline: "3803 documents in the series" for region 29, and an
    /// in-scope figure with no noun after it.
    @Test("The semantic map's region headline groups both counts and says one document")
    func semanticMapRegionHeadline() {
        #expect(SemanticMapRegionRows.countSummary(documentCount: 3_803, inScope: 1_204)
                == "\(3_803.formatted()) documents in the series · \(1_204.formatted()) in scope")
        #expect(SemanticMapRegionRows.countSummary(documentCount: 1, inScope: nil)
                == "1 document in the series")
    }

    /// The Word Cloud export: the image caption's drawn-term figure, which the scan saw only
    /// through its neighbour, and the Population caveat's document count and token total.
    @Test("The Word Cloud export groups its drawn terms, its documents and its denominator")
    func wordCloudExportCounts() {
        #expect(WordCloudDisplayState.figureCaptionTerms(drawn: 1_204, of: 12_067)
                == "\(1_204.formatted()) of \(Self.big) terms drawn")
        #expect(WordCloudDisplayState.figureCaptionTerms(drawn: 1, of: 1) == "1 of 1 term drawn")
        // The Population caveat, in the owner's words (row L176, answer 837): what is counted with a document, then what the
        // share column divides by, or the two totals of a table that has none.
        func population(_ documents: Int, _ words: Int, _ lens: WordCloudLens = .allTerms, series: Int? = nil) -> String {
            WordCloudAnalyticsExport.populationCaveat(documentCount: documents, totalTokens: words, lens: lens, seriesTokens: series)
        }
        let many = "Population: these counts cover the \(Self.big) documents in this scope, with their headings, source notes, and footnotes. "
        #expect(population(12_067, 1_234_567) == many + "The share column divides by \(1_234_567.formatted()), which is every word "
            + "counted after the filters below. That is not the scope’s total word count.")
        #expect(population(12_067, 1_234_567, .topics) == many + "The share column divides by \(1_234_567.formatted()), which is every "
            + "word of this kind counted after the filters below. That is not the scope’s total word count, and these shares cannot be "
            + "compared with those of another kind.")
        #expect(population(12_067, 1_234_567, series: 94_682_065) == many + "The \(Self.big) documents hold \(1_234_567.formatted()) "
            + "words, counted after the filters below. The whole series holds \(94_682_065.formatted()), counted the same way.")
        #expect(population(12_067, 1_234, .concepts, series: 3_945_626) == many + "The \(Self.big) documents hold \(1_234.formatted()) "
            + "words of this kind, counted after the filters below. The whole series holds \(3_945_626.formatted()), counted the same way.")
        let one = "Population: these counts cover the 1 document in this scope, with its heading, source note, and footnotes. "
        #expect(population(1, 40, .topics).hasPrefix(one + "The share column divides by 40, "))
        #expect(population(1, 40, series: 94_682_065).hasPrefix(one + "The 1 document holds 40 words, counted after the filters below. "))
        #expect(population(1, 40, .topics, series: 9).hasPrefix(one + "The 1 document holds 40 words of this kind, "))
    }

    /// The weight's own words, which the umbrella caveat on screen and in the export share.
    @Test("Each Count-by weight says one of itself")
    func archivalWeightPhrases() {
        #expect(ArchivalWeight.documents.countPhrase(1) == "1 document")
        #expect(ArchivalWeight.volumes.countPhrase(12_067) == "\(Self.big) volumes")
        #expect(ArchivalWeight.unprintedPointers.countPhrase(1) == "1 unprinted pointer")
        #expect(ArchivalWeight.unprintedPointers.countPhrase(12_067) == "\(Self.big) unprinted pointers")
        #expect(ArchivalCounts.sourceNotes(1) == "1 source note")
        #expect(ArchivalCounts.sourceNotes(59_973) == "\(59_973.formatted()) source notes")
    }

    /// The Archives Visit list row and plan editor: "8 targets · 1 repositories".
    @Test("An Archives Visit plan's targets and repositories say one and group many")
    func archiveVisitCounts() {
        #expect(ArchiveVisitCounts.targets(1) == "1 target")
        #expect(ArchiveVisitCounts.targets(12_067) == "\(Self.big) targets")
        #expect(ArchiveVisitCounts.repositories(1) == "1 repository")
        #expect(ArchiveVisitCounts.repositories(2) == "2 repositories")
    }

    /// The publication-lag chart's durations — a count of years, unlike its calendar years.
    @Test("A publication lag of one year reads 1 year")
    func seriesLagYears() {
        #expect(SeriesProductionCounts.years(1) == "1 year")
        #expect(SeriesProductionCounts.years(25) == "25 years")
    }

    /// #1586: Related Documents' archival chip read "… · 1 of 1063" and the footer under a cut
    /// pool "the first 120 of 1063 documents". The scan cannot see the chip (no noun follows its
    /// placeholder), so this is what holds it; 1,063 is lot 54 D 270's size in the bundled usage
    /// index, the container the issue measured.
    @Test("Related Documents groups its container's size, on the chip and in the pool-cut footer (#1586)")
    func relatedDocumentsContainerCounts() {
        let us = Locale(identifier: "en_US")
        #expect(WhyRelatedChip.cohort(container: "Lot 54 D 270", size: 1_063).displayText(locale: us)
                == "Lot 54 D 270 · 1 of 1,063")
        #expect(WhyRelatedChip.cohort(container: "NSC Files", size: 6).displayText(locale: us)
                == "NSC Files · 1 of 6")
        #expect(RelatedDocumentsCounts.poolCut(ranked: 120, of: 1_063, locale: us)
                == "Ranked from the first 120 of 1,063 documents that share this anchor’s archival container. "
                    + "The rest were not scored. Narrow the scope to reach them.")
        // Both numbers go through the formatter, the first as well as the second.
        #expect(RelatedDocumentsCounts.poolCut(ranked: 4_096, of: 12_067, locale: us)
            .hasPrefix("Ranked from the first 4,096 of 12,067 documents"))
        // The locale passed is the one that groups.
        #expect(RelatedDocumentsCounts.cohort(container: "X", size: 1_063, locale: Locale(identifier: "de_DE"))
                == "X · 1 of 1.063")
        // The chips that state no count are the words they were.
        #expect(WhyRelatedChip.citations(3).displayText() == "cited 3×")
        #expect(WhyRelatedChip.presence.displayText() == "same provenance")
        #expect(WhyRelatedChip.sharedTerms(["Berlin", "airlift"]).displayText() == "shares: Berlin, airlift")
        #expect(WhyRelatedChip.sharedSubjects(["Berlin blockade"]).displayText() == "subjects: Berlin blockade")
        #expect(WhyRelatedChip.percent(0).displayText() == "<1%")
        #expect(WhyRelatedChip.percent(38).displayText() == "38%")
    }

    /// The view prints the type's words: the chip and its VoiceOver label from one call, and the
    /// footer from the other.
    @Test("The Related Documents view takes both lines from RelatedDocumentsCounts (#1586)")
    func relatedDocumentsViewUsesTheSharedLines() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift"), encoding: .utf8)
        #expect(source.contains("let display = chip.displayText()"))
        #expect(source.contains("Text(RelatedDocumentsCounts.poolCut(ranked: totalBeforeLimit, of: poolCutFrom))"))
        #expect(!source.contains("related.why.cohort"), "the chip's format is back in the view")
        #expect(!source.contains("related.poolCut"), "the footer's format is back in the view")
    }

    /// #1478: the semantic map's and Browse ▸ Clusters' era rows printed `String(Int)` — "3803" —
    /// under a headline that groups.
    @Test("A region's era rows are grouped like its headline (#1478)")
    func semanticMapEraRowsGroup() {
        let cluster = SemanticMapArtifacts.Cluster(
            id: 9, terms: ["x"], documentCount: 16_870, centreX: 0, centreY: 0,
            eraCounts: ["0": 3_803, "1": 1, "unknown": 13_066])
        let counts = SemanticMapRegionRows.eraRows(cluster).map(\.count)
        #expect(counts == [3_803.formatted(), "1", 13_066.formatted()], "\(counts)")
    }

    /// #1478: the Word Cloud export's stop-lists sentence hedged "%lld word(s)" at every count,
    /// printed "0" for a list holding nothing, and set both counts ungrouped. The owner chose to
    /// name only the lists that removed something: each list alone agrees with its own count, and
    /// the two together take "were" at every count.
    @Test("The Word Cloud export names only the stop lists that removed something, each counted (#1478)")
    func wordCloudStopListsCaveat() {
        let en = CountCopyTests.enUS
        let rest = " Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud."
        func caveat(_ global: Int, _ lens: Int) -> String? {
            WordCloudDisplayState.stopListsCaveat(globalStops: global, lensStops: lens,
                                                  lensLabel: "Concepts", locale: en)
        }
        #expect(caveat(1, 0) == "Your stop lists: 1 word from your global hidden-word list was removed before counting." + rest)
        #expect(caveat(1_204, 0) == "Your stop lists: 1,204 words from your global hidden-word list were removed before counting." + rest)
        #expect(caveat(0, 1) == "Your stop lists: 1 word from your list for the “Concepts” lens was removed before counting." + rest)
        #expect(caveat(0, 3) == "Your stop lists: 3 words from your list for the “Concepts” lens were removed before counting." + rest)
        #expect(caveat(0, 1_204) == "Your stop lists: 1,204 words from your list for the “Concepts” lens were removed before counting." + rest)
        #expect(caveat(1, 3) == "Your stop lists: 1 word from your global hidden-word list and 3 words from your list for the “Concepts” lens were removed before counting." + rest)
        #expect(caveat(1_204, 1) == "Your stop lists: 1,204 words from your global hidden-word list and 1 word from your list for the “Concepts” lens were removed before counting." + rest)
        #expect(caveat(0, 0) == nil, "with both lists empty the export carries no stop-lists sentence, as before")
        for (global, lens) in [(1, 0), (0, 1), (1, 1), (5, 0), (0, 5)] {
            let text = caveat(global, lens) ?? ""
            #expect(!text.contains("(s)") && !text.contains(" 0 "), "\(global), \(lens): \(text)")
        }
    }

    /// #1478: the Archival ranking export's Scope sentence read "%1$lld volumes cover this era, and
    /// %2$lld archival units in them carry at least one document": "1 volumes", "3665 archival
    /// units", and a document claim false for named collections under Volumes and for both lenses
    /// under Unprinted pointers. The owner's sentence is verbless, in the lens's own noun.
    /// Since row L176 it says whose words name what it ranks, and how many of them the table has (the owner's answer 834).
    @Test("The Archival ranking export's Scope sentence says one volume and one unit, and groups many (#1478)")
    func archivalExportScope() {
        func scope(_ lens: ArchivalUnitLens, units: Int, volumes: Int, weight: ArchivalWeight = .documents,
                   capped: Bool = true, band: Int = 1) -> String? {
            ArchivalAnalyticsExport.ranking(
                band: ArchivalEraBand.all[band], lens: lens, weight: weight, hiddenUmbrella: nil,
                unitsReached: units, bandVolumeCount: volumes, rowCapApplied: capped)
                .extraCaveats.first { $0.hasPrefix("Scope: ") }
        }
        let volumes = "Scope: the 122 volumes whose middle year falls in 1948–1960."
        #expect(scope(.namedCollections, units: 698, volumes: 122)
                == volumes + " Their source notes name 698 collections, and this table has the 12 with the most documents.")
        #expect(scope(.namedCollections, units: 1_153, volumes: 122, weight: .volumes)
                == volumes + " Their front matter and source notes name \(1_153.formatted()) collections, and this table has the 12 that the most volumes name.")
        #expect(scope(.namedCollections, units: 452, volumes: 122, weight: .unprintedPointers)
                == volumes + " Their footnotes cite unprinted material in 452 collections, and this table has the 12 cited most.")
        #expect(scope(.centralFileClasses, units: 3_643, volumes: 122, weight: .volumes)
                == volumes + " Their source notes name \(3_643.formatted()) classes, and this table has the 12 that the most volumes name.")
        #expect(scope(.namedCollections, units: 698, volumes: 122, capped: false)
                == volumes + " Their source notes name 698 collections, and this table has them all.")
        #expect(scope(.namedCollections, units: 12, volumes: 1, band: 2)
                == "Scope: the 1 volume whose middle year falls in 1961–1968. Its source notes name 12 collections, and this table has them all.")
        #expect(scope(.centralFileClasses, units: 1, volumes: 1, band: 0)
                == "Scope: the 1 volume whose middle year falls in 1947 or earlier. Its source notes name 1 class, and this table has it.")
        #expect(scope(.namedCollections, units: 2, volumes: 1_204, weight: .unprintedPointers)
                == "Scope: the \(1_204.formatted()) volumes whose middle year falls in 1948–1960. Their footnotes cite unprinted material in 2 collections, and this table has them all.")
    }

    /// #1478: the Mac status bar's post-index line, "Indexed … · 1234 docs · 1 persons · 78 links".
    @Test("The Mac status bar's indexed line says one and groups many (#1478)")
    func statusBarIndexedSummary() {
        #expect(StatusBarCopy.indexedSummary(title: "Iran, 1951–1954", documents: 12_067, persons: 1, links: 1)
                == "Indexed Iran, 1951–1954 · \(Self.big) docs · 1 person · 1 link")
        #expect(StatusBarCopy.indexedSummary(title: "V", documents: 1, persons: 12_067, links: 2)
                == "Indexed V · 1 doc · \(Self.big) persons · 2 links")
        #expect(StatusBarCopy.indexedSummary(title: "V", documents: 0, persons: 0, links: 0) == "Indexed V",
                "a zero count is left out, as it was")
    }

    /// #1478: the status bar's in-progress detail, "56 persons · 78 links · 1200/1234 dated".
    @Test("The Mac status bar's indexing detail says one and groups many (#1478)")
    func statusBarMetaSummary() {
        #expect(StatusBarCopy.metaSummary(persons: 1, links: 12_067, dated: 1_204, total: 12_067)
                == "1 person · \(Self.big) links · \(1_204.formatted())/\(Self.big) dated")
        #expect(StatusBarCopy.metaSummary(persons: 0, links: 0, dated: 0, total: 5) == "")
    }

    /// #1761: a working corpus's coverage line went through two `%lld`s, so it read "10914 of 10914 documents indexed
    /// on this device" under a cluster whose row read 10,914, and a corpus of one read "1 of 1 documents".
    @Test("A working corpus's coverage line groups both counts and names one document in the singular (#1761)")
    func workingCorpusCoverageLine() {
        let many = (0..<12_067).map { "v1/d\($0)" }
        #expect(WorkingCorpusResolution(indexedKeys: many, totalCount: 12_067, missingVolumeIds: []).coverageDescription
                == "\(Self.big) of \(Self.big) documents indexed on this device")
        #expect(WorkingCorpusResolution(indexedKeys: Array(many.prefix(1_204)), totalCount: 12_067,
                                        missingVolumeIds: ["v2"]).coverageDescription
                == "\(1_204.formatted()) of \(Self.big) documents indexed on this device",
                "the reachable count comes first and is grouped too")
        #expect(WorkingCorpusResolution(indexedKeys: ["v1/d1"], totalCount: 1, missingVolumeIds: []).coverageDescription
                == "1 of 1 document indexed on this device")
        #expect(WorkingCorpusResolution(indexedKeys: [], totalCount: 1, missingVolumeIds: ["v1"]).coverageDescription
                == "0 of 1 document indexed on this device", "the noun follows the corpus's size")
    }

    // MARK: Row L139 (#2229)

    /// #2229's own strings, as History, Volume Scopes and Research print them: "1 results", "1 volumes selected",
    /// "1 of 1 volumes indexed" and "1 summaries".
    @Test("History, Volume Scopes and Research say one in the singular, and group many (#2229)")
    func theIssuesOwnStrings() {
        #expect(RecordedSearch.countLine(1, scopeSignature: nil) == "1 result")
        #expect(RecordedSearch.countLine(12_067, scopeSignature: nil) == "\(Self.big) results")
        #expect(CustomScopeEditorView.footerLine(selected: 1, indexed: 1).hasPrefix("1 volume selected · 1 indexed. "))
        #expect(CustomScopeEditorView.footerLine(selected: 12_067, indexed: 1_204)
                    .hasPrefix("\(Self.big) volumes selected · \(1_204.formatted()) indexed. "))
        #expect(CustomScopesView.indexedLine(members: 1, indexed: 1) == "1 of 1 volume indexed")
        #expect(CustomScopesView.indexedLine(members: 12_067, indexed: 1) == "1 of \(Self.big) volumes indexed",
                "the noun follows the scope's size")
        #expect(ResearchView.summaryCountLine(1) == "1 summary")
        #expect(ResearchView.summaryCountLine(12_067) == "\(Self.big) summaries")
    }

    /// A scope of one volume with nothing indexed: "none" gives way at one (the owner's answer 668).
    @Test("A one-volume scope with nothing indexed is not indexed yet, and a larger one has none indexed")
    func scopeWithNothingIndexed() {
        #expect(CustomScopesView.indexedLine(members: 1, indexed: nil) == "1 volume — not indexed yet")
        #expect(CustomScopesView.indexedLine(members: 12_067, indexed: nil) == "\(Self.big) volumes — none indexed yet")
    }

    /// Three of the four zeros the owner gave sentences of their own (answer 669), at none, one and many;
    /// `VolumeUpdateReviewTests` holds the fourth, the updates review's summary.
    @Test("The export's summaries, Delete Section and a priority's Delete each say none in a sentence of its own")
    func theZeros() {
        #expect(DataExportSections.summariesFooter(0) == "You have no generated summaries to add yet.")
        #expect(DataExportSections.summariesFooter(1)
                == "Adds 1 generated summary to the JSON export. Off by default since AI output can be large.")
        #expect(DataExportSections.summariesFooter(12_067)
                == "Adds all \(Self.big) generated summaries to the JSON export. Off by default since AI output can be large.")
        #expect(CollectionHeadingRow.deleteSectionMessage(entries: 0) == "Deletes this heading. It contains no entries.")
        #expect(CollectionHeadingRow.deleteSectionMessage(entries: 1) == "Deletes this heading and the 1 entry it contains.")
        #expect(CollectionHeadingRow.deleteSectionMessage(entries: 12_067)
                == "Deletes this heading and the \(Self.big) entries it contains.")
        #expect(ArchiveVisitTierSheet.tierDeleteMessage(targets: 0) == "It has no targets. Nothing is removed from the plan.")
        #expect(ArchiveVisitTierSheet.tierDeleteMessage(targets: 1)
                == "Its 1 target moves to Unprioritized. Nothing is removed from the plan.")
        #expect(ArchiveVisitTierSheet.tierDeleteMessage(targets: 12_067)
                == "Its \(Self.big) targets move to Unprioritized. Nothing is removed from the plan.")
    }
}

// MARK: - CountCopyWiringTests

/// Pins that each view still calls the phrase `CountCopySiteTests` drives (#1374 review, round 1).
///
/// A tested function the view stopped calling would leave the test green and the screen wrong —
/// and for these sites no scan would notice, because the count's neighbour is not a noun. Each
/// needle is matched inside its own declaration's body with whitespace ignored, the
/// `WordCloudRuleWiringTests` way, so the call cannot drift elsewhere in the file and still count.
///
/// Version history:
///   1.0 — 2026-09-25: #1374 review, round 1
///   1.1 — 2026-10-11: #1618 — the three sites of Related Documents' Beyond your library section
///   1.2 — 2026-10-12: #1643 — six sites: the Archival Network dock's three sentences, the
///          Browse ▸ Archives class row, and the accessory of both drill lists
///   1.3 — 2026-12-05: row L103 — Browse ▸ Subseries' row and its VoiceOver label
///   1.4 — 2026-12-05: row Copy-1b — the Word Cloud export's three sites are in the kit's builders
///          (`WordCloudAnalyticsExport`), where they moved, and two more hold the view to calling them
///   1.5 — 2026-12-05: row L110 — the VoiceOver labels of a scope's, a working corpus's and a person's rows, of Archival
///          Neighbors, and of the semantic map's region list
///   1.6 — 2026-12-17: row L137 (#2239) — the Population caveat states the count Distinctive ranked
///   1.7 — 2026-12-18: row L139 (#2229) — History's result count, Volume Scopes' footer and both scope rows, Research's
///          summary count, and the three zeros' messages
///   1.8 — 2026-12-31: row L196 (the owner's answer 1081) — the count after each search in the Mac's History menu
struct CountCopyWiringTests {

    private typealias Scan = NaturalLanguageReadinessScanTests

    /// One call a view must make: the file, the declaration whose body holds it, and the call.
    struct Site: CustomTestStringConvertible, Sendable {
        let path: String
        let declaration: String
        let needle: String
        var testDescription: String { "\(path.split(separator: "/").last ?? "") · \(needle)" }
    }

    static let sites: [Site] = [
        Site(path: "FRUSExplorer/Analytics/AnalyticsView.swift",
             declaration: "private func totalsFootnote(filtered: Int, total: Int) -> some View",
             needle: "Text(AnalyticsValueUnit.allYearsTotal(total))"),
        Site(path: "FRUSExplorer/Chronology/ChronologyView.swift",
             declaration: "private func magnifierCard(title: String, total: Int, bars: [ChronologyMagnifierBar]) -> some View",
             needle: "Text(ChronologyMagnifierText.more(bars.count - shown.count))"),
        Site(path: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
             declaration: "private func regionCountSummary(_ region: SemanticMapArtifacts.Cluster) -> String",
             needle: "SemanticMapRegionRows.countSummary(\n documentCount: region.documentCount,"),
        Site(path: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
             declaration: "private func collectionsConditionalCaveats(",
             needle: "ArchivalCounts.umbrellaCaveat(ranking, weight: weight)"),
        Site(path: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
             declaration: "private func rankingCaption(_ ranking: ArchivalRanking) -> String",
             needle: "ArchivalCounts.rankingCaption(band: band,"),
        Site(path: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
             declaration: "private func accessibilityValue(for row: ArchivalRankingRow) -> String",
             needle: "ArchivalCounts.rankingAccessibilityValue(row.value, weight: weight,"),
        // The Word Cloud's export, whose statement and caption are the kit's builders since row Copy-1b: each builder
        // says its counts through the phrases, and the view passes each builder the counts it holds.
        Site(path: "FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift",
             declaration: "public static func figureCaption(statement: AnalyticsProvenance, result: WordCloudResult, lens: WordCloudLens,",
             needle: "figureCaptionTerms(drawn: drawnTerms, of: offeredTerms, locale: host.locale),"),
        Site(path: "FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift",
             declaration: "public static func provenance(title: String, result: WordCloudResult, lens: WordCloudLens, lensLabel: String,",
             needle: "populationCaveat(documentCount: counted?.documentCount ?? result.documentCount,\n totalTokens: counted?.totalTokenCount ?? result.totalTokenCount,"),
        // #1478's sites, each driven by its own test above.
        Site(path: "FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift",
             declaration: "public static func provenance(title: String, result: WordCloudResult, lens: WordCloudLens, lensLabel: String,",
             needle: "if let stopLists = stopListsCaveat(globalStops: globalStops,\n lensStops: lensStops,\n lensLabel: lensLabel,\n locale: locale) {\n caveats.append(stopLists)"),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
             declaration: "private var cloudProvenance: AnalyticsProvenance",
             needle: "WordCloudAnalyticsExport.provenance(\n title: title, result: result, lens: lens, lensLabel: lens.label, coverage: coverage,\n searchCut: searchCut, tuning: WordCloudSettings.tuning, excludeBoilerplate: excludeBoilerplate,\n hiddenByHand: hiddenWords.union(sessionHiddenWords).count,\n globalStops: WordCloudSettings.globalStopwords.count,\n lensStops: WordCloudSettings.lensStopwords(lens).count,\n ranking: ranking, indexedVolumes: appState.indexedVolumes)"),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
             declaration: "private func cloudFigureCaption(statement: AnalyticsProvenance, drawnTerms: Int) -> String",
             needle: "WordCloudAnalyticsExport.figureCaption(\n statement: statement, result: result, lens: lens, lensLabel: lens.label,\n hiddenByHand: hiddenWords.union(sessionHiddenWords).count, coverage: coverage, searchCut: searchCut,\n drawnTerms: drawnTerms, offeredTerms: layoutInputTerms.count, ranking: ranking, host: .app)"),
        Site(path: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
             declaration: "private func dockPlaceholder(_ graph: ArchivalNetworkGraph) -> some View",
             needle: "Text(ArchivalCounts.networkSummary(graph))"),
        Site(path: "FRUSExplorer/App/SupportingViews.swift",
             declaration: "private var activeTask: ActiveTask?",
             needle: "StatusBarCopy.indexedSummary(of: finished)"),
        Site(path: "FRUSExplorer/App/IndexingSummaryCard.swift",
             declaration: "static func indexedSummary(of finished: IndexingSummaryCard.Subject,",
             needle: "indexedSummary(title: title ?? metadata.volumeId, documents: metadata.totalDocuments,"),
        Site(path: "FRUSExplorer/App/SupportingViews.swift",
             declaration: "private func statusBarMetaSummary(_ meta: VolumeMetadataDiscovered) -> String",
             needle: "StatusBarCopy.metaSummary(persons: meta.uniquePersonCount,"),
        // #1643's sites, each driven by `ArchivalOneCountTests`.
        Site(path: "FRUSExplorer/Browser/ArchivesBrowseView.swift",
             declaration: "private func classRow(_ row: ArchivesClassAxis.ClassRow,",
             needle: "Text(CountCopy.docs(row.documents))"),
        Site(path: "FRUSExplorer/Browser/ArchivesBrowseView.swift",
             declaration: "static func spec(forCategory slug: String, usage: CollectionUsageIndex) -> VolumeListSpec",
             needle: "accessories[volumeId] = volumeAccessory(\n documents: docs, sourcedDocuments: usage.noteCount(forVolumeId: volumeId))"),
        Site(path: "FRUSExplorer/Browser/ArchivesClassAxis.swift",
             declaration: "static func spec(for row: ClassRow, era: FilingEra,",
             needle: "accessories[volumeId] = ArchivesAxis.volumeAccessory(\n documents: byVolume[volumeId] ?? 0,\n sourcedDocuments: usage.noteCount(forVolumeId: volumeId))"),
        // #1618's sites, each driven by `RelatedDocumentsOffIndexCountTests`.
        Site(path: "FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift",
             declaration: "private var offIndexSection: some View",
             needle: "Text(RelatedDocumentsCounts.offIndexCaption(\n documents: offIndexLeads.documentCount,\n volumes: offIndexLeads.volumes.count,\n isCapped: offIndexLeads.isCapped,\n matchesAbove: !rows.isEmpty))"),
        Site(path: "FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift",
             declaration: "private var offIndexSection: some View",
             needle: "Text(RelatedDocumentsCounts.offIndexMoreVolumes(\n offIndexLeads.volumes.count - Self.offIndexVolumeDisplayLimit))"),
        Site(path: "FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift",
             declaration: "private struct OffIndexVolumeRow: View",
             needle: "Text(RelatedDocumentsCounts.offIndexVolumeCount(lead.count))"),
        // Row L103's site, driven by `CountCopySiteTests.subseriesRowSpokenLabel`.
        Site(path: "FRUSExplorer/Browser/SubseriesDirectoryView.swift",
             declaration: "var body: some View",
             needle: ".accessibilityLabel(Self.spokenRow(subseries: group.subseries, volumes: group.totalVolumes))"),
        // Row L110's sites, driven by `CountCopySiteTests`' four rows and the semantic map's summary.
        Site(path: "FRUSExplorer/Browser/ScopeBrowseView.swift",
             declaration: "private func row(_ scope: CustomVolumeScope) -> some View",
             needle: ".accessibilityLabel(ScopeAxis.spokenRow(name: ScopeAxis.displayName(scope),\n volumes: scope.volumeIds.count))"),
        Site(path: "FRUSExplorer/Browser/CorpusBrowseView.swift",
             declaration: "private func openButton(_ corpus: WorkingCorpus) -> some View",
             needle: ".accessibilityLabel(CorporaAxis.spokenRow(name: CorporaAxis.displayName(corpus),\n documents: corpus.documentCount))"),
        Site(path: "FRUSExplorer/Browser/PersonIndexView.swift",
             declaration: "private var accessibilityLabelText: String",
             needle: "parts.append(PersonIndexView.spokenMentionCount(indexEntry.mentionCount))"),
        Site(path: "FRUSExplorer/Browser/VolumeSourcesView.swift",
             declaration: "private func sourceNodeRow(",
             needle: ".accessibilityLabel(Self.neighborsAccessibilityLabel(count: count))"),
        Site(path: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
             declaration: "private var accessibilitySummary: String",
             needle: "return Self.spokenSummary(regions: listed.count, covered: coverage.inRegions, between: coverage.between,"),
        // Row L139 (#2229): the issue's own strings and the owner's zeros (answer 669), each driven by its own test above.
        Site(path: "FRUSExplorer/History/HistoryView.swift",
             declaration: "private func searchRow(_ row: HistoryPaneSnapshot.SearchRow) -> some View",
             needle: "Text(RecordedSearch.countLine(row.resultCount, scopeSignature: row.scopeSignature))"),
        // Row L184 (the owner's answer 940): the other two lists of searches give their counts by the same line.
        Site(path: "FRUSExplorer/ProjectContext/ProjectHomeView.swift",
             declaration: "private var recentSection: some View",
             needle: "Text(RecordedSearch.countLine(search.resultCount, scopeSignature: search.scopeSignature))"),
        Site(path: "FRUSExplorer/ProjectContext/SessionLogView.swift",
             declaration: "private var descriptionText: String",
             needle: "query, RecordedSearch.countLine(count, scopeSignature: scopeSignature))"),
        // Row L196 (the owner's answer 1081): and the Mac's History menu ends each search with it. Driven by
        // `HistoryPaneSnapshotTests.searchMenuLineEndsWithItsCount`.
        Site(path: "FRUSExplorer/App/HistoryWindowView.swift",
             declaration: "struct HistoryMenuContent: View",
             needle: "Button(SearchHistoryTitle.label(for: entry)) {\n runSearch(entry)"),
        Site(path: "FRUSExplorer/Research/ResearchView.swift",
             declaration: "private func documentRow(_ entry: ResearchDocumentEntry) -> some View",
             needle: "Label(Self.summaryCountLine(entry.summaryCount),"),
        Site(path: "FRUSExplorer/Settings/CustomScopesView.swift",
             declaration: "private var footerText: String",
             needle: "Self.footerLine(selected: selection.count, indexed: indexedSelectedCount)"),
        Site(path: "FRUSExplorer/Settings/CustomScopesView.swift",
             declaration: "private func scopeRow(_ scope: CustomVolumeScope) -> some View",
             needle: "Text(Self.indexedLine(members: scope.volumeIds.count, indexed: ids.count))"),
        Site(path: "FRUSExplorer/Settings/CustomScopesView.swift",
             declaration: "private func scopeRow(_ scope: CustomVolumeScope) -> some View",
             needle: "Label(Self.indexedLine(members: scope.volumeIds.count, indexed: nil),"),
        Site(path: "FRUSExplorer/Settings/FRUSSettingsView.swift",
             declaration: "private func scopeRow(_ scope: CustomVolumeScope) -> some View",
             needle: "Text(CustomScopesView.indexedLine(members: scope.volumeIds.count, indexed: ids.count))"),
        Site(path: "FRUSExplorer/Settings/FRUSSettingsView.swift",
             declaration: "private func scopeRow(_ scope: CustomVolumeScope) -> some View",
             needle: "Text(CustomScopesView.indexedLine(members: scope.volumeIds.count, indexed: nil))"),
        Site(path: "FRUSExplorer/Export/ResearchDataExportView.swift",
             declaration: "struct DataExportSections: View",
             needle: "Text(Self.summariesFooter(summaries.count))"),
        Site(path: "FRUSExplorer/Collections/CollectionEntryRows.swift",
             declaration: "struct CollectionHeadingRow: View",
             needle: "Text(Self.deleteSectionMessage(entries: sectionEntryCount))"),
        Site(path: "FRUSExplorer/TripPacket/ArchiveVisitEditorView.swift",
             declaration: "private func tierRow(_ tier: ArchiveVisitTier) -> some View",
             needle: "Text(ArchiveVisitTierSheet.tierDeleteMessage(targets: members))"),
    ]

    /// `text` with every whitespace character removed.
    private static func squeezed(_ text: some StringProtocol) -> String {
        String(text.unicodeScalars.filter { !CharacterSet.whitespacesAndNewlines.contains($0) }
            .map(Character.init))
    }

    @Test("Each count the scan cannot see is shown through the phrase its test drives",
          arguments: sites)
    func viewCallsThePhrase(site: Site) throws {
        let source = Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: site.path),
                                          encoding: .utf8))
        let declaration = try #require(source.range(of: site.declaration),
                                       "\(site.declaration) is no longer in \(site.path)")
        let body = Self.squeezed(source[try #require(Scan.braceBody(in: source, after: declaration.upperBound))])
        #expect(body.contains(Self.squeezed(site.needle)),
                "\(site.path): \(site.declaration) no longer calls \(site.needle)")
    }
}

// MARK: - RelatedDocumentsOffIndexCountTests

/// Related Documents' Beyond your library section: its four counts, at one and past 999 (#1618).
///
/// The section stated them through `%lld`, which does not group and has no singular: "At least
/// 4096 documents" whenever the scan stopped at its cap, and "1 documents in 1 volumes … read as
/// close", "1 matching documents" and "and 1 more volumes" at one. The view built them in a
/// private property and a private row, so nothing could call them; they are
/// `RelatedDocumentsCounts`' now, and `CountCopyWiringTests` holds the view to them.
///
/// Version history:
///   1.0 — 2026-10-11: #1618 — initial implementation
struct RelatedDocumentsOffIndexCountTests {

    private static let us = Locale(identifier: "en_US")
    private static let tail = "you have not downloaded read as close to this one as the matches ranked above."

    @Test("The opening sentence says one document in one volume, and its verb agrees")
    func captionAtOne() {
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: 1, volumes: 1, isCapped: false, locale: Self.us)
                == "1 document in 1 volume you have not downloaded reads as close to this one as the matches ranked above.")
        // What the `%lld` form printed for the same counts.
        #expect(String(format: "%1$lld documents in %2$lld volumes you have not downloaded read as close",
                       Int64(1), Int64(1))
                == "1 documents in 1 volumes you have not downloaded read as close")
    }

    @Test("The opening sentence groups both counts, and each noun follows its own count")
    func captionAtMany() {
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: 94, volumes: 19, isCapped: false, locale: Self.us)
                == "94 documents in 19 volumes \(Self.tail)")
        // Many documents in one volume, so the two nouns cannot be following one count.
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: 1_204, volumes: 1, isCapped: false, locale: Self.us)
                == "1,204 documents in 1 volume \(Self.tail)")
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: 2, volumes: 2, isCapped: false, locale: Self.us)
                == "2 documents in 2 volumes \(Self.tail)")
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: 12_067, volumes: 1_204, isCapped: false,
                                                       locale: Self.us)
                == "12,067 documents in 1,204 volumes \(Self.tail)")
    }

    @Test("A capped scan says At least, with its floor grouped")
    @MainActor
    func captionWhenCapped() {
        let cap = SemanticSimilarityGenerator.offIndexScanCap
        #expect(cap == 4_096)
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: cap, volumes: 12, isCapped: true, locale: Self.us)
                == "At least 4,096 documents in 12 volumes \(Self.tail)")
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: cap, volumes: 1, isCapped: true, locale: Self.us)
                == "At least 4,096 documents in 1 volume \(Self.tail)")
        // The locale passed is the one that groups.
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: cap, volumes: 1_204, isCapped: true,
                                                       locale: Locale(identifier: "de_DE"))
                == "At least 4.096 documents in 1.204 volumes \(Self.tail)")
        // What the `%lld` form printed whenever the cap bound.
        #expect(String(format: "At least %1$lld documents in %2$lld volumes", Int64(cap), Int64(12))
                == "At least 4096 documents in 12 volumes")
    }

    /// Row L218: the sentence compared the documents with "the matches ranked above" where there were none above, because the
    /// library has no match for the document or its index couldn't be read.
    @Test("With no match above, the opening sentence compares the documents with nothing")
    @MainActor
    func captionWithNothingAbove() {
        let caption = { (documents: Int, volumes: Int, isCapped: Bool) in
            RelatedDocumentsCounts.offIndexCaption(documents: documents, volumes: volumes, isCapped: isCapped, matchesAbove: false,
                                                   locale: Self.us)
        }
        #expect(caption(1, 1, false) == "1 document in 1 volume you haven’t downloaded may be related to this one.")
        #expect(caption(94, 19, false) == "94 documents in 19 volumes you haven’t downloaded may be related to this one.")
        #expect(caption(1_204, 1, false) == "1,204 documents in 1 volume you haven’t downloaded may be related to this one.")
        #expect(caption(SemanticSimilarityGenerator.offIndexScanCap, 312, true)
                == "At least 4,096 documents in 312 volumes you haven’t downloaded may be related to this one.")
        // Beside matches it says what it did.
        #expect(RelatedDocumentsCounts.offIndexCaption(documents: 94, volumes: 19, isCapped: false, matchesAbove: true, locale: Self.us)
                == "94 documents in 19 volumes \(Self.tail)")
    }

    @Test("A volume's count and the line for the volumes not named say one and group many")
    func rowLines() {
        #expect(RelatedDocumentsCounts.offIndexVolumeCount(1, locale: Self.us) == "1 matching document")
        #expect(RelatedDocumentsCounts.offIndexVolumeCount(14, locale: Self.us) == "14 matching documents")
        #expect(RelatedDocumentsCounts.offIndexVolumeCount(1_063, locale: Self.us) == "1,063 matching documents")
        #expect(RelatedDocumentsCounts.offIndexMoreVolumes(1, locale: Self.us) == "and 1 more volume")
        #expect(RelatedDocumentsCounts.offIndexMoreVolumes(14, locale: Self.us) == "and 14 more volumes")
        #expect(RelatedDocumentsCounts.offIndexMoreVolumes(1_204, locale: Self.us) == "and 1,204 more volumes")
    }

    @Test("The view states none of the four itself")
    func theViewHoldsNoneOfTheFourFormats() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/RelatedDocuments/RelatedDocumentsView.swift"), encoding: .utf8)
        #expect(source.contains("related.offIndex.header"), "the section is no longer in this file")
        for key in ["related.offIndex.caption", "related.offIndex.volumeCount", "related.offIndex.moreVolumes"] {
            #expect(!source.contains(key), "\(key) is back in the view")
        }
    }
}

// MARK: - ArchivalOneCountTests

/// The Archival Network's legend and Browse ▸ Archives say one (#1643).
///
/// With one class drawn the Network's dock read "The 1 squares are central-file classes", and the
/// two sentences before it had the same gap: "1 collections share two or more volumes with this
/// one" and "1 more are held back". Browse ▸ Archives ▸ Classes labelled a class one document
/// cites "1 docs", and a volume in either drill list read "1 docs · 3%".
///
/// Each sentence is `ArchivalCounts`' or `ArchivesAxis`' now, where it can be called, and
/// `CountCopyWiringTests` holds the views to them. The two drills are also driven through their
/// own specs, on a usage index in which one volume holds one such document.
///
/// Version history:
///   1.0 — 2026-10-12: #1643 — initial implementation
///   1.1 — 2026-12-23 (row L176, the owner's answer 834): the dock's sentences are one, `ArchivalCounts.networkSummary`, and
///         the network's two other texts with a count, which a network with nothing to draw and a saved one have
struct ArchivalOneCountTests {

    private static let us = Locale(identifier: "en_US")

    // MARK: The Network's dock

    /// The dock counted "nodes above the current threshold", and never said what the strongest link is a share of (row L176,
    /// the owner's answer 834). Every count of it agrees at one, which is what #1478 and #1643 were filed for.
    @Test("The network's dock says what it draws, what distance shows, and what a link means")
    func networkDock() {
        let link = "A link means that the same volumes cite both, not that the same documents do."
        #expect(ArchivalCounts.networkSummary(.byCounts(drawn: 18, strong: 38, partners: 511), locale: Self.us) == """
            The graph draws 18 of the 38 partners whose link is strong enough to show, six circles at most for each custodian. \
            Distance from the center shows link strength: of all the volumes that cite either collection, the share that cite \
            both. The dashed rings mark three quarters, one half, and one quarter of the strongest link here (69%). In all, 511 \
            collections share two or more volumes with this one. \(link)
            """)
        #expect(ArchivalCounts.networkSummary(.byCounts(drawn: 2, partners: 1_204, strongest: 1_326, measure: .sharedDocuments),
                                              locale: Self.us) == """
            The graph draws the 2 partners whose link is strong enough to show. Distance from the center shows link strength: for \
            each volume that cites both collections, the app takes the smaller of their two document counts, and adds these up. \
            The dashed rings mark three quarters, one half, and one quarter of the strongest link here (1,326). In all, 1,204 \
            collections share two or more volumes with this one. \(link)
            """)
        let one = ArchivalCounts.networkSummary(.byCounts(drawn: 1, partners: 1), locale: Self.us)
        #expect(one.hasPrefix("The graph draws the 1 partner whose link is strong enough to show. "), "\(one)")
        #expect(one.contains(" In all, 1 collection shares two or more volumes with this one. "), "\(one)")
        #expect(one.hasSuffix(link), "nothing about classes where the reader asked for none: \(one)")
    }

    @Test("The dock says what the squares are, and which classes had too weak a link to draw")
    func networkDockClasses() {
        func end(_ graph: ArchivalNetworkGraph) -> String {
            ArchivalCounts.networkSummary(graph, locale: Self.us)
                .components(separatedBy: "not that the same documents do.").last?.trimmingCharacters(in: .whitespaces) ?? ""
        }
        #expect(end(.byCounts(drawn: 6, classes: 5, partners: 40))
                == "The 5 squares are classes of the Central Files, drawn in place of their circle, six at most.")
        #expect(end(.byCounts(drawn: 6, classes: 1, partners: 40))
                == "The 1 square is a class of the Central Files, drawn in place of their circle.")
        #expect(end(.byCounts(drawn: 6, partners: 40, notDrawn: .decimalClasses))
                == "No decimal class has a link strong enough to show.")
        #expect(end(.byCounts(drawn: 6, partners: 40, notDrawn: .subjectNumeric))
                == "No subject-numeric class has a link strong enough to show.")
        // The numbers written in words are the graph's own.
        #expect(ArchivalNetworkGraph.sectorCap == 6 && ArchivalNetworkGraph.classCap == 6, "six circles, and six squares")
        #expect(ArchivalNetworkBuilder.minimumSharedVolumes == 2 && ArchivalNetworkBuilder.ringFractions == [0.75, 0.50, 0.25])
    }

    /// It said that no other collection shares two or more volumes with the one chosen, of 524 collections that have partners
    /// and no document matched to them, and to lower a slider that never helps (row L176, the owner's answer 834).
    @Test("A network with nothing to draw says what is missing, and where to see its partners")
    func networkWithNothingToDraw() {
        func text(_ name: String, partners: Int, isMatched: Bool) -> String {
            ArchivalCounts.networkNothingToDraw(
                AuthorityCollectionRecord(id: "f", name: name, repository: nil, lotFileNorm: nil, volumeIds: ["v1", "v2"]),
                partners: partners, isMatched: isMatched, locale: Self.us)
        }
        let how = "set **Link strength** to **Shared volumes**."
        #expect(text("INR–NIE Files", partners: 260, isMatched: false) == "The app matched no document to INR–NIE Files, so it has no "
            + "shared documents to count. To see the 260 collections cited in two or more of the same volumes, " + how)
        #expect(text("INR–NIE Files", partners: 1, isMatched: false) == "The app matched no document to INR–NIE Files, so it has no "
            + "shared documents to count. To see the 1 collection cited in two or more of the same volumes, " + how)
        #expect(text("OSS-INR Intelligence Reports", partners: 52, isMatched: true) == "The app counts no shared documents between "
            + "OSS-INR Intelligence Reports and the 52 collections cited in two or more of the same volumes. To see them, " + how)
        #expect(text("OSS-INR Intelligence Reports", partners: 1, isMatched: true) == "The app counts no shared documents between "
            + "OSS-INR Intelligence Reports and the 1 collection cited in two or more of the same volumes. To see it, " + how)
        for isMatched in [true, false] {
            #expect(text("Lot 66 D 199", partners: 0, isMatched: isMatched)
                    == "No other collection is cited in two or more of the same volumes as Lot 66 D 199.")
        }
        // The names in bold are the menu's.
        #expect(how.contains("**\(ArchivalEdgeMeasure.sharedVolumes.title)**"))
    }

    /// The table said that it lists "18 of the 38 units above the current threshold" (row L176, the owner's answer 834).
    @Test("A saved network says which partners it lists, and how strong a link they needed")
    func savedNetworkScope() {
        func scope(_ graph: ArchivalNetworkGraph) -> String {
            ArchivalAnalyticsExport.network(graph, locale: Self.us).extraCaveats.last ?? ""
        }
        #expect(scope(.byCounts(drawn: 18, strong: 38, partners: 511)) == "Scope: this table lists the 18 partners that the graph "
            + "drew, six at most for each custodian. Of the 511 collections that share two or more volumes with Whitman File, 38 had "
            + "a link at least 25% as strong as the strongest.")
        #expect(scope(.byCounts(drawn: 2, partners: 511)) == "Scope: this table lists the 2 partners that the graph drew, which "
            + "are all that had a link at least 25% as strong as the strongest. In all, 511 collections share two or more volumes "
            + "with Whitman File.")
        #expect(scope(.byCounts(drawn: 1, partners: 1)) == "Scope: this table lists the 1 partner that the graph drew, which is "
            + "all that had a link at least 25% as strong as the strongest. In all, 1 collection shares two or more volumes with "
            + "Whitman File.")
        // A class is a partner, and none of the 511 collections, so 41 of them is not said.
        #expect(scope(.byCounts(drawn: 22, classes: 5, strong: 41, partners: 511)) == "Scope: this table lists the 22 partners "
            + "that the graph drew, six at most for each custodian and six at most of the Central Files’ classes. In all, 41 partners "
            + "had a link at least 25% as strong as the strongest, and 511 collections share two or more volumes with Whitman File.")
        let statement = ArchivalAnalyticsExport.network(.byCounts(drawn: 2, partners: 511), locale: Self.us)
        #expect(statement.figureTitle == "Collections cited in the same volumes as Whitman File" && statement.axisLabel == "Collection")
    }

    // MARK: Browse ▸ Archives

    @Test("A drill list's accessory says one doc, groups many, and gives a share only where it has a denominator")
    func volumeAccessory() {
        #expect(ArchivesAxis.volumeAccessory(documents: 1, sourcedDocuments: 40, locale: Self.us) == "1 doc · 3%")
        #expect(ArchivesAxis.volumeAccessory(documents: 12, sourcedDocuments: 30, locale: Self.us) == "12 docs · 40%")
        #expect(ArchivesAxis.volumeAccessory(documents: 1_204, sourcedDocuments: 1_204, locale: Self.us)
                == "1,204 docs · 100%")
        // Under 1% it says so: rounded, it read "1 doc · 0%" for a volume that cites the class (row L175). 1% itself is a number,
        // and a share that would round up to it isn't.
        #expect(ArchivesAxis.volumeAccessory(documents: 1, sourcedDocuments: 894, locale: Self.us) == "1 doc · under 1%")
        #expect(ArchivesAxis.volumeAccessory(documents: 9, sourcedDocuments: 1_000, locale: Self.us) == "9 docs · under 1%")
        #expect(ArchivesAxis.volumeAccessory(documents: 10, sourcedDocuments: 1_000, locale: Self.us) == "10 docs · 1%")
        // No count of the volume's sourced documents, or none: the count alone.
        #expect(ArchivesAxis.volumeAccessory(documents: 1, sourcedDocuments: nil, locale: Self.us) == "1 doc")
        #expect(ArchivesAxis.volumeAccessory(documents: 7, sourcedDocuments: 0, locale: Self.us) == "7 docs")
    }

    /// Three volumes: one holds a single document from the lot-file category and from class
    /// `POL 7`, one holds twelve of each, and one, with no sourced-document count, holds one.
    private func usage() throws -> CollectionUsageIndex {
        let json = """
        {
          "schemaVersion": 1, "generated": "x",
          "volumes": ["frus-a", "frus-b", "frus-c"],
          "volumeNoteCounts": [40, 30, 0],
          "collectionIds": [], "classKeys": ["POL 7"],
          "categories": ["lotFile"],
          "collections": [],
          "classes": [{"k": 0, "v": [0, 1, 2], "n": [1, 12, 1]}],
          "volumeCategories": [{"k": 0, "v": [0, 1, 2], "n": [1, 12, 1]}],
          "coverage": {"volumesScanned": 3, "volumesWithNotes": 2, "noteCount": 70,
                       "notesInACollection": 14, "notesWithAClassKey": 14,
                       "authorityCollectionCount": 1, "authorityCollectionsReached": 1}
        }
        """
        return try JSONDecoder().decode(CollectionUsageIndex.self, from: Data(json.utf8))
    }

    @Test("Both drill lists label a volume that holds one such document “1 doc”")
    func bothDrillsSayOne() throws {
        let usage = try usage()
        // Every number as the user's own locale writes it, which is how both drills write them.
        let one = 1.formatted(), twelve = 12.formatted()
        let expected = ["frus-a": "\(one) doc · \(3.formatted())%",
                        "frus-b": "\(twelve) docs · \(40.formatted())%",
                        "frus-c": "\(one) doc"]

        // The provenance-type drill.
        #expect(ArchivesAxis.spec(forCategory: "lotFile", usage: usage).accessories == expected)

        // The class drill.
        let row = ArchivesClassAxis.ClassRow(eraId: "subject:1964-1973", key: "POL 7", gloss: nil, glossAlternates: [], documents: 14,
                                             volumeIds: ["frus-b", "frus-a", "frus-c"])
        let era = ArchivesClassAxis.FilingEra(id: "subjectNumeric:1964-1973", scheduleId: "1964",
                                              system: .subjectNumeric, span: 1964...1973)
        #expect(ArchivesClassAxis.spec(for: row, era: era, usage: usage).accessories == expected)
    }
}

// MARK: - YearCopyTests

/// Tests that a year is never grouped where a count now is (#1382).
///
/// The Person Analytics caption read "Top people by mentions in dated documents, 1,940–1,992."
/// `String(localized:)` formats an interpolated `Int` for the locale, which groups it; the caption
/// now wraps each bound in `String(_:)`. The scan in `CodingStandardsAuditTests` refuses the bare
/// form by its spelling; this drives the caption itself, which a year held under another name
/// would reach without the scan seeing it.
///
/// Version history:
///   1.0 — 2026-09-25: #1382
///   1.1 — 2026-09-25: #1380 — the caption says "Select a person", which reads on the Mac too
///   1.2 — 2026-09-30: lane WB — the caption says "tagged mentions", the owner's wording
///   1.3 — 2026-12-23: row L176 (answer 838) — the caption counts documents, and a chart of people by decade says that it
///          counts whole decades
struct YearCopyTests {

    /// The caption's two bounds, ungrouped, with the platform's grouping proven live beside them.
    @Test("The Most-Mentioned caption prints its years ungrouped")
    func rankingSubtitleHasNoGroupingSeparator() {
        let caption = PersonAnalyticsCopy.rankingSubtitle(1940...1992)
        #expect(caption == "The people tagged in the most dated documents, 1940–1992. Select a person to compare them below.",
                "\(caption)")
        // The sentence has a comma of its own, so the check is for a separator inside a year.
        #expect(!caption.contains("1,9"), "\(caption)")

        // The guard `lifespanHasNoGroupingSeparator` carries: a bare Int interpolated into
        // `String(localized:)` really does group on this platform, so the case above cannot pass
        // because the platform stopped grouping.
        #expect(String(localized: "test.year.grouped", defaultValue: "\(1940)") != "1940",
                "if this ever equals 1940 the platform stopped grouping and the fix is moot")
    }

    @Test("The line under a chart of people by decade names the years chosen, ungrouped")
    func wholeDecadesNote() {
        #expect(PersonAnalyticsCopy.wholeDecadesNote(outside: 1953...1961)
            == "By decade, this chart counts whole decades, so it includes years outside 1953–1961.")
    }
}

// MARK: - ResearchPlaceholderTests

/// Research's empty detail pane names the sidebar row it points at (#1374).
///
/// With nothing selected it said "Choose a tag or All Annotated Documents from the sidebar." — a
/// row renamed "All Research Documents" the day the placeholder was written. Both placeholders
/// (the iPad two-pane and the macOS split) are read from source through the audit's lexer, since a
/// view's `ContentUnavailableView` has no emitter to call, and each must name the row's own label.
///
/// Version history:
///   1.0 — 2026-09-25: #1374
struct ResearchPlaceholderTests {

    /// Every placeholder's `defaultValue:` contains the sidebar row's one label.
    @Test("Research's empty detail pane names the sidebar's All Research Documents row")
    func placeholderNamesTheSidebarRow() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Research/ResearchView.swift")
        let lexed = CodingStandardsAuditTests.LexedSource(try String(contentsOf: url, encoding: .utf8))
        func defaults(keyedWith prefix: String) -> [String] {
            lexed.literals.filter { $0.isDefaultValue && lexed.key(of: $0).hasPrefix(prefix) }
                .map(\.sourceText)
        }
        let rowLabels = Set(defaults(keyedWith: "research.sidebar.allNotes"))
        let placeholders = defaults(keyedWith: "research.empty.noSelection.detail")

        #expect(rowLabels == ["All Research Documents"], "the row's label is \(rowLabels)")
        #expect(placeholders.count == 2, "expected the two-pane and the Mac split: \(placeholders)")
        let label = try #require(rowLabels.first)
        for placeholder in placeholders {
            #expect(placeholder.contains(label), "the placeholder names another row: \(placeholder)")
        }
    }
}
