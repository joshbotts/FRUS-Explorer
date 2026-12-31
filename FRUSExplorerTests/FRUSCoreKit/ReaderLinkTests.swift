// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - ReaderLinkTests

/// The reader's `frusexplorer://` links read back by the kit (`FRUSURLScheme.readerLink(from:)`),
/// as the app's `FRUSURLSchemeHandler.dispatch(url:)` has always read them, so FRUS Explorer Light
/// follows every link the serializer writes with the app's own parse.
///
/// Version history:
///   1.0 — Session 2026-10-06 (FRUS Explorer Light, S9b): initial implementation
///   1.1 — Session 2026-10-09: #1603 — a whole-volume link in the table and the round trip, and, in
///          Xcode, where the app sends one (`WholeVolumeLink`)
///   1.2 — Session 2026-10-22 (L6): #1766 — in Xcode, where the app sends a page link (`PageLink`):
///          into a volume not on the device, the document the bundled page map names, or the volume
///   1.3 — Session 2026-10-23 (FRUS Explorer Light, S12c): where a whole-volume link and a page link
///          go are kit tests, run by `swift test` too, since `WholeVolumeLink` and `PageLink` moved
///          into the kit; they read a link's target with the kit's `FRUSURLScheme`, which the
///          handler's `resolveCrossRefTarget` forwards to
///   1.4 — 2026-11-27 (L39, F7): a page of the front matter's link in the table; the grammar reads its
///          roman numeral, and a page no document holds opens the division that begins on it
@Suite("FRUSCoreKit — the reader's links read back")
struct ReaderLinkTests {

    /// A page link's hint: the document numbers and the days (month, day, year) its footnote names.
    private static func hint(_ numbers: [String], _ days: [(Int, Int, Int?)] = []) -> PageCitationHint {
        PageCitationHint(documentNumbers: numbers, days: days.map { .init(month: $0.0, day: $0.1, year: $0.2) })
    }

    /// The figure video's page, in `FigureFixtures.appendix1`'s volume.
    private static let videoPage = "https://history.state.gov/historicaldocuments/frus1917-72PubDipv06/appendix-1"

