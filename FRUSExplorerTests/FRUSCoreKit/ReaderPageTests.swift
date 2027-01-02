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
import SwiftUI
#endif
// SHA-256 is CryptoKit's on Apple platforms; on Linux the web edition supplies swift-crypto's Crypto.
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

// MARK: - ReaderPageTests

/// The reader's page (`ReaderPage.swift`), which the app's `HTMLTemplate.build` and
/// `FRUSTheme.cssVariables` forward to, and which FRUS Explorer Light serves.
///
/// Version history:
///   1.0 — Session 2026-10-05 (FRUS Explorer Light, S8a): initial implementation
///   1.1 — Session 2026-10-06 (FRUS Explorer Light, S9b): the heads are re-pinned for the AA palette
///          and the underlined links; every text colour is measured against WCAG 2.2 AA, and the
///          person and cross-reference links' underline is required
///   1.2 — Session 2026-10-08: the two links print without their underline (the owner's decision), so
///          the stylesheet is read by medium: a rule inside `@media print` is paper's alone, the
///          screen's underline test no longer reads it, and the heads are re-pinned for the block
///   1.3 — Session 2026-10-09: #1602 — the heads are re-pinned for the highlight text colour and
///          the footnote wash; every text colour is measured on the wash, and a highlight's text
///          colour over every tint. `CollectionExportContrastTests`, Xcode's alone, measures the
///          collection HTML export's own layer
///   1.4 — Session 2026-10-11: #1599 — the heads are re-pinned for the two lists below a document
///          that names its people and terms on `@ana`
///   1.5 — Session 2026-10-16: #1665 — the heads are re-pinned for `--reader-measure`, and
///          `theMeasureIsTheHosts` says what it does
///   1.6 — 2026-11-08: the heads are re-pinned for the index entry's arrival wash (Lane 2 of the
///          editors' annotations follow-ups plan), and the wash is drawn in four places
///   1.7 — 2026-11-11 (FRUS Explorer Light, S21b's follow-up): the heads are re-pinned for the
///          rule that makes the links of a list item of links alone boxes at least 24 px square
///          (WCAG 2.2's 2.5.8), which a test reads; `LinksAloneTargetRenderTests`, Xcode's alone,
///          measures the boxes in WebKit
///   1.8 — 2026-11-12 (FRUS Explorer Light, S21b's follow-up): the heads are re-pinned for the gloss
///          links, the named lists and the footnote markers the rule now boxes; the test reads the
///          four rules, and `LinksAloneTargetRenderTests` measures the new boxes in WebKit
///   1.9 — L146 (#2274, #2275): the heads are re-pinned for the classification chip, which wraps at
///          its note's size, and `.visually-hidden`, whose words a test holds hidden on paper as on
///          screen; and a rule may not fade its text with `opacity`, which the colour test can't see
///   1.10 — L207: the heads are re-pinned for the highlights' purple, teal and gray; each highlight's tint
///          is the one every export paints with (`HighlightColor.tint`); the lines for a reader who can't
///          go by color are one of a kind each; and an export draws all text in a highlight in the highlight's
///          text colour
///   1.11 — 2026-12-31 (row L201): the page's sizes at each of iOS's text sizes, and the style a host adds for them, which
///          is a screen's alone. `LargeTextRenderTests`, Xcode's alone, measures the page in WebKit. No head is re-pinned
///   1.12 — 2026-12-31 (row L216): text inside a highlight is measured on the wash too, where a row of the Research rail lands;
///          and a passage that needs review has a line over its words
@Suite("FRUSCoreKit — the reader's page")
struct ReaderPageTests {

    /// The page before its fragment, through `<body>\n`, for each palette and size: its SHA-256 and
    /// its length in UTF-8 bytes. It depends on the palette and the size alone, and both the app's
    /// reader and FRUS Explorer Light serve it, so a change to it is made on purpose and re-pins
    /// all eight here, saying why:
    /// - #1575 pinned the bytes the app's `HTMLTemplate.build` wrote on `v2` at `f69b4a0a`, before
    ///   the page moved into the kit, which showed the move changed nothing.
    /// - Session 2026-10-06 (FRUS Explorer Light, S9b) re-pinned them for WCAG 2.2 AA. The variables
    ///   give the light palette a darker secondary, accent and person-name colour and the dark one a
    ///   brighter accent and person-name colour, and the stylesheet underlines `a.pers-name` and
    ///   `a.cross-ref`. The stylesheet is in every head, so no pin kept its value. Each head grew by
    ///   519 bytes, all of them the stylesheet's (the link rules and their comment): every new colour
    ///   is as long as the one it replaced. Nothing else in the head moved: with the five colours and
    ///   the link rules put back, all eight heads were #1575's pins byte for byte when these were
    ///   taken. The WCAG tests below say what the colours and the link rules must do.
    /// - Session 2026-10-08 re-pinned them for the print block: on paper the two links print without
    ///   their underline, the owner's answer to the question #1578 left open. The stylesheet is in
    ///   every head, so no pin kept its value. Each head grew by 256 bytes, all of them the stylesheet's
    ///   (the `@media print` rule, its comment and a blank line). With the block taken out, all eight
    ///   heads were the 2026-10-06 pins byte for byte when these were taken: the suite passed on them
    ///   but for the print test, which failed.
    /// - Session 2026-10-09 re-pinned them for #1602, two of the places #1578 left under 4.5:1. The
    ///   variables gain `--color-highlight-text` and `--color-accent-wash`; the stylesheet draws all
    ///   text inside a `::highlight(frus-…)` in the first, names the palette's own wash where it had
    ///   named a variable no palette defined, and gains the two comments that say so. Each light head
    ///   grew by 679 bytes and each dark one by 683: the dark palette's two new values are four
    ///   characters longer than the light one's. The tests under "#1602" below say what the two
    ///   variables must do.
    /// - Session 2026-10-11 re-pinned them for #1599: the stylesheet gains `.named-references` and
    ///   `.named-list`, the two lists the reader writes below a document that names its people and
    ///   terms on `@ana`, with their comment. Each head grew by 537 bytes, all of them those rules.
    ///   No variable and no other rule changed: the lists take the footnote list's size and
    ///   colour and the footnotes section's rule and headings. `NamedReferencesTests`
    ///   (`ReaderRenderingTests.swift`) says what the reader writes there.
    /// - Session 2026-10-16 re-pinned them for #1665: the column's measure is the host's. The
    ///   variables gain `--reader-measure`, 70ch on a page built with no measure, as these are, and
    ///   the stylesheet's `.frus-document` reads it (`max-width: var(--reader-measure, 70ch)`) where
    ///   it had a fixed `70ch`, with its comment saying why. Each head grew by 125 bytes: 35 for the
    ///   variable's line and 90 for the stylesheet's rule and comment. Nothing else moved: with the
    ///   line taken out and the rule and comment put back, all eight heads were the 2026-10-11
    ///   pins byte for byte when these were taken. `theMeasureIsTheHosts` below says what the
    ///   variable must do, and `ReadingWidthTests` (Xcode's alone) what each measure holds.
    /// - 2026-11-08 re-pinned them for Lane 2 of `Planning/Editors-Annotations-Followups-2026-11-08.md`:
    ///   an index's "See" reference now scrolls to its entry within the index, and the stylesheet
    ///   gains the entry's arrival wash, `.frus-list > li` with the footnote entry's `scroll-margin-block`,
    ///   `.frus-list > li.ix-arrived` with the footnote's animation, the same rule under Reduce
    ///   Motion, and the comment that says so. Each head grew by 707 bytes, all of them that block;
    ///   no variable and no other rule changed, and the wash is the footnote's, so
    ///   `everyTextColourMeetsAAOnTheArrivalWash` below now finds it drawn in four places.
    /// - 2026-11-11 re-pinned them for WCAG 2.2's 2.5.8 (Target Size (Minimum)), which FRUS Explorer
    ///   Light's axe check found frus1961-63v06's index failing where its page numbers stand a
    ///   space apart with no comma between them: the stylesheet gains the rule that draws the
    ///   cross-reference and person links of a list item of links alone (`li.links-only`, which the
    ///   serializer writes) as boxes at least 24 px square on screen, with the comment that says why.
    ///   Each head grew by 1,683 bytes, all of them that block; no variable and no other rule
    ///   changed: with the block taken out, all eight heads were the 2026-11-08 pins byte for byte
    ///   when these were taken. `theLinksOfAnItemOfLinksAloneAre24PxTargets` below says what the rule
    ///   must be, and `LinksAloneTargetRenderTests` (Xcode's alone) what WebKit draws by it.
    /// - 2026-11-12 re-pinned them for what the 2026-11-11 block left small (FRUS Explorer Light's S21b
    ///   follow-up, #1898's leftovers): the block's box rule takes a list item's gloss links and the
    ///   two lists below a document that names its people and terms on `@ana` (`.named-list`), whose
    ///   lines stood about 22.6 px apart at Medium; a boxed gloss draws its dotted rule as a dotted
    ///   underline, which stays under the term, where its border would sit at the foot of the box;
    ///   and a footnote marker beside the links of such an item, whose box `line-height: 0` leaves
    ///   with no height, is a box 24 px square, its number at the top. Each head grew by 1,346 bytes,
    ///   all of them that block and its comment; no variable and no other rule changed: with the block
    ///   put back as it was, all eight heads were the 2026-11-11 pins byte for byte when these were
    ///   taken. `theLinksOfAnItemOfLinksAloneAre24PxTargets` below says what the rules must be, and
    ///   `LinksAloneTargetRenderTests` (Xcode's alone) what WebKit draws by them.
    /// - R6a (F6) re-pinned them for the comment above `.frus-list > li`: the landing script now
    ///   brings an index entry's first line into view rather than its centre, and the comment says so.
    ///   Each head grew by 7 bytes, all of them that comment's words; no rule and no variable changed.
    /// - L146 re-pinned them for the classification chip (#2275), which FRUS Explorer Light's accessibility
    ///   audit found drawn at 85% of its note's size and never wrapping. The chip's rule now wraps
    ///   (`overflow-wrap: anywhere`, where it had `white-space: nowrap`), takes its note's size (its
    ///   `font-size` line is gone: the owner's answer 659) and rounds its corners by 1em, where it had 999px,
    ///   with the comment that says why: 422 bytes. The stylesheet gains `.visually-hidden`, words a screen
    ///   reader says and the page draws nowhere, as the chip's *Classification markings:*, with its comment:
    ///   527 bytes. Each head grew by 949 bytes, all of them those two blocks; no variable and no other rule
    ///   changed: the stylesheet's diff from v2 at `5455d98a` is those two blocks alone, and v2's heads were the
    ///   R6a pins. `theHiddenWordsStayHiddenOnPaper` below says what the new rule must be, and
    ///   `ClassificationChipRenderTests` (Xcode's alone) what WebKit draws by both.
    /// - L207 re-pinned them for the three highlight colours it adds (the owner's answer 963): the stylesheet
    ///   gains `::highlight(frus-purple)`, `(frus-teal)` and `(frus-gray)`, one line each, between pink's and
    ///   the amber of a stale one. Each head grew by 330 bytes, all of them those three lines; no variable
    ///   and no other rule changed. The lines under the words are no part of the head
    ///   (`theLinesAreNoPartOfThePage`).
    static let heads: [String: (sha256: String, bytes: Int)] = [
        "light small": ("2da958b1d15097b838c154cb81d9ce5ad17b4ac38815d0573d5198b059c3a75e", 24889),
        "light medium": ("577e3cae6962aed7769caedf6b83ca8b5b7dce025179a704b0ff80e674b267b7", 24890),
        "light large": ("c1d8fd3b2bea720f47f5c8db84395616fdacc6746518b2ed5fca7d9f150b0b72", 24890),
        "light extraLarge": ("6d5eb8a9947cb7b40bda2ba54181de5d53875bd46a2c0a383fa45a243abe3913", 24890),
        "dark small": ("d5235ad6951c8f9f12e7f9128275617ede03429159c6a8f368153b4fea457d83", 24919),
        "dark medium": ("8280b6e5e931cb0c740d0426ed804fb199191c3b99b5aee3eab8a4e13eab2a96", 24920),
        "dark large": ("d6ac0c041aa55ab06217df1bde68a6a4cc47b951eb1a91b25eba7fb6ee753928", 24920),
        "dark extraLarge": ("3c761ff213634b575a1b937af50bcfc4f5bc8d0980f206bfc987eaac7e6bd78a", 24920),
    ]

