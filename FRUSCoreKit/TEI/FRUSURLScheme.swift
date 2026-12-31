// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CrossRefDestination

/// Classified destination of a tapped in-document `<ref>` target (Session 162).
///
/// FRUS TEI ref targets come in several flavours that previously all funnelled
/// into "treat the anchor as a document ID":
/// `#d80` · `frus1964-68v20#d104` · `#d100fn2` (footnote of another document) ·
/// `#pg_313` / `frus1955-57v17#pg_313` (printed page) · `#pg_III` (a page of the front matter) ·
/// `frus1961-63v05` (a whole volume) · `http://…`.
public enum CrossRefDestination: Equatable, Sendable {
    /// A FRUS document.
    case document(volumeId: String?, documentId: String)
    /// A specific footnote inside a FRUS document (#988). `anchor` is the note's TEI `xml:id`
    /// (`d748fn3`); `documentId` is the document containing it. Navigate to the document, then
    /// reveal the note — see `DocumentBrowserEntry.footnoteAnchor`.
    case footnote(volumeId: String?, documentId: String, anchor: String)
    /// A printed page in a volume; resolve to the document that begins on it (#1503) via
    /// `PageRangeStore.document(forPage:inVolume:)`.
    case page(volumeId: String?, page: Int)
    /// A page of a volume's front matter, which the volume numbers in Roman numerals (`#pg_III`,
    /// `pg_xiv`): `page` is the number the numeral names, as `PageNumber.parse(_:)` reads a break's
    /// `@n`. A volume's Contents links its Preface, its Sources and its lists of abbreviations and
    /// persons this way, and an older volume's index cites the pages of a President's message printed
    /// before page 1 (F7, L39). ``PageLink/destination(romanPage:volumeId:onDevice:store:)`` says where
    /// it goes.
    ///
    /// Measured at corpus `216cdb764` over the 553 catalogue volumes, with a full index at version 76
    /// of the same files: 2,472 references name such a page, 1,493 of them in a Contents and 64 into
    /// another volume. Until L39 the grammar read every one as `.unresolved`, and none opened
    /// anything; with its volume on the device, all but 89 now open what begins on the page or the
    /// section it is printed in.
    case romanPage(volumeId: String?, page: Int)
    /// A page break named by its `xml:id` and by no number the grammar reads (#2075, L72): a page
    /// anchor that is neither arabic nor roman, `#pg-seq-299-chart-1`, a plate of
    /// `frus1943CairoTehran` printed with no page number. `anchor` is the break's id, which
    /// ``PageLink/destination(pageAnchor:volumeId:onDevice:store:)`` looks up.
    ///
    /// Measured at corpus `216cdb764` over the 553 catalogue volumes: 8 references name such a page,
    /// every one to that volume's two charts, which the grammar read as `.unresolved` until L72, so
    /// none opened anything.
    case pageAnchor(volumeId: String?, anchor: String)
    /// A whole volume, not a document in it (#1603): a target with no `#` that is a volume's id
    /// (`frus1961-63v05`). The id is as the target gives it, and may name a volume a host does not
    /// hold: of the 8,266 such references in the 553 catalogue volumes at corpus `deb6a04f8`,
    /// 6,997 name a catalogue volume and 1,269 a volume outside it (a microfiche supplement, or a
    /// volume not yet published).
    case volume(volumeId: String)
    /// An entry of a back-of-volume index, which a "See" reference names (`#in2`; Lane 2 of
    /// `Planning/Editors-Annotations-Followups-2026-11-08.md`). `anchor` is the `<item>`'s
    /// `xml:id`, which the serializer writes as `id="ix-in2"`. Measured at corpus `6170e4b32` over
    /// the 553 catalogue volumes: 49,799 references name such an anchor, every one inside an index
    /// division and none across volumes, 18,809 items and two `persName`s carry one, and no
    /// document's `xml:id` begins `in` and a digit, so the anchor's shape alone tells the reader
    /// to scroll within the index rather than open a document named `in2`, which until this case
    /// it tried to.
    case indexEntry(volumeId: String?, anchor: String)
    /// A non-FRUS absolute URL — open in the browser.
    case external(URL)
    /// Nothing navigable: same-document footnote/figure/table anchors, or an empty target.
    case unresolved
}

// MARK: - ReaderLink

/// What a link in the reader's page names: one of the four `frusexplorer://` links
/// `FRUSRenderNodeHTMLSerializer` writes, read back by ``FRUSURLScheme/readerLink(from:)``.
public enum ReaderLink: Equatable, Sendable {
    /// `frusexplorer://person/{ref}`: a person's `ref` as the render node carries it, without a
    /// leading `#` (`p_HK1`, or a split set's `frus1918Supp01v01#p_LR1`). The app looks it up among
    /// the document's persons, and says the person was not found when none has it.
    case person(ref: String)
    /// `frusexplorer://gloss/{ref}`: a glossary term's `ref`, without a leading `#` (`t_USSR1`).
    case gloss(ref: String)
    /// `frusexplorer://doc/{target}[/{volumeId}][?no=…&day=…]`: a `<ref>`'s verbatim `target`
    /// (`#d1`, `frus1961-63v14#pg_387`, `#d16fn2`, an `http(s)` or `mailto:` address, or a
    /// figure's video page), the `volumeId` its render node carries (the volume the target names
    /// before its `#`), and what the footnote around a page link names (#1509), or `nil` when the
    /// query names nothing. ``FRUSURLScheme/resolveCrossRefTarget(_:volumeId:)`` says where it goes.
    case crossReference(target: String, volumeId: String?, citing: PageCitationHint?)
    /// `frusexplorer://brokenref/{target}`: a dead cross-reference's verbatim `target` (#240), the
    /// key its `BrokenRefInfo` is registered under. It never navigates.
    case brokenReference(target: String)
}

