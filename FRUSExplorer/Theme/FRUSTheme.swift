// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - AttributedString + Markdown body text

extension AttributedString {
    /// Builds an attributed string from `raw`, interpreting inline Markdown
    /// formatting — `**bold**`, `*italic*`, and `[text](url)` links — while
    /// gracefully falling back to verbatim plain text if parsing fails.
    ///
    /// FRUS Explorer's About, Onboarding, and Education content occasionally
    /// embeds inline hyperlinks and emphasis directly in localized prose, e.g.
    /// `[1991 federal statute](https://...)` or `**Foreign Relations of the
    /// United States**`. Centralizing the parsing here ensures all three
    /// contexts (About, Onboarding intro, Education pages) render such spans
    /// identically, with tappable links and styled emphasis, without requiring
    /// each call site to hand-build ranges.
    ///
    /// Version history:
    ///   1.0 — Session 2026-06-06: introduced for revised static content
    init(markdownBody raw: String) {
        if let parsed = try? AttributedString(
            markdown: raw,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            self = parsed
        } else {
            self = AttributedString(raw)
        }
    }
}

// MARK: - ChartSeriesPalette

/// Shared color palette and configuration for the color-coded series (volumes) in the
/// Chronology distribution chart and the Corpus Analytics source-colored charts.
///
/// Both surfaces previously held their own 7-color palette while capping the colored
/// series at 8 — so the 8th series wrapped back to the first color. This unifies the
/// palette (12 perceptually-distinct system colors) and exposes a user-configurable
/// series count, defaulting to 8, persisted globally and overridable per view.
///
/// Version history:
///   1.0 — Session 168: unified palette + configurable series count
enum ChartSeriesPalette {

    /// Twelve distinct system colors. System colors so light/dark mode and accessibility
    /// contrast are handled by the OS. The folded "Other" series always uses gray
    /// (assigned by the call sites, not from this list).
    static let colors: [Color] = [
        .blue, .orange, .green, .purple, .pink, .teal,
        .indigo, .red, .mint, .cyan, .brown, .yellow,
    ]

    /// Allowed range for the user-configurable colored-series count.
    static let range: ClosedRange<Int> = 6...12

    /// Default colored-series count (the historical cap).
    static let defaultCount = 8

    /// `AppStorage`/`UserDefaults` key for the global default colored-series count.
    static let storageKey = "frus.display.chartSeriesCount"

    /// Color for the series at rank `index` (wraps if `index` exceeds the palette,
    /// though the configurable max keeps it within range in practice).
    static func color(at index: Int) -> Color {
        colors[index % colors.count]
    }
}

// MARK: - FeatureInfoButton

/// One titled explanation row shown inside a `FeatureInfoButton` popover.
struct FeatureInfoItem: Identifiable {
    let title: String
    let detail: String
    var id: String { title }
}

/// A toolbar "info" button that presents a popover explaining a feature's semantics —
/// the shared info affordance used across the analytics views (Corpus, Person,
/// Cross-Reference), Source Explorer, the Word Cloud, and Chronology. Place inside a
/// `ToolbarItem`.
///
/// Version history:
///   1.0 — Session 169: shared feature info popover
///   1.1 — Analytics Wave C (Win 7): added `corpusAnalytics` (replacing Corpus's
///         hand-rolled popover, copy preserved verbatim), `personAnalytics`, and
///         `crossReferenceAnalytics` factories so all three analytics views share one
///         info affordance.
///   1.2 — Owner content revision (build 35): `personAnalytics` notes that the ranking
///         covers editor-tagged people and that pre-WWII volumes carry no person
///         tagging; `crossReferenceAnalytics` notes that scoping to a subseries or an
///         administration carries a more consistent signal than a corpus-wide scope.
///   1.3 — Generic `Footer` slot (owner decision, #279 follow-up): a caller may append a
///         view below the explanation rows — the Research rail puts the classification
///         override control there. Every existing caller keeps its shape through the
///         `Footer == EmptyView` convenience init, where the static factories now live
///         (a static member of the generic type could not name a concrete Self).
///   1.4 — #1297: `corpusAnalytics`'s Multiple words row says an exclusion applies to the words
///         it is typed with, wherever it sits (`analytics.info.multiword.body.v2`)
///   1.5 — #1297 round 1: the same row, unshipped and reworded in place, says an OR alternative made only
///         of exclusions is left out here as in Search and only Search's Query Inspector marks it, and that
///         an `=` is ignored where a match need not contain the word and cannot be charted where it applies
///   1.6 — #1297 round 2: the same row, still unshipped and reworded in place, says an `=` is also always ignored on a
///         prefix and on a word the index splits into several terms, which is charted — `=U.S.S.R.` is not refused
///   1.7 — #1297 round 3: the same row, still unshipped and reworded in place, names both OR cases, since parser 6.5
///         (D4) applies an `=` every alternative marks — `=cold war OR =cold peace` is refused — and ignores one only one
///         alternative marks
///   1.8 — #1299: three `corpusAnalytics` rows re-keyed. Multiple words (`analytics.info.multiword.body.v3`) says a leading -
///         does not exclude a NEAR(…), which only NOT does — `cold -NEAR(war korea, 5)` does not render NOT NEAR, measured
///         through the parser. Phrases (`analytics.info.phrase.body.v2`) says straight and curly quotation marks both make
///         a phrase and a phrase cannot contain marks of its own — `“missile crisis”` and `"missile crisis"` render the same
///         phrase, and `"the “missile crisis” began"` renders four operands. How dates are determined
///         (`analytics.info.dating.body.v2`) drops "its TEI <date> attribute": the index prefers the editors'
///         `frus:doc-dateTime-min`, falls back to the dateline's structured date, and stores the start of a range.
///   1.9 — #1306: the two rows #1299 re-keyed without measuring are re-keyed again, to
///         `analytics.info.phrase.body.v3` and `analytics.info.dating.body.v3`, because the measurement
///         refuted both. Phrases no longer claims the counts match Search: Analytics runs a bare
///         `frus_documents MATCH` while Search also unions `user_content` (summaries and notes, both on by
///         default) and ANDs every active filter. How dates are determined no longer says a document with no
///         month or no day is left out: measured over the 553 manifest volumes at corpus `550a8c5c5`, all
///         314,571 document divs carry a full `frus:doc-dateTime-min`, every stored `date_iso` is exactly ten
///         characters, and the charts’ `count >= 7` / `count == 10` guards therefore never fire. What they do
///         drop — a document with no stored date at all, some 2,152 front-matter sections that By Year and By
///         Decade keep through the volume-start-year fallback — the row had never mentioned. The row now also
///         states the range rule’s scale (11,030 documents, 3.5%, plotted at a range’s first day).
///   1.10 — #1306 follow-up: `analytics.info.phrase.body.v3`, still unshipped, reworded in place. The
///         "View N documents" link now opens Search with notes and summaries OFF, so the row says the
///         counts agree on that journey and names the filters that can still part them. The tooltip
///         beside the link is re-keyed to `analytics.handoff.help.v2` for the same reason — it had
///         shipped, so it could not be reworded in place.
///   1.11 — #1351: on iOS the content scrolls when the popover or sheet is shorter than it. The
///         Research rail's seventh row clipped the heading off an iPhone's medium detent otherwise.
///   1.12 — #1380: `personAnalytics`' Comparing people row says "Select a ranking bar", which reads
///         on the Mac, where the popover also shows
///   1.13 — 2026-11-20, for 1.0 (1861): the Mac scrolls too, through `InfoPopoverScrolling`; a long
///         popover ran off its screen there with nothing to scroll (the owner's finding).
///   1.14 — 2026-11-26 (L26, decision 191): Flows' scope row names a Subject-Numeric file beside a decimal
///         number, since from index version 76 its central-file counts hold both.
///   1.15 — 2026-12-21 (row L169, the owner's answer 728): a mark that follows a quotation goes inside its closing
///         quotation mark
///   1.16 — 2026-12-29 (row L188, the owner's answer 947): Flows draws the central files, so its rows say where the years
///         before 1945 are, what the unprinted layer alone leaves out, and how a file gets its name
///   1.17 — 2026-12-30 (row L194, the owner's answer 1023): Corpus Analytics' has a row on charting the reader's own research
///   1.18 — 2027-01-01 (row L201, #2428): one that stands close to others can keep the 44 points around it to itself, on
///         iPhone and iPad (`hasItsOwnRoom`)
struct FeatureInfoButton<Footer: View>: View {
    /// Popover heading and the button's accessibility label.
    let heading: String
    /// Optional richer pointer tooltip (macOS `.help`). Defaults to `heading` when nil, so most
    /// callers need not set it; a caller with a more descriptive one-liner (e.g. Corpus Analytics'
    /// "What do the numbers mean? …") passes it to preserve that hover text.
    var helpText: String?
    /// Whether every touch in the 44 points around the glyph is this button's, on iPhone and iPad, for one that stands close to
    /// others. It's then drawn in the color it's given, and not in the app's tint.
    var hasItsOwnRoom: Bool
    /// The titled explanation rows.
    let items: [FeatureInfoItem]
    /// Content appended below the rows — `EmptyView` for the plain info popover.
    let footer: Footer

    @State private var isPresented = false

    init(heading: String, helpText: String? = nil, hasItsOwnRoom: Bool = false, items: [FeatureInfoItem],
         @ViewBuilder footer: () -> Footer) {
        self.heading = heading
        self.helpText = helpText
        self.hasItsOwnRoom = hasItsOwnRoom
        self.items = items
        self.footer = footer()
    }

    /// The popover's content scrolls when, and only when, the space it is given is shorter than the
    /// stack, on iOS and on the Mac (`InfoPopoverScrolling`, at the end of this file).
    ///
    /// An unscrollable stack taller than its container is clipped with no way to reach what was
    /// cut, and the heading goes first. #1351's seventh row is what made that visible: on an
    /// iPhone 17 at the default text size, where the popover adapts to a sheet, the Research rail's
    /// popover opened at its medium detent with "Document tools" cut off, where six rows had fit
    /// with nothing to spare (both builds, same device). A size-class gate would not do: a
    /// regular-width popover is capped too — Corpus Analytics' outgrows an iPad mini at the XXXL
    /// text size — so the test is the one `ViewThatFits` makes. The plain stack comes FIRST: asked
    /// for its ideal size, a popover gets the stack and hugs it, and only a capped height falls
    /// through to the scroll view.
    ///
    /// The Mac caps nothing: its popover grows to the stack's ideal height, and Archival Analytics'
    /// ran off the bottom of the screen with nothing to scroll (the owner's finding of 2026-11-20,
    /// before 1.0 (1861) was archived). There `InfoPopoverScrolling` lays the content out at its
    /// ideal height up to `macMaximumHeight` and offers it no more, so the same fallback takes over,
    /// and a short popover still hugs its rows.
    var body: some View {
        button
            .help(helpText ?? heading)
            .popover(isPresented: $isPresented, arrowEdge: .top) {
                InfoPopoverScrolling { explanation }
            }
    }

    /// The button, before its popover.
    ///
    /// A button with the plain style takes touches in its label's content shape, and one with the default style takes no notice of
    /// it: iOS gives a touch near it to whichever control it likes. At the head of the Research rail, 18 points under the glyph,
    /// that was the tile below (L201, measured in iOS 27.0).
    @ViewBuilder
    private var button: some View {
        #if os(iOS)
        if hasItsOwnRoom {
            Button { isPresented.toggle() } label: { glyph.minimumHitTarget() }
                .buttonStyle(.plain)
        } else {
            Button { isPresented.toggle() } label: { glyph }
        }
        #else
        Button { isPresented.toggle() } label: { glyph }
        #endif
    }

    private var glyph: some View {
        Image(systemName: "info.circle")
            .accessibilityLabel(heading)
    }

    /// The heading, the rows and the footer — the popover's whole content.
    private var explanation: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(heading).font(.headline)
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    // Read as Markdown since row L176, for the names of a page's controls.
                    Text(AttributedString(markdownBody: item.detail))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            footer
        }
        .padding(16)
        .frame(width: 360)
    }

}

extension FeatureInfoButton where Footer == EmptyView {

    /// The footer-less shape every pre-1.3 caller uses.
    init(heading: String, helpText: String? = nil, items: [FeatureInfoItem]) {
        self.init(heading: heading, helpText: helpText, items: items) { EmptyView() }
    }

