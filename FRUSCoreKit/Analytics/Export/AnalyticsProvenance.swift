// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - AnalyticsProvenance

/// The methods statement that travels with an exported analytics figure or data table (D3).
///
/// An exported chart is a citable artifact: once it leaves the app it must still say what it
/// counted, over which corpus, with which value mode — and it must carry the caveats the app shows
/// on screen, because those are exactly what a reader would otherwise have to take on trust.
///
/// Two renderings are produced from one value:
///  - `captionLines` — two short lines baked onto the figure, so an image that travels without its
///    data file is still self-identifying;
///  - `csvPreambleLines` — the complete block, above the CSV header, each line in one cell after a `#`
///    (owner decision: preamble, not a sidecar, so the numbers and their method cannot be
///    separated in the wild).
///
/// ## Honest caveats
/// The on-screen captions are emitted **conditionally** (the normalization caveat only in `%` mode,
/// the categorical year-range note only on the breakdown axes, and so on). Here every caveat is
/// emitted **unconditionally**, with explicit "whole corpus" / "not applied" phrasing supplied when
/// a condition does not hold — an absent line in a methods block reads as "not applicable" when it
/// often means "still true, just not shown".
///
/// ## Dating
/// `datingCaveat` states the rule the code actually implements, including the volume-start-year
/// fallback for undated documents (see `CorpusAnalyticsService.termFrequencyByYear` and
/// `documentTotalsByYear`, which apply that fallback to numerator and denominator alike). The
/// in-app `analytics.info.dating.body` copy was worded to match, so the app and its exports disclosed
/// the same method. **They match again since #1306**, which re-keyed this caveat to
/// `analytics.export.caveat.dating.v2` and the in-app row to `analytics.info.dating.body.v3`. Both
/// state the same rule: the editor-annotated date, a range plotted at its first day, and content with
/// no stored date at all kept by By Year and By Decade at its volume’s start year and dropped by By
/// Month and By Day. Since the owner’s 2026-09-30 wording the popover is the shorter of the two: only
/// this caveat adds that nothing is lost for want of a month or a day and that the fallback reaches
/// the % denominator, because it travels to a reader who cannot check it against the chart.
///
/// The export tests read `"editor-annotated date"` as the default rule’s marker. They read `"as the
/// editors date it"` until the 2026-09-30 rewording, and before #1306 `"TEI <date>"`, which is the
/// phrase this caveat had kept after #1299 removed it from the in-app row — so that marker was a
/// drift artefact standing in for a rule.
///
/// ## The host
/// What this read from the app is passed in (``Host``): the version the credit line prints, which it read
/// from `Bundle.main`, and the locale, calendar and time zone it wrote the export date and the volume count
/// in, which were the reader's. Every rendering that reads one takes the host (`captionLines(for:)`,
/// `csvPreambleLines(for:)`, `plateLines(for:)` and the rest); the app's own names, which pass its host,
/// are in `AnalyticsProvenance+App.swift`, as `QueryMethodAppendix`'s are. A host that fixes the locale,
/// calendar and time zone writes the same method block on any platform.
///
/// Version history:
///   1.0 — D3 Phase 0: initial implementation
///   1.1 — #1299 (docs only): says the in-app dating row and `datingCaveat` no longer match word for word
///   1.2 — #1306: `datingCaveat` re-keyed to `analytics.export.caveat.dating.v2`. Its first move: it had
///         kept "TEI <date>" a release after the in-app row dropped it, and carried the no-month/no-day
///         exclusion that measurement refuted. The two surfaces state the same rule again.
///   1.3 — owner's 2026-09-30 wording: the caveat opens "each document sits at the editor-annotated
///         date", and the tests' marker for the default rule follows it
///   1.4 — PV-1 (the 2026-09-28 audit): documentation only — `sources` says what each builder now passes
///   1.5 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public, with its memberwise
///          initialiser spelt out; the renderings that read the bundle's version or the reader's locale
///          take a ``Host`` instead, and the app's names forward to them with its own
///   1.6 — 2026-12-06 (row L118, the owner's answer 237): ``IndexedVolumes`` sets the device's volumes
///          against the catalog, and ``wholeSeriesVolumeCount`` carries what it found, so the corpus
///          caveat says the counts cover the whole series on a device that has indexed every cataloged
///          volume, where it said "only the N volumes indexed on this device, not the entire FRUS series"
///   1.7 — 2026-12-06 (row L118, the owner's answer 260): ``SeriesCount``, how many volumes a bundled data file
///          counted and the calendar day it counted them, which a whole-series archival export names
///   1.8 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): ``SeriesCatalog``, the volumes this
///          version offers and the live listing as the host last read it, and ``SeriesCoverage``, what a set of volumes
///          may claim of the series. ``IndexedVolumes`` takes the catalog, and ``seriesCoverage`` replaces
///          `wholeSeriesVolumeCount`, so a device export claims the whole series only with the day the host checked it
///          online, and names the volumes this version offers when it has not
///   1.9 — 2026-12-07 (row Copy-3; D1, the owner's answer 284): ``plate``, a short plate's own text, which
///          ``plateLines(for:)`` prints in place of the method block, with one source line (the owner's answer 288)
///          and ``plateMethodPointer``; ``methodText(for:)``, the method block for an image file's metadata; and
///          ``dayText(ofStamp:locale:timeZone:)``. On the owner's answer 287, the plate's body is paragraphs, and a
///          scope's sentences are a paragraph of their own after them (``Plate/scope``)
///   2.0 — 2026-12-08 (row Copy-5, Copy-2a's finding): ``scopeDescription`` names an unscoped export as the
///          screen's bar does, "All indexed volumes" over the device's index, where it said "Whole corpus"
///   2.1 — 2026-12-08 (row Copy-5): ``plateVolumes(_:locale:timeZone:)``, the volumes a short plate counts from the
///          device's index, in the corpus line's three cases; and ``Plate/yearsInScope``, for a plate whose scope names
///          its years, so its facts line names them once
///   2.2 — 2026-12-13 (row L126, #2212 and #2216): the CSV holds each method line in one cell after its `#`, and
///          `exportDate` is the time the file is made, which a host that made the statement earlier sets
///   2.3 — 2026-12-19 (#2197): where the host's volumes are (``Host/place``, ``IndexedVolumes/place``): on a server, as
///          the web edition's are, the corpus caveat and a short plate's volumes say "indexed on this server"
///   2.4 — 2026-12-22 (row L172, the owner's answer 836): `explainsShares`, `false` for a file with no share in it, whose
///          method then doesn't say what one is
///   2.5 — 2026-12-23 (row L176): ``everyYear``, what the CSV's year line says of a chart whose years could be narrowed
///          and haven't been; ``valueModeCaveat`` says that a share is of the documents in the volumes counted, which
///          in a scope are the scope's; and ``wholeDecades``, for a chart by decade whose years cut one
///   2.6 — 2026-12-29 (row L206): ``valuesStatement``, a surface's own account of what a share is, which Person Analytics
///          gives, since its shares are of the documents that could name a person
///   2.7 — 2026-12-30 (row L194): ``scopeStatement``, the method's own name for a scope that a bare name doesn't explain
public struct AnalyticsProvenance: Sendable, Equatable {