    /// Hrefs as the serializer writes them (a query's `&amp;` is the page's markup; the URL has
    /// `&`), with what each names. The person, gloss and doc hrefs encode with `.urlPathAllowed`
    /// (a doc component with `/` and `:` too), the brokenref hrefs with `.alphanumerics`.
    static let table: [(href: String, link: ReaderLink?)] = [
        ("frusexplorer://person/p_HK1", .person(ref: "p_HK1")),
        // A split set's person: its ref names the volume that lists it.
        ("frusexplorer://person/frus1918Supp01v01%23p_LR1", .person(ref: "frus1918Supp01v01#p_LR1")),
        ("frusexplorer://gloss/t_USSR1", .gloss(ref: "t_USSR1")),
        ("frusexplorer://doc/%23d1", .crossReference(target: "#d1", volumeId: nil, citing: nil)),
        ("frusexplorer://doc/d42/frus1969-76v02",
         .crossReference(target: "d42", volumeId: "frus1969-76v02", citing: nil)),
        ("frusexplorer://doc/%23d16fn2", .crossReference(target: "#d16fn2", volumeId: nil, citing: nil)),
        // A whole volume (#1603): the target is the volume's id, and no component follows it.
        ("frusexplorer://doc/frus1961-63v05", .crossReference(target: "frus1961-63v05", volumeId: nil, citing: nil)),
        ("frusexplorer://doc/frus1961-63v14%23pg_387/frus1961-63v14?day=8-17-1888",
         .crossReference(target: "frus1961-63v14#pg_387", volumeId: "frus1961-63v14",
                         citing: hint([], [(8, 17, 1888)]))),
        ("frusexplorer://doc/%23pg_683?no=497&day=8-17-1888",
         .crossReference(target: "#pg_683", volumeId: nil, citing: hint(["497"], [(8, 17, 1888)]))),
        // A Contents line for the Preface: a page of the front matter, numbered in Roman numerals (L39).
        ("frusexplorer://doc/%23pg_III", .crossReference(target: "#pg_III", volumeId: nil, citing: nil)),
        // A query that names nothing is no hint: nil, as `PageCitationHint(queryItems:)` returns.
        ("frusexplorer://doc/%23pg_683?retry=1", .crossReference(target: "#pg_683", volumeId: nil, citing: nil)),
        ("frusexplorer://doc/%23pg_683?no=&day=13", .crossReference(target: "#pg_683", volumeId: nil, citing: nil)),
        // An external target, and a figure's video page: one component, its '/' and ':' encoded.
        ("frusexplorer://doc/http%3A%2F%2Fwould.be", .crossReference(target: "http://would.be", volumeId: nil, citing: nil)),
        ("frusexplorer://doc/mailto%3Ahistory@state.gov",
         .crossReference(target: "mailto:history@state.gov", volumeId: nil, citing: nil)),
        ("frusexplorer://doc/https%3A%2F%2Fhistory.state.gov%2Fhistoricaldocuments%2Ffrus1917-72PubDipv06%2Fappendix-1",
         .crossReference(target: videoPage, volumeId: nil, citing: nil)),
        // A third component is ignored, as dispatch ignored it.
        ("frusexplorer://doc/d42/frus1969-76v02/d43",
         .crossReference(target: "d42", volumeId: "frus1969-76v02", citing: nil)),
        // A dead reference: `.alphanumerics` encodes '#' and '_' alike; both spellings read the same.
        ("frusexplorer://brokenref/%23pg%5F700", .brokenReference(target: "#pg_700")),
        ("frusexplorer://brokenref/%23pg_700", .brokenReference(target: "#pg_700")),
        ("frusexplorer://brokenref/frus1877%23pg%5F1077", .brokenReference(target: "frus1877#pg_1077")),
        // `%25` in a ref: a person, gloss or doc component is decoded twice, a brokenref once.
        ("frusexplorer://person/p%2541", .person(ref: "pA")),
        ("frusexplorer://gloss/t%25", .gloss(ref: "t%")),
        ("frusexplorer://doc/%2523d1", .crossReference(target: "#d1", volumeId: nil, citing: nil)),
        ("frusexplorer://brokenref/p%2541", .brokenReference(target: "p%41")),
        // No path: a person or gloss link names the empty ref; a doc or brokenref link names nothing.
        ("frusexplorer://person/", .person(ref: "")),
        ("frusexplorer://gloss", .gloss(ref: "")),
        ("frusexplorer://doc/", nil),
        ("frusexplorer://doc?no=497", nil),
        ("frusexplorer://brokenref/", nil),
        // Not a link: a figure's image, an unknown host, another scheme.
        ("frusexplorer://figure/frus1946v01/figure_1162.png", nil),
        ("frusexplorer://noop", nil),
        ("frusexplorer://volume/frus1969-76v02", nil),
        ("https://history.state.gov/historicaldocuments/frus1969-76v02/d42", nil),
        ("http://person/p_HK1", nil),
    ]

    @Test("Each href the serializer writes names the link the app's handler has always read from it, and anything else names none")
    func eachHrefNamesItsLink() throws {
        for (href, expected) in Self.table {
            let url = try #require(URL(string: href), "\(href) is not a URL")
            #expect(FRUSURLScheme.readerLink(from: url) == expected, "\(href)")
        }
    }

    // MARK: - Round trip

    /// The page's markup for `nodes`, written by the reader's serializer.
    private func page(_ nodes: [FRUSRenderNode]) -> String {
        FRUSRenderNodeHTMLSerializer.reader.serialize(
            FRUSDocumentRenderModel(documentId: "d1", bodyNodes: nodes, footnotes: []))
    }