// MARK: - FRUSURLScheme

/// The grammar of the reader's `frusexplorer://` links that the render pipeline writes and reads:
/// what each link names, what a TEI `<ref target>` points at, and the address of a figure's image.
/// Pure string work, so it lives in FRUSCoreKit; `FRUSURLSchemeHandler`, the WebKit side, and
/// `FigureImageLibrary` forward to it under their old names.
///
/// Version history:
///   1.0 — FRUSCoreKit, part 1: moved from `FRUSURLSchemeHandler` (`resolveCrossRefTarget`,
///          `figureHost`, `figureURL(for:)`) and `FigureImageLibrary` (`isSafeComponent`).
///          `CrossRefDestination`, this type and `resolveCrossRefTarget` are public, for FRUS
///          Explorer Light's reader
///   1.1 — Session 2026-10-05 (FRUS Explorer Light, S8a): `figureHost`, `figureURL(for:)` and
///          `isSafeComponent(_:)` are public, for its figure route
///   1.2 — Session 2026-10-06 (FRUS Explorer Light, S9b): `readerLink(from:)` and `ReaderLink`, the
///          parse of the reader's links that `FRUSURLSchemeHandler.dispatch(url:)` did in the app,
///          moved here verbatim, so a host outside the app reads each link as the app does
///   1.3 — Session 2026-10-09: #1603 — `CrossRefDestination.volume`, a reference to a whole volume,
///          which `resolveCrossRefTarget` read as a document of that name in the volume being read
///   1.4 — Session 2026-10-23 (FRUS Explorer Light, S12c): `WholeVolumeLink` and `PageLink` moved into
///          this file from the app's `FRUSURLSchemeHandler.swift`, unchanged but public and `Sendable`
///   1.5 — 2026-11-08: `CrossRefDestination.indexEntry`, an index's "See" reference (Lane 2 of the
///          editors' annotations follow-ups plan), which `resolveCrossRefTarget` read as a document
///   1.6 — 2026-11-27 (L39, F7): `CrossRefDestination.romanPage`, a page of the front matter
///          (`#pg_III`), which `resolveCrossRefTarget` read as `.unresolved`; and `PageLink` opens the
///          division that begins on a page no document holds, and a roman page
///   1.7 — 2026-11-29 (L72, #2075): `CrossRefDestination.pageAnchor`, a page break named by its id
///          (`#pg-seq-299-chart-1`), which `resolveCrossRefTarget` read as `.unresolved`; `PageLink`
///          opens the division a page is printed in where none begins on it, a break named by its id,
///          and, for a page of a volume on the device that nothing opens, `.unopenedPage`: the
///          volume's page in Browse, which says so
///   1.8 — 2026-12-30 (row L210): `PageLink.unreadPage`, for a page that the device's index couldn't be asked about
public enum FRUSURLScheme {

    /// What `url` names when it is a link in the reader's page, or `nil` when it is not one: a
    /// scheme other than `frusexplorer`, a host other than `person`, `gloss`, `doc` and `brokenref`
    /// (a `figure` URL is an image the page loads, not a link), or a `doc` or `brokenref` link with
    /// no path. A `person` or `gloss` link with no path names the empty ref, which no entry has, so
    /// the app answers it as a person or term not found, as it always has.
    ///
    /// **Decoding, exactly as the app's handler has always done it.** Foundation's `pathComponents`
    /// percent-decodes each path component once. A `person`, `gloss` or `doc` component is then
    /// decoded a second time (`removingPercentEncoding`, keeping the once-decoded value where that
    /// fails), so `%2541` reads as `A`. The serializer encodes those once, so only a ref or target
    /// that itself holds a `%` escape reads back other than as it was written. A `brokenref`
    /// component is decoded once only: the serializer encodes its target with `.alphanumerics`, and
    /// the verbatim target, `%` included, is the key its detail is registered under.
    ///
    /// A `doc` link's second component is the volume; any further one is ignored. Its query's `no`
    /// and `day` items are read by `PageCitationHint(queryItems:)`, which is `nil` when they name
    /// nothing.
    ///
    /// `nonisolated`: a pure string transformation, callable from any context.
    public nonisolated static func readerLink(from url: URL) -> ReaderLink? {
        guard url.scheme == "frusexplorer" else { return nil }
        // Decoded once, by Foundation, with the leading "/" dropped.
        let components = url.pathComponents.filter { $0 != "/" }
        // Decoded twice, as the person, gloss and doc links have always been read.
        let parts = components.map { $0.removingPercentEncoding ?? $0 }
        switch url.host {
        case "person":
            return .person(ref: parts.first ?? "")
        case "gloss":
            return .gloss(ref: parts.first ?? "")
        case "doc":
            guard let target = parts.first else { return nil }
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            return .crossReference(target: target, volumeId: parts.count >= 2 ? parts[1] : nil,
                                   citing: PageCitationHint(queryItems: query))
        case "brokenref":
            guard let target = components.first else { return nil }
            return .brokenReference(target: target)
        default:
            return nil
        }
    }