    /// The shared Source Explorer info button, identical on iOS and macOS so the
    /// dual-platform views stay in lockstep without duplicating the copy.
    static var sourceExplorer: FeatureInfoButton {
        FeatureInfoButton(
            heading: String(localized: "source.explorer.info.heading", defaultValue: "About Source Explorer"),
            items: [
                FeatureInfoItem(
                    title: String(localized: "source.explorer.info.shows.title", defaultValue: "What you’re seeing"),
                    detail: String(localized: "source.explorer.info.shows.detail",
                                   defaultValue: "A structured breakdown of a document’s source note — the State Department editors’ record of where the document came from (archive, file, lot, telegram or despatch number) and how it was handled.")),
                FeatureInfoItem(
                    title: String(localized: "source.explorer.info.why.title", defaultValue: "Why it matters"),
                    detail: String(localized: "source.explorer.info.why.detail",
                                   defaultValue: "Source notes are your trail back to the original record. The parsed fields let you cite the document precisely and understand its provenance at a glance.")),
                FeatureInfoItem(
                    title: String(localized: "source.explorer.info.catalog.title", defaultValue: "Links to the National Archives"),
                    detail: String(localized: "source.explorer.info.catalog.detail",
                                   defaultValue: "Whenever a source note or footnote resolves to a NARA series or file unit, the explorer links straight to the NARA Catalog so you can locate the original record.")),
            ]
        )
    }

    /// The Corpus Analytics info button — the shared replacement for that view's former
    /// hand-rolled popover. The heading and the explanation rows reuse the original
    /// `analytics.info.*` keys and copy verbatim, except three. Multiple words was re-keyed to
    /// `analytics.info.multiword.body.v2` when #1297 made an exclusion apply to the words it
    /// is typed with wherever it sits, and to `.v3` when #1299 added that a leading - does not exclude a
    /// NEAR(…). That text also discloses what this surface cannot show: Search
    /// reports a left-out exclusion-only alternative in its Query Inspector, and Corpus Analytics charts
    /// the narrower query with no such row (#1297 round 1, D3). Phrases and How dates are determined were
    /// re-keyed again for #1329’s sibling #1306, to `.v3`, because the two claims #1299 had carried over
    /// unmeasured were measured and were false: the counts do NOT match what Search returns (Search also
    /// reads the reader’s notes and summaries by default, and applies filters), and nothing is left out
    /// for want of a month or a day (every stored date is a full ten characters, so both charts’ length
    /// guards are tautologies). The metric row’s "counted once" is the one claim #1299 named that #1306
    /// did not cover; #1305 settled it from the other side by making Occurrences count mentions.
    /// The Phrases row was then reworded IN PLACE on `.v3`, still unshipped, once #1306’s follow-up
    /// made the "View N documents" link open Search with notes and summaries off — the row had
    /// described a journey the app no longer sends the reader on. Its two sentences on that link are a row
    /// of their own since row L176 (the owner's answer 836), with the dates, which only the Mac's help gave;
    /// and a last row says why a control is dimmed.
    static var corpusAnalytics: FeatureInfoButton {
        FeatureInfoButton(
            heading: String(localized: "analytics.info.heading", defaultValue: "About these results"),
            helpText: String(localized: "analytics.info.help",
                             defaultValue: "What do the numbers mean? Multi-word handling, phrases, stemming, and how dates are determined."),
            items: [
                FeatureInfoItem(
                    title: String(localized: "analytics.info.metric.title", defaultValue: "What the numbers mean"),
                    detail: String(localized: "analytics.info.metric.body.v2",
                                   defaultValue: "The Measure picker decides what a bar counts. Under Documents — the default — each bar is the number of indexed FRUS documents containing your term in that period, so a document that mentions your term ten times only counts once. Under Occurrences, each bar is every mention in those same documents, so that same document contributes ten instances of the term. Occurrences is offered for a single word only, and is always a raw count rather than a relative measure.")),
                FeatureInfoItem(
                    title: String(localized: "analytics.info.multiword.title", defaultValue: "Multiple words"),
                    detail: String(localized: "analytics.info.multiword.body.v3",
                                   defaultValue: "Words separated by spaces are combined with AND. So national security matches documents containing both words. OR finds either term. NOT, or a leading -, excludes a term from the words it is typed with, wherever it sits, except a NEAR(…): only NOT excludes that, and a - before it does not. An OR alternative made only of exclusions has nothing to find, so it is left out, and cold OR -korea is charted as cold; only Search’s Query Inspector marks what was left out. An = applies only where every match must contain the word you marked, as when every OR alternative marks it. Where a match need not contain it, as when only one OR alternative marks it, and always on a prefix or on a word the index splits into several terms, such as U.S.S.R., the = is ignored and the query is charted without it. Where an = applies, the query cannot be charted, because these counts are by stem. If you’re confused, try entering the same query in Search. Since a Corpus Analytics query is read exactly as the Search box reads it, you can use the Query Inspector to understand what was actually applied against your index.")),
                FeatureInfoItem(
                    title: String(localized: "analytics.info.phrase.title", defaultValue: "Phrases"),
                    detail: String(localized: "analytics.info.phrase.body.v3",
                                   defaultValue: "Wrap words in quotation marks, straight or curly, for an ordered phrase. “missile crisis” matches only documents where those two words appear together, in that order. A phrase cannot contain quotation marks of its own. Analytics and Search read a query the same way, so a query means the same thing in both.")),
                FeatureInfoItem(
                    title: String(localized: "analytics.info.stemming.title", defaultValue: "Stemming"),
                    detail: String(localized: "analytics.info.stemming.body",
                                   defaultValue: "English stemming is applied: searching for “negotiate” also matches “negotiating,” “negotiated,” and “negotiations.”")),
                FeatureInfoItem(
                    title: String(localized: "analytics.info.dating.title", defaultValue: "How dates are determined"),
                    detail: String(localized: "analytics.info.dating.body.v3",
                                   defaultValue: "Each document sits at its editor-annotated date. Where the editors date it to a range, it sits at the range’s first day. That’s about 5% of the series’ documents and pages, and some of those ranges run for years. A page with no date, most often a chapter’s opening page or front matter, sits at the first year its volume covers on By Year and By Decade and is left out of By Month and By Day.")),
                FeatureInfoItem(
                    title: String(localized: "analytics.info.ownResearch.title", defaultValue: "Charting your own research"),
                    detail: String(localized: "analytics.info.ownResearch.body",
                                   defaultValue: "Under the scope’s button you can choose one of your tags, collections, working corpora, or saved searches. The chart then counts that set’s documents alone, and % of documents is a share of those. It can count a document only if you’ve indexed its volume, so a line under the button says when some are missing. The chart keeps up with a tag or a collection as you change it. When you open the chart from a search, it counts the documents that the search looked in.")),
                FeatureInfoItem(
                    title: String(localized: "analytics.info.searchCount.title",
                                  defaultValue: "Why Search’s count can differ"),
                    detail: String(localized: "analytics.info.searchCount.body",
                                   defaultValue: "When you’ve narrowed the years, Search counts every document whose dates overlap them. So it includes a document that starts earlier, and it leaves out a page with no date. Search can also read your notes and summaries and use your filters. The chart counts document text only, so View documents opens Search with notes and summaries off.")),
                FeatureInfoItem(
                    title: String(localized: "analytics.info.dimmed.title", defaultValue: "Controls that are dimmed"),
                    detail: String(localized: "analytics.info.dimmed.body",
                                   defaultValue: "Measure works for one word at a time. Values works only in a chart that counts documents. While you compare terms, you can’t use the table, the curve, the chart’s colors, By Subseries, or By Volume. By Subseries and By Volume count every year, so the years are dimmed there.")),
            ]
        )
    }

    /// The Person Analytics info button — explains what the Trends and Network modes show
    /// and how mentions are counted and merged. (Copy drafted in Wave C; pending owner review.)
    static var personAnalytics: FeatureInfoButton {
        FeatureInfoButton(
            heading: String(localized: "personAnalytics.info.heading", defaultValue: "About Person Analytics"),
            items: [
                FeatureInfoItem(
                    title: String(localized: "personAnalytics.info.shows.title", defaultValue: "What you’re seeing"),
                    detail: String(localized: "personAnalytics.info.shows.detail",
                                   defaultValue: "Trends ranks the people most mentioned in an era, as tagged by FRUS editors. It also charts how often one person is tagged across FRUS documents over time. Network maps who is tagged alongside whom in the same documents. The editors tagged people in nearly every volume for 1952 and later, but in only about one in seven of the earlier volumes. So people from before 1952 are missing here, or undercounted.")),
                FeatureInfoItem(
                    title: String(localized: "personAnalytics.info.counting.title", defaultValue: "How people are counted"),
                    detail: String(localized: "personAnalytics.info.counting.detail",
                                   defaultValue: "Each count is the number of your indexed documents in which a person is tagged. A document counts once, however often it names them. The app’s list of people brings together the spellings, titles, and forms of one person’s name, so they count as one person.")),
                FeatureInfoItem(
                    title: String(localized: "personAnalytics.info.compare.title", defaultValue: "Comparing people"),
                    detail: String(localized: "personAnalytics.info.compare.detail",
                                   defaultValue: "Select a ranking bar, or use “Add a person to compare,” to plot several people’s mention trajectories on one chart — each colored line is one person. Remove a person with the ✕ on its chip.")),
            ]
        )
    }