    /// The figure's own title, e.g. `“sovereignty” and “independence” — by Year`.
    public var figureTitle: String
    /// The searched term(s), in chip order. Empty for charts that are not term-driven
    /// (the Person and Cross-Reference rankings).
    public var terms: [String] = []
    /// The active grouping, e.g. `By Year`.
    public var axisLabel: String
    /// The active volume scope's display label, or `nil` for the whole indexed corpus.
    public var scopeLabel: String?
    /// What the method calls the scope, where its label alone doesn't say what it is, or `nil` for the label (row L194): a
    /// figure's facts line reads *Berlin airlift*, and the method, "the working corpus “Berlin airlift”".
    public var scopeStatement: String? = nil
    /// How many volumes are indexed on this device — the corpus the numbers actually cover.
    public var indexedVolumeCount: Int
    /// What this device's volumes cover of the series, when they cover the series as the host last checked it
    /// online or every volume this version offers (row L118, the owner's answers 237 and 263).
    ///
    /// ``corpusCaveat(for:)`` says the counts cover the whole FRUS series as checked online on that day, or all the
    /// volumes this version offers; `nil`, it says they cover only the ``indexedVolumeCount`` volumes indexed on this
    /// device. ``IndexedVolumes`` decides which, by comparing sets (``SeriesCatalog/coverage(of:)``). A surface that
    /// states its own corpus (``corpusStatement``) leaves it `nil`.
    public var seriesCoverage: SeriesCoverage? = nil
    /// The applied year range, or `nil` when the chart ignores it (the categorical breakdowns) or counts every year
    /// (``everyYear``).
    public var yearRange: ClosedRange<Int>?
    /// What a CSV's year line says of a chart that can be narrowed to some years and hasn't been, or `nil` for a chart
    /// with no years to choose. Cross-Reference Analytics counts references from documents with no date until its years
    /// are narrowed, so its line can't name the years on the screen (row L176, the owner's answer 838).
    public var everyYear: String? = nil
    /// The years the counts are of, where a chart by decade counts whole decades and ``yearRange`` cuts one (row L176):
    /// 1950–1969 for 1953–1961. `nil` everywhere else. The CSV's year line gives them after the years chosen, and a
    /// figure's plate says so in a sentence (``plateWholeDecades(_:)``).
    public var wholeDecades: ClosedRange<Int>? = nil
    /// A surface's own account of its values and what a share is, replacing ``valueModeCaveat``'s when set (row L206, the
    /// owner's answer 954). The default divides by all of a period's documents and speaks of a term. A person's share is of
    /// the documents in volumes whose editors tagged people.
    public var valuesStatement: String? = nil
    /// Whether this artifact places documents on a timeline at all.
    ///
    /// `true` for every chart in the three analytics dashboards, which is why the dating rule and the
    /// year-range line are otherwise emitted unconditionally. A **word cloud** sets this `false`: it
    /// counts tokens across whatever documents its scope resolves to and never reads a date, so
    /// printing "each document is placed at its TEI `<date>`…" above its terms would be a methods
    /// statement about work the export did not do — worse than omitting one, because a reader has no
    /// way to tell a boilerplate caveat from a true one.
    public var appliesDocumentDating: Bool = true
    /// The value mode, e.g. `Raw count` / `% of documents`; `nil` where normalization never applies.
    public var valueMode: String?
    /// What the figure counts, e.g. `Documents` / `Occurrences (stems)`.
    ///
    /// Emitted **unconditionally** where supplied, unlike ``valueMode``, which is `nil` on the four
    /// axes normalisation never reaches. The unit is a fact about every figure: a reader of an
    /// occurrence chart who is told only "Raw count" has been told the one thing they could have
    /// guessed and not the one they could not.
    public var countingUnit: String?
    /// A surface's own dating rule, replacing ``datingCaveat`` when set.
    ///
    /// The default sentence describes the corpus-analytics rule specifically — a TEI `<date>`
    /// with a volume-start-year fallback, and By Month / By Day charts. None of that is true of
    /// the About-the-Series dashboards (#790): three of the four never read a document date at
    /// all, and the fourth reads `frus:doc-dateTime-min/-max` with no fallback and has no
    /// month/day axes. Emitting the default there would state a method the export did not use,
    /// which is the exact failure the D3 preamble exists to prevent.
    public var datingRule: String?
    /// A surface's own corpus statement, replacing ``corpusCaveat`` when set.
    ///
    /// The default says counts "cover only the N volume(s) indexed on this device". For a surface
    /// reading a bundled corpus-wide aggregate that is not a caveat, it is an untruth: those
    /// figures cover the whole series and render with no index at all.
    public var corpusStatement: String?
    /// View-specific caveats appended verbatim (e.g. the cross-reference excluded-references note).
    public var extraCaveats: [String] = []

    /// What this figure's numbers were drawn from (PV-1).
    ///
    /// Defaults to the volumes alone, which is true of most analytics — the counts come from the
    /// corpus index. A surface joining or computing anything else must say so, and until the
    /// 2026-09-28 audit none did. Now the word cloud adds this app's word lists, the semantic map its
    /// model, Person Analytics the OH people data, regional emphasis the OH subjects, and a class
    /// ranking the State Department's schedule where it reads it
    /// (`ArchivalAnalyticsExport.rankingSources`). The rest of the archival family adds nothing: it
    /// reads authority clusters by identity, all FRUS-derived (see `BundledArtifactProvenance`).
    /// `AnalyticsExportSourcesTests.everyBuilderStatesItsSources` reads every call that builds one.
    public var sources: Set<ProvenanceSource> = [.frusText]
    /// The caveats an exported *figure* prints on the image, when the full set is too much for a
    /// plate.
    ///
    /// **`nil` means print them all, and that default is the safe direction.** A figure published
    /// as a standalone PNG carries only what is baked into it: an omitted caveat is a research
    /// defect, while a tall text band is merely ugly. So a builder that says nothing gets complete
    /// disclosure, and trimming is a deliberate act by someone who has looked at the figure.
    ///
    /// A supplied list can only ever SELECT from what the CSV states, and cannot drop
    /// `corpusCaveat`. Both are enforced by `plateCaveatLines` rather than by a test, so a plate
    /// cannot assert a qualification the accompanying method block never made, and cannot drop the
    /// one caveat every figure here needs.
    public var plateCaveats: [String]? = nil
    /// The short plate an exported figure prints in place of its method block (row Copy-3; D1, the owner's answer
    /// 284), or `nil` for the whole method block, which every figure printed until then.
    ///
    /// **A short plate does not select from the CSV**, as ``plateCaveats`` does. Its paragraphs open with what the
    /// figure covers and say how to read it, and a scope adds a paragraph of its own (``Plate``); the full method goes
    /// to the CSV, as before, and into the image file's own metadata (``methodText(for:)``). Its sources stay on it, in
    /// one line (``ProvenanceStatement/plateSourceLine(for:)``). So every fact it states is one the CSV states at
    /// length, and the CSV states nothing twice to carry the short form as well.
    public var plate: Plate? = nil
    /// When the file was made, as the plate and the method print it. It begins as the time the statement was made, so a
    /// host that makes a statement before its export, as a card does when its chart is drawn, sets this when it writes
    /// the file (#2212).
    public var exportDate: Date = Date()
    /// Whether the method says what a share is (``valueModeCaveat``). `false` for a file with no share in it, which is
    /// Corpus Analytics' under Occurrences (row L172, the owner's answer 836). The value mode is stated either way.
    public var explainsShares: Bool = true