    /// Splits a raw TEI ref target into a navigable destination, normalising the
    /// quirks found across the corpus (Session 162 link audit):
    ///
    /// - `vol#anchor` prefixes override `volumeId`; bare `#anchor` keeps it.
    /// - A target with no `#` that is a volume's id (`frus1961-63v05`) is `.volume` (#1603). Any
    ///   other target with no `#` (`pg_1602`, an anchor printed without its `#`) is read as before,
    ///   as an anchor in the volume being read.
    /// - `dNNNfnM` footnote-suffixed ids resolve to the base document `dNNN`.
    /// - `inN` anchors are an index's entries (`.indexEntry`): no document's id has that shape.
    /// - `pg_313` / `pg313` / `page313` anchors resolve to a page number; a roman numeral
    ///   (`pg_XIII`, the front matter's numbering) is `.romanPage` (L39), and any other page anchor
    ///   (`pg-seq-299-chart-1`, `pg_313a`) is `.pageAnchor`, a break named by its id (#2075, L72).
    /// - Bare `fn…`/`note…`/`fig…`/`tbl…` anchors point within the current
    ///   document and are `.unresolved` (footnote popovers already cover them).
    /// - Absolute `http(s)` URLs are `.external`.
    ///
    /// `nonisolated`: a pure string transformation, callable from any context
    /// (the default-MainActor inference otherwise traps when tests call it off
    /// the main actor).
    public nonisolated static func resolveCrossRefTarget(
        _ rawTarget: String,
        volumeId: String?
    ) -> CrossRefDestination {
        let target = rawTarget.trimmingCharacters(in: .whitespaces)
        // `mailto:` alongside http(s): the corpus carries 16 of them (e.g. the front matter's
        // "mailto:history@state.gov"). Without this they fell through to the document branch and
        // were looked up as a document id, so the contact link did nothing at all.
        if target.hasPrefix("http://") || target.hasPrefix("https://")
            || target.hasPrefix("mailto:") {
            return URL(string: target).map { .external($0) } ?? .unresolved
        }

        var vol = volumeId
        var anchor = target
        if let hash = target.firstIndex(of: "#") {
            let prefix = String(target[..<hash])
            if !prefix.isEmpty { vol = prefix }
            anchor = String(target[target.index(after: hash)...])
        } else if isVolumeId(target) {
            // #1603: until this, a whole-volume target fell through to the last line below and was
            // read as a document named `frus1961-63v05` in the volume being read, which no volume
            // has, so the link did nothing.
            return .volume(volumeId: target)
        }
        guard !anchor.isEmpty else { return .unresolved }

        let lower = anchor.lowercased()
        if lower.hasPrefix("pg") || lower.hasPrefix("page") {
            let digits = anchor.drop { !$0.isNumber }
            if !digits.isEmpty, digits.allSatisfy(\.isNumber), let page = Int(digits) {
                return .page(volumeId: vol, page: page)
            }
            // F7 (L39): a page of the front matter, whose numeral the index read from the break's
            // `@n` as this reads it from the anchor. Until L39 the Contents' Preface line was nothing.
            if let page = romanPage(ofAnchor: lower) {
                return .romanPage(volumeId: vol, page: page)
            }
            // #2075 (L72): any other page anchor is a break named by its id, which the index looks
            // up: `frus1943CairoTehran`'s charts (`#pg-seq-299-chart-1`). Until L72 it was nothing.
            return .pageAnchor(volumeId: vol, anchor: anchor)
        }
        if lower.hasPrefix("fn") || lower.hasPrefix("note")
            || lower.hasPrefix("fig") || lower.hasPrefix("tbl") {
            return .unresolved
        }
        // An index's "See" reference: `in` and digits, the whole anchor. Measured over every
        // document `xml:id` in the 553 catalogue volumes at `6170e4b32`: none has this shape, and
        // all 18,809 items that do sit in an index division. Before this the reader opened a
        // document named `in2`, which no volume has, and said so.
        if anchor.wholeMatch(of: /in\d+/) != nil {
            return .indexEntry(volumeId: vol, anchor: anchor)
        }
        // #988: a footnote anchor names the note, not just its document. 16,921 corpus references
        // target a note's xml:id and 90.8% of them point into a DIFFERENT document, so dropping
        // the suffix landed the reader at the head of a document they had not been reading with no
        // indication which note was meant.
        //
        // The prefix is widened from the old `d\d+[A-Za-z]?` to `.*d\d+[A-Za-z]?`, and the suffix
        // from `fn\d+` to `fn[\w-]*`, because 33 corpus references carry a section-prefixed or
        // symbol-suffixed note id — `cr_d6fn4`, `es_d2fn1`, `ni_d4fn4`, `d705fn-sym1`. Those missed
        // the old pattern, fell through to the bare `.document(documentId: anchor)` below, and made
        // the app try to open a document named after a footnote. Measured: the widened rule routes
        // all 33 to a document id that exists in the same volume (`cr_d6`, `d705`, …).
        //
        // Anchored on `d\d+` rather than on any `fn` so a document id that merely contains "fn"
        // cannot be split — measured over every document `xml:id` in the shippable corpus, this
        // pattern captures 0 of 314,571.
        if let match = anchor.wholeMatch(of: /(.*d\d+[A-Za-z]?)fn[\w-]*/) {
            return .footnote(volumeId: vol, documentId: String(match.1), anchor: anchor)
        }
        return .document(volumeId: vol, documentId: anchor)
    }