    /// `frus1946v01/d587`, whose three figures name images.
    private func model() async throws -> FRUSDocumentRenderModel {
        try await ListShapeFixtures.renderModel(FigureFixtures.d587,
                                                converter: ASTToRenderNodeConverter(volumeId: "frus1946v01"))
    }

    private static func sha256(_ bytes: some Sequence<UInt8>) -> String {
        SHA256.hash(data: Data(bytes)).map { String(format: "%02x", $0) }.joined()
    }

    @Test("Around its fragment the page is byte for byte its pinned head, in both palettes at all four sizes")
    func thePageIsItsPinnedPage() async throws {
        let model = try await model()
        let body = Array((FRUSRenderNodeHTMLSerializer.reader.serialize(model) + "\n</body>\n</html>").utf8)
        for appearance in ReaderAppearance.allCases {
            for size in TextSizePreference.allCases {
                let key = "\(appearance.rawValue) \(size.rawValue)"
                let page = Array(ReaderPage.build(model: model, appearance: appearance, textSize: size).utf8)
                #expect(page.count > body.count && page.suffix(body.count).elementsEqual(body),
                        "\(key): the page does not end with the fragment, `</body>` and `</html>`")
                let head = page.dropLast(body.count)
                #expect(head.suffix(7).elementsEqual(Array("<body>\n".utf8)), "\(key): the fragment does not follow `<body>`")
                let expected = try #require(Self.heads[key])
                #expect(Self.sha256(head) == expected.sha256 && head.count == expected.bytes,
                        "\(key): the page's head is \(head.count) bytes with SHA-256 \(Self.sha256(head)), not its pin")
            }
        }
    }

    /// #1665: the column's measure is the host's. The app passes its Reading Width's (`ReadingWidth`,
    /// whose own suite measures each rung's characters a line); a page built with none keeps the
    /// 70ch it had, and so does the collection HTML export, which writes the variables with none.
    @Test("The host's measure is the page's --reader-measure, and a page that names none keeps 70ch (#1665)")
    func theMeasureIsTheHosts() async throws {
        #expect(ReaderMeasure.classic == ReaderMeasure(ch: 70))
        #expect(ReaderMeasure(ch: 87).css == "87ch")
        #expect(ReaderPage.cssVariables(appearance: .light).contains("--reader-measure:          70ch;"))
        #expect(ReaderPage.cssVariables(appearance: .dark, textSize: .large, measure: ReaderMeasure(ch: 120))
            .contains("--reader-measure:          120ch;"))
        #expect(ReaderPage.documentCSS.contains("max-width: var(--reader-measure, 70ch);"))
        #expect(!ReaderPage.documentCSS.contains("max-width: 70ch;"), "the column's measure is fixed again")
        let page = ReaderPage.build(model: try await model(), measure: ReaderMeasure(ch: 87))
        #expect(page.contains("--reader-measure:          87ch;"))
    }

    @Test("A host's head is added at the end of the page's head, and nothing else changes")
    func aHostsHeadIsAddedBeforeTheHeadsEnd() async throws {
        let model = try await model()
        let page = ReaderPage.build(model: model)
        #expect(page.components(separatedBy: "</head>").count == 2)
        let script = "<script src=\"/reader/host.js\" defer></script>\n"
        #expect(ReaderPage.build(model: model, head: script)
                == page.replacingOccurrences(of: "</head>", with: script + "</head>"))
    }

    @Test("A host's serializer writes the page's body, so its figures name the host's addresses")
    func aHostsSerializerWritesTheBody() async throws {
        let model = try await model()
        let page = ReaderPage.build(model: model, serializer: .reader(figureURL: { image in
            URL(string: "/api/v1/volumes/\(image.volumeId ?? "")/figures/\(image.fileName ?? "")")
        }))
        #expect(page.contains("<img class=\"figure-image\" src=\"/api/v1/volumes/frus1946v01/figures/figure_1162.png\" "))
        #expect(!page.contains("frusexplorer://figure/"))
        // With the app's own address for each image, a host's serializer writes the reader's bytes.
        #expect(FRUSRenderNodeHTMLSerializer.reader(figureURL: FRUSURLScheme.figureURL(for:)).serialize(model)
                == FRUSRenderNodeHTMLSerializer.reader.serialize(model))
        // An image the host cannot name prints the placeholder alone.
        let none = FRUSRenderNodeHTMLSerializer.reader(figureURL: { _ in nil }).serialize(model)
        #expect(!none.contains("<img") && none.contains("<span class=\"figure-missing\">[Figure]</span>"))
    }

    // MARK: - WCAG 2.2 AA

    /// The custom properties the stylesheet draws text in. The reader's text is small text for WCAG
    /// at every size, so each needs 4.5:1. The last is the colour of text inside a highlight (#1602).
    static let textColourVariables: Set<String> = ["color-primary", "color-secondary", "color-footnote-text",
                                                   "color-accent", "color-pers-name", "color-highlight-text"]

    /// A colour as `cssVariables` writes one, `rgb(r,g,b)` or `rgba(r,g,b,a)`: sRGB channels from 0
    /// to 255 and an alpha from 0 to 1.
    struct CSSColour {
        /// The red, green and blue channels, 0–255; a composite may carry fractions.
        var red, green, blue: Double
        /// The alpha, 1 for an opaque colour.
        var alpha: Double

        /// Parses `rgb(…)` or `rgba(…)`, or returns nil for anything else.
        init?(_ css: String) {
            let text = css.trimmingCharacters(in: .whitespaces)
            guard let open = text.firstIndex(of: "("), text.hasSuffix(")") else { return nil }
            let values = text[text.index(after: open)..<text.index(before: text.endIndex)]
                .split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            switch (text[..<open], values.count) {
            case ("rgb", 3): self.init(red: values[0], green: values[1], blue: values[2], alpha: 1)
            case ("rgba", 4): self.init(red: values[0], green: values[1], blue: values[2], alpha: values[3])
            default: return nil
            }
        }

        /// A colour from its channels and alpha.
        init(red: Double, green: Double, blue: Double, alpha: Double) {
            (self.red, self.green, self.blue, self.alpha) = (red, green, blue, alpha)
        }

        /// An opaque colour from `#rgb` or `#rrggbb`, as the collection export's own stylesheet
        /// writes one, or nil for anything else. Apart from `init(_:)`, which must go on refusing
        /// a hex colour: `cssVariables` writes none.
        static func hex(_ css: String) -> CSSColour? {
            var digits = Substring(css.trimmingCharacters(in: .whitespaces))
            guard digits.hasPrefix("#") else { return nil }
            digits = digits.dropFirst()
            if digits.count == 3 { digits = Substring(digits.map { "\($0)\($0)" }.joined()) }
            guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
            return CSSColour(red: Double((value >> 16) & 0xFF), green: Double((value >> 8) & 0xFF),
                             blue: Double(value & 0xFF), alpha: 1)
        }

        /// The opaque colour this one makes laid over an opaque `ground` (source-over), as a
        /// browser draws text, or a tint, over what is beneath it.
        func over(_ ground: CSSColour) -> CSSColour {
            func mix(_ top: Double, _ bottom: Double) -> Double { top * alpha + bottom * (1 - alpha) }
            return CSSColour(red: mix(red, ground.red), green: mix(green, ground.green),
                             blue: mix(blue, ground.blue), alpha: 1)
        }

        /// WCAG 2.2's relative luminance of an opaque colour: each sRGB channel linearised, then
        /// weighted 0.2126, 0.7152 and 0.0722.
        var relativeLuminance: Double {
            func linear(_ channel: Double) -> Double {
                let c = channel / 255
                return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        }

        /// WCAG 2.2's contrast ratio between two opaque colours, (L1 + 0.05) / (L2 + 0.05) with L1
        /// the lighter's luminance: from 1 to 21.
        func contrast(with other: CSSColour) -> Double {
            let (a, b) = (relativeLuminance, other.relativeLuminance)
            return (max(a, b) + 0.05) / (min(a, b) + 0.05)
        }
    }

    /// The custom properties `cssVariables(appearance:)` writes, by name without the leading `--`.
    static func variables(_ appearance: ReaderAppearance) -> [String: String] {
        var variables: [String: String] = [:]
        for line in ReaderPage.cssVariables(appearance: appearance).split(separator: "\n") {
            let declaration = line.trimmingCharacters(in: .whitespaces)
            guard declaration.hasPrefix("--"), declaration.hasSuffix(";"),
                  let colon = declaration.firstIndex(of: ":") else { continue }
            let name = declaration[declaration.index(declaration.startIndex, offsetBy: 2)..<colon]
            variables[String(name)] = declaration[declaration.index(after: colon)...].dropLast()
                .trimmingCharacters(in: .whitespaces)
        }
        return variables
    }

    /// The rules of `css` in order, each its selector list, its declarations (property to value) and
    /// the at-rule it sits in, if any (`@media print`, `@keyframes …`), or each it sits in, the outermost
    /// first, a line apiece (L191: the collection's print layer holds an `@supports` of WebKit's).
    /// Comments are dropped, and a rule inside an at-rule is read with its own selector.
    static func rules(in css: String) -> [(selectors: [String], declarations: [String: String], atRule: String?)] {
        var text = css
        while let open = text.range(of: "/*"),
              let close = text.range(of: "*/", range: open.upperBound..<text.endIndex) {
            text.removeSubrange(open.lowerBound..<close.upperBound)
        }
        var found: [(selectors: [String], declarations: [String: String], atRule: String?)] = []
        var enclosing: [String] = []
        var prelude = ""
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            index = text.index(after: index)
            switch character {
            case "{":
                let head = prelude.trimmingCharacters(in: .whitespacesAndNewlines)
                prelude = ""
                if head.hasPrefix("@") {
                    enclosing.append(head.split(whereSeparator: \.isWhitespace).joined(separator: " "))
                    continue
                }
                // A style rule: its declarations run to the next `}`.
                let close = text[index...].firstIndex(of: "}") ?? text.endIndex
                var declarations: [String: String] = [:]
                for declaration in text[index..<close].split(separator: ";") {
                    let parts = declaration.split(separator: ":", maxSplits: 1)
                    guard parts.count == 2 else { continue }
                    declarations[parts[0].trimmingCharacters(in: .whitespacesAndNewlines)] =
                        parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
                }
                found.append((selectors(of: head), declarations, enclosing.isEmpty ? nil : enclosing.joined(separator: "\n")))
                index = close < text.endIndex ? text.index(after: close) : close
            case "}":
                if !enclosing.isEmpty { enclosing.removeLast() }
                prelude = ""
            default:
                prelude.append(character)
            }
        }
        return found
    }

    /// The selectors of a rule's list, one at each comma but those inside brackets, as `:is(.a, .b)` has (L212).
    private static func selectors(of list: String) -> [String] {
        var selectors = [""], depth = 0
        for character in list {
            switch character {
            case "(": depth += 1
            case ")": depth -= 1
            default: break
            }
            if character == ",", depth == 0 { selectors.append("") } else { selectors[selectors.count - 1].append(character) }
        }
        return selectors.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    /// Whether `atRule` is `@media print`, or stands inside it: a block whose rules apply on paper and not on screen.
    static func isPrintOnly(_ atRule: String?) -> Bool {
        (atRule ?? "").components(separatedBy: "\n").contains("@media print")
    }

    /// The declarations of every rule in `css` whose selector list names `selector` exactly, a later
    /// rule's winning, as in the cascade: on screen, where a rule inside `@media print` does not
    /// apply, or `onPaper`, where it does.
    static func declarations(of selector: String, in css: String, onPaper: Bool = false) -> [String: String] {
        rules(in: css).filter { $0.selectors.contains(selector) && (onPaper || !isPrintOnly($0.atRule)) }
            .reduce(into: [:]) { merged, rule in merged.merge(rule.declarations) { _, later in later } }
    }

    @Test("The contrast arithmetic gives WCAG's own figures, and fails the palette this one replaced")
    func theContrastArithmeticIsWCAGs() throws {
        let white = try #require(CSSColour("rgb(255,255,255)"))
        let black = try #require(CSSColour("rgb(0,0,0)"))
        #expect(abs(black.contrast(with: white) - 21) < 1e-9)
        #expect(abs(white.contrast(with: white) - 1) < 1e-9)
        // #767676 is the lightest grey to reach 4.5:1 on white (4.54); #777777 does not (4.48).
        let passing = try #require(CSSColour("rgb(118,118,118)"))
        let failing = try #require(CSSColour("rgb(119,119,119)"))
        #expect(passing.contrast(with: white) >= 4.5 && failing.contrast(with: white) < 4.5)
        // An alpha colour is measured where it lands: 50% black on white is rgb(127.5,127.5,127.5).
        let halfBlack = try #require(CSSColour("rgba(0,0,0,0.50)")).over(white)
        #expect(abs(halfBlack.red - 127.5) < 1e-9 && halfBlack.alpha == 1)
        // The light palette before this change: its accent, its person-name teal and its secondary.
        for old in ["rgb(0,122,255)", "rgb(0,150,136)", "rgba(0,0,0,0.50)"] {
            let ratio = try #require(CSSColour(old)).over(white).contrast(with: white)
            #expect(ratio < 4.5, "\(old) is \(ratio):1 on white")
        }
        #expect(CSSColour("#0066cc") == nil && CSSColour("rgb(0,102)") == nil)
    }

    @Test("Every text colour is at least 4.5:1 against the page and the editorial note's tint, in both palettes")
    func everyTextColourMeetsAA() throws {
        for appearance in ReaderAppearance.allCases {
            let variables = Self.variables(appearance)
            let page = try #require(CSSColour(variables["color-background"] ?? ""), "\(appearance): no background")
            #expect(page.alpha == 1, "\(appearance): the page's background is not opaque")
            let note = try #require(CSSColour(variables["color-editorial-bg"] ?? ""), "\(appearance): no editorial tint")
                .over(page)
            for name in Self.textColourVariables.sorted() {
                let colour = try #require(CSSColour(variables[name] ?? ""), "\(appearance): --\(name) is not a colour")
                let onPage = colour.over(page).contrast(with: page)
                let onNote = colour.over(note).contrast(with: note)
                #expect(onPage >= 4.5, "\(appearance): --\(name) is \(String(format: "%.2f", onPage)):1 on the page")
                #expect(onNote >= 4.5, "\(appearance): --\(name) is \(String(format: "%.2f", onNote)):1 in an editorial note")
            }
        }
        // The stylesheet draws text in these variables and in nothing else, so a rule that drew text
        // in the table border's grey, or in a literal colour, would fail here.
        let colours = Self.rules(in: ReaderPage.documentCSS).compactMap { $0.declarations["color"] }
        let drawn = Set(colours.compactMap { colour -> String? in
            guard colour.hasPrefix("var(--") else { return nil }
            return String(colour.dropFirst("var(--".count).prefix { $0 != "," && $0 != ")" })
        })
        #expect(colours.allSatisfy { $0.hasPrefix("var(--") }, "a rule draws text in a literal colour: \(colours)")
        #expect(drawn == Self.textColourVariables, "the stylesheet draws text in \(drawn.sorted())")
        // L146 (#2274): `opacity` would fade a rule's text by an amount the measures above cannot see, as it faded the
        // collection preview's untitled section to 3.55:1, so no rule of the page may set one under 1.
        let faded = Self.rules(in: ReaderPage.documentCSS).filter { rule in
            rule.declarations["opacity"].map { (Double($0) ?? 0) < 1 } ?? false
        }
        #expect(faded.isEmpty, "a rule fades what it draws: \(faded.map { "\($0.selectors) opacity \($0.declarations["opacity"] ?? "")" })")
    }

    // MARK: - #1602: the highlight tints and the footnote wash

    /// The page and the editorial note's tint over it, the two grounds text is drawn on.
    private static func grounds(_ appearance: ReaderAppearance) throws -> (page: CSSColour, note: CSSColour) {
        let variables = variables(appearance)
        let page = try #require(CSSColour(variables["color-background"] ?? ""), "\(appearance): no background")
        let note = try #require(CSSColour(variables["color-editorial-bg"] ?? ""), "\(appearance): no editorial tint")
        return (page, note.over(page))
    }

    /// The `::highlight(frus-…)` rules of `css`: each one's name and declarations.
    private static func highlightRules(in css: String) -> [(name: String, declarations: [String: String])] {
        rules(in: css).compactMap { rule in
            guard rule.selectors.count == 1, let selector = rule.selectors.first,
                  selector.hasPrefix("::highlight("), selector.hasSuffix(")") else { return nil }
            return (String(selector.dropFirst("::highlight(".count).dropLast()), rule.declarations)
        }
    }

    @Test("Text inside a highlight is drawn in the highlight text colour, at least 4.5:1 over every tint, on the page and in an editorial note")
    func textInsideAHighlightMeetsAA() throws {
        let rules = Self.highlightRules(in: ReaderPage.documentCSS)
        #expect(rules.map(\.name) == HighlightColor.allCases.map { "frus-\($0.rawValue)" } + ["frus-stale"])
        var measured = 0
        var lowest = Double.infinity
        for appearance in ReaderAppearance.allCases {
            let variables = Self.variables(appearance)
            let grounds = try Self.grounds(appearance)
            let text = try #require(CSSColour(variables["color-highlight-text"] ?? ""),
                                    "\(appearance): --color-highlight-text is not a colour")
            let accent = try #require(CSSColour(variables["color-accent"] ?? ""))
            var linkUnder = 0
            for rule in rules {
                // The rule draws its text in the variable, which is what makes the tint's own
                // contrast the only one that matters: no link, footnote or secondary colour
                // reaches a highlight.
                #expect(rule.declarations["color"] == "var(--color-highlight-text)",
                        "::highlight(\(rule.name)) draws text in \(rule.declarations["color"] ?? "its own colour")")
                let tint = try #require(CSSColour(rule.declarations["background-color"] ?? ""),
                                        "::highlight(\(rule.name)) has no tint")
                for (name, ground) in [("the page", grounds.page), ("an editorial note", grounds.note)] {
                    let under = tint.over(ground)
                    let ratio = text.over(under).contrast(with: under)
                    #expect(ratio >= 4.5,
                            "\(appearance): text in a \(rule.name) highlight on \(name) is \(String(format: "%.2f", ratio)):1")
                    lowest = min(lowest, ratio)
                    measured += 1
                }
                // What #1602 reported: over the tint, a link in its own colour.
                let onPage = tint.over(grounds.page)
                if accent.over(onPage).contrast(with: onPage) < 4.5 { linkUnder += 1 }
            }
            // Seven of the eight tints in each palette put a link's own colour under 4.5:1 (all but
            // yellow in light, where it is 4.77, and all but purple in dark, where it is 4.62). If this
            // stops being true the tints have changed, and the rule above may no longer be needed.
            #expect(linkUnder == 7, "\(appearance): a link's own colour is under 4.5:1 on \(linkUnder) tints")
        }
        #expect(measured == 32, "two palettes, eight tints, two grounds")
        // The lowest is white on a yellow highlight inside an editorial note, dark palette: 5.08.
        #expect(abs(lowest - 5.08) < 0.01, "the lowest ratio is \(String(format: "%.2f", lowest))")
    }

    /// A row of the Research rail brings the reader to its highlight, and for two seconds the passage stands on the wash that a
    /// footnote's landing has (`HighlightLanding`, L216). The tint lies over the wash there, and the words over both.
    @Test("Text inside a highlight keeps 4.5:1 while the passage is washed, as a reader is brought to it")
    func textInsideAWashedHighlightMeetsAA() throws {
        var measured = 0
        var lowest = Double.infinity
        for appearance in ReaderAppearance.allCases {
            let variables = Self.variables(appearance)
            let grounds = try Self.grounds(appearance)
            let text = try #require(CSSColour(variables["color-highlight-text"] ?? ""))
            let wash = try #require(CSSColour(variables["color-accent-wash"] ?? ""), "\(appearance): no wash")
            for rule in Self.highlightRules(in: ReaderPage.documentCSS) {
                let tint = try #require(CSSColour(rule.declarations["background-color"] ?? ""))
                for (name, ground) in [("the page", grounds.page), ("an editorial note", grounds.note)] {
                    let under = tint.over(wash.over(ground))
                    let ratio = text.over(under).contrast(with: under)
                    #expect(ratio >= 4.5, "\(appearance): washed text in a \(rule.name) highlight on \(name) is \(String(format: "%.2f", ratio)):1")
                    lowest = min(lowest, ratio)
                    measured += 1
                }
            }
        }
        #expect(measured == 32, "two palettes, eight tints, two grounds")
        // White on yellow inside an editorial note in the dark again, with less to spare: 4.60.
        #expect(abs(lowest - 4.60) < 0.01, "the lowest ratio is \(String(format: "%.2f", lowest))")
    }

    // MARK: - L207: one tint for a colour everywhere, and a line for a reader who can't go by colour

    /// The page writes its own tints, and every export paints with `HighlightColor.tint` (the owner's answer 1062), so the
    /// two are held together here.
    @Test("The page paints each highlight in the tint every export paints it in", arguments: HighlightColor.allCases)
    func thePagePaintsTheKitsTint(_ color: HighlightColor) throws {
        let rule = try #require(Self.highlightRules(in: ReaderPage.documentCSS).first { $0.name == "frus-\(color.rawValue)" })
        let onPage = try #require(CSSColour(rule.declarations["background-color"] ?? ""))
        let kits = try #require(CSSColour(color.tint.css), "\(color.tint.css) is not a colour")
        #expect([onPage.red, onPage.green, onPage.blue, onPage.alpha] == [kits.red, kits.green, kits.blue, kits.alpha])
        // What Word shades with is the same tint on white paper, to the nearest whole number.
        let white = try #require(CSSColour("rgb(255,255,255)"))
        let paper = try #require(CSSColour.hex("#" + color.tint.onWhiteHex))
        let laid = kits.over(white)
        for (written, exact) in [(paper.red, laid.red), (paper.green, laid.green), (paper.blue, laid.blue)] {
            #expect(abs(written - exact) <= 0.5 + 1e-9, "\(color): Word's \(written) for \(exact)")
        }
        let solid = try #require(CSSColour.hex("#" + color.tint.solidHex))
        #expect([solid.red, solid.green, solid.blue] == [kits.red, kits.green, kits.blue])
    }

    /// Both manuals tell a reader the lines by name (the owner's answer 1058), so the shapes are pinned here.
    @Test("With Differentiate Without Color each highlight but a gray one has a line of its own, and nothing else changes")
    func everyColourHasALineOfItsOwn() {
        let lines = Self.highlightRules(in: ReaderPage.highlightLinesCSS)
        #expect(Self.rules(in: ReaderPage.highlightLinesCSS).count == lines.count, "a rule is about something else")
        #expect(lines.map(\.name) == HighlightColor.allCases.filter { $0 != .gray }.map { "frus-\($0.rawValue)" })
        #expect(lines.map { $0.declarations["text-decoration"] ?? "" }
                == ["underline solid 1.5px", "underline dashed 2px", "underline dotted 2.5px", "underline wavy 1.5px",
                    "underline double 1.5px", "underline solid 3.5px"],
                "thin for yellow, dashed for green, dotted for blue, wavy for pink, double for purple, thick for teal")
        #expect(lines.allSatisfy { Set($0.declarations.keys) == ["text-decoration", "text-underline-offset"] },
                "a line takes the text's own colour, and the tint and the text's colour stay the page's")
    }

    /// The owner's answer 1109. A mark that isn't text needs 3:1 (WCAG 1.4.11), and this one stands on the amber.
    @Test("A passage that needs review has a line over its words, at least 3:1 on the amber, and no colour of the reader's has one there")
    func aPassageThatNeedsReviewHasALineOverIt() throws {
        let amber = try #require(CSSColour(
            Self.declarations(of: "::highlight(frus-stale)", in: ReaderPage.documentCSS)["background-color"] ?? ""))
        var lowest = Double.infinity
        for appearance in ReaderAppearance.allCases {
            let css = ReaderPage.reviewLineCSS(appearance: appearance)
            let rules = Self.highlightRules(in: css)
            #expect(rules.map(\.name) == ["frus-stale"] && Self.rules(in: css).count == 1, "a rule is about something else")
            let declarations = try #require(rules.first?.declarations)
            #expect(Set(declarations.keys) == ["text-decoration"], "the amber and the words' colour stay the page's")
            let line = (declarations["text-decoration"] ?? "").split(separator: " ").map(String.init)
            #expect(line.dropLast() == ["overline", "solid", "2px"], "\(line)")
            let colour = try #require(CSSColour.hex(line.last ?? ""), "\(appearance): the line has no colour of its own")
            let grounds = try Self.grounds(appearance)
            for (name, ground) in [("the page", grounds.page), ("an editorial note", grounds.note)] {
                let ratio = colour.contrast(with: amber.over(ground))
                #expect(ratio >= 3, "\(appearance): the line on \(name) is \(String(format: "%.2f", ratio)):1")
                lowest = min(lowest, ratio)
            }
        }
        // The lowest is the dark palette's, inside an editorial note: 3.64.
        #expect(abs(lowest - 3.64) < 0.01, "the lowest ratio is \(String(format: "%.2f", lowest))")
        #expect(Self.highlightRules(in: ReaderPage.highlightLinesCSS)
            .allSatisfy { $0.declarations["text-decoration"]?.hasPrefix("underline ") == true })
    }

    @Test("The lines are no part of the page's stylesheet: a host adds them to its head, and without them the page is what it was")
    func theLinesAreNoPartOfThePage() async throws {
        #expect(!ReaderPage.documentCSS.contains("text-decoration: underline wavy"))
        #expect(Self.highlightRules(in: ReaderPage.documentCSS).allSatisfy { $0.declarations["text-decoration"] == nil })
        let page = ReaderPage.build(model: try await model())
        #expect(!page.contains("::highlight(frus-yellow) { text-decoration"))
    }

    // MARK: Large text (L201)

    /// iOS's point sizes for the four styles that the page's sizes grow as, at the usual size and at each one above it (Apple's
    /// Human Interface Guidelines): Body, Title 2, Subheadline and Footnote. The app reads them from the system, and
    /// `ReadingWidthTests` holds it to the sizes here.
    private static let iOSUsual = (body: 17.0, title2: 22.0, subheadline: 15.0, footnote: 13.0)
    private static let iOSLarger: [(name: String, body: Double, title2: Double, subheadline: Double, footnote: Double)] = [
        ("xLarge", 19, 24, 17, 15), ("xxLarge", 21, 26, 19, 17), ("xxxLarge", 23, 28, 21, 19),
        ("accessibility1", 28, 34, 25, 23), ("accessibility2", 33, 39, 30, 27), ("accessibility3", 40, 44, 36, 33),
        ("accessibility4", 47, 50, 42, 38), ("accessibility5", 53, 56, 49, 44)]

    /// What the app gives the page at one of iOS's sizes above the usual.
    static func scale(_ name: String) throws -> ReaderTextScale {
        let size = try #require(iOSLarger.first { $0.name == name })
        return ReaderTextScale(body: size.body / iOSUsual.body, heading: size.title2 / iOSUsual.title2,
                               dateline: size.subheadline / iOSUsual.subheadline, footnote: size.footnote / iOSUsual.footnote,
                               hostBody: size.body, isForAccessibility: name.hasPrefix("accessibility"))
    }

    private static func four(_ sizes: ReaderTextSizes) -> [Int] { [sizes.body, sizes.heading, sizes.dateline, sizes.footnote] }

    @Test("At each of iOS's text sizes a document at Medium has the sizes the owner chose from, up to 44 points")
    func theSizesAtMedium() throws {
        #expect(TextSizePreference.allCases.map { Self.four(ReaderTextSizes($0)) }
                == [[12, 15, 10, 9], [14, 18, 12, 11], [16, 20, 14, 13], [19, 24, 16, 15]], "the reader's own choice alone")
        let grown = try Self.iOSLarger.map { Self.four(try Self.scale($0.name).sizes(for: .medium)) }
        #expect(grown == [[16, 20, 14, 13], [17, 21, 15, 14], [19, 23, 17, 16], [23, 28, 20, 19], [27, 32, 24, 23],
                          [33, 36, 29, 28], [39, 41, 34, 32], [44, 46, 39, 37]])
    }

    /// The owner's answer 1091: a reader at Extra Large gets 53 points at iOS's largest, where three times 19 would be 59.
    @Test("No document's text passes the app's own, a larger choice is never a smaller document, and none is under its usual size")
    func theSizesOfTheOtherChoices() throws {
        #expect(Self.four(try Self.scale("accessibility5").sizes(for: .extraLarge)) == [53, 55, 47, 45])
        for size in Self.iOSLarger {
            let scale = try Self.scale(size.name), all = TextSizePreference.allCases.map(scale.sizes(for:))
            for (choice, sizes) in zip(TextSizePreference.allCases, all) {
                let usual = ReaderTextSizes(choice)
                #expect(Double(sizes.body) <= max(size.body, choice.bodyFontSize), "\(size.name), \(choice): \(sizes)")
                #expect(zip(Self.four(sizes), Self.four(usual)).allSatisfy { $0 >= $1 }, "\(size.name), \(choice): \(sizes)")
                #expect(sizes.heading > sizes.body, "\(size.name), \(choice): a heading no larger than its text")
            }
            #expect(zip(all, all.dropFirst()).allSatisfy { $0.body < $1.body && $0.footnote <= $1.footnote }, "\(size.name)")
        }
    }

    @Test("The style for larger text is a screen's alone, sets the page's four sizes, and says nothing of color",
          arguments: ["xLarge", "xxxLarge", "accessibility1", "accessibility5"])
    func theStyleForLargerText(_ name: String) throws {
        let scale = try Self.scale(name), css = ReaderPage.largeTextCSS(for: .medium, at: scale), rules = Self.rules(in: css)
        #expect(!rules.isEmpty && rules.allSatisfy { $0.atRule?.hasPrefix("@media screen") == true },
                "a printed page has the reader's own choice")
        let sizes = scale.sizes(for: .medium)
        #expect(Self.declarations(of: ":root", in: css)
                == ["--font-size-body": "\(sizes.body)px", "--font-size-heading": "\(sizes.heading)px",
                    "--font-size-dateline": "\(sizes.dateline)px", "--font-size-footnote": "\(sizes.footnote)px"])
        #expect(!rules.contains { $0.declarations.keys.contains { $0.contains("color") || $0 == "background" || $0 == "content" } })
        // The margins narrow on a narrow page, and at the sizes for accessibility alone (the owner's answer 1092).
        let narrow = rules.filter { $0.selectors == [".frus-document"] }
        #expect(narrow.map(\.atRule) == (scale.isForAccessibility ? ["@media screen and (max-width: \(ReaderPage.narrowPage)px)"] : []))
        #expect(narrow.allSatisfy { $0.declarations["padding"] == "20px \(ReaderPage.narrowMargin)px 40px" })
    }

    @Test("What a host may add is no part of the page's stylesheet, and the reader's boxed tables are the export's")
    func whatAHostMayAddIsNoPartOfThePage() {
        for added in ["position-try", "table-scroll", "overflow-wrap: break-word", "span-all", "container-type", "overline"] {
            #expect(!ReaderPage.documentCSS.contains(added), "\(added): every host's page has it")
        }
        let cards = Self.rules(in: ReaderPage.cardsInViewCSS)
        #expect(cards.map(\.atRule) == [nil, "@media screen and (max-width: \(ReaderPage.narrowPage)px)"])
        #expect(cards.first?.declarations == ["width": "max-content", "max-width": "min(340px, 50vw)",
                                              "position-try-fallbacks": "flip-block, --to-the-left, flip-block --to-the-left"],
                "a card turns upward at every width, and to the left where the right has no room")
        #expect(Self.declarations(of: ".table-scroll", in: ReaderPage.tableBoxCSS)["overflow-x"] == "auto")
        #expect(Self.declarations(of: ".table-scroll", in: ReaderPage.tableBoxCSS, onPaper: true)["overflow"] == "visible")
        #expect(Self.rules(in: ReaderPage.tableTitleInViewCSS).allSatisfy { $0.atRule == "@media screen" })
    }

    @Test("Every text colour is at least 4.5:1 on the wash behind a footnote a cross-reference arrived at")
    func everyTextColourMeetsAAOnTheArrivalWash() throws {
        for appearance in ReaderAppearance.allCases {
            let variables = Self.variables(appearance)
            let page = try Self.grounds(appearance).page
            let wash = try #require(CSSColour(variables["color-accent-wash"] ?? ""),
                                    "\(appearance): --color-accent-wash is not defined").over(page)
            for name in Self.textColourVariables.sorted() {
                let colour = try #require(CSSColour(variables[name] ?? ""))
                let ratio = colour.over(wash).contrast(with: wash)
                #expect(ratio >= 4.5, "\(appearance): --\(name) is \(String(format: "%.2f", ratio)):1 on the footnote wash")
            }
            // The wash is still a wash: it differs from the page it is laid on.
            #expect(wash.contrast(with: page) >= 1.1, "\(appearance): the wash is the page's own colour")
            // The fallback both palettes drew until #1602, since the variable was never defined.
            let old = try #require(CSSColour("rgba(120, 170, 255, 0.35)")).over(page)
            let accent = try #require(CSSColour(variables["color-accent"] ?? ""))
            #expect(accent.over(old).contrast(with: old) < 4.5)
        }
        // The stylesheet draws the wash through the variable in all four places (the footnote's
        // three since #1602, and the index entry's Reduce Motion rule since Lane 2 of the editors'
        // annotations follow-ups), and its fallback is the light palette's value, so a host without
        // the variable gets a wash that passes on a white page.
        let css = ReaderPage.documentCSS
        let light = try #require(Self.variables(.light)["color-accent-wash"])
        let washes = Self.rules(in: css).compactMap { $0.declarations["background-color"] }
            .filter { $0.contains("--color-accent-wash") }
        #expect(washes.count == 4, "the wash is drawn in \(washes.count) places")
        for wash in washes {
            let fallback = wash.dropFirst("var(--color-accent-wash,".count).dropLast()
            #expect(CSSColour(String(fallback)).map { [$0.red, $0.green, $0.blue, $0.alpha] }
                    == CSSColour(light).map { [$0.red, $0.green, $0.blue, $0.alpha] },
                    "the wash's fallback is \(fallback), not the light palette's \(light)")
        }
    }

    @Test("All text inside an export's highlight is drawn in the highlight text colour, whichever element is outside")
    func exportHighlightsDrawTheirTextInTheHighlightTextColour() throws {
        let rules = Self.rules(in: FRUSRenderNodeHTMLSerializer.highlightCSS)
        // One rule for each colour, in order, that sets its tint and nothing else, then the one that sets the text.
        #expect(rules.dropLast().map(\.selectors) == HighlightColor.allCases.map { ["mark.hl-\($0.rawValue)"] })
        #expect(rules.dropLast().map(\.declarations) == HighlightColor.allCases.map { ["background": $0.tint.css] })
        let text = try #require(rules.last)
        // The mark, which covers the words inside it and a mark inside a link, and what the injector finds inside a mark: a
        // link, a person's name, a dateline's words, each of which has a colour of its own on the page. The rule stands
        // after the page's own, and an attribute counts as a class does, so it wins over `a.pers-name` and `p.dateline`.
        #expect(text.selectors == ["mark[class^=\"hl-\"]", "mark[class^=\"hl-\"] *"])
        let colour = try #require(text.declarations["color"])
        #expect(colour.hasPrefix("var(--color-highlight-text,"))
        let fallback = try #require(CSSColour(String(colour.dropFirst("var(--color-highlight-text,".count).dropLast())))
        // An export is drawn in the light palette, on white.
        let white = try #require(CSSColour("rgb(255,255,255)"))
        let variables = Self.variables(.light)
        let drawn = try #require(CSSColour(variables["color-highlight-text"] ?? ""))
        #expect([fallback.red, fallback.green, fallback.blue, fallback.alpha] == [drawn.red, drawn.green, drawn.blue, drawn.alpha])
        var linkUnder = 0
        var datelineUnder: [String] = []
        for color in HighlightColor.allCases {
            let tint = try #require(CSSColour(color.tint.css), "\(color) has no tint").over(white)
            #expect(drawn.over(tint).contrast(with: tint) >= 4.5)
            for link in ["color-accent", "color-pers-name"] {
                let own = try #require(CSSColour(variables[link] ?? ""))
                if own.over(tint).contrast(with: tint) < 4.5 { linkUnder += 1 }
            }
            let dateline = try #require(CSSColour(variables["color-secondary"] ?? ""))
            if dateline.over(tint).contrast(with: tint) < 4.5 { datelineUnder.append(color.rawValue) }
        }
        // Every tint but yellow puts both link colours under 4.5:1, a person's name on purple as low as 2.47; and purple a
        // dateline's too, at 4.34, which is why the rule is for all text and not for links alone (L207).
        #expect(linkUnder == 12, "\(linkUnder) link-and-tint pairs are under 4.5:1 in their own colour")
        #expect(datelineUnder == ["purple"], "a dateline's own colour is under 4.5:1 on \(datelineUnder)")
    }

    @Test("Person and cross-reference links are underlined, so colour is not all that marks them, and a gloss keeps its dotted rule")
    func linksAreMarkedByMoreThanColour() {
        let css = ReaderPage.documentCSS
        for link in ["a.pers-name", "a.cross-ref"] {
            let rule = Self.declarations(of: link, in: css)
            #expect(rule["text-decoration"] == "underline" || rule["text-decoration-line"] == "underline",
                    "\(link) is not underlined: \(rule)")
            #expect(rule["text-decoration-thickness"] == "from-font" && rule["text-underline-offset"] != nil,
                    "\(link)'s underline is not the quiet one: \(rule)")
            // Hover stays distinct: the underline thickens.
            let hover = Self.declarations(of: "\(link):hover", in: css)
            #expect(hover["text-decoration-thickness"].map { $0 != "from-font" } == true,
                    "\(link):hover does not change the underline: \(hover)")
        }
        let gloss = Self.declarations(of: "a.gloss", in: css)
        #expect(gloss["border-bottom"]?.contains("dotted") == true, "a.gloss lost its dotted rule: \(gloss)")
        #expect(Self.declarations(of: "a.gloss:hover", in: css)["border-bottom-style"] == "solid")
        let broken = Self.declarations(of: "a.cross-ref-broken", in: css)
        #expect(broken["border-bottom"]?.contains("dotted") == true, "a.cross-ref-broken lost its dotted rule: \(broken)")
    }

    @Test("On paper the person and cross-reference links print without an underline and keep their colour, and on screen they keep the underline")
    func linksPrintPlain() {
        let css = ReaderPage.documentCSS
        let rules = Self.rules(in: css)
        // One print block, holding the one rule for the two links.
        let printRules = rules.filter { Self.isPrintOnly($0.atRule) }
        #expect(printRules.map(\.selectors) == [["a.pers-name", "a.cross-ref"]],
                "the print block holds \(printRules.map(\.selectors)), not the one rule for the two links")
        for link in ["a.pers-name", "a.cross-ref"] {
            let screen = Self.declarations(of: link, in: css)
            let paper = Self.declarations(of: link, in: css, onPaper: true)
            #expect(screen["text-decoration"] == "underline", "\(link) lost its underline on screen: \(screen)")
            #expect(paper["text-decoration"] == "none", "\(link) prints underlined: \(paper)")
            #expect(paper["color"] != nil && paper["color"] == screen["color"], "\(link) changes colour on paper: \(paper)")
        }
        // A gloss's dotted rule and a broken reference's are not underlines, and print as on screen.
        for other in ["a.gloss", "a.cross-ref-broken"] {
            #expect(Self.declarations(of: other, in: css, onPaper: true) == Self.declarations(of: other, in: css),
                    "\(other) prints differently from the screen")
        }
        // The reading attributes a rule to the at-rule it sits in, and leaves the block at its end:
        // without that, a print rule would be read as the screen's, or a later rule as paper's.
        let arrived = rules.first { $0.selectors == [".fn-list-item.fn-arrived"] && $0.atRule != nil }
        #expect(arrived?.atRule?.hasPrefix("@media (prefers-reduced-motion") == true,
                "the reduced-motion rule was not read inside its block: \(String(describing: arrived))")
        #expect(rules.contains { $0.selectors == [".fn-list-item"] && $0.atRule == nil },
                "the rule after the reduced-motion block was not read as a top-level rule")
    }

    /// #2275: the words a screen reader says before a classification chip, *Classification markings:*, are drawn
    /// nowhere, take a box of one pixel and are left out of a selection, on paper as on screen. Printing a page through
    /// WebKit, as the Mac's File ▸ Print does, left them out of the PDF's text, and printed the marking (L146).
    @Test("The words for a screen reader are drawn nowhere and left out of a selection, on paper as on screen (#2275)")
    func theHiddenWordsStayHiddenOnPaper() {
        let css = ReaderPage.documentCSS
        let screen = Self.declarations(of: ".visually-hidden", in: css)
        let hiding = ["position": "absolute", "width": "1px", "height": "1px", "overflow": "hidden",
                      "clip-path": "inset(50%)", "white-space": "nowrap", "user-select": "none"]
        for (property, value) in hiding {
            #expect(screen[property] == value, "`.visually-hidden` sets \(property) to \(screen[property] ?? "nothing")")
        }
        #expect(Self.declarations(of: ".visually-hidden", in: css, onPaper: true) == screen,
                "the words print differently from the screen")
    }

    // MARK: - WCAG 2.2's 2.5.8: the links of a list item of links alone

    /// The selectors of the rule that draws the links of a list item of links alone as boxes at least
    /// 24 px square: `li.links-only`, which the serializer writes for an item with no text beside its
    /// links (`FRUSRenderNodeHTMLSerializer.holdsLinksAlone(_:)`), as an index entry whose page numbers
    /// the TEI prints with no comma between them (FRUS Explorer Light's axe check, 2026-11-11). A link
    /// in formatting inside the item is one level down. Since 2026-11-12 the rule takes the item's
    /// gloss links too, and the links of the two lists below a document that names its people and
    /// terms on `@ana` (`.named-list`), one to a line at the footnotes' size.
    static let linksAloneSelectors = [
        ".frus-list > li.links-only > a.cross-ref", ".frus-list > li.links-only > a.pers-name",
        ".frus-list > li.links-only > a.gloss",
        ".frus-list > li.links-only > * > a.cross-ref", ".frus-list > li.links-only > * > a.pers-name",
        ".frus-list > li.links-only > * > a.gloss",
        ".named-list > li > a.pers-name", ".named-list > li > a.gloss",
    ]

    /// The glosses among `linksAloneSelectors`, whose dotted rule is drawn as an underline in a box.
    static let boxedGlossSelectors = [
        ".frus-list > li.links-only > a.gloss", ".frus-list > li.links-only > * > a.gloss",
        ".named-list > li > a.gloss",
    ]

    /// The footnote markers beside the links of a list item of links alone.
    static let boxedMarkerSelectors = [
        ".frus-list > li.links-only > button.fn-marker", ".frus-list > li.links-only > * > button.fn-marker",
    ]

    /// Such an item holds no text but its links, so the inline exception of WCAG 2.2's 2.5.8 (Target
    /// Size (Minimum)) does not reach them: each must be a target 24 px square, or stand 24 px clear
    /// of the next. Drawn inline they were neither, as axe found on frus1961-63v06's index. On paper
    /// there is nothing to follow, so the rules are the screen's alone, and their boxes sit at the top
    /// of their line, where a list's bullet stays beside a long title's first line. A gloss's dotted
    /// rule is a border, which in a box would sit at its foot and run its width, so a boxed gloss
    /// draws it as a dotted underline, solid on hover as the border is; and a footnote marker, whose
    /// `line-height: 0` gives its box no height, so that axe sees no target, is a box too, its number
    /// at the top, where a raised number sits. What the boxes measure in WebKit is
    /// `LinksAloneTargetRenderTests`' (Xcode's alone).
    @Test("On screen the links of a list item of links alone, glosses and footnote markers among them, and of the named lists are boxes at least 24 px square, and no other rule takes a link out of its line")
    func theLinksOfAnItemOfLinksAloneAre24PxTargets() throws {
        let rules = Self.rules(in: ReaderPage.documentCSS)
        func rule(_ selectors: [String]) throws -> (selectors: [String], declarations: [String: String], atRule: String?) {
            let matching = rules.filter { $0.selectors == selectors }
            #expect(matching.count == 1, "\(matching.count) rules for \(selectors)")
            let rule = try #require(matching.first)
            #expect(rule.atRule == "@media screen", "\(selectors) sits inside \(rule.atRule ?? "no at-rule")")
            return rule
        }
        #expect(try rule(Self.linksAloneSelectors).declarations
                == ["display": "inline-block", "min-width": "24px", "min-height": "24px", "vertical-align": "top"])
        #expect(try rule(Self.boxedGlossSelectors).declarations
                == ["border-bottom": "none", "text-decoration": "underline dotted", "text-decoration-thickness": "1px",
                    "text-underline-offset": "0.2em"])
        #expect(try rule(Self.boxedGlossSelectors.map { $0 + ":hover" }).declarations == ["text-decoration-style": "solid"])
        #expect(try rule(Self.boxedMarkerSelectors).declarations
                == ["display": "inline-flex", "align-items": "flex-start", "min-width": "24px", "min-height": "24px",
                    "line-height": "1", "vertical-align": "top"])
        // No colour of their own: the links keep their rules', which the tests above read, and the
        // gloss its dotted rule's colour, which is its text's. And no other rule sets how a link is
        // displayed.
        for selectors in [Self.linksAloneSelectors, Self.boxedGlossSelectors, Self.boxedMarkerSelectors] {
            #expect(try rule(selectors).declarations.keys.allSatisfy { !$0.contains("color") }, "\(selectors)")
        }
        let others = rules.filter { other in
            ![Self.linksAloneSelectors, Self.boxedMarkerSelectors].contains(other.selectors)
                && other.declarations["display"] != nil
                && other.selectors.contains { $0.contains("a.cross-ref") || $0.contains("a.pers-name") || $0.contains("a.gloss") }
        }
        #expect(others.isEmpty, "other rules set a link's display: \(others.map(\.selectors))")
    }

    #if !SWIFT_PACKAGE // HTMLTemplate and FRUSTheme are the app's
    @Test("The app's HTMLTemplate and FRUSTheme forward to the kit's page and variables")
    @MainActor
    func theAppsNamesForwardToTheKit() async throws {
        let model = try await model()
        for (scheme, appearance) in [(ColorScheme.light, ReaderAppearance.light), (.dark, .dark)] {
            for size in TextSizePreference.allCases {
                // The app's page has two styles besides: a footnote's card that stays on the screen (L201), and the line over
                // a passage that needs review (L216).
                let added = [ReaderPage.cardsInViewCSS, ReaderPage.reviewLineCSS(appearance: appearance)]
                #expect(HTMLTemplate.build(model: model, colorScheme: scheme, textSize: size)
                        == ReaderPage.build(model: model, appearance: appearance, textSize: size,
                                            head: added.map { "<style>\n\($0)\n</style>\n" }.joined()))
                #expect(FRUSTheme.cssVariables(colorScheme: scheme, textSize: size)
                        == ReaderPage.cssVariables(appearance: appearance, textSize: size))
            }
        }
        #expect(HTMLTemplate.documentCSS == ReaderPage.documentCSS)
        #expect(HTMLTemplate.figureCSS == ReaderPage.figureCSS)
    }
    #endif
}