    /// The Archival Analytics info button — explains what the modes count, why the three
    /// weights disagree, and why one record is hidden by default.
    ///
    /// Documents and Volumes measure where documents were drawn FROM; Unprinted pointers measures
    /// where readers were SENT, and is never added to the other two.
    static var archivalAnalytics: FeatureInfoButton {
        FeatureInfoButton(
            heading: String(localized: "archival.info.heading", defaultValue: "About These Figures"),
            items: [
                FeatureInfoItem(
                    title: String(localized: "archival.info.shows.title", defaultValue: "What you’re seeing"),
                    detail: String(localized: "archival.info.shows.detail.v2",
                                   defaultValue: "Where FRUS editors found the documents they published. Collections ranks the archival collections and central-file numbers each era’s volumes drew on. Network puts one collection at the center and groups everything cited alongside it by custodian. Flows maps where an editor’s cross-reference led when it pointed from one document to another. Your Library counts the same things in the volumes you have indexed.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.method.title",
                                  defaultValue: "Where the figures come from"),
                    detail: String(localized: "archival.info.method.detail",
                                   defaultValue: "Archival locations are parsed from the source note on each published document, not read from an archive’s catalog. So they say where the editors drew documents from — an editorial and archival signal, not a census of what the archives hold. Coverage is uneven by era, and switching what the chart shows is the way through it. Through 1947, nine in ten source notes name a central-file number, and few name a collection. After 1976 almost none names such a number, and about half name a presidential library. Collections are grouped across volumes by name, so when two spellings of one name fail to merge, the same body of records can appear twice under similar names.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.weights.title.v2", defaultValue: "The three counts measure different things"),
                    detail: String(localized: "archival.info.weights.detail.v2",
                                   defaultValue: "Documents counts how many published documents came out of a collection. Volumes counts how many volumes drew on it at all. Unprinted pointers counts something else entirely: the times editorial footnotes point at material there that FRUS did not print. The first two measure where FRUS historians found the documents they printed; the third measures where they sent readers to learn more. They are never added together because they measure different things. Switching the count changes the order and, especially for unprinted pointers, changes which collections appear at all — a thousand collections that supplied documents have no editorial footnotes pointing to unpublished documents, and about a hundred and ninety collections appear only under such footnotes, having supplied no printed document. A collection named only in a volume’s front matter has volumes but no documents.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.umbrella.title", defaultValue: "Why Central Files is hidden"),
                    detail: String(localized: "archival.info.umbrella.detail.v4",
                                   defaultValue: "The State Department’s Central Files, cited without their years, are named in 157 volumes and supply more than eighteen thousand documents. That’s over twice as many as the next-largest collection, and their bar would flatten the others. So the chart leaves them out and says how many documents or volumes name them. To include them, set **Central Files** to **Shown**. Central Files cited with their years are always ranked. Those of 1964–66, 1967–69, and 1970–73 are the Subject-Numeric File’s blocks of years, as the editors of later volumes cited them at the National Archives. Your Library counts the same citations under the Subject-Numeric File instead of listing them as collections.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.flows.title", defaultValue: "A flow is an editor’s footnote, not an archive’s"),
                    // R-3: the "N of M volumes" sentence is gone from here. It duplicated, with
                    // hardcoded numbers, the LIVE line the Flows chart prints from
                    // `ArchivalFlowsData.volumesBetweenCollections` / `volumesScanned` — which is exactly
                    // the split #838 made: a `FeatureInfoItem` is a static string and cannot hold
                    // a live value, so the why stays here and the how-many stays on the chart.
                    detail: String(localized: "archival.info.flows.detail.v4",
                                   defaultValue: "About 95% of the references behind Flows are footnotes. A linking ribbon means the editors annotated material from one collection or file with a reference directed toward material from another. It does not mean the two archives cite each other. Coverage is uneven: most volumes that cover the years before 1945 have no reference from one collection to another, because their source notes name no collection. They give the number of a central file instead, so to see where their editors pointed, set **References** to **Between central files**. The chart states how many volumes have a reference of each kind.")),
                // #838(1): the STATIC half of the Flows caveats, moved off the page. The
                // sentences that carry live values — the citation counts, the era span, the Ibid.
                // and footnote shares, the coverage counts — stay on the chart as conditional
                // disclosures, because a `FeatureInfoItem` is a static string and cannot hold
                // them. That split is the Collections precedent from this same issue, not a new
                // rule: the intro and footer moved, the computed lines stayed.
                FeatureInfoItem(
                    title: String(localized: "archival.info.flows.files.title",
                                  defaultValue: "A central file’s name comes from its number"),
                    detail: String(localized: "archival.info.flows.files.detail",
                                   defaultValue: "A number such as 893.51 gives a country and a subject: China, and its financial conditions. Many give a second country as well: 724.3415 is Bolivia, Paraguay, and their boundary. The number 00 is The World, for a file that isn’t about one particular country. The app reads these meanings from the State Department’s filing manuals, for the years of the volumes that cite the file. The Department gave many numbers new meanings in 1950. A number with two meanings counts as two files here, each with its own years and name. The app names the files of the two World Wars for the war. It also names those on countries’ political relations, trade, claims, and internal affairs, on extradition, and on the protection of citizens abroad. From 1950 on, it names those of conferences, organizations, embassies, official visits, and the Department itself, too. Most files that show a number and no name are from before 1950, on conferences, embassies, and the U.S. government’s own offices. For some, the manuals don’t list the file.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.flows.scope.title.v2",
                                  defaultValue: "What Flows reads of unprinted material, and what it does not"),
                    detail: String(localized: "archival.info.flows.scope.detail.v2",
                                   defaultValue: "**To unprinted material** reads three kinds of citation: central-file indexing classifications (such as 763.72/10417 or, from February 1963, POL 27 VIET S), State Department lot files, and collections in the presidential libraries. The latter two filing methods emerged after 1945. It draws the last two kinds. Citations to central-file numbers count only in the ranking, under **Unprinted pointers**.\n\nMost central-file citations point at the citing document’s immediate archival neighbors that share its own source file rather than somewhere else — about three in five, and closer to three in four before 1946. FRUS Explorer counts these self-references to the same file when ranking archival locations but not when tracing archival flows annotated by FRUS editors.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.flows.ibid.title",
                                  defaultValue: "An “Ibid.” is followed, which is a reading"),
                    detail: String(localized: "archival.info.flows.ibid.detail",
                                   defaultValue: "Some of these citations come from an “Ibid.” — the editor wrote the archive out once and then referred back to it. The app follows that back the way a reader would, but it is a reading, not a quotation. The share it accounts for is stated on the chart.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.flows.twice.title",
                                  defaultValue: "A document can count in two diagrams"),
                    detail: String(localized: "archival.info.flows.twice.detail",
                                   defaultValue: "In the volumes for 1950 and later, many source notes name the State Department’s Central Files and then give the file’s number, as “Central Files, 751J.00/11–261” does. **Between collections** counts a document like that under Central Files. **Between collections and central files** counts it under 751J.00. There, a document counts under its collection only when its note gives no number.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.flows.browse.title",
                                  defaultValue: "You cannot browse these citations"),
                    detail: String(localized: "archival.info.flows.browse.detail",
                                   defaultValue: "The app can only list the references for the volumes you have indexed and it has no way to tell which of those are the footnotes this bundled measure is built on. A generated list would disagree with the pre-bundled diagram above it, and nothing on screen would explain why.")),
                // #838(2): Your Library's rule, moved off the page. The two counts it used to
                // carry stay on the chart — they are measurements of the reader's own library.
                FeatureInfoItem(
                    title: String(localized: "archival.info.library.title",
                                  defaultValue: "A source note is not a document"),
                    detail: String(localized: "archival.info.library.detail.v2",
                                   defaultValue: "Only documents whose editors recorded where the original was found as a source note appear in this mode of browsing Your Library. Its total may be smaller than your indexed document count because volumes with no source notes add nothing. The collections list matches each citation to a named body of records; notes citing the central files — the decimal file, the Subject-Numeric File and the Central Foreign Policy File — cite a filing system rather than a collection and are counted in the composition instead. Your Library counts only what you have indexed, while Collections reflects bundled data and does not change with your downloads.")),
                FeatureInfoItem(
                    title: String(localized: "archival.info.units.title", defaultValue: "Collections and classes are different things"),
                    detail: String(localized: "archival.info.units.detail.v3",
                                   defaultValue: "A named collection is a body of records with a custodian. A central-file class is a subject heading inside one of the State Department’s central filing systems — 763.72 in the decimal file for World War I, POL 27 VIET S in the Subject-Numeric File for the war in South Vietnam. The two are never mixed in one ranking. Classes are ranked at one depth: a decimal file number stands for itself, while subject-numeric designators are grouped to their category and number, or to their category alone when they have no number, and a grouped row opens to the exact designators underneath it. Before 1948 the series cites classes far more than collections. After 1976 it barely cites classes at all.")),
            ]
        )
    }

    /// The Cross-Reference Analytics info button — explains the ranking, the volume citation
    /// heat matrix, and the PageRank influence score. (Copy drafted in Wave C; pending owner review.)
    static var crossReferenceAnalytics: FeatureInfoButton {
        FeatureInfoButton(
            heading: String(localized: "crossRefAnalytics.info.heading", defaultValue: "About Cross-Reference Analytics"),
            items: [
                FeatureInfoItem(
                    title: String(localized: "crossRefAnalytics.info.shows.title", defaultValue: "What you’re seeing"),
                    detail: String(localized: "crossRefAnalytics.info.shows.detail",
                                   defaultValue: "How FRUS documents cite one another. The ranking lists the most-referenced documents. The heat matrix shows citation flow between whole volumes. Landmarks are the documents a reader following citations keeps returning to. Always remember that FRUS cross-referencing practice has changed over the life of the series. A subseries or a single administration therefore gives a more consistent signal than broader scopes that mix different editorial practices.")),
                FeatureInfoItem(
                    title: String(localized: "crossRefAnalytics.info.matrix.title", defaultValue: "Reading the heat matrix"),
                    detail: String(localized: "crossRefAnalytics.info.matrix.detail",
                                   defaultValue: "Rows cite columns. A darker cell means the row’s volume cites the column’s volume more often. Column labels are a short code of the volume’s years and number, such as ’55–57 II. Hover over a label, or use VoiceOver, for the full title on either axis.")),
                FeatureInfoItem(
                    title: String(localized: "crossRefAnalytics.info.influence.title", defaultValue: "About the influence score"),
                    detail: String(localized: "crossRefAnalytics.info.influence.detail",
                                   defaultValue: "Landmark documents are ranked by PageRank, computed on this device over the citations the app resolved. It measures how often a document is cited by other much-cited documents. It is an editorial measurement, not a claim of historical importance.")),
            ]
        )
    }
}

// MARK: - FRUSTheme

/// Cross-platform design token namespace for FRUS Explorer.
///
/// `FRUSTheme` is an uninhabited enum so it cannot be instantiated — all members
/// are static constants. Platform-conditional values (e.g. document padding) use
/// `#if os(macOS)` / `#else` so the correct value is baked in at compile time.
///
/// ## Usage
/// Reference tokens directly: `FRUSTheme.captionSize`, `FRUSTheme.tagCornerRadius`.
/// Shared UI components (`EditorialNoteBadge`, `FRUSTagChip`) are defined below
/// and use these tokens so visual updates propagate everywhere automatically.
///
/// Version history:
///   1.0 — Session 91: initial design token system + shared components
///   1.1 — Dynamic Type pass 2026-07-04: added scalable `captionFont` /
///         `captionSmallFont` text tokens + the size→text-style convention;
///         `EditorialNoteBadge` and `FRUSTagChip` now use scalable caption text.
///   1.2 — Dynamic Type review 2026-07-04: added `cappedGlyphSize(_:base:)` to
///         cap `@ScaledMetric` hero glyphs in code (the prior `.dynamicTypeSize`
///         cap was inert against a `.system(size:)` font).
///   1.3 — #1380: `selectGlyph`, a clicking pointer on the Mac where the chart hints drew a
///         tapping hand
///   1.4 — Session 2026-10-05 (FRUS Explorer Light, S8a): `cssVariables(colorScheme:textSize:)`
///         forwards to FRUSCoreKit's `ReaderPage.cssVariables(appearance:textSize:)`, where its body
///         moved, through `ReaderAppearance(_:)`
///   1.5 — #1918 (L18, A11Y-1): `searchMatchText` and `searchMatchBackground`, a search snippet's matched
///         words drawn as the reader draws a highlight
///   1.6 — L140 (#2260): `warningText` and `warningPlatformColor`, the one color the app draws a warning in: a
///         deep orange in light appearance and the system's orange in dark (the owner's answer 680)
///   1.7 — L164 (#2317): ``CaptionStyle``, below, the gray of every caption on iPhone and iPad, which answers Increase
///         Contrast in a list's rows (the owner's answer 835)
///   1.8 — L164: ``RowStatusStyle``, below, a warning or a gray line that can be read in a chosen row (the owner's answers
///         844 and 846)
enum FRUSTheme {

    // MARK: Typography

    static let captionSize: CGFloat = 11
    static let captionSmallSize: CGFloat = 10
    static let sectionLabelSize: CGFloat = 10
    static let sectionLabelWeight: Font.Weight = .medium
    static let sectionLabelKerning: CGFloat = 0.8

    // MARK: Dynamic Type — scalable text tokens
    //
    // ## Convention (Dynamic Type pass, 2026-07-04)
    //
    // Fixed `.font(.system(size: N))` does NOT respond to the user's Dynamic Type
    // setting, so any *text* using it is frozen at one size — a Severity-1 a11y gap
    // (UI-Audit §3 A1). The idiomatic fix is to map each fixed size to the nearest
    // built-in **text style**, which scales automatically. Use this table when
    // converting a `.system(size: N)` text site:
    //
    // | Fixed pt | Text style   | Typical use                                  |
    // |----------|--------------|----------------------------------------------|
    // | 10       | `.caption2`  | smallest captions, section-label glyphs      |
    // | 11–12    | `.caption`   | caption / metadata / badge text              |
    // | 13       | `.footnote`  | dense secondary text                         |
    // | 15       | `.subheadline` | secondary body                             |
    // | 17       | `.body`      | primary body text                            |
    // | 20       | `.title3`    | small headings                               |
    // | 28+      | `.largeTitle`| hero / empty-state glyphs (see below)        |
    //
    // **macOS chrome uses a DIFFERENT column (Mac W-11).** The table above targets iOS text
    // styles (`.body` = 17). macOS resolves the same styles smaller (`.body` = 13,
    // `.callout` = 12, `.subheadline` = 11, `.footnote`/`.caption`/`.caption2` = 10), so
    // applying the iOS column to a Mac window shrinks its chrome by 1–3 pt across the board.
    // For `#if os(macOS)` surfaces convert by the macOS defaults instead — the point is to
    // PRESERVE today's size at the default setting and gain scaling, not to reflow the window:
    //
    // | Fixed pt | macOS style    | resolves to |
    // | 7–10     | `.caption2`    | 10 (a 7–9 pt site gains a point or three — deliberate;
    // |          |                |     the review called 9 pt micro-labels a defect)
    // | 11       | `.subheadline` | 11          |
    // | 12       | `.callout`     | 12          |
    // | 13       | `.body`        | 13          |
    // | 14–15    | `.title3`      | 15          |
    //
    // For a *non-standard* size that must stay proportional to a specific style
    // (e.g. a hero glyph that should track the largest text but at a bespoke point
    // size), declare `@ScaledMetric(relativeTo: .largeTitle) private var glyph: CGFloat = N`
    // in the view and feed it to `.font(.system(size: glyph))`. Cap runaway growth
    // on decorative hero glyphs by clamping the scaled value with
    // `FRUSTheme.cappedGlyphSize(glyph, base: N)`.
    //
    // NOTE — why clamp in code, not `.dynamicTypeSize(...):` A `.dynamicTypeSize`
    // modifier applied to an `Image(systemName:).font(.system(size: scaled))` is
    // *inert* for the glyph size: `@ScaledMetric` resolves its `CGFloat` from the
    // environment where the property wrapper is installed (the parent's ambient,
    // uncapped `dynamicTypeSize`), and `.system(size:)` is a *fixed*-size font that
    // ignores the downstream environment the modifier changes. The clamp below
    // caps the resolved point value directly, so it actually holds at every size.
    //
    // Do NOT convert: graph-canvas node/edge labels (they scale with graph zoom,
    // not Dynamic Type), the word cloud's bespoke `word.fontSize` system, and
    // monospaced count/tally badges that align in a grid.
    //
    // The two tokens below are the scalable equivalents of `captionSize` /
    // `captionSmallSize` for the caption text that used them. The CGFloat
    // constants above are retained for layout metrics and macOS chrome not yet
    // migrated; new *text* sites should prefer these `Font` tokens or a text style.