    /// Whether `token` has the form of a volume's id: `frus` and then a digit, the year every
    /// volume id opens with (`frus1861`, `frus1969-76v41`, `frus1958-60v15-16mSupp1`).
    ///
    /// Measured at corpus `deb6a04f8` over every `<ref target>` with no `#` in the 553 catalogue
    /// volumes: all 8,266 that name a volume have this form, the three that do not (`pg_1602`,
    /// `pg_1743` twice) are page anchors printed without their `#`, and no division's `xml:id`
    /// in those volumes begins `frus`, so no document is read as a volume.
    nonisolated static func isVolumeId(_ token: String) -> Bool {
        guard token.hasPrefix("frus") else { return false }
        return token.dropFirst(4).first?.isASCII == true && token.dropFirst(4).first?.isNumber == true
    }

    /// The number a page anchor's roman numeral names (L39): `pg` or `page`, an optional `_`, and
    /// letters `PageNumber.parse(_:)` reads as a roman numeral (`pg_xiii` is 13); `nil` for any other
    /// anchor (`pg_313a`, `pg_`). The index read each break's `@n` (`XIII`, `[XIV]`) through the same
    /// parse, so the number is the one `page_ranges` and `division_start_pages` store the page under.
    ///
    /// - Parameter lowercasedAnchor: The anchor after its `#`, lowercased, as the grammar tests it.
    nonisolated static func romanPage(ofAnchor lowercasedAnchor: String) -> Int? {
        var numeral = Substring(lowercasedAnchor)
        if numeral.hasPrefix("page") {
            numeral = numeral.dropFirst(4)
        } else if numeral.hasPrefix("pg") {
            numeral = numeral.dropFirst(2)
        } else {
            return nil
        }
        if numeral.hasPrefix("_") { numeral = numeral.dropFirst() }
        // The letters first, so that nothing else reaches the parse, which logs what it cannot read.
        guard !numeral.isEmpty, numeral.allSatisfy({ "ivxlcdm".contains($0) }),
              case .roman(let page) = PageNumber.parse(String(numeral)) else { return nil }
        return page
    }

    /// The host of a figure image's URL: `frusexplorer://figure/{volumeId}/{fileName}`.
    nonisolated public static let figureHost = "figure"

    /// The URL the reader's page names `image` by, or `nil` when its volume is unknown or its
    /// name is no file name — in which case the page prints the placeholder.
    nonisolated public static func figureURL(for image: FigureImageName) -> URL? {
        guard let volumeId = image.volumeId, let fileName = image.fileName,
              isSafeComponent(volumeId) else { return nil }
        var components = URLComponents()
        components.scheme = "frusexplorer"
        components.host = figureHost
        components.path = "/\(volumeId)/\(fileName)"
        return components.url
    }

    /// Whether `component` can be one path component: a volume id or an image's file name. A
    /// value holding a separator, or naming the folder itself or its parent, is refused, so
    /// neither a volume's markup nor a `frusexplorer://figure/` URL can reach outside the folder.
    nonisolated public static func isSafeComponent(_ component: String) -> Bool {
        !component.isEmpty && component != "." && component != ".."
            && !component.contains("/") && !component.contains("\\") && !component.contains("\0")
    }
}

// MARK: - WholeVolumeLink

/// Where a cross-reference to a whole volume goes (#1603): `CrossRefDestination.volume`, decided
/// once for the reader on iPhone and iPad (`DocumentView`) and the reader on the Mac
/// (`MacDocumentView`), so the two cannot come to disagree.
///
/// Version history:
///   1.0 — Session 2026-10-09: #1603
///   1.1 — Session 2026-10-23 (FRUS Explorer Light, S12c): moved here from the app's
///          `FRUSURLSchemeHandler.swift`, unchanged but public and `Sendable`
public enum WholeVolumeLink: Equatable, Sendable {
    /// The volume's page in Browse. The catalogue holds the volume; the page offers the download
    /// when the volume is not on the device.
    case browse(volumeId: String)
    /// The volume's page on history.state.gov. The catalogue does not hold it: a microfiche
    /// supplement, or a volume not yet published.
    case web(URL)

    /// Where a link to `volumeId` goes, or `nil` when the id can name neither.
    ///
    /// - Parameters:
    ///   - volumeId: The volume the reference names, as its target gives it.
    ///   - inCatalogue: Whether the app's catalogue holds that volume.
    public static func destination(for volumeId: String, inCatalogue: Bool) -> WholeVolumeLink? {
        if inCatalogue { return .browse(volumeId: volumeId) }
        return FRUSCanonicalURL.volumeURL(volumeId: volumeId).map { .web($0) }
    }
}

// MARK: - PageLink