#if !SWIFT_PACKAGE // CollectionItemHTMLRenderer is the app's
// MARK: - CollectionExportContrastTests

/// The collection HTML export's own stylesheet layer, measured against WCAG 2.2 AA (#1602).
///
/// #1578 brought the reader's page to 4.5:1 and named this layer as left under it. The layer draws
/// its text in literal colours on literal backgrounds, so no test read them: `ReaderPageTests`
/// reads the kit's variables. Five rules were under 4.5:1, the three #1602 listed and two it did
/// not: the contents panel's page numbers, and the AI-attribution caption on its second ground.
///
/// Each text colour is listed with the element whose background it is drawn on, and a rule that
/// draws text and is not listed fails, so a new rule is measured or the suite says so.
///
/// Version history:
///   1.0 — Session 2026-10-09: #1602 — initial implementation
///   1.1 — L34: the contents rows' line in small type (`nav .toc-line`) and the notes' heading at every level
///          (`.fn-section-heading`), which names the reader's `--color-secondary`: a colour the layer names by
///          a variable of the reader's is read as the light palette the export is drawn in gives it, an
///          `rgba(…)` laid over its ground before it is measured, as `ReaderPageTests` measures the reader's
///   1.2 — L146 (#2274): the live preview's untitled section (`.untitled-section`) is measured on the page and in the
///          contents panel, and no rule of the layer may fade what it draws with `opacity`, which the colour check
///          cannot see when the rule sets no colour of its own
@Suite("The collection HTML export's own colours meet 4.5:1 (#1602)")
struct CollectionExportContrastTests {

