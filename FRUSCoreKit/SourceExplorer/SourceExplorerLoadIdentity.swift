// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - MacSourceExplorerLoadIdentity

/// The `.task(id:)` key both Source Explorer views use to decide that the document being
/// explained has changed.
///
/// ## The bug it exists to prevent
/// `MacSourceExplorerView` lives inside a persistent `Window`, not a sheet: SwiftUI keeps one
/// view instance alive and swaps its properties as the user opens documents. With a bare
/// `.task`, `load()` ran **once, ever** — so `rawSourceNote`, read directly in `body`,
/// tracked the current document while the parsed lot number, record group, archival
/// collection, NARA query and results all stayed pinned to whichever document was open
/// first. On screen that reads as one document's source note above another document's
/// provenance, which is worse than showing nothing.
///
/// Shared rather than duplicated because the iOS view keys on the same identity, and the two
/// Source Explorer views have drifted before.
///
/// Version history:
///   1.0 — Session 2026-08-04: N-8 stale-state fix
///   1.1 — 2026-09-13: pipeline availability joins the key, and `SourceExplorerDocumentContext`
///         fills in the header, dateline and serial a route did not supply
///   1.2 — 2026-09-26: #1407 review, round 1 — `SourceExplorerDocumentContext.documentDay`, the one
///         read both views make of the document's own day
///   1.3 — index version 72: `SourceExplorerDocumentContext.storedClassification`, the one read both
///         views make of the marking the index stores, for a document that prints it in its opener
///   1.4 — 2026-11-10 (FRUS Explorer Light, S22b): moved into FRUSCoreKit with the classifier, whose
///         `documentYear(fromDateline:)` `hydrate` reads; `SourceExplorerDocumentContext` is public, since
///         `SourceExplorerResolution` holds it; `document(volumeId:documentId:rawSourceNote:documentYear:)`, the
///         key less the pipeline, for a view to tell a load of the document it shows from a load of another
///   1.5 — 2026-11-26 (#1976, plan of record row L31): `SourceExplorerDocumentContext` falls back to the index's
///         own date for a year the dateline does not give (`year(dateline:indexDateISO:)`, the owner's
///         decision 175), carries the days the pre-1906 section matches rolls by (`rollDates`), and gives the
///         Source Explorer export the same year for a parsed document (`year(of:)`)
///   1.6 — 2026-12-05 (#2071, plan of record row L105, the owner's answer 210): the year and the rolls' days are the
///         Office of the Historian's date where the dateline misprints it (`DatelineMisprint`), so `hydrate` and
///         `year(of:volumeId:)` take the volume and the index's typo mark
enum MacSourceExplorerLoadIdentity {

    /// A key that changes whenever anything `load()` reads changes.
    ///
    /// Includes the raw note as well as the identifiers because some hosts pass no
    /// `documentId`, and because two documents sharing a note byte-for-byte are, for this
    /// view's purposes, the same citation. Joined on U+001F (unit separator) so a value
    /// containing the delimiter cannot forge a different key.
    ///
    /// `pipelineAvailable` is there because the pipeline is created once, after launch: a window
    /// restored at cold launch rendered before it existed, and with the key unchanged its load never
    /// re-ran — so it said "not checked" forever. It has no default, so a view cannot leave it out.
    /// A Bool suffices while the pipeline is assigned exactly once.
    static func make(volumeId: String?, documentId: String?,
                     rawSourceNote: String, documentYear: Int?, pipelineAvailable: Bool) -> String {
        [volumeId ?? "", documentId ?? "", documentYear.map(String.init) ?? "", rawSourceNote,
         pipelineAvailable ? "pipeline" : ""]
            .joined(separator: "\u{1F}")
    }

    /// The document a load explains: the key with the pipeline's availability left out, so a view can tell
    /// a load of the document it already shows — shown again, refreshed, or reloaded as the index comes up —
    /// from a load of another, and keep what is on screen until each step replaces it
    /// (`SourceExplorerResolution.resolvingAgain()`).
    static func document(volumeId: String?, documentId: String?, rawSourceNote: String,
                         documentYear: Int?) -> String {
        make(volumeId: volumeId, documentId: documentId, rawSourceNote: rawSourceNote,
             documentYear: documentYear, pipelineAvailable: false)
    }
}

// MARK: - SourceExplorerDocumentContext