/// Where a link to a printed page goes (#1766): `CrossRefDestination.page`, decided once for the
/// reader on iPhone and iPad (`DocumentView`) and the reader on the Mac (`MacDocumentView`), as
/// ``WholeVolumeLink`` is for a link to a whole volume, so the two cannot come to disagree.
///
/// - **A volume on the device** answers from its own page index
///   (`PageRangeStore.document(forPage:inVolume:citing:)`), as every page link did before #1766: the
///   document the page names, and of several the one the link's footnote names (#1509).
/// - **A page of it no document holds** opens the division that begins on it (F7, L39;
///   `PageRangeStore.divisions(startingOn:inVolume:)`, the rows index version 76 stores), the
///   outermost of several, by its id, as Browse opens a front-matter section: the Index a volume's
///   Contents links to (`frus1961-63v06`'s `#pg_315`), a compilation's or a chapter's title page, a
///   referral to another volume. The page index comes first, so every link that opened a document
///   still opens it, the one its stored edge names. Measured at corpus `216cdb764` over the 553
///   catalogue volumes with a full index at version 76: of 3,056 references to an arabic page that
///   named no document with the volume on the device, 2,594 now open a division, 761 of the 813 in a
///   Contents among them; of the 48,608 into another volume from a document's text and notes, the
///   population L6 measured, 626 named no document and 432 of them now open a division, 200 a
///   compilation's title page.
/// - **A page of it no division begins on** opens the division it is printed in, the innermost
///   with an `xml:id` around its break (#2075, L72; `PageRangeStore.divisions(printing:inVolume:)`,
///   the rows index version 77 stores): the Index's second page (`frus1951v04p1`'s Contents line
///   for the Index of part 2, `#pg_1875`, whose heading is on [1874]), a list of sources past its
///   first page, a chapter's page no document is printed on.
/// - **A page of the front matter**, numbered in Roman numerals (`CrossRefDestination.romanPage`,
///   L39), is ``destination(romanPage:volumeId:onDevice:store:)``'s: the volume's page index has no
///   arabic answer for it, and the bundled map lists none. **A break named by its id**
///   (`CrossRefDestination.pageAnchor`, #2075) is ``destination(pageAnchor:volumeId:onDevice:store:)``'s.
/// - **A volume not on the device** answers from the bundled page map (`CitedPageMap`, A18b) where
///   the map lists the page. An entry is what that page index answers over a full index of the
///   build's corpus, and the facts beside it are what the tie-break reads, so the tap names the
///   document a device holding the volume would open. The reader opens it as it opens a link to a
///   document of a volume not on the device: it offers the download.
/// - **A volume on the device whose page index names nothing**, no document and no division, answers
///   from the map too. That is a volume downloaded and not yet indexed — the one the alert's Download
///   Volume has just fetched, whose document links already open — or a copy that prints the page
///   where the build's corpus does not.
/// - **A page of a volume on the device whose index can't be read** (row L210) answers from the map as
///   well, and where the map lists nothing it opens the volume's page in Browse
///   (``unreadPage(volumeId:page:)``), which says that the app couldn't read what's on the page. It read
///   as a page that nothing is printed on until then.
/// - **A page of a volume on the device that nothing names** — a page the volume does not print, a
///   blank page between its parts — opens the volume's page in Browse (``unopenedPage(volumeId:page:)``,
///   #2075, L72), which says, in words for a downloaded volume, that the page could not be opened.
///   Until L72 it opened nothing. Measured at corpus `216cdb764` over the 553 catalogue volumes, of
///   the 559 page links L39 left opening nothing with their volume on the device: 382 open what holds
///   their page with index version 77 (332 a division that prints it, 42 the document a misprinted
///   break names and 8 a chart's document), and 177 open the volume's page (33 to a page the volume
///   does not print, 94 to one printed outside every division, 50 to a blank page between two
///   documents of a chapter or a compilation).
/// - **A page the map does not list, of a volume not on the device** — the first page of a
///   compilation cited with "ff.", an end of a range across documents, a page that names no
///   document, a page of a volume outside the catalogue, or any page when the bundled map cannot be
///   read — opens the volume, as a link to the whole volume does (``WholeVolumeLink``): its page in
///   Browse, which says that the volume is not downloaded and names the page the link was to, or
///   history.state.gov's page for a volume outside the catalogue.
///
/// A tap reads the link as one page. The link carries no printed form, so rule C's "ff." and ranges
/// across documents, which the index leaves on the volume
/// (`PageSpanResolver.citedDocument(inVolume:page:form:citing:map:)`), are read here as the page they
/// name, as the page index has always read them for a volume on the device. The map lists such a
/// page only when another reference cites it in a form rule C resolves.
///
/// **Measured** at corpus `6170e4b32` (L6, 2026-10-22), over the 48,577 live references to a page of
/// another volume in the rows a full index holds (and 27 the index marks broken, which the reader
/// draws as dead links): with the volume not on the device, the map names a document for 33,329
/// (68.6%) — 27,437 single pages, 2,088 and 1,670 ends of ranges, 2,134 "ff." — and 15,248 open the
/// volume: 8,499 "ff.", 6,522 ends of ranges across documents, and 227 single pages naming nothing.
/// For all 29,391 rows rule C resolves, the tap names the document the index stores; for all
/// 33,329, it names the document a device holding the volume opens (a full index of the same files,
/// at version 71). None of the 48,577 is into a volume outside the catalogue.
///
/// Version history:
///   1.0 — Session 2026-10-22 (L6): #1766
///   1.1 — Session 2026-10-23 (FRUS Explorer Light, S12c): moved here from the app's
///          `FRUSURLSchemeHandler.swift`, unchanged but public and `Sendable`, so FRUS Explorer Light sends a page
///          link where both readers do, with the volumes its index holds as the device's
///   1.2 — 2026-11-27 (L39, F7): a page of a volume on the device that no document holds opens the
///          division that begins on it, and ``destination(romanPage:volumeId:onDevice:store:)`` is where
///          a page of the front matter goes; `volume`'s `page` is `nil` for a page Browse cannot name
///   1.3 — 2026-11-29 (L72, #2075): where no division begins on a page, the division that prints it;
///          ``destination(pageAnchor:volumeId:onDevice:store:)`` for a break a link names by its id;
///          and for a page of a volume on the device that nothing opens, ``unopenedPage(volumeId:page:)``
///          where the destination was `nil`, so every page link now goes somewhere
///   1.4 — 2026-11-29 (L72, #2074, the owner's answer "Into L72"): a Contents line's link (`fromContents:`)
///          opens a document that begins on its page, else the outermost division that begins there, before
///          a document the page is printed in
///   1.5 — 2026-12-07 (L113, #2107): ``printedPage(inCatalogue:volumeFile:)``, the page on history.state.gov
///          that the volume's page in Browse offers when a link opens it
///   1.6 — 2026-12-30 (row L210): ``unreadPage(volumeId:page:)``, where the device's index couldn't be read or isn't open,
///          for which the destination was ``unopenedPage(volumeId:page:)``
public enum PageLink: Equatable, Sendable {
    /// The document the page names, or, on a page no document holds, the division that begins on it
    /// (L39), else the division the page is printed in (#2075, L72), which the reader opens by its id
    /// as Browse opens a front-matter section. The reader opens it as a link to that document: a
    /// volume not on the device offers its download.
    case document(volumeId: String, documentId: String)
    /// The volume, as a link to the whole volume opens it, for a page of it the reader cannot name a
    /// document on without the volume. `page` is the page the link was to, which Browse names, or
    /// `nil` for a page of the front matter's roman numbering, which Browse does not (L39).
    case volume(volumeId: String, page: Int?)
    /// The volume's page in Browse, for a page of a volume on the device that nothing opens (#2075,
    /// L72): no document of the volume's index names it, no division begins on it or prints it, no
    /// break is named by it and the bundled map lists it under no document — a page the volume does
    /// not print, or a blank page between its parts. Browse says the page could not be opened, in
    /// words for a downloaded volume. `page` is the page as the link names it (`1875`, `XLIV`), or
    /// `nil` for a break the link names by its id alone. Until L72 such a link opened nothing.
    case unopenedPage(volumeId: String, page: String?)
    /// The volume's page in Browse, for a page of a volume on the device that the app couldn't ask its index about, since the
    /// index can't be read or isn't open (row L210). Browse says so. ``unopenedPage(volumeId:page:)`` says that nothing the
    /// app can open is printed on the page, which nobody knows here. `page` is the page as that case names it.
    case unreadPage(volumeId: String, page: String?)