    /// Every `frusexplorer://` href in `html`, its markup unescaped, as a URL, in order. A figure's
    /// image (`frusexplorer://figure/…`) is a `src`, not an `href`, and is not among them.
    private func links(in html: String) throws -> [URL] {
        try html.matches(of: /href="(frusexplorer:\/\/[^"]+)"/).map { match in
            let href = String(match.1)
                .replacingOccurrences(of: "&lt;", with: "<").replacingOccurrences(of: "&gt;", with: ">")
                .replacingOccurrences(of: "&quot;", with: "\"").replacingOccurrences(of: "&#39;", with: "'")
                .replacingOccurrences(of: "&amp;", with: "&")
            return try #require(URL(string: href), "\(href) is not a URL")
        }
    }

    @Test("Every link the reader's serializer writes reads back to the ref or target it was written from")
    func linksReadBackToWhatWasWritten() throws {
        let page683 = Self.hint(["497"], [(8, 17, 1888)])
        let dead = { (target: String) in
            BrokenRefInfo(target: target, reason: "unknownPage", resolvedVolume: nil, resolvedAnchor: nil)
        }
        let text: [FRUSRenderNode] = [.plainText("link")]
        let cases: [(node: FRUSRenderNode, link: ReaderLink)] = [
            (.persNameLink(ref: "#p_HK1", children: text, person: nil), .person(ref: "p_HK1")),
            (.persNameLink(ref: "p_HK1", children: text, person: nil), .person(ref: "p_HK1")),
            (.persNameLink(ref: "frus1918Supp01v01#p_LR1", children: text, person: nil),
             .person(ref: "frus1918Supp01v01#p_LR1")),
            (.glossLink(ref: "#t_USSR1", children: text, entry: nil), .gloss(ref: "t_USSR1")),
            (.crossRefLink(target: "#d1", volumeId: nil, broken: nil, children: text),
             .crossReference(target: "#d1", volumeId: nil, citing: nil)),
            (.crossRefLink(target: "frus1969-76v02#d42", volumeId: "frus1969-76v02", broken: nil, children: text),
             .crossReference(target: "frus1969-76v02#d42", volumeId: "frus1969-76v02", citing: nil)),
            (.crossRefLink(target: "#d16fn2", volumeId: nil, broken: nil, children: text),
             .crossReference(target: "#d16fn2", volumeId: nil, citing: nil)),
            (.crossRefLink(target: "frus1961-63v05", volumeId: nil, broken: nil, children: text),
             .crossReference(target: "frus1961-63v05", volumeId: nil, citing: nil)),
            (.crossRefLink(target: "#pg_683", volumeId: nil, broken: nil, citing: page683, children: text),
             .crossReference(target: "#pg_683", volumeId: nil, citing: page683)),
            (.crossRefLink(target: "frus1961-63v14#pg_387", volumeId: "frus1961-63v14", broken: nil,
                           citing: Self.hint([], [(8, 17, 1888)]), children: text),
             .crossReference(target: "frus1961-63v14#pg_387", volumeId: "frus1961-63v14",
                             citing: Self.hint([], [(8, 17, 1888)]))),
            (.crossRefLink(target: "https://history.state.gov/historicaldocuments", volumeId: nil, broken: nil,
                           children: text),
             .crossReference(target: "https://history.state.gov/historicaldocuments", volumeId: nil, citing: nil)),
            (.crossRefLink(target: "mailto:history@state.gov", volumeId: nil, broken: nil, children: text),
             .crossReference(target: "mailto:history@state.gov", volumeId: nil, citing: nil)),
            (.crossRefLink(target: "#pg_700", volumeId: nil, broken: dead("#pg_700"), children: text),
             .brokenReference(target: "#pg_700")),
            // A dead target's '/', space and '%' survive: it is decoded once.
            (.crossRefLink(target: "frus1877#pg_1077/a b%41", volumeId: nil, broken: dead("frus1877#pg_1077/a b%41"),
                           children: text),
             .brokenReference(target: "frus1877#pg_1077/a b%41")),
            (.figureBlock(FigureBlock(head: [.plainText("Reel 1")], videoURL: URL(string: Self.videoPage),
                                      isVideo: true)),
             .crossReference(target: Self.videoPage, volumeId: nil, citing: nil)),
        ]
        for (node, expected) in cases {
            let urls = try links(in: page([node]))
            #expect(urls.count == 1, "\(node) wrote \(urls)")
            for url in urls {
                #expect(FRUSURLScheme.readerLink(from: url) == expected, "\(url.absoluteString)")
            }
        }
    }

    @Test("A person's, a term's or a target's own % escape is decoded again, as the app has always read it, and a dead target's is not")
    func anEscapeInARefIsDecodedTwice() throws {
        let text: [FRUSRenderNode] = [.plainText("link")]
        let person = try #require(try links(in: page([.persNameLink(ref: "#p_%41", children: text, person: nil)])).first)
        #expect(person.absoluteString == "frusexplorer://person/p_%2541")
        #expect(FRUSURLScheme.readerLink(from: person) == .person(ref: "p_A"))
        let doc = try #require(try links(in: page([.crossRefLink(target: "#d%31", volumeId: nil, broken: nil,
                                                                 children: text)])).first)
        #expect(FRUSURLScheme.readerLink(from: doc) == .crossReference(target: "#d1", volumeId: nil, citing: nil))
        let info = BrokenRefInfo(target: "#d%31", reason: "unknownAnchor", resolvedVolume: nil, resolvedAnchor: nil)
        let broken = try #require(try links(in: page([.crossRefLink(target: "#d%31", volumeId: nil, broken: info,
                                                                    children: text)])).first)
        #expect(FRUSURLScheme.readerLink(from: broken) == .brokenReference(target: "#d%31"))
    }
}

#if !SWIFT_PACKAGE // FRUSURLSchemeHandler and FollowedPageLink are the app's
extension ReaderLinkTests {