    /// Scalable equivalent of `captionSize` (11 pt) — maps to the `.caption`
    /// text style so caption text tracks the user's Dynamic Type setting.
    static let captionFont: Font = .caption

    /// Scalable equivalent of `captionSmallSize` / `sectionLabelSize` (10 pt) —
    /// maps to the `.caption2` text style for the smallest scalable caption text.
    static let captionSmallFont: Font = .caption2

    /// Ceiling multiple applied to a `@ScaledMetric` hero-glyph base size to cap
    /// runaway growth at extreme Dynamic Type sizes. `1.6` keeps decorative glyphs
    /// growing with accessibility sizes (so they still track larger text) while
    /// holding them near the accessibility-large tier instead of the ~1.9× that the
    /// largest accessibility categories would otherwise produce.
    static let heroGlyphMaxScale: CGFloat = 1.6

    /// Ceiling multiple for the glyphs of a fixed-content CONTROL BAR — a row that cannot wrap,
    /// scroll or fold, where unbounded growth pushes controls off both screen edges (#1307).
    ///
    /// **This widens the convention above, which scoped `cappedGlyphSize` to decorative hero
    /// glyphs, and the widening is deliberate rather than incidental.** The repo's documented idiom
    /// for an HStack that overflows at an accessibility size is `ViewThatFits`
    /// (`UIObstructionTests` states it, and app code has ten sites). The Search actions bar takes
    /// the cap instead, on Apple's own bar pattern: the system tab bar and the Keywords/Meaning
    /// segmented control on that same screen do not scale between L and AX5 at all, and a fold
    /// would move controls into a menu whose rows are already 186–246 pt tall at AX5, under a
    /// glyph whose width changes with state — the #1271 reflow trap.
    ///
    /// `1.55` resolves a 20 pt base to **31 pt**, which is `title3` at AX1: the glyphs grow with
    /// the reader's setting up to the first accessibility tier and hold there, while the Large
    /// Content Viewer carries the magnified NAME on a long press. Kept separate from
    /// `heroGlyphMaxScale` so that retuning a decorative glyph cannot silently move a control bar.
    static let barGlyphMaxScale: CGFloat = 1.55

    /// Clamps a `@ScaledMetric`-resolved hero/empty-state glyph point size to a
    /// proportional ceiling, so decorative glyphs scale with Dynamic Type but do
    /// not grow without bound at the largest accessibility categories.
    ///
    /// Use this instead of a `.dynamicTypeSize(...)` modifier on the glyph: that
    /// modifier is inert for a `.system(size:)` font (see the convention note
    /// above). This caps the resolved value directly.
    ///
    /// - Parameters:
    ///   - scaled: The `@ScaledMetric` point size resolved from the environment.
    ///   - base: The unscaled base point size the `@ScaledMetric` was declared with.
    ///   - maxScale: Ceiling as a multiple of `base`. Defaults to ``heroGlyphMaxScale``.
    /// - Returns: `min(scaled, base * maxScale)`.
    static func cappedGlyphSize(
        _ scaled: CGFloat,
        base: CGFloat,
        maxScale: CGFloat = heroGlyphMaxScale
    ) -> CGFloat {
        min(scaled, base * maxScale)
    }

    // MARK: Document Layout

    #if os(macOS)
    static let documentHorizontalPadding: CGFloat = 48
    static let documentTopPadding: CGFloat = 28
    #else
    static let documentHorizontalPadding: CGFloat = 16
    static let documentTopPadding: CGFloat = 16
    #endif
    static let sectionSpacing: CGFloat = 20

    /// Width of the invisible edge-tap zones used for ebook-reader-style
    /// previous/next document navigation in `DocumentView`'s Read mode.
    /// Narrow enough to sit outside the primary reading column — which begins
    /// at `documentHorizontalPadding` from each edge — so it rarely overlaps
    /// inline `<persName>`/`<gloss>`/cross-reference links in the document body.
    ///
    /// ## 56pt is a RATIFIED value, and the overlap it does NOT address is named here
    /// The audit finding #751/M-17b observed that the LEADING zone occupies the same region where
    /// the system back-swipe begins, so an imprecise swipe-back could open the previous document
    /// instead of going back. **This width does not address that and was never tuned for it** — the
    /// rationale above is about the reading COLUMN and WKWebView hit-testing, a different overlap
    /// entirely. Anyone reading that paragraph as a mitigation for the back-swipe is misreading it.
    ///
    /// #751 was closed on 2026-08-20 with M-17b **accepted rather than fixed**, by owner decision,
    /// on this evidence: a device check that day found a deliberate back-swipe still returns to the
    /// volume, so the tap zone does not steal a real swipe. That is one trial by someone who knew
    /// where the zones were, and it does NOT cover the imprecise swipe the finding describes —
    /// stated plainly so the decision is not mistaken for a measurement.
    ///
    /// **Do not narrow this on intuition.** Narrowing trades a measured benefit (the zones sit
    /// outside the reading column, which is why in-column links still receive taps) for an
    /// unmeasured one. Two things must exist first: a reproduction, and a reader who did not know
    /// the zone was there. The escape hatch already shipped —
    /// `SettingsKeys.edgeTapNavigationEnabled`, added in Session 154 because a touch zone at the
    /// screen edge was observed to misfire while scrolling.
    static let documentEdgeTapZoneWidth: CGFloat = 56

    // MARK: Tap Targets

    /// The smallest comfortable tap target on iOS and iPadOS, and the floor every hit area in this
    /// app is measured against.
    ///
    /// It lives here rather than in a test because a floor a test types for itself measures
    /// nothing: `TapTargetTests` used to assert `48 >= 44` from two literals of its own, which
    /// stayed green through any change to the view it named. The constants below are the ones the
    /// views actually use, so the assertion now has something to fail against.
    static let minimumTapTarget: CGFloat = 44

    /// The invisible circle a cross-reference graph node is tapped through.
    ///
    /// Deliberately larger than any node's drawn radius — a document node can be as small as 12pt
    /// across, which is a quarter of this. The hit area is what the reader touches; the circle is
    /// only what they see.
    static let graphNodeHitAreaDiameter: CGFloat = 48

    // MARK: Select Glyph

    /// The SF Symbol beside a hint that a chart's bars or a graph's nodes can be selected: a
    /// clicking pointer on the Mac, and a tapping hand on iPhone and iPad (#1380).
    ///
    /// The hints themselves say "select", which reads on both platforms, so the glyph is the one
    /// part that still names a gesture. Corpus and Archival Analytics drew `hand.tap` beside
    /// "Tap a bar…" on the Mac until #1380, and the co-mention dock drew it too.
    /// `CodingStandardsAuditTests.macTextNeverSaysTap` refuses a `hand.tap` literal the Mac
    /// compiles, so the name lives here, behind the gate.
    #if os(macOS)
    static let selectGlyph = "cursorarrow.click"
    #else
    static let selectGlyph = "hand.tap"
    #endif

    // MARK: Tag Chips

    static let tagCornerRadius: CGFloat = 4
    static let tagPaddingH: CGFloat = 8
    static let tagPaddingV: CGFloat = 3
    static let tagChipSpacing: CGFloat = 6

    static let systemTagBackground  = Color.secondary.opacity(0.10)
    static let systemTagForeground  = Color.secondary
    static let systemTagBorderColor = Color.secondary.opacity(0.2)
    static let userTagBackground    = Color.accentColor.opacity(0.12)
    static let userTagForeground    = Color.accentColor
    static let userTagBorderColor   = Color.accentColor.opacity(0.3)

    /// Accent-tinted fill/text for the compact override chips on collection document rows
    /// (Composer redesign 3): a labeled pill (e.g. "Summary", "7 notes", "Headnote") that reports
    /// a document's resolved export configuration at a glance. Replaces the earlier grey capsule.
    static let overrideChipBackground = Color.accentColor.opacity(0.12)
    static let overrideChipForeground = Color.accentColor

    // MARK: Semantic Colors

    static let editorialNoteBackground = Color.purple.opacity(0.12)
    static let editorialNoteForeground = Color.purple

    // MARK: Headnote / editorial accent (Composer v2)

    /// A scheme-adaptive `Color` from explicit light/dark sRGB hex values with optional
    /// per-scheme opacity. SwiftUI has no cross-platform light/dark `Color` initializer, so this
    /// bridges through the platform's dynamic `UIColor`/`NSColor` provider (Composer v2).
    static func adaptiveColor(lightHex: UInt, darkHex: UInt,
                              lightOpacity: Double = 1, darkOpacity: Double = 1) -> Color {
        func rgb(_ hex: UInt) -> (Double, Double, Double) {
            (Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255)
        }
        #if canImport(UIKit)
        return Color(uiColor: UIColor { traits in
            let dark = traits.userInterfaceStyle == .dark
            let (r, g, b) = rgb(dark ? darkHex : lightHex)
            return UIColor(red: r, green: g, blue: b, alpha: dark ? darkOpacity : lightOpacity)
        })
        #elseif canImport(AppKit)
        return Color(nsColor: NSColor(name: nil) { appearance in
            let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let (r, g, b) = rgb(dark ? darkHex : lightHex)
            return NSColor(srgbRed: r, green: g, blue: b, alpha: dark ? darkOpacity : lightOpacity)
        })
        #else
        let (r, g, b) = rgb(lightHex)
        return Color(.sRGB, red: r, green: g, blue: b, opacity: lightOpacity)
        #endif
    }

    /// The bespoke "key takeaway" headnote purple — a scheme-aware pair (light `#8A6FD6` /
    /// dark `#A78BFA`) so the editable headnote card and the exported headnote band read as
    /// their own editorial accent rather than the app's link-blue (Composer v2).
    static let headnotePurple = adaptiveColor(lightHex: 0x8A6FD6, darkHex: 0xA78BFA)

    // MARK: Search matches (#1918, A11Y-1)

    /// The text of a word a search matched in a result's snippet: full black, and full white in dark mode, as the reader
    /// draws text inside one of its highlights (`ReaderPage`'s `--color-highlight-text`, #1602).
    ///
    /// The Mac drew matched words in `Color.yellow` text, 1.51:1 on white. Over the tint below this is 18.0:1 on a
    /// white row and 5.0–5.7:1 on a dark one (#2B2B2B to #1C1C1E), computed as the reader computes its highlights; the
    /// snippet's own grey (#7F7F7F, 4.0:1 on white) would be 3.4:1 there.
    static let searchMatchText = adaptiveColor(lightHex: 0x000000, darkHex: 0xFFFFFF)

    /// The wash behind a matched word: the reader's yellow highlight, `rgba(255, 214, 0, 0.40)` in both appearances
    /// (`ReaderPage`'s `::highlight(frus-yellow)`).
    static let searchMatchBackground = adaptiveColor(lightHex: 0xFFD600, darkHex: 0xFFD600,
                                                     lightOpacity: 0.40, darkOpacity: 0.40)
    /// Soft fill behind the headnote card / preview band (`.07` light, `.14` dark).
    static let headnotePurpleFill = adaptiveColor(lightHex: 0x8A6FD6, darkHex: 0xA78BFA,
                                                  lightOpacity: 0.07, darkOpacity: 0.14)
    /// Hairline border for the headnote card / preview band.
    static let headnotePurpleBorder = adaptiveColor(lightHex: 0x8A6FD6, darkHex: 0xA78BFA,
                                                     lightOpacity: 0.30, darkOpacity: 0.42)