    /// Where a link to `page` of `volumeId` goes: a document or division of the volume, the volume
    /// itself when it is not on the device, or, when it is and nothing opens the page, the volume's
    /// page in Browse (``unopenedPage(volumeId:page:)``, #2075).
    ///
    /// - Parameters:
    ///   - page: The arabic page number the link names.
    ///   - volumeId: The volume the page is in.
    ///   - citing: What the link's footnote names (`PageCitationHint`), or `nil` for a link outside
    ///     every footnote.
    ///   - onDevice: Whether the volume is on the device.
    ///   - deviceDocument: What the device's page index answers for the page with `citing`, read
    ///     only when `onDevice` is true.
    ///   - deviceDivision: The outermost division the device's index says begins on the page (L39),
    ///     else the innermost one that prints it (#2075), read only when `onDevice` is true and
    ///     `deviceDocument` is `nil`.
    ///   - map: The bundled page map, or `nil` when it cannot be read.
    public static func destination(page: Int, volumeId: String, citing: PageCitationHint?, onDevice: Bool,
                                   deviceDocument: String?, deviceDivision: String? = nil,
                                   map: CitedPageMap?) -> PageLink {
        if onDevice, let deviceDocument {
            return .document(volumeId: volumeId, documentId: deviceDocument)
        }
        // F7 (L39): a page no document holds — the Index's first page, a chapter's title page; and
        // since #2075 (L72) a page a division prints past its first, the Index's second page.
        if onDevice, let deviceDivision {
            return .document(volumeId: volumeId, documentId: deviceDivision)
        }
        // As one page: the documents the map lists on it, and the footnote's tie-break among several.
        if let map, let documentId = PageSpanResolver.citedDocument(inVolume: volumeId, page: page, form: .single,
                                                                    citing: citing, map: map) {
            return .document(volumeId: volumeId, documentId: documentId)
        }
        return onDevice ? .unopenedPage(volumeId: volumeId, page: String(page))
                        : .volume(volumeId: volumeId, page: page)
    }

    /// ``destination(page:volumeId:citing:onDevice:deviceDocument:deviceDivision:map:)``, asking
    /// `store` for a volume on the device — the document its page index names, then the division
    /// that begins on the page, then the division that prints it (#2075) — and reading `map`
    /// wherever those name nothing. All are read off the main actor: the map's first read decodes the
    /// bundled file.
    ///
    /// A **Contents line** names what begins on its page (#2074, L72): a document that begins there, else
    /// the outermost division that begins there, before a document the page is printed in. 405 Contents
    /// lines of the 553 catalogue volumes name a division that begins part-way down a page another
    /// document runs onto (`frus1907p1`'s line for the trade-marks agreement links `#pg_305`, where
    /// chapter `ch69` begins below the end of d261), and opened that document. A citation's link opens
    /// the page index's answer first, as the edge the index stored for it did (#1509); the index stores
    /// no edge for a Contents line, so no count moves.
    ///
    /// **Where the index can't be read** (row L210), the map still answers for a citation's link: the document it lists is
    /// the one that the index of a volume like this one names, and it opens from the volume's file. It doesn't answer for a
    /// Contents line, which names what begins on its page, since the map can list a document that only runs onto it.
    ///
    /// - Parameters:
    ///   - store: The device's page index, or `nil` when it is not open; a volume on the device then
    ///     answers from the map alone.
    ///   - map: Reads the bundled page map (`CitedPageMapStore.shared` in the readers); not read when
    ///     the page index names a document or a division.
    ///   - fromContents: Whether the link is a line of the volume's own Contents
    ///     (`VolumeStructure.isContents(sectionId:)` of the section the reader shows).
    public static func destination(page: Int, volumeId: String, citing: PageCitationHint?, onDevice: Bool,
                                   store: PageRangeStore?,
                                   map: @Sendable () -> CitedPageMap?,
                                   fromContents: Bool = false) async -> PageLink {
        let held = onDevice ? await read(from: store) { store in
            try await documentOrDivision(onPage: page, of: volumeId, citing: citing, in: store, fromContents: fromContents)
        } : .nothing
        if case .found(let documentId) = held { return .document(volumeId: volumeId, documentId: documentId) }
        if case .unread = held, fromContents { return .unreadPage(volumeId: volumeId, page: String(page)) }
        return destination(page: page, volumeId: volumeId, citing: citing, onDevice: onDevice,
                           deviceDocument: nil, map: map()).unread(held)
    }