    /// Each rule that draws text in a colour of its own, and the selector of every element it is
    /// drawn inside that sets a background. `body` is the page, white.
    static let grounds: [String: [String]] = [
        ".collection-note": ["body"], "nav h2": ["nav"], "nav a": ["nav"], ".toc-page": ["nav"],
        ".doc-url": ["body"],
        "aside.research-note strong": ["aside.research-note"], "aside.research-note p": ["aside.research-note"],
        ".summary-label": [".summary-block"], ".source-note": ["body"],
        ".collection-subtitle": ["body"], ".collection-author": ["body"], ".collection-project": ["body"],
        ".collection-project-question": ["body"],
        "footer.colophon": ["body"], "section.method-appendix": ["body"], "section.method-appendix h2": ["body"],
        ".headnote-label": [".headnote"], ".headnote em": [".headnote"], ".headnote-missing": [".headnote"],
        ".excerpt-block blockquote p": ["figure.excerpt-block"], "figcaption.excerpt-source": ["figure.excerpt-block"],
        ".see-also": ["body"], ".see-also strong": ["body"],
        // The caption closes a summary block and a filled headnote.
        ".ai-attribution": [".summary-block", ".headnote"],
        "ul.generated-rows a": ["body"], ".generated-secondary": ["body"],
        // L34: a row's line under a title of the author's, and the notes' heading at any level.
        "nav .toc-line": ["nav"], ".fn-section-heading": ["body"],
        ".citation-card-citation": [".citation-card"], ".citation-card-note": [".citation-card"],
        ".summary-placeholder-note": [".summary-placeholder"],
        // L146 (#2274): the live preview's untitled section, as its heading on the page and as its row in the contents.
        ".untitled-section": ["body", "nav"],
        // L193: the collection's own number, in a heading and over one.
        ".doc-number": ["body"],
    ]