    // MARK: - Provenance tiers (wave PV)

    /// Tier 1 — read from the FRUS volumes and nothing else.
    ///
    /// **`#A61C2A` is the app icon's own dominant field**, sampled from `AppIcon-256.png`, which
    /// runs `#A61C2A`–`#AE1E2D` over a paper-white ground: the series' binding red. This does not
    /// introduce a brand colour, it extends inward the one the icon already asserts.
    ///
    /// **The dark twin is a rose, and it has to be.** `#A61C2A` on the dark grouped background
    /// measures **2.29:1** — below even the 3:1 minimum for a UI component, let alone 4.5:1 for
    /// text. `#E8798A` measures 6.10:1. The binding colour cannot cross into dark mode, and
    /// `headnotePurple` already accepts the same trade.
    static let provenanceFRUS = adaptiveColor(lightHex: 0xA61C2A, darkHex: 0xE8798A)
    /// Tier 2 — the volumes joined to another body of data. 7.09:1 light, 6.97:1 dark.
    static let provenanceJoined = adaptiveColor(lightHex: 0x3B4E8C, darkHex: 0x8FA5DE)
    /// Tier 3 — computed here by a model or a scoring rule. 6.74:1 light, 7.54:1 dark.
    static let provenanceComputed = adaptiveColor(lightHex: 0x4A5568, darkHex: 0xA0AEC0)

    /// The tinted fill behind a provenance chip, and the border that makes it legible without it.
    ///
    /// **The fill is a whisper and the border is why that is acceptable.** Measured, a 12% tint of
    /// the ruby sits at 1.23:1 against the page — what a reader perceives is the chip's *text*,
    /// not its wash. The hairline carries the edge, exactly as `headnotePurpleBorder` does for the
    /// headnote card, so the chip reads as an object rather than a faint stain.
    static func provenanceFill(_ tint: Color) -> Color { tint.opacity(0.12) }
    /// Hairline border for a provenance chip.
    static func provenanceBorder(_ tint: Color) -> Color { tint.opacity(0.32) }

    // MARK: - Warnings (#2260, L140)

    #if canImport(UIKit)
    /// The color the app draws a warning in, as UIKit takes it: a warning's words, and the icon beside them.
    ///
    /// **A deep orange, #A84F00, in light appearance, and the system's orange in dark** (the owner's answer 680, on
    /// 2026-12-18). Every warning had been drawn in the system's orange in both appearances, and in light appearance,
    /// where it is #FF8D28 on iOS 27.0 and macOS 27.3, it read 2.31:1 on white, under the 4.5:1 WCAG asks of text. The
    /// deep orange is the same hue, darker: it reads 5.55:1 on white, and 4.67:1 on the gray around a grouped list under
    /// Increase Contrast. In dark appearance the system's orange reads 4.82:1 or more, and brightens under Increase
    /// Contrast as it always has. `WarningColorContrastTests` measures it on every background.
    static let warningPlatformColor = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.systemOrange.resolvedColor(with: traits)
            : UIColor(red: 0xA8 / 255, green: 0x4F / 255, blue: 0, alpha: 1)
    }
    #elseif canImport(AppKit)
    /// The color the app draws a warning in, as AppKit takes it: the colors of UIKit's, above. The system's orange is
    /// returned unresolved, and AppKit and SwiftUI each resolve it in the appearance they draw in: #FF9230 in dark
    /// appearance on macOS 27.3, read through both on 2026-12-18 (L140).
    static let warningPlatformColor = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor.systemOrange
            : NSColor(srgbRed: 0xA8 / 255, green: 0x4F / 255, blue: 0, alpha: 1)
    }
    #endif

    /// The color the app draws a warning in, as a SwiftUI view takes it: ``warningPlatformColor``.
    static let warningText: Color = {
        #if canImport(UIKit)
        return Color(uiColor: FRUSTheme.warningPlatformColor)
        #elseif canImport(AppKit)
        return Color(nsColor: FRUSTheme.warningPlatformColor)
        #endif
    }()

    // MARK: - Cloud surfaces — backdrop, splash, indexing strip, pending backdrop, semantic map

    // These constants were written for the onboarding backdrop (O-2) and the header still said so
    // while they served five surfaces across four host features in three directories. The dangling
    // `// MARK: Chrome` above it had no body at all — renaming one and leaving the other would have
    // left a second wrong header behind the corrected one.

    /// How long each lens holds before the backdrop crossfades to the next.
    ///
    /// **A constant, not a setting — owner decision 2026-07-27 (O-2-1).** The design
    /// hand-off calls the cadence "design-tweakable", meaning tweakable by whoever is
    /// designing it, not by the reader; and the Word Cloud settings pane already carries
    /// controls a user could easily confuse this with. Tune it here.
    static let cloudLensCadence: TimeInterval = 4.2

    /// Vertical squash applied to the backdrop's spiral, making the field elliptical rather
    /// than round so it fills a full-bleed screen instead of pooling in the middle.
    static let cloudYCompression: CGFloat = 0.62

    /// Count → point-size curve for the backdrop. Steeper than the Word Cloud's square
    /// root, so a few head terms dominate and the tail recedes into texture.
    static let cloudSizeExponent: CGFloat = 1.45

    /// Word opacity multiplier per surface, from the hand-off. The splash carries the cloud
    /// at full strength; the onboarding steps dim it so docked glass stays legible over it.
    static let cloudDimSplash: Double = 1.0
    /// Dim factor for the Welcome and Ready steps.
    static let cloudDimDocked: Double = 0.68
    /// Dim factor for Add Volumes, whose dock is taller and denser.
    static let cloudDimAddVolumes: Double = 0.62

    /// Dim factor for the indexing banner strip.
    ///
    /// Quieter than every other surface: this one sits directly behind live progress text
    /// in a short band, and a backdrop that makes a progress read harder has failed at
    /// being a backdrop.
    ///
    /// **0.42 was not quiet enough, and the arithmetic says why.** The words it sits under are
    /// `FRUSTheme.captionSmallFont` at `.tertiary` — the quietest type in the app, around 0.26
    /// alpha — while a NEAR-depth particle draws at `Tuning.nearOpacity` 1.0, so the loudest word
    /// rendered at 0.42 against text at 0.26 and won. Photographed on device, `receive` and `give`
    /// sat on top of a persons/links/documents count. At 0.24 the loudest word is just under the
    /// quietest text and the far ones (x `Tuning.farOpacity` 0.55) land at 0.13, which is the
    /// texture this was always described as.
    static let cloudDimIndexingStrip: Double = 0.24

    /// Word opacity behind an empty surface that is waiting — the search pending state.
    ///
    /// Between the docked value and the indexing strip's. There is no live progress text to
    /// stay legible under, as on the strip, but a spinner and (on iOS) a navigation bar sit
    /// over it, and the words must not compete with them for attention: the surface is a
    /// wait, not a display.
    static let cloudDimPendingSurface: Double = 0.5

    /// Words above this normalised weight take the lens accent; the rest take ink.
    static let cloudAccentThreshold: Double = 0.66

    /// How long a cloud takes to fade IN when its vectors arrive, in seconds.
    ///
    /// A different event from a lens change, so refusal 17 does not apply: nothing is being
    /// replaced, a decoration is arriving on a surface that has been drawing without it. The value
    /// is not new either — it is the figure `PendingCloudBackdrop` has always used inline for
    /// exactly this, now named so the launch splash can use the same one rather than invent a
    /// second.
    static let cloudArrivalDuration: Double = 0.45

    /// Crossfade timings, in seconds (hand-off §"Lens cycle").
    static let cloudFadeOutDuration: Double = 0.95
    /// Duration of the incoming words' scale/position settle.
    ///
    /// **The app's one figure for "this surface is changing what it is showing you."** Shared by
    /// both cloud renderers by explicit design, and by the semantic map's lens dip since the
    /// visual-marketing pass — see ``semanticLensDipDuration``, which is an alias and not a second
    /// number. Do not introduce another.
    static let cloudTransformDuration: Double = 1.15

    /// The semantic map's lens dip, in seconds.
    ///
    /// An ALIAS for ``cloudTransformDuration``, so a `Semantic/` file can name it without reading
    /// as a borrow from the onboarding backdrop, and so the two can never drift into two figures
    /// for one idea. A lens swap is exactly what that constant means: the surface is changing what
    /// it is showing you, while showing you the same documents.
    static var semanticLensDipDuration: Double { cloudTransformDuration }
    /// Per-word delay multiplier for outgoing words.
    static let cloudStaggerOut: Double = 0.014
    /// Per-word delay multiplier for incoming words.
    static let cloudStaggerIn: Double = 0.038

    /// The word count the two staggers above were authored for.
    ///
    /// **They are per-WORD delays and the word count later doubled.** Both shipped in #532 with a
    /// twenty-five-word cloud; #551 (*"The cloud fills its frame, instead of clumping in the middle
    /// of one"*) made a full-bleed surface ask for fifty, and nothing re-tuned them. At fifty the
    /// incoming tail is 49 x 0.038 = 1.86 s before a 1.15 s settle, so the last word lands 3.01 s
    /// into a 4.2 s hold, and the outgoing one runs to 1.64 s — which is why a full-screen static
    /// cloud spends about two frames in five showing two lens lists at once, packed by the same
    /// spiral into the same box so their head terms land on each other.
    ///
    /// This is not a second timing figure: it is the count the existing figures assume, so that
    /// ``WordCloudBackdropView/staggerDelay(rank:count:perWord:)`` can hold the TOTAL constant and
    /// return exactly `cloudStaggerIn`/`cloudStaggerOut` at twenty-five words.
    static let cloudStaggerReferenceWordCount = 25

    /// The accent colour for a lens, used by the backdrop's chip and its loudest words.
    ///
    /// Hex values are the hand-off's: Concepts `#4F5BD5`, Topics `#0E7C86`,
    /// Actions `#B25A00`, Sentiment `#6B7280` (chip only — sentiment words colour by
    /// polarity instead).
    static func cloudAccent(for lens: WordCloudLens) -> Color {
        switch lens {
        case .concepts:  return Color(red: 0.310, green: 0.357, blue: 0.835)
        case .topics:    return Color(red: 0.055, green: 0.486, blue: 0.525)
        case .actions:   return Color(red: 0.698, green: 0.353, blue: 0.000)
        case .sentiment: return Color(red: 0.420, green: 0.447, blue: 0.502)
        default:         return .accentColor
        }
    }

    /// Positive-polarity sentiment word colour (`#33804B`).
    static let cloudSentimentPositive = Color(red: 0.200, green: 0.502, blue: 0.294)
    /// Negative-polarity sentiment word colour (`#BC4740`).
    static let cloudSentimentNegative = Color(red: 0.737, green: 0.278, blue: 0.251)

    // MARK: - Onboarding docked glass (O-4)

    /// Corner radius of the onboarding dock.
    ///
    /// The hand-off's blur/saturate/ring/shadow values are **not** reproduced: they are CSS
    /// approximations of a material the OS provides, and the deployment target is 26.0, so
    /// the dock uses `.glassEffect` and inherits the real thing — including its behaviour
    /// under Reduce Transparency, which a hand-rolled stack would have to reimplement.
    /// Geometry the OS does not decide still lives here.
    #if os(macOS)
    static let onboardingDockRadius: CGFloat = 18
    /// Corner radius of the transient scope sheet floating above the dock.
    static let onboardingSheetRadius: CGFloat = 16
    /// Margin from the dock to the window edge.
    static let onboardingDockMargin: CGFloat = 16
    #else
    static let onboardingDockRadius: CGFloat = 26
    /// Corner radius of the transient scope sheet floating above the dock.
    static let onboardingSheetRadius: CGFloat = 22
    /// Margin from the dock to the screen edge.
    static let onboardingDockMargin: CGFloat = 16
    #endif

    /// Gap between the transient sheet and the dock it floats above.
    static let onboardingSheetGap: CGFloat = 10

    /// Widest the onboarding dock stack may grow (UI review F-5).
    ///
    /// macOS never needs this — its whole window is pinned at 560×540 — but on iOS the dock had
    /// no cap at any level, so on a 13-inch iPad it ran the full screen. Measured on that
    /// simulator before the cap: the scope picker filled **1294 of 1294 pt**. Two of the three
    /// symptoms the review named were already handled and are worth recording so they are not
    /// "fixed" again — the welcome body carries its own 340pt cap, and the primary button is
    /// 128pt and merely centred.
    ///
    /// 640 rather than macOS's 560: the widest thing in the stack is the scope picker, whose
    /// segments need the room, and the review's own recommendation is a 560–640 band.
    static let onboardingDockMaxWidth: CGFloat = 640

    /// Maximum height of the subseries / volume sheet. The subseries list is 107 rows, so
    /// this is always a scroll view, never a list that happens to fit.
    #if os(macOS)
    static let onboardingSheetMaxHeight: CGFloat = 196
    #else
    static let onboardingSheetMaxHeight: CGFloat = 240
    #endif

    /// Page-dot geometry: idle diameter, and the width the current dot stretches to.
    static let onboardingDotSize: CGFloat = 6
    /// Width of the current step's accent pill.
    static let onboardingCurrentDotWidth: CGFloat = 17

    // MARK: - Settings chrome (S-2)

    /// Corner radius for a settings card. Before S-2 the app hard-coded 6/7/8/10/12/16 at
    /// different sites; the settings surfaces standardise here so the hub reads as one system.
    static let settingsCardCornerRadius: CGFloat = 10

    /// Fill for a settings card. Quaternary rather than a fixed grey so it adapts with the OS.
    static let settingsCardFill: some ShapeStyle = .quaternary

    static let stripHeight: CGFloat = 32
    static let statusBarHeight: CGFloat = 24

    // MARK: WebKit CSS bridge

    /// The reader's CSS `:root { }` block for `colorScheme` and `textSize`: FRUSCoreKit's
    /// `ReaderPage.cssVariables(appearance:textSize:)`, which lists the variables.
    static func cssVariables(
        colorScheme: ColorScheme,
        textSize: TextSizePreference = .medium
    ) -> String {
        ReaderPage.cssVariables(appearance: ReaderAppearance(colorScheme), textSize: textSize)
    }
}