    /// What the device's index names on an arabic page, in the order a link of its kind asks: the document or division it
    /// opens, or `nil` where the page names none.
    private static func documentOrDivision(onPage page: Int, of volumeId: String, citing: PageCitationHint?,
                                           in store: PageRangeStore, fromContents: Bool) async throws -> String? {
        if fromContents {
            if let claimants = try await store.documents(forPage: page, inVolume: volumeId),
               claimants.claim == .begins, let first = claimants.documents.first {
                return first.documentId
            }
            if let division = try await store.divisions(startingOn: .arabic(page), inVolume: volumeId).first {
                return division
            }
        }
        if let document = try await store.document(forPage: page, inVolume: volumeId, citing: citing) { return document }
        if let division = try await store.divisions(startingOn: .arabic(page), inVolume: volumeId).first { return division }
        return try await store.divisions(printing: .arabic(page), inVolume: volumeId).first
    }

    /// What asking the device's index about a page came to.
    private enum Read {
        /// The document or division it names.
        case found(String)
        /// It names nothing, or the volume isn't on the device and wasn't asked about.
        case nothing
        /// The index isn't open, or couldn't be read.
        case unread

        /// The document or division, where it names one.
        var document: String? {
            if case .found(let documentId) = self { return documentId }
            return nil
        }
    }

    /// Asks `store` by `question`, and tells an index that has nothing from one that can't be read, which it notes in the
    /// log (row L210).
    private static func read(from store: PageRangeStore?,
                             _ question: (PageRangeStore) async throws -> String?) async -> Read {
        guard let store else { return .unread }
        do {
            guard let documentId = try await question(store) else { return .nothing }
            return .found(documentId)
        } catch {
            FailureCause.note(error, "Finding what a link’s page holds")
            return .unread
        }
    }

    /// This destination, but for ``unopenedPage(volumeId:page:)`` where the index gave no answer (`held`): then nobody knows
    /// that the page holds nothing.
    private func unread(_ held: Read) -> PageLink {
        guard case .unread = held, case .unopenedPage(let volumeId, let page) = self else { return self }
        return .unreadPage(volumeId: volumeId, page: page)
    }

    /// Where a link to `page` of `volumeId`'s front matter, numbered in Roman numerals, goes
    /// (`CrossRefDestination.romanPage`, F7, L39). A volume not on the device opens as a link to the
    /// whole volume does, naming no page: Browse names a page by its arabic number, and the bundled
    /// map lists none of the front matter's. A page of a volume on the device that names nothing
    /// opens the volume's page in Browse, naming the page in Roman numerals (#2075).
    ///
    /// - Parameters:
    ///   - page: The number the page's numeral names (`pg_III` is 3).
    ///   - volumeId: The volume the page is in.
    ///   - onDevice: Whether the volume is on the device.
    ///   - deviceDocument: What the device's index answers for the page
    ///     (`PageRangeStore.document(forRomanPage:inVolume:)`, then the division that prints it),
    ///     read only when `onDevice` is true.
    public static func destination(romanPage page: Int, volumeId: String, onDevice: Bool,
                                   deviceDocument: String?) -> PageLink {
        guard onDevice else { return .volume(volumeId: volumeId, page: nil) }
        return deviceDocument.map { .document(volumeId: volumeId, documentId: $0) }
            ?? .unopenedPage(volumeId: volumeId, page: romanNumeral(page))
    }

    /// ``destination(romanPage:volumeId:onDevice:deviceDocument:)``, asking `store` for a volume on
    /// the device: a document that begins on the page, else the outermost division that begins on
    /// it (the Preface a volume's Contents links to as `#pg_III`), else the document or section the
    /// page is printed in (``PageSpanResolver/romanPageDocument(rows:divisions:)``), else the division
    /// that prints it (a list of sources past its first page, #2075).
    ///
    /// - Parameter store: The device's index, or `nil` when it is not open, when the app can't say what a
    ///   page of a volume on the device names (``unreadPage(volumeId:page:)``, row L210).
    public static func destination(romanPage page: Int, volumeId: String, onDevice: Bool,
                                   store: PageRangeStore?) async -> PageLink {
        let held = onDevice ? await read(from: store) { store in
            if let document = try await store.document(forRomanPage: page, inVolume: volumeId) { return document }
            return try await store.divisions(printing: .roman(page), inVolume: volumeId).first
        } : .nothing
        return destination(romanPage: page, volumeId: volumeId, onDevice: onDevice, deviceDocument: held.document)
            .unread(held)
    }