/// The document Source Explorer explains, with the opening route's gaps filled from the index.
///
/// Several routes open Source Explorer with the xml:id for a header and no dateline — History, a
/// related-document tap, a restored window — and a pre-1906 document with no dateline cannot be
/// placed. The index holds both, so the view hydrates from it instead of every host having to.
///
/// **Hydrated values stay out of the load key.** The key reads only what the host passed; hydration
/// writes view state. Keying on a hydrated value would reload the view every time it hydrated.
public struct SourceExplorerDocumentContext: Sendable, Equatable {
    /// The header the classifier reads.
    public let header: String
    /// The dateline the classifier reads, or `nil`.
    public let dateline: String?
    /// The year every year-dependent section reads, or `nil`.
    public let year: Int?
    /// The serial FRUS prints above the document, from the index, or `nil`.
    public let despatchSerial: String?
    /// The days the pre-1906 section looks the document's own rolls up by, and where they come from.
    public let rollDates: CountrySeriesRollDates

    /// Fills in what the route did not supply. One rule per case:
    ///
    /// - **R1** — the route supplied a dateline: it wins, and so does the route's header unless that
    ///   is blank or is the document id (a placeholder), in which case the index header is used.
    /// - **R2** — no route dateline, and the index has a row: take BOTH the dateline and the header
    ///   from the index. A route that had no dateline had no real header either.
    /// - **R3** — no index row: keep the route's values.
    /// - **R4** — the serial always comes from the index.
    ///
    /// The year is the route's when it passed one, else ``year(dateline:indexDateISO:volumeId:datelineApparentTypo:)``'s:
    /// the chosen dateline's, else the index's own date for the document (#1976, the owner's decision 175: "views
    /// fall back to the index's date"), and the index's date where the dateline misprints its year
    /// (``DatelineMisprint``, #2071). A blank dateline counts as none. The roll dates are
    /// ``CountrySeriesRollDates/reading(dateline:indexed:volumeId:)``'s.
    ///
    /// - Parameter volumeId: The document's volume, whose years tell a misprinted year (`frus1949v09`, 1949), or
    ///   `nil` where the route names none.
    static func hydrate(routeHeader: String?, routeDateline: String?, routeYear: Int?,
                        volumeId: String? = nil, documentId: String?,
                        indexed: IndexingPipeline.SourceExplorerFacts?) -> SourceExplorerDocumentContext {
        let routeDatelineValue = nonBlank(routeDateline)
        let header: String
        let dateline: String?
        if let routeDatelineValue {
            dateline = routeDatelineValue
            let trimmed = routeHeader?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let placeholder = trimmed.isEmpty || trimmed == documentId
            header = placeholder ? (indexed?.header ?? routeHeader ?? "") : (routeHeader ?? "")
        } else if let indexed {
            dateline = nonBlank(indexed.dateline)
            header = indexed.header
        } else {
            dateline = nil
            header = routeHeader ?? ""
        }
        return SourceExplorerDocumentContext(
            header: header, dateline: dateline,
            year: routeYear ?? year(dateline: dateline, indexDateISO: indexed?.dateISO, volumeId: volumeId,
                                    datelineApparentTypo: indexed?.datelineApparentTypo ?? false),
            despatchSerial: indexed?.despatchSerial,
            rollDates: .reading(dateline: dateline, indexed: indexed, volumeId: volumeId))
    }

    /// The year Source Explorer gives a document from its dateline and its own date: the dateline's
    /// (`CentralFilesClassifier.documentYear(fromDateline:)`), else the date's, `yyyy-MM-dd` as
    /// `document_dates` stores it, else `nil`; and the date's where the dateline misprints it (``DatelineMisprint``,
    /// #2071): `frus1949v09` d28, *Lisbon, May 19, 1919*, is 1949.
    ///
    /// The one rule the views' hydration, the reader's routes and the Source Explorer export read a year by
    /// (#1976): the export read `frus:doc-dateTime-min` alone where the views read the dateline alone, and the two
    /// gave 8,175 documents of the catalogue different years.
    ///
    /// - Parameters:
    ///   - dateline: The printed dateline, or `nil`.
    ///   - indexDateISO: The document's first day as the index stores it, or `nil`.
    ///   - volumeId: The document's volume, whose years tell a misprinted year, or `nil`.
    ///   - datelineApparentTypo: Whether the Office marks the dateline's date as an apparent typo.
    /// - Returns: The year, or `nil` when neither the dateline nor the date gives one.
    public static func year(dateline: String?, indexDateISO: String?, volumeId: String?,
                            datelineApparentTypo: Bool) -> Int? {
        let printed = CentralFilesClassifier.documentYear(fromDateline: dateline)
        let office = indexDateISO.flatMap { Int($0.prefix(4)) }
        if let office, DatelineMisprint.officeDateWins(printedYear: printed, officeYear: office, volumeId: volumeId,
                                                       apparentTypo: datelineApparentTypo) {
            return office
        }
        return printed ?? office
    }