    /// A call the handler made: the callback and its arguments, an entry by its ref.
    enum Call: Equatable {
        case person(String?)
        case gloss(String?)
        case crossReference(String, String?, PageCitationHint?)
        case brokenReference(String?)
    }

    /// `FRUSURLSchemeHandler.dispatch(url:)` as it was on `v2` at `101e17d7`, before it read links
    /// with the kit: the call it made for `url`, given its lookups.
    private static func callBeforeTheMove(
        _ url: URL, persons: [String: PersonEntry], gloss: [String: GlossEntry], broken: [String: BrokenRefInfo]
    ) -> Call? {
        let parts = url.pathComponents
            .filter { $0 != "/" }
            .map { $0.removingPercentEncoding ?? $0 }
        switch url.host {
        case "person":
            let ref = parts.first ?? ""
            return .person(persons[ref]?.ref)
        case "gloss":
            let ref = parts.first ?? ""
            return .gloss(gloss[ref]?.ref)
        case "doc":
            guard let target = parts.first else { return nil }
            let volumeId: String? = parts.count >= 2 ? parts[1] : nil
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            return .crossReference(target, volumeId, PageCitationHint(queryItems: query))
        case "brokenref":
            guard let target = url.pathComponents.filter({ $0 != "/" }).first else { return nil }
            return .brokenReference(broken[target]?.target)
        default:
            return nil
        }
    }