    /// Where a link to the page break whose `xml:id` is `anchor` goes (`CrossRefDestination.pageAnchor`,
    /// #2075, L72): with the volume on the device, what holds the break — the document a plate is
    /// printed in (`frus1943CairoTehran`'s `#pg-seq-299-chart-1`, in d225), or the division a break
    /// no document holds is printed in — else the volume's page in Browse, naming no page. A volume
    /// not on the device opens as a link to the whole volume does: the map lists no break by its id.
    ///
    /// - Parameters:
    ///   - anchor: The break's `xml:id`.
    ///   - volumeId: The volume the break is in.
    ///   - onDevice: Whether the volume is on the device.
    ///   - deviceHolder: What the device's index says holds the break
    ///     (`PageRangeStore.holder(ofPageBreak:inVolume:)`), read only when `onDevice` is true.
    public static func destination(pageAnchor anchor: String, volumeId: String, onDevice: Bool,
                                   deviceHolder: String?) -> PageLink {
        guard onDevice else { return .volume(volumeId: volumeId, page: nil) }
        return deviceHolder.map { .document(volumeId: volumeId, documentId: $0) }
            ?? .unopenedPage(volumeId: volumeId, page: nil)
    }

    /// ``destination(pageAnchor:volumeId:onDevice:deviceHolder:)``, asking `store` for a volume on
    /// the device.
    ///
    /// - Parameter store: The device's index, or `nil` when it is not open, when the app can't say what
    ///   holds a break of a volume on the device (``unreadPage(volumeId:page:)``, row L210).
    public static func destination(pageAnchor anchor: String, volumeId: String, onDevice: Bool,
                                   store: PageRangeStore?) async -> PageLink {
        let held = onDevice ? await read(from: store) { store in
            try await store.holder(ofPageBreak: anchor, inVolume: volumeId)
        } : .nothing
        return destination(pageAnchor: anchor, volumeId: volumeId, onDevice: onDevice, deviceHolder: held.document)
            .unread(held)
    }

    /// The printed page on history.state.gov (``FRUSCanonicalURL/pageURL(volumeId:page:)``) that the
    /// volume's page in Browse offers when this link opens it (#2107, L113), or `nil` where it offers
    /// none. The site answers for a page its copy of the volume prints, and with a 404 for any other.
    ///
    /// - **A page of a volume not on the device** (``volume(volumeId:page:)``) that the bundled map
    ///   does not list: its page. The editors cite a page their volume prints: at corpus `e971439bc`,
    ///   of the 173,924 links in the 553 catalogue volumes' text to an arabic page of another of them,
    ///   173,906 name a page that volume prints and 18 one it does not. A page of the front matter
    ///   names no page here (`page` is `nil`), so it is offered none, as Browse names none.
    /// - **A page of a volume on the device that nothing opens** (``unopenedPage(volumeId:page:)``):
    ///   its page only where the device's copy prints it (``volume(atFile:printsPage:)``). Of the 177
    ///   such links L72 counted, 33 name a page the volume does not print, which the site answers 404;
    ///   the others, a page printed outside every division and a blank page between two documents, it
    ///   shows. A break named by its id alone names no page, so it is offered none. A page that the app
    ///   couldn't ask its index about (``unreadPage(volumeId:page:)``, row L210) is offered by the same rule,
    ///   which reads the volume's file.
    /// - **A volume outside the catalogue**, which the reader opens on the site as a link to the whole
    ///   volume does, and a side-loaded volume, which the site may not have: none. At that corpus 9 page
    ///   links name a volume outside the catalogue, and none a page the site has: 6 to pages
    ///   `frus1900-18Index` does not print, 3 to volumes it does not publish (`frus1888`,
    ///   `frus1873p2v2`), each answered 404 on 2026-12-07.
    /// - **A document or a division** opens in the reader: none.
    ///
    /// - Parameters:
    ///   - inCatalogue: Whether the app's catalogue publishes the volume: its manifest lists it, and it
    ///     was not side-loaded.
    ///   - volumeFile: The device's copy of the volume, read only for a page of a volume on the device
    ///     that nothing opens; `nil` where it has none.
    public func printedPage(inCatalogue: Bool, volumeFile: URL?) async -> URL? {
        guard inCatalogue else { return nil }
        switch self {
        case .document:
            return nil
        case .volume(let volumeId, let page):
            return page.flatMap { FRUSCanonicalURL.pageURL(volumeId: volumeId, page: String($0)) }
        case .unopenedPage(let volumeId, let page), .unreadPage(let volumeId, let page):
            guard let page, let volumeFile, let url = FRUSCanonicalURL.pageURL(volumeId: volumeId, page: page),
                  Self.volume(atFile: volumeFile, printsPage: page) else { return nil }
            return url
        }
    }

    /// Whether the volume whose source file is at `url` prints `page` (`315`, `XLIV`): whether it holds
    /// the break whose `xml:id` is `pg_` and the page, the break the site's address names. Read as bytes,
    /// mapped, with no parse; `false` where the file cannot be read.
    public static func volume(atFile url: URL, printsPage page: String) -> Bool {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return false }
        return ["\"", "'"].contains { quote in
            data.range(of: Data("xml:id=\(quote)pg_\(page)\(quote)".utf8)) != nil
        }
    }

    /// `page` in upper-case Roman numerals, as the volumes print their front matter's pages and
    /// name them in their ids (`pg_XLIV`): `44` is `XLIV`. `""` for a page below 1.
    public static func romanNumeral(_ page: Int) -> String {
        let numerals: [(Int, String)] = [(1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"),
                                         (90, "XC"), (50, "L"), (40, "XL"), (10, "X"), (9, "IX"),
                                         (5, "V"), (4, "IV"), (1, "I")]
        var rest = page
        var out = ""
        for (value, numeral) in numerals {
            while rest >= value {
                out += numeral
                rest -= value
            }
        }
        return out
    }
}