    @Test("Every text colour of the export's own layer is at least 4.5:1 on each background it is drawn on")
    func everyOwnColourMeetsAA() throws {
        let css = CollectionItemHTMLRenderer.ownLayersCSS
        let rules = ReaderPageTests.rules(in: css).filter { !ReaderPageTests.isPrintOnly($0.atRule) }
        var measured = 0
        var seen: Set<String> = []
        for rule in rules {
            guard let value = rule.declarations["color"], value != "inherit" else { continue }
            let colour = try #require(Self.colour(value),
                                      "\(rule.selectors): \(value) is not a hex colour or a colour of the reader's")
            for selector in rule.selectors {
                seen.insert(selector)
                let grounds = try #require(Self.grounds[selector],
                                           "\(selector) draws text in \(value) and is not listed with its background")
                for ground in grounds {
                    let background = try #require(
                        ReaderPageTests.CSSColour.hex(ReaderPageTests.declarations(of: ground, in: css)["background"] ?? ""),
                        "\(ground) sets no background")
                    let ratio = colour.over(background).contrast(with: background)
                    #expect(ratio >= 4.5, "\(selector) (\(value)) is \(String(format: "%.2f", ratio)):1 on \(ground)")
                    measured += 1
                }
            }
        }
        // Counted: a parser that read no rule, or a layer left out of `ownLayersCSS`, would pass
        // by measuring nothing. 33 rules draw text; two are drawn on two grounds.
        #expect(seen == Set(Self.grounds.keys), "listed and not found: \(Set(Self.grounds.keys).subtracting(seen).sorted())")
        #expect(measured == 35)
    }

    /// #2274: `opacity` fades everything a rule draws, by an amount `everyOwnColourMeetsAA` cannot read when the rule
    /// sets no colour of its own. The live preview drew an untitled section at 55% of the colour it inherits, the
    /// page's text colour (`--color-primary`), on the page and in the contents panel, and the suite measured neither:
    /// the rule set no `color`, so it was neither measured nor reported as unlisted. FRUS Explorer Light's
    /// accessibility audit found it in Chromium. Here a rule that fades is measured as it draws, its own colour or the
    /// page's at its opacity on each ground it is listed with, and none may fade: a quiet line takes a quieter colour,
    /// which the test above measures.
    @Test("No rule of the export's own layer fades what it draws with opacity (#2274)")
    func noOwnRuleFadesWithOpacity() throws {
        let css = CollectionItemHTMLRenderer.ownLayersCSS
        let pageText = try #require(Self.colour("var(--color-primary)"), "the light palette names no --color-primary")
        var faded: [String] = []
        for rule in ReaderPageTests.rules(in: css) where !ReaderPageTests.isPrintOnly(rule.atRule) {
            guard let value = rule.declarations["opacity"] else { continue }
            let opacity = try #require(Double(value), "\(rule.selectors): opacity \(value) is not a number")
            guard opacity < 1 else { continue }
            let own = try rule.declarations["color"].map { colourValue in
                try #require(Self.colour(colourValue), "\(rule.selectors): \(colourValue) is not a colour this suite reads")
            }
            let drawn = own ?? pageText
            let shown = ReaderPageTests.CSSColour(red: drawn.red, green: drawn.green, blue: drawn.blue,
                                                  alpha: drawn.alpha * opacity)
            for selector in rule.selectors {
                let ratios = try (Self.grounds[selector] ?? ["body"]).map { ground in
                    let background = try #require(
                        ReaderPageTests.CSSColour.hex(ReaderPageTests.declarations(of: ground, in: css)["background"] ?? ""),
                        "\(ground) sets no background")
                    return "\(String(format: "%.2f", shown.over(background).contrast(with: background))):1 on \(ground)"
                }
                faded.append("\(selector) at opacity \(value) is \(ratios.joined(separator: " and "))")
            }
        }
        #expect(faded.isEmpty, "a rule fades what it draws: \(faded)")
    }

    /// A colour of the layer's: a hex colour, or one of the reader's variables (`var(--color-secondary)`) as
    /// the light palette the export is drawn in gives it, which is `rgba(…)` and is laid over its ground.
    static func colour(_ value: String) -> ReaderPageTests.CSSColour? {
        let value = resolved(value)
        return ReaderPageTests.CSSColour.hex(value) ?? ReaderPageTests.CSSColour(value)
    }

    /// A colour the layer names by one of the reader's variables (`var(--color-secondary)`), as the light
    /// palette the export is drawn in gives it; any other value as it is.
    static func resolved(_ value: String) -> String {
        guard value.hasPrefix("var(--"), value.hasSuffix(")") else { return value }
        let name = String(value.dropFirst("var(--".count).dropLast())
        return ReaderPageTests.variables(.light)[name] ?? value
    }

    @Test("The five colours #1602 replaced were under 4.5:1 where they were drawn")
    func theReplacedColoursFailed() throws {
        let hex = ReaderPageTests.CSSColour.hex
        let pairs: [(String, String, Double)] = [
            ("#777", "#fff", 4.48), ("#888", "#f0f4ff", 3.22), ("#888", "#f7f7f5", 3.30), ("#a06a00", "#fdf8ee", 4.35),
        ]
        for (text, ground, expected) in pairs {
            let ratio = try #require(hex(text)).contrast(with: try #require(hex(ground)))
            #expect(abs(ratio - expected) < 0.005, "\(text) on \(ground) is \(ratio)")
        }
        #expect(hex("#0066cc").map { [$0.red, $0.green, $0.blue] } == [0, 102, 204])
        #expect(hex("#fff").map { [$0.red, $0.green, $0.blue] } == [255, 255, 255])
        #expect(hex("rgb(0,0,0)") == nil && hex("#12") == nil && hex("#gggggg") == nil)
    }
}
#endif