    @Test("The app's handler makes the call it made before it read links with the kit, for every frusexplorer href")
    @MainActor
    func theHandlerCallsAsBefore() throws {
        let text: [FRUSRenderNode] = [.plainText("link")]
        let kissinger = PersonEntry(ref: "p_HK1", name: "Kissinger, Henry A.")
        let lansing = PersonEntry(ref: "frus1918Supp01v01#p_LR1", name: "Lansing, Robert")
        let ussr = GlossEntry(ref: "t_USSR1", term: "USSR", definition: "Union of Soviet Socialist Republics")
        let deadPage = BrokenRefInfo(target: "#pg_700", reason: "unknownPage", resolvedVolume: nil, resolvedAnchor: "pg_700")
        let deadEscape = BrokenRefInfo(target: "p%41", reason: "unknownAnchor", resolvedVolume: nil, resolvedAnchor: nil)
        let handler = FRUSURLSchemeHandler()
        handler.register(model: FRUSDocumentRenderModel(documentId: "d1", bodyNodes: [.paragraph([
            .persNameLink(ref: "#p_HK1", children: text, person: kissinger),
            .persNameLink(ref: "frus1918Supp01v01#p_LR1", children: text, person: lansing),
            .glossLink(ref: "#t_USSR1", children: text, entry: ussr),
            .crossRefLink(target: "#pg_700", volumeId: nil, broken: deadPage, children: text),
            .crossRefLink(target: "p%41", volumeId: nil, broken: deadEscape, children: text),
        ])], footnotes: []))
        // `register(model:)`'s keys: the ref without its '#', and the dead reference's verbatim target.
        let persons = ["p_HK1": kissinger, "frus1918Supp01v01#p_LR1": lansing]
        let gloss = ["t_USSR1": ussr]
        let broken = ["#pg_700": deadPage, "p%41": deadEscape]

        var calls: [Call] = []
        handler.onPersonTap = { calls.append(.person($0?.ref)) }
        handler.onGlossTap = { calls.append(.gloss($0?.ref)) }
        handler.onCrossRefTap = { calls.append(.crossReference($0, $1, $2)) }
        handler.onBrokenRefTap = { calls.append(.brokenReference($0?.target)) }

        // The navigation delegate dispatches only frusexplorer URLs, so only they are compared.
        let urls = try Self.table.map(\.href).filter { $0.hasPrefix("frusexplorer:") }
            .map { try #require(URL(string: $0)) }
        var answered = 0
        for url in urls {
            calls.removeAll()
            handler.dispatch(url: url)
            let before = Self.callBeforeTheMove(url, persons: persons, gloss: gloss, broken: broken)
            #expect(calls == (before.map { [$0] } ?? []), "\(url.absoluteString)")
            if case .person(.some) = before { answered += 1 }
            if case .gloss(.some) = before { answered += 1 }
            if case .brokenReference(.some) = before { answered += 1 }
        }
        // The lookups were reached, not only the misses: p_HK1, the split set's person, t_USSR1,
        // and three dead references (#pg_700 in two spellings, and p%41).
        #expect(answered == 6, "\(answered) lookups found their entry")
    }

    @Test("The volume's page names the page a page link was to as the volume prints it, with no grouping (#1766)")
    func theFollowedPageIsNamedAsPrinted() {
        // Four-digit pages are common in the older volumes (`frus1952-54v05p2`, p. 1345); a grouping
        // separator would print a page number the volume does not.
        #expect(FollowedPageLink(volumeId: "frus1952-54v05p2", page: 1345).notice.contains("page 1345 "))
        #expect(FollowedPageLink(volumeId: "frus1919Parisv02", page: 130).notice.contains("page 130 "))
    }

    /// Row L210, the owner's answer 1069. The volume is on the device, so the notice stands over its contents, and doesn't
    /// say that nothing is printed on the page.
    @Test("A page the index couldn't be read for is said to be that, above the volume's contents")
    func anUnreadPageIsNotAnEmptyOne() throws {
        let url = try #require(URL(string: "https://history.state.gov/historicaldocuments/frus1952-54v05p2/pg_1345"))
        let named = FollowedPageLink(volumeId: "frus1952-54v05p2", reason: .unread(page: "1345"), printedPage: url)
        #expect(named.notice == "You followed a link to page 1345 of this volume. The app couldn’t read what’s on that page from this device’s index, so the volume’s contents are shown instead.")
        #expect(named.opensNothingInTheVolume, "the notice would stand under *not downloaded*")
        #expect(named.printedPageTitle == "Open Page 1345 on history.state.gov")
        let unnamed = FollowedPageLink(volumeId: "frus1943CairoTehran", reason: .unread(page: nil), printedPage: url)
        #expect(unnamed.notice == "You followed a link to a page of this volume. The app couldn’t read what’s on that page from this device’s index, so the volume’s contents are shown instead.")
        #expect(unnamed.printedPageTitle == nil)
        #expect(FollowedPageLink(volumeId: "v", reason: .unopened(page: "7")).opensNothingInTheVolume)
        #expect(!FollowedPageLink(volumeId: "v", page: 7).opensNothingInTheVolume)
    }

    @Test("The volume's page offers the printed page by the page the link names, and nothing where the link offers none (#2107)")
    func theFollowedPageOffersThePrintedPage() throws {
        let url = try #require(URL(string: "https://history.state.gov/historicaldocuments/frus1952-54v05p2/pg_1345"))
        #expect(FollowedPageLink(volumeId: "frus1952-54v05p2", reason: .notDownloaded(page: 1345), printedPage: url)
                    .printedPageTitle == "Open Page 1345 on history.state.gov", "no grouping, as the notice names it")
        #expect(FollowedPageLink(volumeId: "frus1951v04p1", reason: .unopened(page: "XLIV"), printedPage: url)
                    .printedPageTitle == "Open Page XLIV on history.state.gov")
        #expect(FollowedPageLink(volumeId: "frus1952-54v05p2", page: 1345).printedPageTitle == nil, "no page to offer")
        #expect(FollowedPageLink(volumeId: "frus1943CairoTehran", reason: .unopened(page: nil), printedPage: url)
                    .printedPageTitle == nil, "a break named by its id names no page")
    }
}
#endif

// MARK: - Where a whole-volume link and a page link go (#1603, #1766)

// `WholeVolumeLink` and `PageLink` are the kit's since FRUS Explorer Light's S12c, so `swift test`
// runs these too.
extension ReaderLinkTests {