// MARK: - ReaderAppearance

extension ReaderAppearance {
    /// The reader's palette for a SwiftUI colour scheme: dark for `.dark`, light otherwise.
    init(_ colorScheme: ColorScheme) {
        self = colorScheme == .dark ? .dark : .light
    }
}

// MARK: - The captions' gray (#2317)

/// The gray the app draws a caption in on iPhone and iPad: SwiftUI's own, until the reader turns on Increase Contrast, and
/// the system's label gray from then on, in a list's rows as everywhere else (#2317; the owner's answer 835, on
/// 2026-12-22).
///
/// ## The defect it mends
/// SwiftUI's `.secondary` is a level and not a color: it draws at half of whatever style is around it. In a list's row
/// UIKit gives plain black or white, and half of that takes no notice of Increase Contrast. A caption there read 4.00:1
/// on white with the switch on or off, and the palest gray 1.84:1, where the same captions outside a list go from 3.44:1
/// to 5.97:1. On a bar or a see-through card they took no notice either, and read 2.8:1 to 3.4:1. In this style, with the
/// switch on, a caption in a row reads 5.97:1 on white and 7.11:1 on a dark card, the palest gray 4.45:1 and 4.95:1, and
/// a caption on a bar or a see-through card 5.6:1 or more. Each was drawn and read on iOS 27.0 (L164).
///
/// ## How a view comes to use it
/// It doesn't ask. On iPhone and iPad the two `foregroundStyle` overloads below take this type alone, and Swift prefers
/// them to SwiftUI's generic one wherever the argument can be one of its levels. So `.foregroundStyle(.secondary)`
/// anywhere in the app is this style, and so is `.foregroundStyle(isEmpty ? .secondary : .primary)`, which is why it has
/// a ``primary``. A style typed before it gets there is SwiftUI's own: `AnyShapeStyle(.secondary)` would be, so a view
/// that needs the wrapper writes `AnyShapeStyle(CaptionStyle.secondary)`, and one that wants SwiftUI's own writes
/// `HierarchicalShapeStyle.secondary`. `Color.secondary` answers the switch by itself on a plain page, **but not on a bar, in a
/// sheet or in a popover:** on the bar under the series maps a line in it stayed at 3.4:1, where the captions beside it went
/// to 5.7:1 (R14, measured on iOS 27.0 and iPadOS 26.5 and 27.2). A line that is now a warning and now a caption takes
/// ``StatusLineStyle``.
///
/// ## What it leaves alone
/// With the switch off, everything: it returns SwiftUI's own level then, so every view draws as it did. And the Mac, which
/// has no such overload: its captions darken under Increase Contrast by themselves, in lists too, from 3.95:1 to 10.70:1.
///
/// ## In a chosen row
/// A row chosen in a list is solid blue under white words on an iPad, and a deeper gray under black ones on an iPhone. With
/// the switch on, the system's gray reads 2.06:1 and 3.85:1 there, so a caption takes the row's own text color whole: 4.57:1
/// and 11.09:1. The list says which rows those are (`chosenInList(_:)`, below).
///
/// `CaptionStyleTests` draws the app's own rows and reads the gray back.
///
/// Version history:
///   1.0 — L164 (#2317): initial implementation
struct CaptionStyle: ShapeStyle {

    /// SwiftUI's three levels of text.
    enum Level: Sendable {
        /// The words themselves.
        case primary
        /// A caption.
        case secondary
        /// The palest gray, for an id or a date.
        case tertiary
    }

    /// The level the style stands for.
    let level: Level

    /// The words themselves, the same with the switch on or off.
    static var primary: CaptionStyle { CaptionStyle(level: .primary) }
    /// A caption.
    static var secondary: CaptionStyle { CaptionStyle(level: .secondary) }
    /// The palest gray, for an id or a date.
    static var tertiary: CaptionStyle { CaptionStyle(level: .tertiary) }

    /// SwiftUI's own level, or on iPhone and iPad with Increase Contrast on, the system's label gray.
    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        #if os(iOS)
        if environment.colorSchemeContrast == .increased, level != .primary {
            return environment.isInAChosenRow
                ? AnyShapeStyle(HierarchicalShapeStyle.primary)
                : AnyShapeStyle(Color(uiColor: level == .secondary ? .secondaryLabel : .tertiaryLabel))
        }
        #endif
        return switch level {
        case .primary: AnyShapeStyle(HierarchicalShapeStyle.primary)
        case .secondary: AnyShapeStyle(HierarchicalShapeStyle.secondary)
        case .tertiary: AnyShapeStyle(HierarchicalShapeStyle.tertiary)
        }
    }
}

extension EnvironmentValues {
    /// Whether a view is in a row the reader has chosen in a list, for ``CaptionStyle`` and ``RowStatusStyle``
    /// (`chosenInList(_:)`).
    @Entry fileprivate(set) var isInAChosenRow = false
}

extension View {
    /// Tells a row's captions whether the reader has chosen the row in its list. Apply it to each row of a list whose rows can
    /// be chosen on an iPhone or iPad (`List(selection:)` in Edit mode).
    ///
    /// SwiftUI has a value that should say so, `backgroundProminence`, and it can't be relied on: under iPadOS 27.0 it marked
    /// the first of two chosen rows and not the second, which was left dark gray on blue (L164). Two styles read this one:
    /// ``CaptionStyle`` with Increase Contrast on, and ``RowStatusStyle`` with the switch on or off.
    func chosenInList(_ isChosen: Bool) -> some View { environment(\.isInAChosenRow, isChosen) }
}

/// The color of a line in a list's row that says whether something is missing: gray when nothing is, and the app's warning
/// color when something is (``FRUSTheme/warningText``).
///
/// ## In a chosen row
/// There a warning takes the row's own text color, and the gray is a caption's (``CaptionStyle``), since neither color was made
/// for the ground a chosen row has. The words still say what is missing, and the color is back once the row is let go (the
/// owner's answers 844, for an iPad, and 846, for an iPhone). Before, in light appearance (iPadOS and iOS 27.0, macOS 27.3,
/// L164):
/// - On an iPad the row is solid blue under white words. The warning read 1.58:1 and the gray 2.04:1, where the row's name
///   reads 3.52:1.
/// - On an iPhone it is gray under black ones. The warning read 3.65:1 and the gray 2.88:1, where the name reads 13.80:1. With
///   Increase Contrast on the warning fell to 2.93:1, since the row's gray darkens and the warning doesn't.
/// - On a Mac it is the accent color, blue unless the reader picks another, under white words. The warning read 1.03:1, as
///   bright as the blue behind it, where the name reads 5.32:1. The gray turns pale blue there by itself, as a caption does.
///
/// A row that isn't chosen keeps both colors.
///
/// `ChosenCorpusRowTests` draws the two rows that use it.
///
/// Version history:
///   1.0 — L164: initial implementation, for a working corpus's row in Settings and in Browse
struct RowStatusStyle: ShapeStyle {

    /// Whether the line warns.
    let isWarning: Bool

    /// The warning color or gray, or in a chosen row the color of the row's own words or of its captions.
    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        guard environment.isInAChosenRow else {
            return AnyShapeStyle(isWarning ? FRUSTheme.warningText : Color.secondary)
        }
        return isWarning ? AnyShapeStyle(HierarchicalShapeStyle.primary) : CaptionStyle.secondary.resolve(in: environment)
    }
}

/// The color of a line on a page that says something in passing, or warns: the app's warning color
/// (``FRUSTheme/warningText``) when it warns, and otherwise a caption's gray (``CaptionStyle``), which answers Increase
/// Contrast on iPhone and iPad.
///
/// The lines under the series maps that say what a scope holds use it. They had `Color.secondary`, which doesn't answer the
/// switch on the bar they stand on. A line in a list's row whose rows can be chosen takes ``RowStatusStyle``.
///
/// Version history:
///   1.0 — 2026-12-25 (R14): initial implementation
struct StatusLineStyle: ShapeStyle {

    /// Whether the line warns.
    let isWarning: Bool

    /// The warning color, or a caption's gray.
    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        isWarning ? AnyShapeStyle(FRUSTheme.warningText) : CaptionStyle.secondary.resolve(in: environment)
    }
}

/// The color of a caption that is itself a link, or a button's only words: half the link's own blue, as any caption in a
/// link is, until the reader turns on Increase Contrast on an iPhone or iPad, and all of it from then on.
///
/// ``CaptionStyle`` would turn such a line gray with the switch on, and a gray line doesn't look like a link. Half the blue
/// reads 1.88:1 on white, and 2.06:1 with the switch on; all of it reads 4.57:1, and 7.20:1 on a dark card (measured on
/// iOS 27.0, L164). A caption under a link's own title, and an arrow beside one, are ``CaptionStyle``'s and turn gray: the
/// title is the link. The Mac draws every such line as it always has.
///
/// Version history:
///   1.0 — L164: initial implementation, for the credits in About and the filing manuals in Source Explorer
struct LinkCaptionStyle: ShapeStyle {
    /// Half the link's own style, or on iPhone and iPad with Increase Contrast on, all of it.
    func resolve(in environment: EnvironmentValues) -> HierarchicalShapeStyle {
        #if os(iOS)
        if environment.colorSchemeContrast == .increased { return .primary }
        #endif
        return .secondary
    }
}

extension ShapeStyle where Self == LinkCaptionStyle {
    /// The color of a caption that is itself a link (``LinkCaptionStyle``).
    static var linkCaption: LinkCaptionStyle { LinkCaptionStyle() }
}

#if os(iOS)
extension Text {
    /// `.foregroundStyle(.secondary)` and its two sister levels on a text, in the app's own gray (``CaptionStyle``).
    func foregroundStyle(_ style: CaptionStyle) -> Text { foregroundStyle(AnyShapeStyle(style)) }
}

extension View {
    /// `.foregroundStyle(.secondary)` and its two sister levels on any other view, in the app's own gray
    /// (``CaptionStyle``).
    func foregroundStyle(_ style: CaptionStyle) -> some View { foregroundStyle(AnyShapeStyle(style)) }
}
#endif

// MARK: - A destructive button's icon