    /// Creates a methods statement, as the memberwise initialiser did: every parameter in the order the
    /// properties are declared, each with the default its property has, an optional one `nil`.
    public init(figureTitle: String, terms: [String] = [], axisLabel: String, scopeLabel: String? = nil,
                indexedVolumeCount: Int, seriesCoverage: SeriesCoverage? = nil, yearRange: ClosedRange<Int>? = nil,
                appliesDocumentDating: Bool = true, valueMode: String? = nil, countingUnit: String? = nil,
                datingRule: String? = nil, corpusStatement: String? = nil, extraCaveats: [String] = [],
                sources: Set<ProvenanceSource> = [.frusText], plateCaveats: [String]? = nil, plate: Plate? = nil,
                exportDate: Date = Date(), explainsShares: Bool = true) {
        self.figureTitle = figureTitle
        self.terms = terms
        self.axisLabel = axisLabel
        self.scopeLabel = scopeLabel
        self.indexedVolumeCount = indexedVolumeCount
        self.seriesCoverage = seriesCoverage
        self.yearRange = yearRange
        self.appliesDocumentDating = appliesDocumentDating
        self.valueMode = valueMode
        self.countingUnit = countingUnit
        self.datingRule = datingRule
        self.corpusStatement = corpusStatement
        self.extraCaveats = extraCaveats
        self.sources = sources
        self.plateCaveats = plateCaveats
        self.plate = plate
        self.exportDate = exportDate
        self.explainsShares = explainsShares
    }

    // MARK: - The short plate

    /// A short plate's own text (row Copy-3; D1, the owner's answer 284): what ``plateLines(for:)`` prints between
    /// the facts line and the source line. On the owner's answer 287 its body is one or two paragraphs of connected
    /// sentences, the first opening with what the figure covers, and a scope adds a paragraph of its own after them.
    public struct Plate: Sendable, Equatable {
        /// The body's paragraphs, each printed as one: what the figure covers and how to read it, then, where the
        /// figure needs it, how its colors or its layout were made and by whom. A claim to the whole series names the
        /// day it was counted (decision 566).
        public var paragraphs: [String]
        /// Under a scope, its sentences, printed together as one paragraph after the body: what the figure colors,
        /// labels or draws of the scope, by its name or its dates, with its count. Empty for the whole series.
        public var scope: [String]
        /// What the figure's colors show, a fragment set in the facts line after the scope and the years
        /// ("Colored by era"), or `nil` for a figure whose colors need no line.
        public var coloring: String?
        /// Whether the facts line's scope already names the figure's years, so the line leaves the year range out
        /// (row Copy-5): the archival ranking's scope is its era ("1948–1960", "Through 1947"), and its year range the
        /// same era again, or "1861–1947", which that era's title is written to avoid.
        public var yearsInScope: Bool

        /// Creates a short plate's text.
        /// - Parameters:
        ///   - paragraphs: The body's paragraphs.
        ///   - scope: The scope's sentences, or none for the whole series.
        ///   - coloring: What its colors show, for the facts line, or `nil`.
        ///   - yearsInScope: Whether the scope names the years, so the facts line does not name them again.
        public init(paragraphs: [String], scope: [String] = [], coloring: String? = nil, yearsInScope: Bool = false) {
            self.paragraphs = paragraphs
            self.scope = scope
            self.coloring = coloring
            self.yearsInScope = yearsInScope
        }
    }

    // MARK: - The host

    /// What a rendering reads from its host: the version the credit line names, and the locale, calendar
    /// and time zone the export date and the volume count are written in. The app's (`Host.app`) reads its
    /// bundle's short version string and the reader's own locale, calendar and time zone, which is what
    /// the renderings read themselves before they moved into the kit.
    public struct Host: Sendable {
        /// The version the credit line prints ("FRUS Explorer 1.0"), or `nil` to print `—` in its place.
        public var appVersion: String?
        /// The locale the export date and the volume count are written in.
        public var locale: Locale
        /// The calendar the export date is written in.
        public var calendar: Calendar
        /// The time zone the export date is written in.
        public var timeZone: TimeZone
        /// Where the host's volumes are, which the corpus caveat names (#2197): the reader's device, as the app's
        /// are, or a server, as the web edition's are, whose caveat says "indexed on this server".
        /// ``corpusCaveat(for:)`` reads it; a short plate reads ``IndexedVolumes/place``, which a host on a server sets
        /// too.
        public var place: LibraryPlace = .device

        /// Creates a host.
        public init(appVersion: String?, locale: Locale = .autoupdatingCurrent,
                    calendar: Calendar = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) {
            self.appVersion = appVersion
            self.locale = locale
            self.calendar = calendar
            self.timeZone = timeZone
        }

        /// Creates a host whose volumes are where `place` says (#2197).
        public init(appVersion: String?, place: LibraryPlace, locale: Locale = .autoupdatingCurrent,
                    calendar: Calendar = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) {
            self.init(appVersion: appVersion, locale: locale, calendar: calendar, timeZone: timeZone)
            self.place = place
        }
    }

    // MARK: - The series as the host last checked it

    /// The volumes this version of the host offers, and the published volumes the live listing named when the host
    /// last read it (row L118, the owner's answer 263, "Date online check").
    ///
    /// A count of the volumes the host offers claims the whole series only with the day the host checked it online:
    /// the owner's rule, "claims to represent "the whole series" are only valid when accompanied with a date" (answer
    /// 260). The app's catalog is the bundled manifest, filtered by the live listing once the app has read it
    /// (`ManifestDiffResult.known`), with the volumes published since this version was built, each from its own day (row
    /// L205). What the listing named, and when, says whether that is all of the series: a new volume's file may be there and
    /// not yet read, or give no day.
    ///
    /// **Published means 20,000 bytes or more.** The listing also names placeholders for volumes not yet published,
    /// files of a few kilobytes. The download browser drops a file under 20,000 bytes, and so does the app's read of the
    /// listing (`GitHubLiveEntry.volumes(inListing:)`), so a host passes ``Listing/publishedVolumeIds`` without them
    /// (`ManifestDiffResult.listedVolumeIds`), or a file that waits for its day. A placeholder that grew past the floor would
    /// make a complete device read as incomplete: a wrong "not the entire FRUS series", never a wrong "whole series".
    public struct SeriesCatalog: Sendable, Equatable {