    /// The year Source Explorer gives a parsed document, from the dateline, the first day the index stores for
    /// it and the Office's mark on the dateline's date: ``year(dateline:indexDateISO:volumeId:datelineApparentTypo:)``
    /// over `IndexingPipeline.extractDateline(from:)`, the first day of
    /// `IndexingPipeline.extractDateRange(from:dateTimeMin:dateTimeMax:)` and
    /// `IndexingPipeline.extractDatelineApparentTypo(from:)`, the three functions the index stores them by.
    ///
    /// For the Source Explorer export, which parses each volume as the index does
    /// (`FRUSDocumentParser.parseVolumeFull(volumeData:named:)`) and so reads the year the views hydrate
    /// from an index of the same file, and for the reader, which opens Source Explorer and Related Documents with
    /// the year of the document it parsed. `SourceExplorerEvaluationTests.yearOfAParseIsTheHydratedYear` holds the
    /// two to each other.
    ///
    /// - Parameters:
    ///   - document: One document of a volume's parse.
    ///   - volumeId: The volume the document is in.
    /// - Returns: The year, or `nil` when neither the dateline nor the document's date gives one.
    public static func year(of document: FRUSDocumentAST, volumeId: String?) -> Int? {
        year(dateline: IndexingPipeline.extractDateline(from: document.nodes),
             indexDateISO: IndexingPipeline.extractDateRange(from: document.nodes, dateTimeMin: document.dateTimeMin,
                                                             dateTimeMax: document.dateTimeMax).min,
             volumeId: volumeId,
             datelineApparentTypo: IndexingPipeline.extractDatelineApparentTypo(from: document.nodes))
    }

    /// The document's own day from the index (`IndexingPipeline.documentDay`), or `nil` when there
    /// is no pipeline, no document key, no day at day grain, or the read fails (#1407 review).
    ///
    /// Both views read it through `SourceExplorerResolution.resolved` and hand it to
    /// `DecimalFileSegment` — the iOS view for its Archival Neighbors basis line and Filing Period row,
    /// the Mac window for its Filing Period box — so a date-form file number that misprints the
    /// document's own day under another year (`740.0011 EW/8–2045` on a document of 20 August 1943) is
    /// banded by the document's year, as the neighbours beside it are. One function, so the two views
    /// cannot read the day two ways.
    static func documentDay(pipeline: IndexingPipeline?, volumeId: String?,
                            documentId: String?) async -> DecimalFileSegment.DocumentDay? {
        guard let pipeline, let volumeId, let documentId else { return nil }
        return (try? await pipeline.documentDay(volumeId: volumeId, documentId: documentId)) ?? nil
    }

    /// The classification marking the index stores for the document
    /// (`IndexingPipeline.storedClassification`), or `nil` when there is no pipeline, no document key,
    /// no stored marking, or the read fails.
    ///
    /// Both views read it through `SourceExplorerResolution.resolved` and show
    /// `IndexingPipeline.classificationMarking(sourceNote:stored:)` beside the note, so a document of the
    /// volumes covering 1932–1954, which prints its marking in its opener rather than its note (index
    /// version 72), has its chip, as its search row does. One function, so the two views cannot read it
    /// two ways.
    static func storedClassification(pipeline: IndexingPipeline?, volumeId: String?,
                                     documentId: String?) async -> String? {
        guard let pipeline, let volumeId, let documentId else { return nil }
        return (try? await pipeline.storedClassification(volumeId: volumeId, documentId: documentId)) ?? nil
    }

    /// `value`, or `nil` when it is absent, empty, or only whitespace.
    private static func nonBlank(_ value: String?) -> String? {
        guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }
}


// MARK: - DatelineMisprint (#2071)