extension View {
    /// Draws the icon of a destructive button in a list's or a form's row in the red its words are in, on iPhone and iPad.
    ///
    /// For a `Button(role: .destructive)` whose label is a `Label`, SwiftUI reddens the words alone there and leaves the icon
    /// in the accent color: **Clear Log** was a blue trash can beside red words, and once it was dimmed, black words beside
    /// the same bright blue. A tint on the button doesn't reach the icon. This colors both, and both fade when the button is
    /// off, so apply it before `.disabled`. Measured on iOS 27.0 (L164).
    ///
    /// On the Mac such a button is a push button whose icon and words are one color already, so nothing is done there.
    ///
    /// Version history:
    ///   1.0 — L164: initial implementation, for the five such buttons in the app (the owner's answer 828)
    @ViewBuilder
    func destructiveRowColor() -> some View {
        #if os(iOS)
        foregroundStyle(.red)
        #else
        self
        #endif
    }

    /// Dims a button in a list's or a form's row when it's off, its icon as well as its words, on iPhone and iPad (row L198, issue
    /// 2408).
    ///
    /// For a button whose label is a `Label`, SwiftUI turns the words there from the accent color to black when the button is off,
    /// and leaves the icon as it is: with nothing to copy, the Sync Log's *Copy to Clipboard* was a bright blue picture beside
    /// black words, and looked ready to be touched. Here both are in the label's color, which the system halves for a control
    /// that's off, so they have the gray of the app's other dimmed rows. Measured on iOS 27.0.
    ///
    /// Apply it to the button, before `.disabled`, whose answer it reads. A destructive button has ``destructiveRowColor()``.
    ///
    /// On the Mac such a button is a push button, whose icon and words dim together already, so nothing is done there. Nor does a
    /// menu, a toolbar or a button with a style of its own need it.
    ///
    /// `DimmedRowIconTests` measures the colors, and lists the buttons that have it. It doesn't find a new one that needs it.
    ///
    /// Version history:
    ///   1.0 — 2026-12-29 (row L198): initial implementation, for the seventeen such buttons in the app
    ///   1.1 — 2026-12-30 (row L197): sixteen. A changed document's **Summarize Again** gives way to a line with *Stop* while
    ///         a summary is being made, so it's never off
    @ViewBuilder
    func rowIconDims() -> some View {
        #if os(iOS)
        modifier(RowIconDims(on: .tint))
        #else
        self
        #endif
    }

    /// Draws the icon of a prominent button in a list's or a form's row in the white of its words, on iPhone and iPad (row L198).
    ///
    /// SwiftUI draws a `Label`'s icon in the accent color there, which is the color of the button itself: **Download Volume** and
    /// **Retry**, on a volume's page, had an empty place before their words. Apply it to the icon and not to the button, whose
    /// style decides the color of the rest.
    ///
    /// On the Mac such a button draws both in one color already, so nothing is done there.
    ///
    /// Version history:
    ///   1.0 — 2026-12-29 (row L198): initial implementation, for the three such buttons in the app
    @ViewBuilder
    func prominentRowIcon() -> some View {
        #if os(iOS)
        modifier(RowIconDims(on: .white))
        #else
        self
        #endif
    }
}

#if os(iOS)
/// ``SwiftUI/View/rowIconDims()`` and ``SwiftUI/View/prominentRowIcon()``: a color by whether the button is on.
private struct RowIconDims: ViewModifier {
    /// The color of a button that's on.
    let on: AnyShapeStyle
    @Environment(\.isEnabled) private var isEnabled

    init(on: some ShapeStyle) { self.on = AnyShapeStyle(on) }

    func body(content: Content) -> some View {
        content.foregroundStyle(isEnabled ? on : AnyShapeStyle(.primary))
    }
}
#endif

// MARK: - EditorialNoteBadge

/// Inline badge marking editorial notes in the document identity line.
///
/// Shared across macOS and iOS. Previously a `private struct` inside
/// `MacDocumentView` (macOS-only); extracted here so iOS document views
/// can render it without duplicating the style.
struct EditorialNoteBadge: View {
    var body: some View {
        Text(String(localized: "badge.editorialNote", defaultValue: "Editorial note"))
            .font(FRUSTheme.captionSmallFont.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(FRUSTheme.editorialNoteBackground)
            .foregroundStyle(FRUSTheme.editorialNoteForeground)
            .clipShape(RoundedRectangle(cornerRadius: FRUSTheme.tagCornerRadius))
    }
}

// MARK: - FRUSTagChip

/// System and user tag chip for document tag rows.
///
/// Two visual styles:
/// - `.system`: secondary tint — subject taxonomy tags assigned by the search index
/// - `.user`: accent tint   — tags created by the researcher
///
/// **The tint is never the only thing that separates the two styles**, which is what keeps this
/// chip readable without colour vision: the two are mounted in separately headed accordions of
/// `ResearchRailView` — subjects under *Subjects*, the researcher's own under *Tags* — and only a
/// user tag carries an × to remove it. Position and affordance say it; the tint agrees.
///
/// This note used to describe an iOS `DocumentTagChip` with "category-based colors" as a
/// deliberate counterpart. **That type no longer exists**, nor does any mapping from `TagCategory`
/// to a colour anywhere in the app — categories are told apart by their names. The note outlived
/// the code it described by long enough for a test to be written against it.
struct FRUSTagChip: View {
    enum Style { case system, user }
    let label: String
    let style: Style
    /// When non-nil, an × button appears inside the chip that calls this closure.
    var onRemove: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 3) {
            Text(label)
                .font(FRUSTheme.captionFont)
            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(FRUSTheme.captionSmallFont.weight(.semibold))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, FRUSTheme.tagPaddingH)
        .padding(.vertical, FRUSTheme.tagPaddingV)
        .background(style == .user ? FRUSTheme.userTagBackground : FRUSTheme.systemTagBackground)
        .foregroundStyle(style == .user ? FRUSTheme.userTagForeground : FRUSTheme.systemTagForeground)
        .clipShape(RoundedRectangle(cornerRadius: FRUSTheme.tagCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: FRUSTheme.tagCornerRadius)
                .strokeBorder(
                    style == .user ? FRUSTheme.userTagBorderColor : FRUSTheme.systemTagBorderColor,
                    lineWidth: 0.5
                )
        )
    }
}

// MARK: - WrappingFooterSection (#1475)

/// A `List` section whose footer wraps on the Mac (#1475): `Section`'s own trailing closures — content, an optional
/// header, footer — so a call site changes one word.
///
/// **Why.** A macOS `List` draws a section footer on one line and cuts it with an ellipsis: the Topic sheet's Covering
/// volumes note ended "…including volumes you have not do…" and Manage collections' "…doesn't re…". Measured in an
/// offscreen harness hosting a `List` of the sheets' shape at 420 pt (macOS 27, the lane's `footer.swift`): whatever the
/// footer's text carries — nothing, `.fixedSize(horizontal: false, vertical: true)` (#600's first attempt), or #1096's
/// per-text `fixedSize` and full-width frame — it is laid out 14 pt tall, one line; with its line limit lifted too, the
/// text grows but the footer's row does not, so a four-line footer shows its middle two lines. The same text as a ROW of
/// a section of its own wraps — #600's idiom, the Working Corpora footer's — 39 pt for the Topic sheet's three sentences.
///
/// So on the Mac the footer is drawn as that row: footnote, secondary, the list's width, its own height, no separator,
/// in a section after the content's — and only when the footer draws something. A footer that is an `if` with nothing
/// to say (the Topic sheet's "Available once the index has finished preparing.", the History list's logging note)
/// would otherwise leave an empty section: measured in review round 1's harness (`work/MACCOL/harness/r1/empty.swift` and
/// `sub.swift`, macOS 27), 20 pt of blank list between the rows around it, 108 pt against 88 pt with no footer; read
/// through `Group(subviews:)` it leaves none (88 pt), and a long footer still wraps (39 pt for the Topic sheet's three
/// sentences), as does a footer of two texts, stacked. On iOS, where a `List` footer wraps, it stays in the footer slot.
///
/// Every footer the Mac draws in a `List` goes through this view — 43 when the #1475 review's round 1 converted the
/// rest, among them the Clusters list's cluster note and the Changed by an update review sheet's four —
/// and `WrappingFooterSourceTests.noMacListFooterIsLeftInTheFooterSlot` fails on one that does not. An `.id` on the
/// view still scrolls to it (`proxy.scrollTo`, measured in the same harness), which the Chronology's two sections need.
///
/// Version history:
///   1.0 — #1475: initial implementation, for the Topic sheet's two footers and Project Home's Manage collections and
///         Focus Tags sheets
///   1.1 — #1475 review, round 1: the footer's section is drawn only when the footer has subviews, and every other `List`
///         footer the Mac draws uses the view
struct WrappingFooterSection<Content: View, Header: View, Footer: View>: View {
    /// The section's rows.
    private let content: Content
    /// The section's header; `EmptyView` for none.
    private let header: Header
    /// The section's footer.
    private let footer: Footer

    /// A section with a header and a footer.
    init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header, @ViewBuilder footer: () -> Footer) {
        self.content = content()
        self.header = header()
        self.footer = footer()
    }

    var body: some View {
        #if os(macOS)
        Section { content } header: { header }
        // The footer's own section only when it draws something: an empty footer drawn as a section is a 20 pt band.
        Group(subviews: footer) { subviews in
            if !subviews.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(subviews) { subview in subview }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowSeparator(.hidden)
                }
            }
        }
        #else
        Section { content } header: { header } footer: { footer }
        #endif
    }
}

extension WrappingFooterSection where Header == EmptyView {
    /// A section with a footer and no header.
    init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(content: content, header: { EmptyView() }, footer: footer)
    }
}

// MARK: - A Mac List's last rows, measured before a scroll (#2088)

extension View {
    /// Has a macOS `List` measure the rows at its end before the reader scrolls, so that a first scroll to the end
    /// stops at the last row and not short of it (#2088). Apply it to a `List` first, straight after its closing
    /// brace, so the view it puts behind the list has the list's own frame. On iOS it returns the view unchanged.
    ///
    /// **Why.** A macOS `List` is an `NSOutlineView` that measures a row only when it first draws it, and counts
    /// each row not yet drawn as its `rowHeight`, which SwiftUI sets to `defaultMinListRowHeight` (24 pt). Until the
    /// rows below the fold have been drawn, the list's height, and so the end of a scroll, is that estimate. Dragging
    /// the scroll bar's knob to its foot stops at the estimated end. The rows that come on screen are then measured,
    /// and the list grows by what they add over 24 pt each, after the scroll has stopped. A second scroll reaches the
    /// end. L115 measured it in a self-driving harness on macOS 27.2, with the subject sheet's shape: 38 pt short with
    /// Berlin crisis's six two-line volumes, 236 pt with twelve and 500 pt with sixty, the last row out of sight each
    /// time. L38 saw 51 pt on the sheet itself, which left the area door under the Done bar (#1931, decision 220).
    /// Asking the table for its last row (`scrollRowToVisible`) landed at the end, since that measures the row first,
    /// and so did a wheel scroll whose events kept coming while the rows grew.
    ///
    /// **What it does.** A view behind the list finds the list's table. It has the table make and measure the rows
    /// that a scroll to the end lands among: the last two screens' worth by the table's present heights, which is
    /// every row of a sheet's short list. It measures them again when rows are added or removed, when the list's
    /// size changes, and when the table forgets the heights it measured, as SwiftUI's first load of a list does once.
    /// Measured in the same harness, a measured list's first scroll stopped at its end: 19 rows in about 10 ms, and
    /// the last 39 rows of a 213-row list in 37 ms. A change waits 0.25 s, so a reader typing in a list's filter is
    /// not slowed at each key. A row's `onAppear` and `task` run when the row is measured, as when it is drawn, so a
    /// list that loads more rows as its last row appears must not use this.
    ///
    /// `MacListLastRowsSourceTests` fails on a `List` the Mac compiles that does not apply it first.
    ///
    /// Version history:
    ///   1.0 — L115 (#2088): initial implementation
    func measuresLastRows() -> some View {
        #if os(macOS)
        background(LastRowsMeasure())
        #else
        self
        #endif
    }
}

#if os(macOS)
/// The view ``View/measuresLastRows()`` puts behind a Mac `List`: a ``LastRowsMeasureView``.
private struct LastRowsMeasure: NSViewRepresentable {
    /// Makes the view.
    func makeNSView(context: Context) -> LastRowsMeasureView { LastRowsMeasureView() }

    /// The list around it has been drawn again, so its rows may have changed.
    func updateNSView(_ nsView: LastRowsMeasureView, context: Context) { nsView.measureWhenSettled() }
}