    @Test("A whole-volume link opens Browse for a catalogue volume and history.state.gov for any other (#1603)")
    func aWholeVolumeLinkGoesToBrowseOrTheWeb() throws {
        // The table's own whole-volume href, read and resolved as the readers do.
        let url = try #require(URL(string: "frusexplorer://doc/frus1961-63v05"))
        guard case .crossReference(let target, let hint, _) = FRUSURLScheme.readerLink(from: url),
              case .volume(let volumeId) = FRUSURLScheme.resolveCrossRefTarget(target, volumeId: hint) else {
            Issue.record("\(url.absoluteString) is not read as a whole volume")
            return
        }
        #expect(WholeVolumeLink.destination(for: volumeId, inCatalogue: true) == .browse(volumeId: "frus1961-63v05"))
        #expect(WholeVolumeLink.destination(for: volumeId, inCatalogue: false)
                == .web(try #require(URL(string: "https://history.state.gov/historicaldocuments/frus1961-63v05"))))
        // A microfiche supplement is outside the catalogue, and the site has its page.
        #expect(WholeVolumeLink.destination(for: "frus1958-60v11mSupp", inCatalogue: false)
                == .web(try #require(URL(string: "https://history.state.gov/historicaldocuments/frus1958-60v11mSupp"))))
        // An id that is not one path component names no page.
        #expect(WholeVolumeLink.destination(for: "frus1961-63v05/../x", inCatalogue: false) == nil)
    }

    // MARK: - Where a page link goes (#1766)

    /// A page map built as the bundled one is, for two pages of the Paris Peace Conference's volume
    /// II as `cited-page-map.json` lists them: p. 628, where d512 alone begins, and p. 294, where
    /// d209 (No. 209, November 14, 1918) and d210 (No. 210, November 16) begin, with the facts the
    /// tie-break reads for the two.
    private static func parisPageMap() throws -> CitedPageMap {
        try CitedPageMap(schemaVersion: 1, generated: "2026-10-22", indexVersion: 71,
                         volumes: ["frus1919Parisv02"],
                         documents: [["d209", "d210", "d512"]],
                         pages: [[[294, CitedPageMap.claimCode(.begins), 0, 1],
                                  [628, CitedPageMap.claimCode(.begins), 2]]],
                         facts: [[.init(document: 0, printedNumber: "209", day: "1918-11-14"),
                                  .init(document: 1, printedNumber: "210", day: "1918-11-16")]])
    }

    @Test("A page link opens the document its page names, from the page index for a volume on the device and from the bundled map where that names nothing, and otherwise its volume, naming the page (#1766)")
    func aPageLinkGoesToItsDocumentOrItsVolume() throws {
        let map = try Self.parisPageMap()
        let paris = "frus1919Parisv02"
        func destination(_ page: Int, in volumeId: String = paris, citing: PageCitationHint? = nil,
                         onDevice: Bool = false, deviceDocument: String? = nil,
                         map: CitedPageMap?) -> PageLink {
            PageLink.destination(page: page, volumeId: volumeId, citing: citing, onDevice: onDevice,
                                 deviceDocument: deviceDocument, map: map)
        }
        // A volume on the device answers from its page index, as every page link did before #1766,
        // whatever the map lists.
        #expect(destination(628, onDevice: true, deviceDocument: "d512", map: map)
                == .document(volumeId: paris, documentId: "d512"))
        #expect(destination(294, citing: Self.hint(["210"]), onDevice: true, deviceDocument: "d209", map: map)
                == .document(volumeId: paris, documentId: "d209"))
        // Where its index names nothing — downloaded, not yet indexed — the map answers, and a page
        // neither names opens the volume's page in Browse, naming the page (#2075, L72), where until
        // L72 it opened nothing.
        #expect(destination(628, onDevice: true, deviceDocument: nil, map: map)
                == .document(volumeId: paris, documentId: "d512"))
        #expect(destination(130, onDevice: true, deviceDocument: nil, map: map)
                == .unopenedPage(volumeId: paris, page: "130"))
        #expect(destination(628, onDevice: true, deviceDocument: nil, map: nil)
                == .unopenedPage(volumeId: paris, page: "628"))

        // A volume not on the device answers from the map where it lists the page.
        #expect(destination(628, map: map) == .document(volumeId: paris, documentId: "d512"))
        // Of several on the page, the one the footnote names by its number or its day, else the
        // first: what a tap opens on a device holding the volume, and what the index stores.
        #expect(destination(294, citing: Self.hint(["210"]), map: map)
                == .document(volumeId: paris, documentId: "d210"))
        #expect(destination(294, citing: Self.hint([], [(11, 16, 1918)]), map: map)
                == .document(volumeId: paris, documentId: "d210"))
        #expect(destination(294, citing: Self.hint([], [(11, 14, nil)]), map: map)
                == .document(volumeId: paris, documentId: "d209"))
        #expect(destination(294, map: map) == .document(volumeId: paris, documentId: "d209"))
        // What the page index would say is never read for a volume not on the device.
        #expect(destination(628, deviceDocument: "d999", map: map) == .document(volumeId: paris, documentId: "d512"))

        // Anything else opens the volume and names the page: a page the map does not list (the
        // first page of a compilation cited with "ff.", say), a volume it lists no page of, and any
        // page when the bundled map cannot be read.
        #expect(destination(130, map: map) == .volume(volumeId: paris, page: 130))
        #expect(destination(628, in: "frus1919Parisv03", map: map) == .volume(volumeId: "frus1919Parisv03", page: 628))
        #expect(destination(628, map: nil) == .volume(volumeId: paris, page: 628))
    }

    @Test("A page anchor in Roman numerals is a page of the front matter, and any other that is not arabic a break named by its id (L39, L72)")
    func aRomanPageAnchorIsRead() throws {
        let volume = "frus1961-63v06"
        // The table's own Contents line, read and resolved as the readers do.
        let url = try #require(URL(string: "frusexplorer://doc/%23pg_III"))
        guard case .crossReference(let target, let hint, _) = FRUSURLScheme.readerLink(from: url) else {
            Issue.record("\(url.absoluteString) is not read as a cross-reference")
            return
        }
        #expect(FRUSURLScheme.resolveCrossRefTarget(target, volumeId: hint ?? volume)
                == .romanPage(volumeId: volume, page: 3))
        // Either case, with or without the underscore, and another volume's.
        #expect(FRUSURLScheme.resolveCrossRefTarget("#pg_xxi", volumeId: volume) == .romanPage(volumeId: volume, page: 21))
        #expect(FRUSURLScheme.resolveCrossRefTarget("#pageXLIV", volumeId: nil) == .romanPage(volumeId: nil, page: 44))
        #expect(FRUSURLScheme.resolveCrossRefTarget("frus1921v01#pg_XX", volumeId: volume)
                == .romanPage(volumeId: "frus1921v01", page: 20))
        // An arabic page is read as it was, and an anchor that is neither names a break by its id
        // (#2075, L72), where until L72 it was nothing: `frus1943CairoTehran`'s charts.
        #expect(FRUSURLScheme.resolveCrossRefTarget("#pg_315", volumeId: volume) == .page(volumeId: volume, page: 315))
        for anchor in ["#pg_", "#pg_313a", "#pg_XIIIa", "#page", "#pg-seq-299-chart-1"] {
            #expect(FRUSURLScheme.resolveCrossRefTarget(anchor, volumeId: volume)
                    == .pageAnchor(volumeId: volume, anchor: String(anchor.dropFirst())), "\(anchor)")
        }
    }

    @Test("On the device, a page no document holds opens the division that begins on it, and a page of the front matter what the index finds on it (F7, L39)")
    func aPageNoDocumentHoldsOpensItsDivision() throws {
        let map = try Self.parisPageMap()
        let paris = "frus1919Parisv02"
        // The page index comes first: a division that begins on a page a document holds changes nothing.
        #expect(PageLink.destination(page: 628, volumeId: paris, citing: nil, onDevice: true,
                                     deviceDocument: "d512", deviceDivision: "ch5", map: map)
                == .document(volumeId: paris, documentId: "d512"))
        // Where it names none, the division, before the map: the device's own copy decides.
        #expect(PageLink.destination(page: 628, volumeId: paris, citing: nil, onDevice: true,
                                     deviceDocument: nil, deviceDivision: "ch5", map: map)
                == .document(volumeId: paris, documentId: "ch5"))
        #expect(PageLink.destination(page: 315, volumeId: paris, citing: nil, onDevice: true,
                                     deviceDocument: nil, deviceDivision: "index", map: nil)
                == .document(volumeId: paris, documentId: "index"))
        // What the device's index says is never read for a volume not on the device.
        #expect(PageLink.destination(page: 130, volumeId: paris, citing: nil, onDevice: false,
                                     deviceDocument: nil, deviceDivision: "ch5", map: map)
                == .volume(volumeId: paris, page: 130))

        // A page of the front matter opens what the device's index finds on it, else the volume's page
        // in Browse naming it in Roman numerals (#2075, L72; until L72, nothing); with the volume not
        // on the device, the volume, naming no page, since Browse names an arabic one.
        #expect(PageLink.destination(romanPage: 3, volumeId: paris, onDevice: true, deviceDocument: "preface")
                == .document(volumeId: paris, documentId: "preface"))
        #expect(PageLink.destination(romanPage: 14, volumeId: paris, onDevice: true, deviceDocument: nil)
                == .unopenedPage(volumeId: paris, page: "XIV"))
        #expect(PageLink.destination(romanPage: 3, volumeId: paris, onDevice: false, deviceDocument: "preface")
                == .volume(volumeId: paris, page: nil))
    }

    @Test("The table's page link reaches the document its footnote's day names through the bundled map, when its volume is not on the device (#1766)")
    func theTablesPageLinkReachesItsDocumentThroughTheMap() throws {
        // The table's own cross-volume page href, read and resolved as the readers read it.
        let url = try #require(URL(string: "frusexplorer://doc/frus1961-63v14%23pg_387/frus1961-63v14?day=8-17-1888"))
        guard case .crossReference(let target, let volume, let citing) = FRUSURLScheme.readerLink(from: url),
              case .page(let volumeId?, let page) = FRUSURLScheme.resolveCrossRefTarget(target, volumeId: volume) else {
            Issue.record("\(url.absoluteString) is not read as a page of another volume")
            return
        }
        // Two documents begin on the page; the footnote's day is the second's.
        let map = try CitedPageMap(schemaVersion: 1, generated: "2026-10-22", indexVersion: 71,
                                   volumes: [volumeId], documents: [["d10", "d11"]],
                                   pages: [[[page, CitedPageMap.claimCode(.begins), 0, 1]]],
                                   facts: [[.init(document: 0, printedNumber: "10", day: "1888-08-16"),
                                            .init(document: 1, printedNumber: "11", day: "1888-08-17")]])
        #expect(PageLink.destination(page: page, volumeId: volumeId, citing: citing, onDevice: false,
                                     deviceDocument: nil, map: map)
                == .document(volumeId: "frus1961-63v14", documentId: "d11"))
        // Without the map the link opens the volume, naming the page.
        #expect(PageLink.destination(page: page, volumeId: volumeId, citing: citing, onDevice: false,
                                     deviceDocument: nil, map: nil)
                == .volume(volumeId: "frus1961-63v14", page: 387))
    }

    @Test("A page link that opens its volume's page offers the page on history.state.gov where the site has it (#2107)")
    func aPageLinkOffersThePrintedPage() async throws {
        // One rule for the address, which L68's exports read too (decision 319): the break's id, `pg_` and the page.
        #expect(FRUSCanonicalURL.pageURL(volumeId: "frus1961-63v06", page: "315")?.absoluteString
                == "https://history.state.gov/historicaldocuments/frus1961-63v06/pg_315")
        #expect(FRUSCanonicalURL.pageURL(volumeId: "frus1961-63v06", page: "III")?.absoluteString
                == "https://history.state.gov/historicaldocuments/frus1961-63v06/pg_III")
        #expect(FRUSCanonicalURL.pageURL(volumeId: "..", page: "1") == nil)
        #expect(FRUSCanonicalURL.pageURL(volumeId: "frus1961-63v06", page: "") == nil)
        #expect(FRUSCanonicalURL.pageURL(volumeId: "frus1961-63v06", page: "3/4") == nil)

        // A volume not on the device: its page, where the catalogue publishes the volume. A page of the front matter
        // names no page there, and a document or a division opens in the reader.
        let notHere = PageLink.volume(volumeId: "frus1961-63v06", page: 315)
        #expect(await notHere.printedPage(inCatalogue: true, volumeFile: nil)?.absoluteString
                == "https://history.state.gov/historicaldocuments/frus1961-63v06/pg_315")
        #expect(await notHere.printedPage(inCatalogue: false, volumeFile: nil) == nil, "outside the catalogue, or side-loaded")
        #expect(await PageLink.volume(volumeId: "frus1961-63v06", page: nil)
                    .printedPage(inCatalogue: true, volumeFile: nil) == nil)
        #expect(await PageLink.document(volumeId: "frus1961-63v06", documentId: "d1")
                    .printedPage(inCatalogue: true, volumeFile: nil) == nil)

        // A volume on the device whose page nothing opens: the page only where the device's copy prints it.
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("L113-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("frus1951v04p1.xml")
        try Data(#"<TEI><text><body><pb n="1874" xml:id="pg_1874"/><div xml:id="ch1"><pb n="XLIV" xml:id="pg_XLIV"/></div></body></text></TEI>"#.utf8)
            .write(to: file)
        func offer(_ page: String?, file: URL? = file, inCatalogue: Bool = true) async -> String? {
            await PageLink.unopenedPage(volumeId: "frus1951v04p1", page: page)
                .printedPage(inCatalogue: inCatalogue, volumeFile: file)?.lastPathComponent
        }
        #expect(await offer("1874") == "pg_1874")
        #expect(await offer("XLIV") == "pg_XLIV")
        #expect(await offer("187") == nil, "a page the copy does not print, though another page's id begins with it")
        #expect(await offer("9999") == nil, "a page the copy does not print, which the site answers 404")
        #expect(await offer(nil) == nil, "a break named by its id alone names no page")
        #expect(await offer("1874", file: nil) == nil, "no copy to read")
        #expect(await offer("1874", file: dir.appendingPathComponent("missing.xml")) == nil, "a copy that cannot be read")
        #expect(await offer("1874", inCatalogue: false) == nil, "a side-loaded volume, which the site may not have")
    }
}