/// Where Source Explorer reads the Office of the Historian's date for a document rather than its printed
/// dateline's: the owner's answer 210 (2026-12-05, #2071, plan of record row L105).
///
/// A dateline sometimes prints a year its document cannot have: `frus1949v09` d28, a telegram the Office dates
/// 19 May 1949, prints *Lisbon, May 19, 1919*; `frus1910` d91 prints *February 5, 1914*. Source Explorer read
/// the printed year, so it listed the wrong era's rolls and the export filed the record under the wrong year.
/// Which side is wrong is not uniform, though: in 71 of the 133 documents of the catalogue whose dateline prints
/// a year outside its volume's while the Office's date falls inside, the dateline is the one that is right (a run
/// of 1892 letters in `frus1891`; `frus1914` d602, *February 11, 1907*, which its neighbour confirms). So the
/// Office's date wins only on evidence of a misprint:
///
/// - **The Office marks the dateline's date as an apparent typo**, `ana="#date_apparent-typo-…"` on its `<date>`,
///   stored in the index since version 78 (`IndexingPipeline.extractDatelineApparentTypo(from:)`); or
/// - **the printed year is ten or more years outside the volume's years, and the Office's year is inside them**
///   (``yearsOutside``). Eight years is the tightest threshold that moves none of the 71 right datelines
///   (`frus1914` d602 is seven years out); ten keeps a margin. Where the Office's date is outside the volume's
///   years too, the volume prints papers older than itself and the ten years tell nothing: `frus1872p2v5`, the
///   Treaty of Washington's papers of 1663 to 1863 in a volume of 1872, prints Charles II's Carolina charter,
///   *March 24, 1663*, whose `<date>` the Office encodes as 1863.
///
/// Measured with this code over a full index at version 78 and the corpus at `e971439bc`, the two move 42
/// documents' years: 21 by the mark alone, 11 by the ten years alone and 10 by both. Each was wrong as read: 41
/// misprints, and `frus1941v04` d607, whose 1931 is the year of the footnote its dateline carries (*Foreign
/// Relations, Japan, 1931–1941*). Ten are before 1906, where the roll lookup reads the date. A misprint of a year
/// or so stays as printed, since nothing tells it from the adjacent-year runs the annual volumes print; so does
/// `frus1872p2v1` d420's *July 15, 1809*, beside the Office's 1869, which the years cannot tell from the charter.
///
/// Version history:
///   1.0 — 2026-12-05 (#2071, plan of record row L105): initial implementation
public enum DatelineMisprint {

    /// How many years outside its volume's years a printed year must be to read as a misprint: 10.
    public static let yearsOutside = 10

    /// The years a volume covers, from its id: `frus1952-54v07p2` → 1952…1954, `frus1910` → 1910…1910,
    /// `frus1969-76ve05p1` → 1969…1976. They are the manifest's `subseries` for each of the 553 catalogue volumes,
    /// read from the id by the one rule (`CorpusAnalyticsService.subseries(fromVolumeId:)`), so the kit reads no
    /// bundle.
    ///
    /// - Parameter volumeId: A volume id, or `nil`.
    /// - Returns: The years, or `nil` for an id that names none.
    public static func volumeYears(_ volumeId: String?) -> ClosedRange<Int>? {
        guard let volumeId, let subseries = CorpusAnalyticsService.subseries(fromVolumeId: volumeId) else { return nil }
        let parts = subseries.split(separator: "-")
        guard let first = parts.first.flatMap({ Int($0) }) else { return nil }
        guard parts.count == 2, let tail = Int(parts[1]) else { return first...first }
        // `1969-76` names its last year by two digits, `1917-1972` by four.
        let last = parts[1].count == 4 ? tail : (first / 100) * 100 + tail
        return last >= first ? first...last : first...first
    }

    /// Whether the Office's date replaces the printed one: the Office marks the dateline's date as an apparent
    /// typo, or the printed year is ``yearsOutside`` or more years outside the volume's while the Office's year is
    /// inside them.
    ///
    /// - Parameters:
    ///   - printedYear: The dateline's year (`CentralFilesClassifier.documentYear(fromDateline:)`), or `nil`.
    ///   - officeYear: The year of the Office's date, the first day the index stores for the document, or `nil`.
    ///   - volumeId: The document's volume, or `nil`.
    ///   - apparentTypo: Whether the Office marks the dateline's date as an apparent typo.
    /// - Returns: `true` where the Office's date is the document's.
    public static func officeDateWins(printedYear: Int?, officeYear: Int?, volumeId: String?,
                                      apparentTypo: Bool) -> Bool {
        if apparentTypo { return true }
        guard let printedYear, let officeYear, let years = volumeYears(volumeId), years.contains(officeYear) else {
            return false
        }
        return printedYear <= years.lowerBound - yearsOutside || printedYear >= years.upperBound + yearsOutside
    }
}