#if !SWIFT_PACKAGE // HTMLTemplate and the WebKit harness are the app's
// MARK: - LinksAloneTargetRenderTests

/// Measures in the app's own web view what `ReaderPageTests.theLinksOfAnItemOfLinksAloneAre24PxTargets`
/// can only read the rule for: the boxes of a list's links, drawn from the serializer's markup
/// through the reader's real stylesheet (FRUS Explorer Light's axe check, 2026-11-11).
///
/// WCAG 2.2's 2.5.8 (Target Size (Minimum)) asks a target to be 24 CSS px square, or to stand 24 px
/// clear of the next, unless it sits in a sentence or among text that sets its line. An index entry
/// such as "Davis, Richard H., 18n 24n 131n" (frus1961-63v06, whose TEI prints no comma between the
/// pages) holds no text but its links. Drawn inline they were 16 px tall at Medium and a space apart,
/// and axe found seven such links on that index's page in Chromium, where a link holding a note's
/// italic n is two boxes, the n's 8 px wide. Here, at every text size, in the reader's default
/// column and in one narrow enough to wrap an entry: each link of an item of links alone is a box at
/// least 24 px square; each link of an item with text beside its links, a comma included, is drawn
/// inline as before; no two links' boxes overlap; and a link longer than its line wraps inside its
/// box, with what follows it on the next line. Which entries are which is the fixture's, written out
/// below, not the serializer's reading of them.
///
/// Since 2026-11-12 the boxes take an item's glosses, whose dotted rule is then an underline, and
/// the footnote markers beside its links, whose number sits at the top of the box, and the links of
/// the two lists below a document that names its people and terms on `@ana`.
///
/// Version history:
///   1.0 — 2026-11-11 (FRUS Explorer Light, S21b's follow-up): initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S21b's follow-up): glosses and footnote markers in an item
///          of links alone, a gloss beside text, and the named lists; a contents title that names a
///          person is one link, its item one of links alone
@Suite("Reader lists — the links of an item of links alone are boxes at least 24 px square (WCAG 2.2, 2.5.8)")
@MainActor
struct LinksAloneTargetRenderTests {

    /// One link's boxes as the page draws them, in viewport coordinates; a footnote marker's too.
    private struct MeasuredLink: Decodable {
        /// The link's text, so a failure names what it measured.
        let text: String
        /// Which of the list's items holds it, from 0.
        let entry: Int
        /// The element and its first class: `a.cross-ref`, `a.pers-name`, `a.gloss` or `button.fn-marker`.
        let kind: String
        /// Computed `display`.
        let display: String
        /// The border box's width.
        let width: Double
        /// The border box's height.
        let height: Double
        /// The border box's top edge.
        let top: Double
        /// `getClientRects()`, each `[left, top, width, height]`.
        let rects: [[Double]]
        /// Computed `text-decoration-line` and `text-decoration-style`, and `border-bottom-style`.
        let decorationLine: String
        let decorationStyle: String
        let borderBottomStyle: String
        /// The top of the element's text, a range over its contents: where a marker draws its number.
        let textTop: Double
    }