        /// The live listing as the host last read it.
        public struct Listing: Sendable, Equatable {
            /// The published volumes it named, offered by this version or not: its files of 20,000 bytes or more.
            public let publishedVolumeIds: Set<String>
            /// When the host read it. An export names the reader's calendar day of this moment, with no time.
            public let readAt: Date

            /// Creates a listing as the host read it.
            ///
            /// - Parameters:
            ///   - publishedVolumeIds: The published volumes the listing named.
            ///   - readAt: When the host read it.
            public init(publishedVolumeIds: Set<String>, readAt: Date) {
                self.publishedVolumeIds = publishedVolumeIds
                self.readAt = readAt
            }
        }

        /// The volumes this version offers: the app's catalog (`AppState.catalogedVolumeIds`), the volumes the download
        /// browser lists.
        public let offeredVolumeIds: Set<String>
        /// The live listing as the host last read it, or `nil` when it has not read it: offline since launch, or every
        /// read failed. The app keeps it in memory only.
        public let listing: Listing?

        /// Creates a catalog.
        ///
        /// - Parameters:
        ///   - offeredVolumeIds: The volumes this version offers.
        ///   - listing: The live listing as the host last read it, or `nil` when it has not read it.
        public init(offeredVolumeIds: Set<String>, listing: Listing?) {
            self.offeredVolumeIds = offeredVolumeIds
            self.listing = listing
        }

        /// What a set of volumes covers of the series.
        ///
        /// When the host has read the listing: the whole series as it checked it, if every published volume the listing
        /// named is among them. When it has not: every volume this version offers, if all of them are among them.
        /// Otherwise `nil`, and they claim nothing of the series. **Sets, not counts:** a volume added from a file,
        /// outside the catalog, counts toward neither, so an equal count can still miss a published volume.
        ///
        /// - Parameter volumeIds: The volumes a figure counts: the device's indexed volumes, or the catalog's own.
        /// - Returns: What they may claim, or `nil`.
        public func coverage(of volumeIds: Set<String>) -> SeriesCoverage? {
            if let listing {
                guard !listing.publishedVolumeIds.isEmpty, listing.publishedVolumeIds.isSubset(of: volumeIds)
                else { return nil }
                return .wholeSeries(volumes: listing.publishedVolumeIds.count, checkedAt: listing.readAt)
            }
            guard !offeredVolumeIds.isEmpty, offeredVolumeIds.isSubset(of: volumeIds) else { return nil }
            return .offeredByThisVersion(volumes: offeredVolumeIds.count)
        }
    }

    /// What a set of volumes may claim of the series (row L118, the owner's answer 263).
    public enum SeriesCoverage: Sendable, Equatable {
        /// Every published volume the live listing named, `volumes` of them, when the host read it at `checkedAt`.
        case wholeSeries(volumes: Int, checkedAt: Date)
        /// Every volume this version offers, `volumes` of them. The host has not read the live listing.
        case offeredByThisVersion(volumes: Int)
    }

    /// The reader's calendar day of a moment, written with no time: "December 6, 2026" in American English (row L118).
    ///
    /// A moment, such as the time the host read the live listing, falls on different days in different zones, and the
    /// day an export names is the reader's own. A file's `generated` day is not a moment: ``SeriesCount`` places it at
    /// noon in the reader's zone before it writes it here, so it is the file's day in every zone.
    ///
    /// - Parameters:
    ///   - moment: The moment.
    ///   - locale: The locale the day is written in.
    ///   - timeZone: The reader's time zone.
    /// - Returns: The day, in the Gregorian calendar.
    public static func dayText(of moment: Date, locale: Locale, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return Date.FormatStyle(date: .long, time: .omitted, locale: locale, calendar: calendar, timeZone: timeZone)
            .format(moment)
    }

    // MARK: - The device's volumes

    /// The volumes indexed on this device, set against the series as the host last checked it (row L118).
    ///
    /// An export counted from the device's index says which volumes its counts cover (``corpusCaveat(for:)``). Until
    /// L118 it said "only the N volumes indexed on this device, not the entire FRUS series" whatever N was, so a device
    /// that had indexed every volume disclaimed the series it held (Copy-1's finding 3, the owner's answer 237). It
    /// claims the whole series only with the day the host checked it online, and names the volumes this version offers
    /// when the host has not checked (``SeriesCatalog``, answer 263). The kit reads no manifest, so a host passes the
    /// identifiers.
    public struct IndexedVolumes: Sendable, Equatable {
        /// How many volumes are indexed on this device, offered by this version or not.
        public let count: Int
        /// How many volumes this version offers.
        public let catalogedCount: Int
        /// What the device's volumes cover of the series, or `nil` when they cover neither the series as the host last
        /// checked it nor every volume this version offers: what a builder passes as
        /// ``AnalyticsProvenance/seriesCoverage``.
        public let coverage: SeriesCoverage?
        /// Where the volumes are indexed, which a short plate names (#2197): on the reader's device, or on a server, as
        /// the web edition's are, whose plate says "in the 3 volumes this server has indexed". The corpus caveat reads
        /// ``Host/place``, which a host on a server sets too.
        public let place: LibraryPlace

        /// Sets the device's volumes against the catalog.
        ///
        /// - Parameters:
        ///   - indexedVolumeIds: The volumes indexed on this device.
        ///   - catalog: The volumes this version offers, and the live listing as the host last read it.
        public init(indexedVolumeIds: Set<String>, catalog: SeriesCatalog) {
            self.init(indexedVolumeIds: indexedVolumeIds, catalog: catalog, place: .device)
        }

        /// Sets the volumes indexed where `place` says against the catalog (#2197).
        ///
        /// - Parameters:
        ///   - indexedVolumeIds: The volumes indexed on the device or the server.
        ///   - catalog: The volumes this version offers, and the live listing as the host last read it.
        ///   - place: Where the volumes are indexed.
        public init(indexedVolumeIds: Set<String>, catalog: SeriesCatalog, place: LibraryPlace) {
            count = indexedVolumeIds.count
            catalogedCount = catalog.offeredVolumeIds.count
            coverage = catalog.coverage(of: indexedVolumeIds)
            self.place = place
        }
    }