/// Behind a Mac `List`, the view that has the list's table measure the rows a scroll to its end lands among, and
/// measure them again when they change (#2088): see ``View/measuresLastRows()``. It draws nothing, takes no clicks and
/// is not an accessibility element.
private final class LastRowsMeasureView: NSView {

    /// The list's table, once found.
    private weak var table: NSTableView?

    /// What the last measuring saw: the table's row count and width, the height of the screen it scrolls in, and
    /// the height it measured for each row it measured. While all of them still hold, there is nothing to measure.
    private var measured: (rowCount: Int, width: CGFloat, screen: CGFloat, heights: [Int: CGFloat])?

    /// How long a change waits before the rows are measured again: a list's filter changes its rows at every key.
    private static let settle: TimeInterval = 0.25

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil else { return }
        // On the next pass of the run loop, once the list has laid out its first rows.
        perform(#selector(measureIfNeeded), with: nil, afterDelay: 0)
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        measureWhenSettled()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func isAccessibilityElement() -> Bool { false }

    /// Measures the rows again once the list has been still for ``settle``; a later call restarts the wait.
    func measureWhenSettled() {
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(settledMeasure), object: nil)
        perform(#selector(settledMeasure), with: nil, afterDelay: Self.settle)
    }

    /// The table's frame changed: rows were added, removed or measured.
    @objc private func tableFrameDidChange(_ notification: Notification) {
        measureWhenSettled()
    }

    /// The end of ``measureWhenSettled()``'s wait.
    @objc private func settledMeasure() {
        measureIfNeeded()
    }

    /// Has the table make and measure its last rows, unless they stand as it last measured them.
    @objc private func measureIfNeeded() {
        guard window != nil else { return }
        if table == nil || table?.window !== window { attach(to: findTable()) }
        guard let table, table.usesAutomaticRowHeights, table.numberOfColumns > 0 else { return }
        let rowCount = table.numberOfRows
        let screen = table.enclosingScrollView?.contentView.bounds.height ?? 0
        if let measured, measured.rowCount == rowCount, measured.width == table.bounds.width, measured.screen == screen,
           measured.heights.allSatisfy({ $0.key < rowCount && table.rect(ofRow: $0.key).height == $0.value }) {
            return
        }
        let rows = rowsAtTheEnd(of: table, rowCount: rowCount, screen: screen)
        guard !rows.isEmpty else { return }
        NSAnimationContext.beginGrouping()
        NSAnimationContext.current.duration = 0
        for row in rows { _ = table.view(atColumn: 0, row: row, makeIfNecessary: true) }
        table.noteHeightOfRows(withIndexesChanged: rows)
        NSAnimationContext.endGrouping()
        measured = (rowCount, table.bounds.width, screen,
                    Dictionary(uniqueKeysWithValues: rows.map { ($0, table.rect(ofRow: $0).height) }))
    }

    /// The rows a scroll to the end lands among: from the last row up, until they fill two screens by the table's
    /// present heights. A row not drawn yet counts as its estimate, which is never more than the rows this is for.
    private func rowsAtTheEnd(of table: NSTableView, rowCount: Int, screen: CGFloat) -> IndexSet {
        var rows = IndexSet()
        var covered: CGFloat = 0
        var row = rowCount - 1
        while row >= 0, covered < screen * 2 {
            rows.insert(row)
            covered += table.rect(ofRow: row).height
            row -= 1
        }
        return rows
    }

    /// Watches `newTable`'s frame, and stops watching the table before it.
    private func attach(to newTable: NSTableView?) {
        if let table {
            NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: table)
        }
        table = newTable
        measured = nil
        guard let newTable else { return }
        newTable.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(tableFrameDidChange(_:)),
                                               name: NSView.frameDidChangeNotification, object: newTable)
    }

    /// The table of the list this view stands behind: of the tables under the nearest ancestor that holds any, the
    /// one whose scroll view lines up with this view, edge for edge across and over at least half its height.
    private func findTable() -> NSTableView? {
        let mine = convert(bounds, to: nil)
        guard mine.width > 1, mine.height > 1 else { return nil }
        var ancestor = superview
        while let current = ancestor {
            let lined = Self.tables(in: current).compactMap { table -> (table: NSTableView, overlap: CGFloat)? in
                guard let scrollView = table.enclosingScrollView else { return nil }
                let frame = scrollView.convert(scrollView.bounds, to: nil)
                guard abs(frame.minX - mine.minX) <= 2, abs(frame.width - mine.width) <= 2 else { return nil }
                let overlap = frame.intersection(mine).height
                return overlap >= mine.height / 2 ? (table, overlap) : nil
            }
            if let best = lined.max(by: { $0.overlap < $1.overlap }) { return best.table }
            if current === window?.contentView { break }
            ancestor = current.superview
        }
        return nil
    }

    /// The tables in `view`'s subtree, not looking inside a table.
    private static func tables(in view: NSView) -> [NSTableView] {
        if let table = view as? NSTableView { return [table] }
        return view.subviews.flatMap { tables(in: $0) }
    }
}
#endif

// MARK: - A scroll to a List's row that lands on it on the Mac (#2222)

extension ScrollViewProxy {
    /// Scrolls a `List` to the row or section `id` names: on iOS with the default animation, as the app's scrolls to a
    /// row always ran, and on the Mac at once, so that the list lands on its row the first time (L131, #2222).
    ///
    /// **Why.** A macOS `List` counts each row it hasn't drawn as 24 pt (see ``View/measuresLastRows()``). An animated
    /// scroll sets out for the place that count gives, then draws the rows it passes, which take their real height as
    /// they come, so it stops short of its row by what those rows add. Chronology's rows are about 62 pt. In a harness
    /// with October 1962's 525 documents (macOS 27.3), a bar for October 24 stopped with that day's heading 444 pt
    /// below the list's top, and only the next click reached it; October 31's took three clicks. A scroll at once
    /// measures the rows it needs first. The same harness put October 24, 31, 19, 5 and 28 at the list's top at the
    /// first click, in either direction, and at its middle with a `.center` anchor.
    ///
    /// Ask once the row is in the list. A section a button adds in the same action isn't there yet, and the list
    /// doesn't move, so scroll to it from an `onChange` of the state that shows it.
    ///
    /// - Parameters:
    ///   - id: The `id` of the row or section to scroll to.
    ///   - anchor: Where in the list the row lands, as `scrollTo(_:anchor:)` takes it.
    ///
    /// Version history:
    ///   1.0 — L131 (#2222): initial implementation
    func scrollList<ID: Hashable>(to id: ID, anchor: UnitPoint? = nil) {
        #if os(macOS)
        scrollTo(id, anchor: anchor)
        #else
        withAnimation { scrollTo(id, anchor: anchor) }
        #endif
    }
}

// MARK: - A menu's one picker on the Mac

extension View {
    /// Lists a picker's choices in the menu that holds it, under the picker's name, on the Mac. Left as it is, the Mac puts a
    /// picker in a menu one level down, so a menu that holds nothing else opens to a single item (row L196; row L188 met it in
    /// Archival Analytics). An iPhone and an iPad list the choices at once, with no name over them, and stay as they are.
    ///
    /// Version history:
    ///   1.0 — 2026-12-30 (row L196, the owner's answer 1035): initial implementation
    @ViewBuilder
    func listedInMacMenu() -> some View {
        #if os(macOS)
        pickerStyle(.inline)
        #else
        self
        #endif
    }
}

// MARK: - ChartSeriesPalette: line patterns

extension ChartSeriesPalette {

    /// The line pattern for the compared series at rank `index` (L21, UI review IPS-3, #1921):
    /// solid, dashed, dotted, dash-dot and dash-dot-dot, in that order.
    ///
    /// Corpus Analytics' comparison drew up to five terms as lines told apart by colour alone,
    /// blue, orange, green, purple and pink, with its table off while comparing (HIG `charts.md`:
    /// "Avoid relying solely on color to differentiate between different pieces of data";
    /// WCAG 1.4.1). Each line now keeps its colour and takes a pattern too, which the chart's
    /// legend draws beside the term.
    ///
    /// **A pattern, not a symbol at each point**, as Person Analytics' trajectories take
    /// (`.symbol(by:)`): a comparison runs over every year of 1861–1992, or over months and days,
    /// and a symbol at each of 130 yearly points, let alone a day's, piles into a band (measured
    /// in an offscreen render of four compared terms, 2026-11-16). A pattern reads the same at any
    /// density. The patterns are spelled out, not left to Swift Charts' default scale, whose second
    /// and third were two dashes of nearly one length in the same render.
    ///
    /// Five, as many as the comparison's cap (`AnalyticsView.maxCompareTerms`); wraps past them.
    /// Computed rather than stored: a stored static of `StrokeStyle` would have to be proved
    /// `Sendable` under strict concurrency, and the array is five values.
    static var linePatterns: [StrokeStyle] {
        [
            StrokeStyle(lineWidth: 2),
            StrokeStyle(lineWidth: 2, dash: [8, 4]),
            StrokeStyle(lineWidth: 2, dash: [2, 3]),
            StrokeStyle(lineWidth: 2, dash: [10, 3, 2, 3]),
            StrokeStyle(lineWidth: 2, dash: [10, 3, 2, 3, 2, 3]),
        ]
    }

    /// The pattern for the compared series at rank `index`, wrapping past the five.
    static func linePattern(at index: Int) -> StrokeStyle {
        linePatterns[index % linePatterns.count]
    }
}

// MARK: - InfoPopoverScrolling

/// An info popover's content as it is when it fits, and scrolling when the room the popover gives it is
/// shorter: the plain content FIRST, so a popover asked for its ideal size hugs it, and the scroll view
/// only as the fallback (#1351).
///
/// On iOS the popover's container caps that room itself: a popover is held inside its window, and on an
/// iPhone it adapts to a sheet. A Mac popover is capped by nothing: it asks for its content's ideal
/// height and grows to it, so a long one ran off the bottom of the screen with nothing to scroll (the
/// owner's finding of 2026-11-20, Archival Analytics' popover). There the content is laid out at its
/// ideal height up to `macMaximumHeight` and offered no more, which is what lets the fallback take over.
/// `FeatureInfoButton` and the cross-reference graph's info popover use it.
struct InfoPopoverScrolling<Content: View>: View {
    /// The tallest a Mac info popover grows before it scrolls, in points: about thirty lines of its
    /// caption text, below the toolbar of a window on the smallest screen the app runs on.
    static var macMaximumHeight: CGFloat { 560 }

    /// The popover's whole content: its heading, rows and footer.
    private let content: Content

    /// Wraps an info popover's whole content.
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        #if os(iOS)
        fitting
        #else
        CappedHeightLayout(maxHeight: Self.macMaximumHeight) { fitting }
        #endif
    }

    /// The plain content when it fits the room it is given, the scroll view when it does not.
    private var fitting: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
                .scrollBounceBehavior(.basedOnSize)
        }
    }
}

extension View {
    /// The view centered in the room it has, and scrolling where that is too short for it: what a page says in place of its
    /// contents.
    ///
    /// For a text of the app's own. At the largest text sizes a sentence that says what failed and what to do is taller than the
    /// room *Add Documents* has for it on an iPhone, and a text between two spacers loses its end there, which is the part that
    /// says what to do. A `ContentUnavailableView` needs none of this on iPhone and iPad: it scrolls by itself (measured on iOS
    /// 26.3 and 27.0, row L198).
    ///
    /// Version history:
    ///   1.0 — L180: in the Mac's Corpus Browser, under blocks that can be open in a window at its least height
    ///   1.1 — 2026-12-29 (row L198): moved here, for Add Documents
    func scrollingWhereShort() -> some View {
        ViewThatFits(in: .vertical) {
            self
            ScrollView(.vertical) { frame(maxWidth: .infinity) }
        }
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
    }
}

/// Lays out its one subview at the subview's ideal height, capped at `maxHeight`, and offers it exactly
/// that: a `ViewThatFits` inside it is then told how little room it has, which a Mac popover, asking
/// only for an ideal size, never tells it. Its width is the subview's ideal width.
struct CappedHeightLayout: Layout {
    /// The tallest the subview is laid out, in points.
    let maxHeight: CGFloat

    /// The subview's ideal size, its height capped at `maxHeight`.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else { return .zero }
        let ideal = subview.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        return CGSize(width: ideal.width, height: min(ideal.height, maxHeight))
    }

    /// Places the subview at the top, offered exactly the bounds this layout took.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading,
                              proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}