    /// Twelve entries, in two lists. Links and spaces alone, whose links are boxes: frus1961-63v06's
    /// "Davis, Richard H.," with six pages, each a note's (0); two one-digit pages after a name (1); a
    /// contents line with its title in bold, as frus1961-63v10-12mSupp prints its own (2); a contents
    /// title too long for its line (3); a name and a page with no space between, as frus1955-57v12's
    /// "Armour, Norman, Sr.,365" (4); a name alone, as a list of participants prints one (5); a link
    /// alone in a paragraph (6); a contents title that names a person, as frus1961-63v06's "List of
    /// Kennedy Administration Volumes", which the serializer writes as one link holding the whole
    /// title, where it was a nested link the browser split into two links and loose text (7); and, in
    /// a list of its own, a name beside its printed label, which floats in the margin (11). Text
    /// beside the links, which stay inline: frus1961-63v06's "Adzhubei, Aleksei I.," whose pages run
    /// with and without commas (8); "Brezhnev, Leonid I., 2, 3" (9); and an entry whose name is text
    /// (10). In a third list: a gloss alone, as a list of offices
    /// prints one (12, frus1969-76v33), a gloss alone in italics (13), a name and its office's gloss
    /// (14, frus1952-54v13p1's "Bonsal PSA"), a signature with its footnote (15, frus1961-63v06's "L.
    /// Brezhnev" in d18), whose links and marker are boxes; and a gloss beside a word, which stays
    /// inline with its dotted border (16).
    static let index = """
    <div type="document" subtype="historical-document" n="1" xml:id="d1">
      <list>
        <item><persName corresp="#p_DRH2">Davis, Richard H.,</persName>
          <ref target="#pg_18">18<hi rend="italic">n</hi></ref>
          <ref target="#pg_24">24<hi rend="italic">n</hi></ref>
          <ref target="#pg_131">131<hi rend="italic">n</hi></ref>
          <ref target="#pg_142">142<hi rend="italic">n</hi></ref>
          <ref target="#pg_268">268<hi rend="italic">n</hi></ref>
          <ref target="#pg_288">288<hi rend="italic">n</hi></ref></item>
        <item><persName corresp="#p_FPJ1">Farley, Philip J.,</persName> <ref target="#pg_7">7</ref> <ref target="#pg_9">9</ref></item>
        <item><hi rend="strong"><ref target="#preface">Preface</ref></hi> <ref target="#pg_III">III</ref></item>
        <item><ref target="#ch1">The Foreign Ministers Meeting at Geneva and the Question of Berlin, May Through August 1959</ref> <ref target="#pg_1">1</ref></item>
        <item><persName corresp="#p_ANS1">Armour, Norman, Sr.,</persName><ref target="#pg_365">365</ref></item>
        <item><persName corresp="#p_PWJ1">William Porter</persName></item>
        <item><p><ref target="#d5">Memorandum of Conversation</ref></p></item>
        <item><ref target="#subseriesvols"><hi rend="strong">List of <persName corresp="#p_KJF1">Kennedy</persName> Administration Volumes</hi></ref> <ref target="#pg_XXV">XXV</ref></item>
        <item><persName corresp="#p_AAI1">Adzhubei, Aleksei I.,</persName>
          <ref target="#pg_26">26</ref>, <ref target="#pg_44">44<hi rend="italic">n</hi></ref>
          <ref target="#pg_65">65</ref></item>
        <item><persName corresp="#p_BLI1">Brezhnev, Leonid I.,</persName> <ref target="#pg_2">2</ref>, <ref target="#pg_3">3</ref></item>
        <item>Dean, Arthur H., <ref target="#pg_236">236</ref>, <ref target="#pg_238">238</ref>–<ref target="#pg_239">239</ref></item>
      </list>
      <list>
        <label>(c)</label>
        <item><persName corresp="#p_TPH1">Phil Talbot</persName></item>
      </list>
      <list>
        <item><gloss target="#t_SALT_1">SALT</gloss></item>
        <item><hi rend="italic"><gloss target="#t_S_1">S</gloss></hi></item>
        <item><persName corresp="#p_BPW1">Bonsal</persName> <gloss target="#t_PSA1">PSA</gloss></item>
        <item><persName corresp="#p_BLI1"><hi rend="strong">L. Brezhnev</hi></persName><note n="1" xml:id="d1fn1">Printed from a copy that bears these typed signatures.</note></item>
        <item><gloss target="#t_NATO_1">NATO</gloss> countries</item>
      </list>
    </div>
    """

    /// How many links each entry holds, a footnote marker counted as one, and which entries hold links
    /// and spaces alone.
    static let linksPerEntry = [7, 3, 2, 2, 2, 1, 1, 2, 4, 3, 3, 1, 1, 1, 2, 2, 1]
    static let linksAloneEntries: Set<Int> = [0, 1, 2, 3, 4, 5, 6, 7, 11, 12, 13, 14, 15]

    /// Measures the page's list links and footnote markers, or `selector`'s elements: the entry each is
    /// in, its kind, its computed display, decoration and border, its boxes and where its text starts.
    private static func measuringScript(_ selector: String = ".frus-list a, .frus-list button.fn-marker") -> String {
        """
        (() => {
          const items = Array.from(document.querySelectorAll('.frus-list > li, .named-list > li'));
          return JSON.stringify(Array.from(document.querySelectorAll('\(selector)')).map((a) => {
            const box = a.getBoundingClientRect();
            const style = getComputedStyle(a);
            const text = document.createRange();
            text.selectNodeContents(a);
            return {
              text: a.textContent, entry: items.indexOf(a.closest('li')),
              kind: a.tagName.toLowerCase() + '.' + a.classList[0], display: style.display,
              width: box.width, height: box.height, top: box.top,
              rects: Array.from(a.getClientRects()).map((r) => [r.left, r.top, r.width, r.height]),
              decorationLine: style.textDecorationLine, decorationStyle: style.textDecorationStyle,
              borderBottomStyle: style.borderBottomStyle, textTop: text.getBoundingClientRect().top,
            };
          }));
        })()
        """
    }

    /// Whether two `[left, top, width, height]` rectangles share any area; edges that touch do not.
    private static func overlap(_ a: [Double], _ b: [Double]) -> Bool {
        a[0] < b[0] + b[2] && b[0] < a[0] + a[2] && a[1] < b[1] + b[3] && b[1] < a[1] + a[3]
    }

    @Test("Each link of an item of links alone is a box at least 24 px square, a link beside text stays inline, and no two links overlap",
          arguments: TextSizePreference.allCases)
    func linksAloneAreBoxes24PxSquare(textSize: TextSizePreference) async throws {
        let model = try await ListShapeFixtures.renderModel(Self.index)
        let harness = OffsetEngineTestHarness()
        // The reader's default column, and one of 30ch, narrow enough to wrap Davis's entry.
        for measure in [ReaderMeasure.classic, ReaderMeasure(ch: 30)] {
            let key = "\(textSize.rawValue), \(measure.css)"
            let html = HTMLTemplate.build(model: model, colorScheme: .light, textSize: textSize, measure: measure)
            #expect(html.components(separatedBy: "<li class=\"links-only\">").count == Self.linksAloneEntries.count + 1,
                    "\(key): the serializer marks other items than the fixture's \(Self.linksAloneEntries.count) of links alone")
            try await harness.load(html)
            let raw = try #require(try await harness.evaluateString(Self.measuringScript()),
                                   "\(key): the measuring script returned nothing")
            let links = try JSONDecoder().decode([MeasuredLink].self, from: Data(raw.utf8))
            let counts = Self.linksPerEntry.indices.map { entry in links.filter { $0.entry == entry }.count }
            #expect(counts == Self.linksPerEntry, "\(key): the entries hold \(counts) links")
            // The title that names a person is one link holding the whole title, and its name no link.
            #expect(links.filter { $0.entry == 7 }.map(\.text) == ["List of Kennedy Administration Volumes", "XXV"],
                    "\(key): the contents title is drawn as \(links.filter { $0.entry == 7 }.map(\.text))")
            for link in links {
                let label = "\(key): “\(link.text)” (\(link.kind), entry \(link.entry))"
                if Self.linksAloneEntries.contains(link.entry) {
                    let display = link.kind == "button.fn-marker" ? "inline-flex" : "inline-block"
                    #expect(link.display == display && link.width >= 23.95 && link.height >= 23.95,
                            "\(label) is \(link.display), \(link.width) × \(link.height) px")
                } else if link.kind != "button.fn-marker" {
                    #expect(link.display == "inline", "\(label), beside text, is drawn \(link.display)")
                }
                // A boxed gloss's dotted rule is an underline, under the term; beside text it keeps its border.
                if link.kind == "a.gloss" {
                    let boxed = Self.linksAloneEntries.contains(link.entry)
                    #expect(boxed ? link.borderBottomStyle == "none" && link.decorationLine.contains("underline")
                                    && link.decorationStyle == "dotted"
                                  : link.borderBottomStyle == "dotted" && !link.decorationLine.contains("underline"),
                            "\(label): border \(link.borderBottomStyle), decoration \(link.decorationLine) \(link.decorationStyle)")
                }
                // A boxed marker's number is at the top of its box, where a raised number sits: it starts
                // no more than 2 px below the box's top edge, and its glyph's box, taller than its
                // line-height of 1, rises a little above it (2.2 px in WebKit at Extra Large).
                if link.kind == "button.fn-marker" {
                    #expect(link.textTop <= link.top + 2 && link.textTop >= link.top - link.height / 4,
                            "\(label): its number starts at \(link.textTop), its box at \(link.top), \(link.height) px tall")
                }
            }
            // A target another overlaps is not its own size, and a tap there could land on either.
            for (index, link) in links.enumerated() {
                for other in links[(index + 1)...] {
                    let overlapping = link.rects.contains { mine in other.rects.contains { Self.overlap(mine, $0) } }
                    #expect(!overlapping, "\(key): “\(link.text)” and “\(other.text)” overlap")
                }
            }
            // In the narrow column Davis's entry wraps, so its boxes stack as well as stand in a row,
            // and the long contents title wraps inside its box, its page on the line after it.
            if measure != .classic {
                #expect(Set(links.filter { $0.entry == 0 }.map(\.top)).count > 1, "\(key): Davis's entry does not wrap")
                let contents = links.filter { $0.entry == 3 }
                if contents.count == 2 {
                    #expect(contents[1].top >= contents[0].top + contents[0].height - 0.5,
                            "\(key): the page \(contents[1].top) does not follow the title's box \(contents[0].top) + \(contents[0].height)")
                }
            }
        }
    }

    /// The persons and terms a document names on its `@ana`, which the reader lists below it, one to a
    /// line at the footnotes' size (#1599), each entry a link alone: drawn inline, about 22.6 px apart
    /// at Medium, they were neither 24 px square nor 24 px clear of the next.
    @Test("The links of the lists below a document that names its people and terms are boxes at least 24 px square, a term's dotted rule an underline, and no two overlap",
          arguments: TextSizePreference.allCases)
    func namedListsAreBoxes24PxSquare(textSize: TextSizePreference) async throws {
        var model = try await ListShapeFixtures.renderModel("""
            <div type="document" subtype="historical-document" n="1" xml:id="d1"><p>Text.</p></div>
            """)
        model.listedReferences = ListedReferences(
            persons: [PersonEntry(ref: "p_RD1", name: "Rusk, Dean"), PersonEntry(ref: "p_BMG1", name: "Bundy, McGeorge")],
            terms: [GlossEntry(ref: "t_S_1", term: "S", definition: "Secretary of State"),
                    GlossEntry(ref: "t_NATO_1", term: "NATO", definition: "North Atlantic Treaty Organization")])
        let html = HTMLTemplate.build(model: model, colorScheme: .light, textSize: textSize)
        #expect(html.components(separatedBy: "<ul class=\"named-list\">").count == 3,
                "\(textSize.rawValue): the reader did not write the two named lists")
        let harness = OffsetEngineTestHarness()
        try await harness.load(html)
        let raw = try #require(try await harness.evaluateString(Self.measuringScript(".named-list a")),
                               "\(textSize.rawValue): the measuring script returned nothing")
        let links = try JSONDecoder().decode([MeasuredLink].self, from: Data(raw.utf8))
        #expect(links.map(\.text) == ["Rusk, Dean", "Bundy, McGeorge", "S", "NATO"], "\(textSize.rawValue)")
        for link in links {
            let label = "\(textSize.rawValue): “\(link.text)” (\(link.kind))"
            #expect(link.display == "inline-block" && link.width >= 23.95 && link.height >= 23.95,
                    "\(label) is \(link.display), \(link.width) × \(link.height) px")
            if link.kind == "a.gloss" {
                #expect(link.borderBottomStyle == "none" && link.decorationLine.contains("underline")
                        && link.decorationStyle == "dotted",
                        "\(label): border \(link.borderBottomStyle), decoration \(link.decorationLine) \(link.decorationStyle)")
            }
        }
        for (index, link) in links.enumerated() {
            for other in links[(index + 1)...] {
                let overlapping = link.rects.contains { mine in other.rects.contains { Self.overlap(mine, $0) } }
                #expect(!overlapping, "\(textSize.rawValue): “\(link.text)” and “\(other.text)” overlap")
            }
        }
    }
}

// MARK: - LargeTextRenderTests

/// The reader's page at iOS's larger text sizes, measured in WebKit at the widths of an iPhone SE, an iPhone 17 and an iPad's
/// column (L201; the owner's answers 1090 to 1092).
///
/// The page is drawn as the app draws it: `HTMLTemplate.build` with the scale that iOS's size makes, and each table in its box.
/// The stylesheet's own margins and the footnote cards' place below their numbers were right for text of 12 to 19 points. At
/// 44, *Memorandum* in a heading didn't fit between them on an iPhone SE, a card opened below the foot of the screen, and a
/// table took the page sideways with it.
///
/// Version history:
///   1.0 — 2026-12-31 (row L201): initial implementation
///   1.1 — 2027-01-01 (row L217): a card whose number stands at the end of its line, with a long note and a short one
@Suite("The reader's page at iOS's larger text sizes keeps its words, its cards and its tables on the screen (L201)")
@MainActor
struct LargeTextRenderTests {