    /// Where a short plate says its counts were made, for a figure counted from the device's index (row Copy-5): "in
    /// the 3 volumes this device has indexed", or "in all 553 volumes this version of FRUS Explorer offers", or "in the
    /// whole series, all 553 volumes published when FRUS Explorer checked online on December 6, 2026". The cases are
    /// ``corpusCaveat(for:)``'s, and so are its counts: the device's, the catalog's, the listing's. A claim to the whole
    /// series names the reader's day of the check (decision 566). Where the volumes are on a server
    /// (``IndexedVolumes/place``, #2197), the last case reads "in the 3 volumes this server has indexed".
    ///
    /// - Parameters:
    ///   - volumes: The volumes indexed on the device, set against the series as the host last checked it.
    ///   - locale: The locale the count and the day are written in.
    ///   - timeZone: The reader's time zone, in which the day of the check falls.
    /// - Returns: The phrase, opening with "in", to end a sentence that says what the figure counts.
    public static func plateVolumes(_ volumes: IndexedVolumes, locale: Locale, timeZone: TimeZone) -> String {
        switch volumes.coverage {
        case let .wholeSeries(count, checkedAt)?:
            String(format: String(localized: "analytics.plate.volumes.series %@ %@",
                                  defaultValue: "in the whole series, all %1$@ published when FRUS Explorer checked online on %2$@"),
                   CountCopy.volumes(count, locale: locale), dayText(of: checkedAt, locale: locale, timeZone: timeZone))
        case let .offeredByThisVersion(count)?:
            String(format: String(localized: "analytics.plate.volumes.offered %@",
                                  defaultValue: "in all %@ this version of FRUS Explorer offers"),
                   CountCopy.volumes(count, locale: locale))
        case nil where volumes.place == .server:
            String(format: String(localized: "analytics.plate.volumes.server %@",
                                  defaultValue: "in the %@ this server has indexed"),
                   CountCopy.volumes(volumes.count, locale: locale))
        case nil:
            String(format: String(localized: "analytics.plate.volumes.device %@",
                                  defaultValue: "in the %@ this device has indexed"),
                   CountCopy.volumes(volumes.count, locale: locale))
        }
    }

    // MARK: - The series as a data file counted it

    /// How many volumes a bundled data file counted, and the calendar day it counted them (row L118, the owner's
    /// answer 260).
    ///
    /// The owner's rule: "Because the scope of the series evolves as new volumes are published, claims to represent
    /// "the whole series" are only valid when accompanied with a date." A file made from the whole published series
    /// says when it was counted (`generated`, `yyyy-MM-dd`) and how many volumes it read, and an export that claims the
    /// whole series from it names both (`ArchivalAnalyticsExport.corpusStatement(counted:locale:)`). Without both, it
    /// claims no whole series.
    ///
    /// **The day is the day the data was counted, not a date of the series.** `generated` is the day the file's
    /// generator ran, in UTC (`generatorDateStamp()`), unless `GENERATED_DATE` kept an earlier one for a run that
    /// rewrote the same bytes.
    ///
    /// **It is a calendar day, never a moment.** Read as midnight UTC and written for a reader west of UTC,
    /// 2026-10-20 is October 19: the trap #1326 fell into with `frus:doc-dateTime-min`. So
    /// ``dayText(locale:timeZone:)`` places the day in the zone it writes it in, and it is the same day in every zone.
    public struct SeriesCount: Sendable, Equatable {
        /// How many volumes the file counted.
        public let volumes: Int
        /// The year the file was counted.
        public let year: Int
        /// The month it was counted, 1 to 12.
        public let month: Int
        /// The day of the month it was counted.
        public let day: Int

        /// Reads a file's count and its `generated` day.
        ///
        /// - Parameters:
        ///   - generated: The file's `generated` stamp, `yyyy-MM-dd`.
        ///   - volumes: How many volumes the file counted.
        /// - Returns: `nil` when the stamp is not a day that exists, written `yyyy-MM-dd`, or the file counted no
        ///   volume.
        public init?(generated: String, volumes: Int) {
            let parts = generated.split(separator: "-", omittingEmptySubsequences: false)
            guard volumes > 0, parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
                  parts.allSatisfy({ $0.unicodeScalars.allSatisfy { ("0"..."9").contains($0) } }),
                  let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]) else { return nil }
            // A day that exists: built and read back, February 30 comes back as March 2.
            let calendar = Calendar(identifier: .gregorian)
            guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
            else { return nil }
            let back = calendar.dateComponents([.year, .month, .day], from: date)
            guard back.year == year, back.month == month, back.day == day else { return nil }
            self.volumes = volumes
            self.year = year
            self.month = month
            self.day = day
        }

        /// The day written for a reader, with no time: "October 20, 2026" in American English.
        ///
        /// - Parameters:
        ///   - locale: The locale the day is written in.
        ///   - timeZone: The reader's time zone. The day is placed at noon in it and written in it, so it is the same
        ///     calendar day in every zone: a test passes several to show it.
        public func dayText(locale: Locale, timeZone: TimeZone = .autoupdatingCurrent) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let noon = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
                ?? Date(timeIntervalSince1970: 0)
            return AnalyticsProvenance.dayText(of: noon, locale: locale, timeZone: timeZone)
        }
    }

    // MARK: - Fixed text

    /// `FRUS Explorer 1.2` — the wordmark + version used on the figure and in the preamble: the host's
    /// version, or `"—"` when it has none.
    public static func appCredit(for host: Host) -> String {
        String(format: String(localized: "analytics.export.credit %@",
                              defaultValue: "FRUS Explorer %@"), host.appVersion ?? "—")
    }

    /// The publisher credit an exported figure carries on the image.
    ///
    /// **The plate must credit the Office of the Historian, not this app.** Until this existed
    /// every exported figure printed `FRUS Explorer <version>` and nothing else, so a plate
    /// published in an article credited a reading application for the U.S. government's documentary
    /// edition. `corpusAttribution` says the same thing at CSV length; this is the one-line form a
    /// caption can carry.
    public static var plateAttribution: String {
        String(localized: "analytics.export.plateAttribution",
               defaultValue: "Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.")
    }

    /// Where the numbers are — phrased to stay true of a plate published on its own.
    ///
    /// It used to read "Full method, caveats, and the underlying numbers **accompany this figure**
    /// in its CSV export", printed unconditionally by the canvas. Publish the PNG alone and that
    /// sentence does not merely omit the caveats — it asserts they travelled with the image. This
    /// states where the data can be got, which is true however the figure is published.
    public static var plateDataPointer: String {
        String(localized: "analytics.export.figure.seeData",
               defaultValue: "The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.")
    }

    /// Where a short plate's method is (row Copy-3; D1, the owner's answer 284): the CSV, and the metadata of the
    /// image file FRUS Explorer wrote (``methodText(for:)``).
    ///
    /// "The exported image" is the owner's wording (answer 287), where the first draft said "the original file": the
    /// file FRUS Explorer wrote, which a plate printed or re-saved by a site that drops an image's metadata is not.
    public static var plateMethodPointer: String {
        String(localized: "analytics.export.figure.seeMethod",
               defaultValue: "The full method is in the CSV export and the exported image’s metadata.")
    }

    /// The reader's calendar day of a file's `generated` stamp, `yyyy-MM-dd`: "October 15, 2026" in American English
    /// (row Copy-3), or `nil` when the stamp is not a day that exists. Read as ``SeriesCount`` reads its stamp, so the
    /// day is the file's own in every zone.
    ///
    /// - Parameters:
    ///   - stamp: The file's `generated` stamp.
    ///   - locale: The locale the day is written in.
    ///   - timeZone: The reader's time zone.
    /// - Returns: The day, or `nil`.
    public static func dayText(ofStamp stamp: String, locale: Locale,
                               timeZone: TimeZone = .autoupdatingCurrent) -> String? {
        // `SeriesCount` reads and checks the stamp; the volume count it also holds plays no part in the day.
        SeriesCount(generated: stamp, volumes: 1)?.dayText(locale: locale, timeZone: timeZone)
    }

    /// The CSV's closing source line: the plate's source line (`provenance.plate.source`) with the site added, so an
    /// export states its source in one wording (row *1.1's copy pass*, the owner's answer 366).
    public static var corpusAttribution: String {
        String(localized: "analytics.export.attribution",
               defaultValue: "Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).")
    }

    // MARK: - Derived text

    /// The scope line: the named scope; else, with no scope chosen, the name the screen's scope bar gives it (row
    /// Copy-5, taking Copy-2a's finding). Counts of the device's index, a surface with no ``corpusStatement`` of its
    /// own, are "All indexed volumes", as Corpus, Person and Cross-Reference Analytics' bar reads since decision 575; a
    /// surface that states its own corpus, the series', keeps "Whole corpus". Until Copy-5 every unscoped export said
    /// "Whole corpus", where the bar over the device's index read "All indexed volumes".
    public var scopeDescription: String {
        if let scopeLabel, !scopeLabel.isEmpty { return scopeLabel }
        if corpusStatement == nil {
            return String(localized: "analytics.export.scope.indexed", defaultValue: "All indexed volumes")
        }
        return String(localized: "analytics.export.scope.wholeCorpus", defaultValue: "Whole corpus")
    }

    /// The CSV's year-range line, phrased explicitly when the axis ignores the range, and with the years counted when
    /// they're whole decades (``wholeDecades``).
    public var yearRangeDescription: String {
        guard let yearRange else {
            return everyYear ?? String(localized: "analytics.export.range.notApplied",
                                       defaultValue: "not applied, since this breakdown covers every year")
        }
        let chosen = Self.years(yearRange)
        guard let wholeDecades else { return chosen }
        return String(format: String(localized: "analytics.export.range.decades %@ %@",
                                     defaultValue: "%1$@, counted in whole decades (%2$@)"),
                      chosen, Self.years(wholeDecades))
    }

    /// A range of years as the statement names it.
    private static func years(_ range: ClosedRange<Int>) -> String {
        String(format: String(localized: "analytics.export.range %lld %lld", defaultValue: "%lld–%lld"),
               Int64(range.lowerBound), Int64(range.upperBound))
    }

    /// A plate's sentence where its figure counts whole decades and the years chosen cut one (row L176): "The figure
    /// counts whole decades, so it includes years outside 1953–1961."
    ///
    /// - Parameter years: The years chosen.
    /// - Returns: The sentence.
    static func plateWholeDecades(_ years: ClosedRange<Int>) -> String {
        String(format: String(localized: "analytics.plate.wholeDecades %@",
                              defaultValue: "The figure counts whole decades, so it includes years outside %@."),
               WholeDecades.text(years))
    }

    /// The dating rule as implemented — the surface's own where it supplied one, else the
    /// corpus-analytics rule with its volume-start-year fallback.
    ///
    /// Re-keyed to `.v2` at #1306, which is the first time this string has moved. It had drifted
    /// twice: it still named the `TEI <date>` the in-app row dropped at #1299, and it carried the
    /// no-month/no-day exclusion that #1306 measured and refuted. It is the worse of the two
    /// surfaces to leave wrong, because it travels — a CSV preamble or a figure caption is read
    /// outside the app, by someone who cannot check it against the chart.
    public var datingCaveat: String {
        if let datingRule { return datingRule }
        return String(localized: "analytics.export.caveat.dating.v2",
               defaultValue: "Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 5% of the series’ documents and pages). Every stored date is a full day, so nothing is dropped for want of a month or a day. A page with no stored date, most often a chapter’s opening page or front matter, counts in the first year its volume covers on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts leave it out.")
    }

    /// What corpus the figure covers — the surface's own statement where it supplied one; else what the device's
    /// volumes cover of the series (row L118, the owner's answers 237 and 263): the whole series as the host checked it
    /// online, with the reader's day of the check, or every volume this version offers, when the host has not checked;
    /// else the indexed-on-this-device caveat. Each count goes through `CountCopy` (#1374 review, round 1): the hedged
    /// "volume(s)" read "1 volume(s)" on a one-volume device. The count is grouped for the host's locale.
    ///
    /// The whole-series sentence names the listing's published volumes, and the other the catalog's, never the
    /// device's: a device can hold a volume neither lists (``IndexedVolumes``), and "all 555 published volumes" would
    /// then name two volumes nobody published.
    ///
    /// A host whose volumes are on a server (``Host/place``, #2197) gets the same three cases in a server's words
    /// (``serverCorpusCaveat(for:)``).
    public func corpusCaveat(for host: Host) -> String {
        if let corpusStatement { return corpusStatement }
        if host.place == .server { return serverCorpusCaveat(for: host) }
        switch seriesCoverage {
        case let .wholeSeries(volumes, checkedAt)?:
            return CountCopy.phrase(
                volumes,
                one: String(localized: "analytics.export.caveat.corpus.checked.one %@ %@",
                            defaultValue: "Corpus: counts cover the whole FRUS series as checked online on %2$@. Its %1$@ published volume is indexed on this device."),
                many: String(localized: "analytics.export.caveat.corpus.checked.many %@ %@",
                             defaultValue: "Corpus: counts cover the whole FRUS series as checked online on %2$@. All %1$@ published volumes are indexed on this device."),
                then: [Self.dayText(of: checkedAt, locale: host.locale, timeZone: host.timeZone)],
                locale: host.locale)
        case let .offeredByThisVersion(volumes)?:
            return CountCopy.phrase(
                volumes,
                one: String(localized: "analytics.export.caveat.corpus.offered.one %@",
                            defaultValue: "Corpus: counts cover the %@ volume this version of FRUS Explorer offers, and it is indexed on this device. FRUS Explorer could not check online for volumes published since this version."),
                many: String(localized: "analytics.export.caveat.corpus.offered.many %@",
                             defaultValue: "Corpus: counts cover all %@ volumes this version of FRUS Explorer offers, and every one is indexed on this device. FRUS Explorer could not check online for volumes published since this version."),
                locale: host.locale)
        case nil:
            break
        }
        return String(format: String(localized: "analytics.export.caveat.corpus %@",
                              defaultValue: "Corpus: counts cover only the %@ indexed on this device, not the entire FRUS series."),
               CountCopy.volumes(indexedVolumeCount, locale: host.locale))
    }

    /// ``corpusCaveat(for:)``'s three cases where the host's volumes are on a server, as the web edition's are (#2197):
    /// a server holds every volume it serves, and its caveat says "indexed on this server" where the device's says
    /// "indexed on this device". The counts and the day are filled in as in the device's caveat.
    private func serverCorpusCaveat(for host: Host) -> String {
        switch seriesCoverage {
        case let .wholeSeries(volumes, checkedAt)?:
            return CountCopy.phrase(
                volumes,
                one: String(localized: "analytics.export.caveat.corpus.checked.one.server %@ %@",
                            defaultValue: "Corpus: counts cover the whole FRUS series as checked online on %2$@. Its %1$@ published volume is indexed on this server."),
                many: String(localized: "analytics.export.caveat.corpus.checked.many.server %@ %@",
                             defaultValue: "Corpus: counts cover the whole FRUS series as checked online on %2$@. All %1$@ published volumes are indexed on this server."),
                then: [Self.dayText(of: checkedAt, locale: host.locale, timeZone: host.timeZone)],
                locale: host.locale)
        case let .offeredByThisVersion(volumes)?:
            return CountCopy.phrase(
                volumes,
                one: String(localized: "analytics.export.caveat.corpus.offered.one.server %@",
                            defaultValue: "Corpus: counts cover the %@ volume this version of FRUS Explorer offers, and it is indexed on this server. FRUS Explorer could not check online for volumes published since this version."),
                many: String(localized: "analytics.export.caveat.corpus.offered.many.server %@",
                             defaultValue: "Corpus: counts cover all %@ volumes this version of FRUS Explorer offers, and every one is indexed on this server. FRUS Explorer could not check online for volumes published since this version."),
                locale: host.locale)
        case nil:
            return String(format: String(localized: "analytics.export.caveat.corpus.server %@",
                                         defaultValue: "Corpus: counts cover only the %@ indexed on this server, not the entire FRUS series."),
                          CountCopy.volumes(indexedVolumeCount, locale: host.locale))
        }
    }

    /// The value-mode caveat, spelled out for both modes rather than only for shares; `nil` for a file with no share in
    /// it (``explainsShares``). "In the volumes counted", since a scope narrows both sides of a share (row L176). A surface
    /// whose shares are of something else says so itself (``valuesStatement``).
    public var valueModeCaveat: String? {
        guard let valueMode, explainsShares else { return nil }
        if let valuesStatement { return valuesStatement }
        return String(format: String(localized: "analytics.export.caveat.values %@",
                                     defaultValue: "Values: %@. A share is the period’s matching documents divided by all of its documents in the volumes counted, so a term does not seem to rise only because there are more documents."),
                      valueMode)
    }

    /// The export timestamp, formatted for a reader (not for machines), in the host's locale, calendar
    /// and time zone: `formatted(date: .abbreviated, time: .shortened)`, which the app's host gives.
    public func formattedDate(for host: Host) -> String {
        Date.FormatStyle(date: .abbreviated, time: .shortened, locale: host.locale, calendar: host.calendar,
                         timeZone: host.timeZone).format(exportDate)
    }

    // MARK: - Renderings

    /// The two lines baked onto an exported figure: the title, then the identifying facts.
    ///
    /// Deliberately short — a journal retypesets captions, and a six-line block would consume the
    /// canvas. The complete method block lives in the accompanying CSV.
    public func captionLines(for host: Host) -> [String] {
        [figureTitle, factsLine(for: host, coloring: nil, namesYears: true)]
    }

    /// The facts line: the scope, the years, the value mode, what the colors show (a short plate's only), the app
    /// and the date, joined by " · ".
    private func factsLine(for host: Host, coloring: String?, namesYears: Bool) -> String {
        var facts: [String] = [scopeDescription]
        if let yearRange, namesYears { facts.append(Self.years(yearRange)) }
        if let valueMode { facts.append(valueMode) }
        if let coloring { facts.append(coloring) }
        facts.append(Self.appCredit(for: host))
        facts.append(formattedDate(for: host))
        return facts.joined(separator: " · ")
    }

    /// Every caveat the CSV method block states, in the order it states them.
    ///
    /// One definition, two consumers: `csvPreambleLines` prints these below its header fields and
    /// `plateCaveatLines` prints them (or a designated subset) on the image, so a plate cannot
    /// disclose something its CSV does not.
    public func allCaveats(for host: Host) -> [String] {
        var lines: [String] = []
        if appliesDocumentDating || datingRule != nil { lines.append(datingCaveat) }
        lines.append(corpusCaveat(for: host))
        if let valueModeCaveat { lines.append(valueModeCaveat) }
        lines.append(contentsOf: extraCaveats)
        // PV-1: what the figure was drawn from, last, because it qualifies everything above it.
        // Joining `allCaveats` rather than the CSV preamble alone is deliberate — that is what
        // carries it onto the plate too, through the same designation filter, so a figure and its
        // CSV cannot disagree about their sources.
        lines.append(contentsOf: ProvenanceStatement.lines(for: sources))
        return lines
    }

    /// The caveats printed on an exported figure — all of them unless a builder designated fewer.
    ///
    /// A designation FILTERS `allCaveats`; it is never returned as given. Two consequences, both
    /// deliberate and both structural rather than merely documented:
    ///
    /// - **A plate can only print what its CSV prints.** A designated string the method block does
    ///   not contain is dropped, not rendered, so no trim can invent a qualification.
    /// - **`corpusCaveat` survives every trim.** It is the sentence saying which volumes the counts
    ///   cover, and a figure without it is a figure whose denominator is unstated. A designation
    ///   that omits it gets it back, first.
    ///
    /// Order always follows `allCaveats`, not the designation, so two figures trimmed differently
    /// still read in the same sequence.
    /// **The sources block survives a trim too (PV-1), for the same reason `corpusCaveat` does.**
    /// A designation trims *caveats* — qualifications a reader can weigh — where the sources
    /// sentence is the attribution, and a plate is the artifact most likely to be shared on its
    /// own, detached from the CSV that would otherwise carry it. A figure whose sources are
    /// unstated is the exact thing this wave exists to prevent, so a designation cannot drop them.
    public func plateCaveatLines(for host: Host) -> [String] {
        guard let plateCaveats else { return allCaveats(for: host) }
        let designated = Set(plateCaveats)
        let sourceLines = ProvenanceStatement.lines(for: sources)
        let kept = allCaveats(for: host).filter { designated.contains($0) || sourceLines.contains($0) }
        let corpus = corpusCaveat(for: host)
        return kept.contains(corpus) ? kept : [corpus] + kept
    }

    /// Everything an exported plate prints beneath its chart, in order, each tagged with the role
    /// that decides how it is set.
    ///
    /// The canvas is a `ForEach` over this array and nothing else, so a test that drives this
    /// property is testing what the image actually says rather than a parallel copy of the rule.
    ///
    /// With a short ``plate`` (row Copy-3; D1, the owner's answer 284) it prints the title; the facts, with what the
    /// colors show; the plate's paragraphs, then a scope's sentences as one paragraph; one source line (the owner's
    /// answer 288); and where the full method is. A set of sources with no one-line form yet prints its sentences and
    /// the credit as a whole plate does, so a short plate never drops its sources.
    public func plateLines(for host: Host) -> [AnalyticsPlateLine] {
        if let plate {
            let facts = factsLine(for: host, coloring: plate.coloring, namesYears: !plate.yearsInScope)
            var lines = [AnalyticsPlateLine(role: .title, text: figureTitle),
                         AnalyticsPlateLine(role: .facts, text: facts)]
            lines += plate.paragraphs.map { AnalyticsPlateLine(role: .caveat, text: $0) }
            if !plate.scope.isEmpty {
                lines.append(AnalyticsPlateLine(role: .caveat, text: plate.scope.joined(separator: " ")))
            }
            if let source = ProvenanceStatement.plateSourceLine(for: sources) {
                lines.append(AnalyticsPlateLine(role: .attribution, text: source))
            } else {
                lines += ProvenanceStatement.lines(for: sources).map { AnalyticsPlateLine(role: .caveat, text: $0) }
                lines.append(AnalyticsPlateLine(role: .attribution, text: Self.plateAttribution))
            }
            lines.append(AnalyticsPlateLine(role: .dataPointer, text: Self.plateMethodPointer))
            return lines
        }
        var lines = captionLines(for: host).enumerated().map { index, text in
            AnalyticsPlateLine(role: index == 0 ? .title : .facts, text: text)
        }
        lines += plateCaveatLines(for: host).map { AnalyticsPlateLine(role: .caveat, text: $0) }
        lines.append(AnalyticsPlateLine(role: .attribution, text: Self.plateAttribution))
        lines.append(AnalyticsPlateLine(role: .dataPointer, text: Self.plateDataPointer))
        return lines
    }

    /// The complete method block as a CSV's lines (header included), ready to be prepended to a
    /// table's CSV: each in one cell after a `#` (``ChartInspectorData/csvMethodLines(_:)``).
    public func csvPreambleLines(for host: Host) -> [String] {
        ChartInspectorData.csvMethodLines(methodLines(for: host))
    }

    /// The complete method block as plain text, the CSV preamble's lines without their `#`, for an exported image
    /// file's own metadata (row Copy-3; D1, the owner's answer 284), so the method travels with the picture.
    public func methodText(for host: Host) -> String {
        methodLines(for: host).joined(separator: "\n")
    }

    /// The method block's lines, header included, a blank line between its parts.
    private func methodLines(for host: Host) -> [String] {
        var lines: [String] = []
        lines.append(String(localized: "analytics.export.preamble.header",
                            defaultValue: "FRUS Explorer — analytics export"))
        lines.append("")
        lines.append("\(String(localized: "analytics.export.field.figure", defaultValue: "Figure")): \(figureTitle)")
        if !terms.isEmpty {
            lines.append("\(String(localized: "analytics.export.field.terms", defaultValue: "Term(s)")): \(terms.joined(separator: ", "))")
        }
        lines.append("\(String(localized: "analytics.export.field.groupedBy", defaultValue: "Grouped by")): \(axisLabel)")
        lines.append("\(String(localized: "analytics.export.field.scope", defaultValue: "Scope")): \(scopeStatement ?? scopeDescription)")
        // The year-range line used to be gated on `appliesDocumentDating`, which conflated two
        // independent facts. A surface can filter by year without placing documents on a timeline
        // — three of the four About-the-Series dashboards do exactly that — and suppressing the
        // line there would drop the one field a reader most needs. Strictly additive: a surface
        // with no range and no dating still prints nothing.
        if appliesDocumentDating || yearRange != nil || everyYear != nil {
            lines.append("\(String(localized: "analytics.export.field.yearRange", defaultValue: "Year range")): \(yearRangeDescription)")
        }
        if let countingUnit {
            lines.append("\(String(localized: "analytics.export.field.counting", defaultValue: "Counting")): \(countingUnit)")
        }
        if let valueMode {
            lines.append("\(String(localized: "analytics.export.field.values", defaultValue: "Values")): \(valueMode)")
        }
        lines.append("\(String(localized: "analytics.export.field.exported", defaultValue: "Exported")): \(Self.appCredit(for: host)), \(formattedDate(for: host))")
        lines.append("")
        lines.append(String(localized: "analytics.export.preamble.method", defaultValue: "Method and caveats"))
        lines.append(contentsOf: allCaveats(for: host))
        lines.append("")
        lines.append(Self.corpusAttribution)
        return lines
    }
}