    /// A document with what large text strains: a long heading, a word wider than an iPhone SE's line at the largest size
    /// (*telecommunications*), footnotes at both ends of a line, a table of seven columns, and a labelled list.
    static let document = """
    <div type="document" subtype="historical-document" n="95" xml:id="d95">
      <head>95. Memorandum From the President’s Special Assistant for National Security Affairs to President Carter<note n="1" xml:id="d95fn1">Source: Carter Library, National Security Council, Institutional Files, Box 14. Top Secret. Outside the System.</note></head>
      <opener><dateline><placeName>Washington</placeName>, <date when="1978-10-20">October 20, 1978</date></dateline></opener>
      <p>The institutionalized<note n="2" xml:id="d95fn2">Not printed.</note> assessment is now complete, and I believe it would be most useful if you read the Overview, which was prepared largely in this office, with some assistance.<note n="3" xml:id="d95fn3">The Comprehensive Net Assessment for 1977 is printed as Document 4. It was sent to the President with a covering memorandum on the same day.</note></p>
      \((1...12).map { "<p>Paragraph \($0) gives a good sense of what is in the much larger supporting papers, which are concise.<note n=\"\($0 + 3)\" xml:id=\"d95fn\($0 + 3)\">Note \($0 + 3), of a length to take more than one line of its card.</note></p>" }.joined())
      <p>The telecommunications agreement was not discussed.</p>
      <list><label>(1)</label><item>Responsibilities of the intercontinental forces</item><label>(2)</label><item>Another</item></list>
      <table rows="3" cols="7"><head>Table 5. Shares of Global Power Resources, by Region and by Year</head>\((1...3).map { r in "<row>" + (1...7).map { "<cell>Population \(r)\($0)</cell>" }.joined() + "</row>" }.joined())</table>
    </div>
    """

    /// The web view's size for each device's page, in points.
    enum Screen: String, CaseIterable, Sendable {
        case iPhoneSE, iPhone17, iPad
        var size: CGSize {
            switch self {
            case .iPhoneSE: CGSize(width: 375, height: 593)
            case .iPhone17: CGSize(width: 402, height: 762)
            case .iPad: CGSize(width: 816, height: 838)
            }
        }
    }

    /// The document's page at one of iOS's sizes, or at the usual one, loaded in a web view of the screen's size.
    private func open(at name: String?, on screen: Screen, boxingTables: Bool = true) async throws -> OffsetEngineTestHarness {
        let model = try await ListShapeFixtures.renderModel(Self.document)
        let harness = OffsetEngineTestHarness()
        harness.webView.frame = CGRect(origin: .zero, size: screen.size)
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light, textScale: try name.map(ReaderPageTests.scale),
                                                  boxesTables: boxingTables))
        return harness
    }

    private func number(_ script: String, in harness: OffsetEngineTestHarness) async throws -> Double {
        let said = try #require(try await harness.evaluateString("String(\(script))"), "the page answered nothing: \(script)")
        return try #require(Double(said), "the page answered \(said)")
    }

    @Test("The page never moves sideways, whatever is on it, though the table is wider than the page",
          arguments: Screen.allCases, ["xxxLarge", "accessibility1", "accessibility3", "accessibility5"])
    func thePageStaysPut(_ screen: Screen, _ name: String) async throws {
        let harness = try await open(at: name, on: screen)
        let wide = try await number("document.documentElement.scrollWidth", in: harness)
        #expect(wide <= screen.size.width + 0.5, "\(screen.rawValue), \(name): the page is \(wide) points wide")
        guard screen != .iPad else { return }
        let table = try await number("document.querySelector('.frus-table').getBoundingClientRect().width", in: harness)
        #expect(table > screen.size.width, "precondition: the table fits, and says nothing")
    }

    @Test("A table's title is within the page, and stays where it is as the table slides under it",
          arguments: [Screen.iPhoneSE, .iPhone17], [nil, "accessibility5"] as [String?])
    func aTablesTitleStays(_ screen: Screen, _ name: String?) async throws {
        let harness = try await open(at: name, on: screen)
        let raw = try #require(try await harness.evaluateString("""
            (() => { const box = document.querySelector('.table-scroll'), title = box.querySelector('caption'), at = () => title.getBoundingClientRect();
              const before = at(); box.scrollLeft = 150; return JSON.stringify([before.left, before.right, at().left, box.scrollLeft]); })()
            """))
        let places = try JSONDecoder().decode([Double].self, from: Data(raw.utf8))
        try #require(places[3] == 150, "precondition: the table is wider than its box, and slides")
        #expect(places[0] >= 0 && places[1] <= screen.size.width + 0.5, "the title runs from \(places[0]) to \(places[1])")
        #expect(abs(places[2] - places[0]) < 1.5, "the title went from \(places[0]) to \(places[2]) with the table")
    }

    @Test("Without its box the table takes the page sideways with it, at the usual text size too")
    func aTableWithoutItsBox() async throws {
        let harness = try await open(at: nil, on: .iPhone17, boxingTables: false)
        #expect(try await number("document.documentElement.scrollWidth", in: harness) > 402)
    }

    @Test("At iOS's largest text size Memorandum fits on a line of an iPhone SE, and a line of text holds 15 letters")
    func theLongWordsFit() async throws {
        let harness = try await open(at: "accessibility5", on: .iPhoneSE)
        let lines = try await number("""
            (() => { const t = document.querySelector('.doc-heading').firstChild, r = new Range(), i = t.data.indexOf('Memorandum');
              r.setStart(t, i); r.setEnd(t, i + 10); return new Set([...r.getClientRects()].map(b => Math.round(b.top))).size; })()
            """, in: harness)
        #expect(lines == 1, "Memorandum is broken across \(lines) lines")
        let room = try await number("""
            (() => { const p = document.querySelector('.frus-document p.body'), s = getComputedStyle(p); const probe = document.createElement('span');
              probe.textContent = 'most useful if y'; probe.style.cssText = 'position: absolute; white-space: nowrap'; p.append(probe);
              const w = probe.getBoundingClientRect().width; probe.remove(); return p.getBoundingClientRect().width - w; })()
            """, in: harness)
        #expect(room >= 0, "sixteen letters are \(-room) points wider than the line")
    }

    /// One card, opened with its number at a place on the screen.
    private struct Card: Decodable {
        let number: Int, top: Double, bottom: Double, left: Double, right: Double, numberTop: Double, numberBottom: Double
    }

    /// Opens each footnote's card, `count` of them, with its number brought to `place` in the view.
    private func cards(with place: String, in harness: OffsetEngineTestHarness, of count: Int = 15) async throws -> [Card] {
        let raw = try #require(try await harness.evaluateString("""
            JSON.stringify([...document.querySelectorAll('.frus-document button.fn-marker')].map((b, i) => {
              b.scrollIntoView({ block: '\(place)', behavior: 'instant' }); b.click();
              const card = document.getElementById(b.getAttribute('popovertarget')), c = card.getBoundingClientRect(), n = b.getBoundingClientRect();
              card.hidePopover();
              return { number: i + 1, top: c.top, bottom: c.bottom, left: c.left, right: c.right, numberTop: n.top, numberBottom: n.bottom };
            }))
            """))
        let cards = try JSONDecoder().decode([Card].self, from: Data(raw.utf8))
        try #require(cards.count == count && cards.allSatisfy { $0.bottom > $0.top }, "precondition: every card opens")
        return cards
    }

    /// At the usual text size too: the first fault was seen there, on an iPhone 17 (L201).
    @Test("A footnote's card stays on the screen and off its own number, wherever the number stands",
          arguments: Screen.allCases, [nil, "xLarge", "xxxLarge", "accessibility1", "accessibility5"] as [String?])
    func theCardsStayInView(_ screen: Screen, _ name: String?) async throws {
        let harness = try await open(at: name, on: screen)
        for place in ["start", "center", "end"] {
            for card in try await cards(with: place, in: harness) {
                #expect(card.top > -1 && card.bottom < screen.size.height + 1 && card.left > -1 && card.right < screen.size.width + 1,
                        "\(screen.rawValue), \(name ?? "the usual size"), its number at the \(place) of the view: \(card)")
                #expect(card.top >= card.numberBottom - 1 || card.bottom <= card.numberTop + 1, "the card is over its number: \(card)")
            }
        }
    }

    /// Why a page needs ``ReaderPage/cardsInViewCSS``: a reader who touches a number on the last line sees nothing happen, and a
    /// number near its line's end leaves its card a column of a few words.
    @Test("Without it a card whose number stands on the view's last line opens below the view, and others are narrow and tall")
    func aCardWithNowhereToGo() async throws {
        let harness = OffsetEngineTestHarness()
        harness.webView.frame = CGRect(origin: .zero, size: Screen.iPhone17.size)
        try await harness.load(ReaderPage.build(model: try await ListShapeFixtures.renderModel(Self.document)))
        // The first numbers stand too near the document's top to be brought to the view's last line.
        let last = try await cards(with: "end", in: harness).filter { $0.numberBottom > 762 - 2 }
        try #require(last.count > 4, "precondition: only \(last.count) numbers stand on the view's last line")
        #expect(last.allSatisfy { $0.top > 762 - 2 }, "a card has room without the style: \(last)")
        #expect(try await cards(with: "center", in: harness).contains { $0.right - $0.left < 160 && $0.bottom - $0.top > 90 })
        let mended = try await cards(with: "center", in: try await open(at: nil, on: .iPhone17))
        #expect(mended.allSatisfy { $0.right - $0.left > 370 }, "a card isn't as wide as the page")
    }

    /// A document whose first note stands at the end of its title, as many do: a telegram to Saigon of August 4, 1961, with its
    /// own source note (*1961–1963, Volume I*, Document 113).
    static let telegram = """
    <div type="document" subtype="historical-document" n="113" xml:id="d113">
      <head>113. Telegram From the Department of State to the Embassy in Vietnam<note n="1" xml:id="d113fn1">Source: Department of State, Central Files, 751K.5-MSP/7-3161. Secret; Priority. Drafted by Wood, Silver, and other members of the Viet-Nam Task Force; cleared with various other officers in the Departments of State, Defense, and the Treasury, as well as with the Bureau of the Budget, the International Cooperation Administration, and the President (per Rostow); repeated to CINCPAC for PolAd; and pouched to Phnom Penh, Bangkok, Vientiane, Paris, London, Ottawa, New Delhi, and Tokyo.</note></head>
      <p>Ambassador Nolting is requested to transmit the letter to President Diem at once.</p>
    </div>
    """

    /// The same, with the first words of its source note alone, which a narrow column holds within the view.
    static let telegramOfAShortNote = telegram.replacing(/(Secret; Priority\.).*?<\/note>/) { "\($0.1)</note>" }

    /// On an iPad with the Research rail open, where the page is 752 points wide (the owner's answer 1143). The whole note as a
    /// narrow column runs off the view's foot, and that alone would send it to the left. Its first words fit where they are, in a
    /// column of 107 points by 171, so nothing but the card's own width moves them.
    @Test("A card whose number stands at the end of its line keeps its width, to the left of the number, where it was a narrow column",
          arguments: [false, true])
    func aCardAtTheEndOfItsLine(_ isShort: Bool) async throws {
        let model = try await ListShapeFixtures.renderModel(isShort ? Self.telegramOfAShortNote : Self.telegram), measure = ReaderMeasure(ch: 87)
        func first(_ page: String) async throws -> Card {
            let harness = OffsetEngineTestHarness()
            harness.webView.frame = CGRect(x: 0, y: 0, width: 752, height: 1000)
            try await harness.load(page)
            return try #require(try await cards(with: "center", in: harness, of: 1).first)
        }
        let before = try await first(ReaderPage.build(model: model, measure: measure))
        try #require(before.right - before.left < 200 && before.bottom - before.top > (isShort ? 120 : 400), "precondition: it has room as it was: \(before)")
        let now = try await first(HTMLTemplate.build(model: model, colorScheme: .light, measure: measure))
        #expect(now.right - now.left > 330 && now.bottom - now.top < 300, "the card is still a column: \(now)")
        #expect(now.left < before.left - 200 && now.right < before.right, "it doesn't open to the left: \(now)")
        #expect(now.top > now.numberBottom + 5, "it covers the line its number is on: \(now)")
    }

    @Test("Neither the sizes nor a table's box changes a letter of the page, so no highlight moves")
    func theLettersAreTheSame() async throws {
        let usual = try await open(at: nil, on: .iPhone17, boxingTables: false).evalFlatText()
        try #require(usual.contains("institutionalized") && usual.contains("Population 37"), "precondition: the text is whole")
        for name in ["xxxLarge", "accessibility5"] {
            #expect(try await open(at: name, on: .iPhone17).evalFlatText() == usual, "\(name)")
        }
    }
}
#endif