// MARK: - AnalyticsPlateLine

/// One line printed on an exported figure, with the role that decides how it is set.
///
/// Version history:
///   1.0 — Visual-marketing GATE C: the plate's caption band gains caveats and an attribution
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
public struct AnalyticsPlateLine: Sendable, Equatable {

    /// What a line is for, which is what decides its size and weight.
    public enum Role: Sendable, Equatable {
        /// The figure title.
        case title
        /// The identifying facts — scope, range, credit, date.
        case facts
        /// A caveat that qualifies the numbers.
        case caveat
        /// The publisher credit.
        case attribution
        /// Where the underlying numbers can be got.
        case dataPointer
    }

    /// The role.
    public let role: Role
    /// The text as printed.
    public let text: String
}

// MARK: - ChartInspectorData + provenance

extension ChartInspectorData {

    /// The table's CSV preceded by `provenance`, each line of it in one cell after a `#` (D3).
    ///
    /// The data itself is unchanged — `csv` still produces the bare RFC-4180 table — so a script
    /// that wants only the numbers can skip the lines that begin with `#` (`comment.char = "#"` in R, with
    /// `fileEncoding = "UTF-8-BOM"` for the mark that a saved file begins with; `comment="#"` in pandas), while a file that
    /// travels alone still carries its own method statement. ``csvFile(_:)`` makes the file.
    ///
    /// - Parameters:
    ///   - provenance: The methods statement to stamp above the header row.
    ///   - host: What the statement reads from its host (``AnalyticsProvenance/Host``).
    /// - Returns: The provenance-stamped CSV text, newline-terminated.
    public func provenancedCSV(_ provenance: AnalyticsProvenance, for host: AnalyticsProvenance.Host) -> String {
        (provenance.csvPreambleLines(for: host) + [csv]).joined(separator: "\n").appending("\n")
    }
}
