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

// MARK: - ReaderPrintingTests

/// The stylesheet of the copy that a reader's page prints (`ReaderPrinting`, row L207), read as text by `ReaderPageTests`' own
/// reading of a stylesheet. `ReaderPrintingRenderTests`, Xcode's alone, runs the script in WebKit and reads the paper.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207; the owner's answer 1084): initial implementation
///   1.1 — 2026-12-31 (row L216; the owner's answer 1109): the line over a passage that needs review
@Suite("FRUSCoreKit — what the reader's page prints (L207)")
struct ReaderPrintingTests {

    typealias Page = ReaderPageTests

    /// The marks' rules of the stylesheet, in order: each mark's class and what the rule declares.
    private static func marks(lines: Bool) -> [(name: String, declarations: [String: String])] {
        Page.rules(in: ReaderPrinting.css(linesUnderHighlights: lines)).compactMap { rule in
            guard rule.selectors.count == 1, let selector = rule.selectors.first,
                  selector.hasPrefix(".frus-paper mark.") else { return nil }
            return (String(selector.dropFirst(".frus-paper mark.".count)), rule.declarations)
        }
    }

    @Test("Paper shows the copy and nothing else, and the screen shows nothing of it", arguments: [false, true])
    func paperShowsTheCopyAlone(lines: Bool) {
        let css = ReaderPrinting.css(linesUnderHighlights: lines)
        #expect(Page.declarations(of: ".frus-paper", in: css) == ["display": "none"])
        #expect(Page.declarations(of: ".frus-paper", in: css, onPaper: true)["display"] == "block")
        #expect(Page.declarations(of: "body > :not(.frus-paper)", in: css, onPaper: true) == ["display": "none"])
        // Every other rule is paper's, and is about the copy or hides what isn't.
        for rule in Page.rules(in: css) where !(rule.selectors == [".frus-paper"] && rule.atRule == nil) {
            #expect(Page.isPrintOnly(rule.atRule), "\(rule.selectors) is the screen's too")
            #expect(rule.selectors.allSatisfy { $0.hasPrefix(".frus-paper") || $0 == "body > :not(.frus-paper)" },
                    "\(rule.selectors) reaches the page itself")
        }
    }

    /// A page in the dark palette prints as one in the light: WebKit leaves out the dark background, and printed the light text
    /// on white at 2.05 to 1.
    @Test("The copy has every color of the light palette, and draws its text in it")
    func thePaletteIsTheLightOne() {
        let paper = Page.declarations(of: ".frus-paper", in: ReaderPrinting.css(linesUnderHighlights: false), onPaper: true)
        let light = Page.variables(.light).filter { $0.key.hasPrefix("color-") }
        #expect(light.count == 11, "the palette has \(light.count) colors")
        for (name, color) in light { #expect(paper["--\(name)"] == color, "--\(name) is \(paper["--\(name)"] ?? "missing")") }
        // The body's own color is worked out in the page's palette, and the copy would inherit it.
        #expect(paper["color"] == "var(--color-primary)")
        // The size of the text and the width of its column stay the page's.
        #expect(Set(paper.keys) == Set(light.keys.map { "--\($0)" }).union(["display", "color"]))
    }

    @Test("A mark prints in the color an export has on white paper, and its words in black, at least 4.5:1; and so does the amber of a passage that needs review")
    func theTintsAreTheExports() throws {
        let rules = Self.marks(lines: false).filter { $0.declarations["background-color"] != nil }
        #expect(rules.map(\.name) == HighlightColor.allCases.map { "frus-\($0.rawValue)" } + ["frus-stale"])
        let tints = HighlightColor.allCases.map(\.tint) + [HighlightTint.needsReview]
        #expect(rules.map(\.declarations) == tints.map { ["background-color": "#\($0.onWhiteHex)"] })

        // WebKit prints a background only where it is told to, and a mark's text in its highlight's color, not in its link's.
        let mark = Page.declarations(of: ".frus-paper mark", in: ReaderPrinting.css(linesUnderHighlights: false), onPaper: true)
        #expect(mark["print-color-adjust"] == "exact")
        #expect(mark["color"] == "var(--color-highlight-text)")
        // Two marks side by side reach under each other by half a pixel, and no letter moves for it.
        #expect(mark["margin"] == "0 -0.5px" && mark["padding"] == "0 0.5px")

        let text = try #require(Page.CSSColour(Page.variables(.light)["color-highlight-text"] ?? ""))
        #expect([text.red, text.green, text.blue, text.alpha] == [0, 0, 0, 1], "the words over a highlight are not black")
        for rule in rules {
            let ground = try #require(Page.CSSColour.hex(rule.declarations["background-color"] ?? ""), "\(rule.name) is not a color")
            #expect(text.contrast(with: ground) >= 4.5, "\(rule.name): \(text.contrast(with: ground)):1")
        }
    }

    @Test("The page draws a passage that needs review in the amber the kit has for it")
    func theAmberIsThePages() throws {
        let page = try #require(Page.CSSColour(
            Page.declarations(of: "::highlight(frus-stale)", in: ReaderPage.documentCSS)["background-color"] ?? ""))
        let kits = try #require(Page.CSSColour(HighlightTint.needsReview.css))
        #expect([page.red, page.green, page.blue, page.alpha] == [kits.red, kits.green, kits.blue, kits.alpha])
        #expect(!HighlightColor.allCases.map(\.tint).contains(.needsReview))
    }

    /// The owner's answer 1058, on paper: the same lines as on the screen, each word for word.
    @Test("With Differentiate Without Color each mark has the page's own line, and without it none")
    func theLinesAreThePages() {
        let page = Page.rules(in: ReaderPage.highlightLinesCSS)
        let lined = Self.marks(lines: true).suffix(from: Self.marks(lines: false).count)
        #expect(lined.map { "::highlight(\($0.name))" } == page.flatMap(\.selectors))
        #expect(lined.map(\.declarations) == page.map(\.declarations))
        #expect(!page.isEmpty && Self.marks(lines: false).allSatisfy { $0.declarations["text-underline-offset"] == nil })
    }

    /// The owner's answer 1109, on paper: the light page's line, since paper always has the light palette.
    @Test("A passage that needs review prints with the page's line over its words, for every reader", arguments: [false, true])
    func theLineOverIsThePages(lines: Bool) {
        let page = Page.rules(in: ReaderPage.reviewLineCSS(appearance: .light))
        let over = Self.marks(lines: lines).filter { $0.declarations["text-decoration"]?.hasPrefix("overline") == true }
        #expect(over.map { "::highlight(\($0.name))" } == page.flatMap(\.selectors) && page.count == 1)
        #expect(over.map(\.declarations) == page.map(\.declarations))
    }

    /// L212: a collection's web page has kept an attachment whole, and a heading with what follows it, since L191. The reader's page
    /// had no such rule, so the title of a chart that is an attachment of its own could stand at a page's foot without it. What the
    /// rules do on paper is `ReaderPrintingRenderTests`'.
    @Test("On paper an attachment and a figure are kept whole, a heading stays with what follows it, and the copy closes on nothing (L212)")
    func whereThePagesBreak() throws {
        let rules = Page.rules(in: ReaderPrinting.css(linesUnderHighlights: false))
        func rule(_ selectors: [String], inWebKit: Bool = false) throws -> [String: String] {
            let atRule = inWebKit ? "@media print\n@supports (font: -apple-system-body)" : "@media print"
            return try #require(rules.first { $0.selectors == selectors.map { ".frus-paper " + $0 } && $0.atRule == atRule },
                                "no rule for \(selectors)").declarations
        }
        #expect(try rule([".attachment", ".frus-figure"]) == ["break-inside": "avoid"])
        #expect(try rule(["> :last-child"]) == ["padding-bottom": "0", "margin-bottom": "0"])
        // An attachment's label is a `<strong>` in the line over its heading: only a block can be kept with what follows it.
        #expect(try rule([".attachment > strong:first-child"]) == ["display": "block"])
        let headings = [".attachment > strong:first-child", ".attachment-heading", ".list-heading", ".fn-section-heading"]
        #expect(try rule(headings) == ["break-after": "avoid"])
        #expect(try rule(headings, inWebKit: true) == ["break-inside": "avoid"])
        // The box that asks for room gives its height back, so nothing on the page moves.
        #expect(try rule(headings.map { $0 + "::after" }, inWebKit: true)
                == ["content": "\"\"", "display": "block", "height": "var(--heading-room, 5rem)",
                    "margin-bottom": "calc(-1 * var(--heading-room, 5rem))"])
        // The page draws each of these classes, or its rule keeps nothing.
        for heading in [".attachment-heading", ".list-heading", ".fn-section-heading"] {
            #expect(!Page.rules(in: ReaderPage.documentCSS).filter { $0.selectors.contains { $0.hasSuffix(heading) } }.isEmpty, "\(heading)")
        }
    }

    /// L217: WebKit shrinks a page for the widest thing on it, to half its size at most, and cuts what is wider still. The script
    /// measures what a table's width comes to by its type, and these rules set it by the paper's width. What they do on paper is
    /// `ReaderPrintingRenderTests`'.
    @Test("On paper a table wider than the text is in the page's own type, or as much smaller as the paper's width asks, and takes the page's side margins where it needs them (L217)")
    func aTableFitsThePaper() throws {
        let css = ReaderPrinting.css(linesUnderHighlights: false), script = ReaderPrinting.script()
        let own = try #require(Page.declarations(of: ".frus-table", in: ReaderPage.documentCSS)["font-size"])
        #expect(Page.declarations(of: ".frus-paper .frus-fitted > .frus-table", in: css, onPaper: true)
                == ["font-size": "min(\(own), calc((100cqi - var(--frus-rest) - 1px) * var(--frus-per)))"])
        let padding = try #require(Page.declarations(of: ".frus-document", in: ReaderPage.documentCSS)["padding"]).split(separator: " ")
        let side = try #require(padding.count > 1 ? Int(padding[1].dropLast(2)) : nil, "the page's side margin isn't in \(padding)")
        let box = Page.declarations(of: ".frus-paper .frus-fitted", in: css, onPaper: true)
        #expect(box == ["container-type": "inline-size",
                        "margin-inline": "calc(-0.5 * clamp(0px, var(--frus-wants) - 100%, \(side * 2)px))"])
        for name in ["--frus-wants", "--frus-rest", "--frus-per"] {
            #expect(script.contains("box.style.setProperty('\(name)'") && css.contains("var(\(name))"), "\(name)")
        }
        // A table that the text's column has room for on an ordinary page is left alone, and no other box is a container.
        #expect(script.contains("if (wide <= \(ReaderPrinting.paperWidth - side * 2)) return;") && script.contains("box.classList.add('frus-fitted');"))
        let containers = Page.rules(in: css).filter { $0.declarations.keys.contains { $0.hasPrefix("container") } }
        #expect(containers.map(\.selectors) == [[".frus-paper .frus-fitted"]])
    }

    @Test("The script holds its stylesheet whole: nothing in it can end the string it stands in", arguments: [false, true])
    func theScriptHoldsItsStylesheet(lines: Bool) {
        let css = ReaderPrinting.css(linesUnderHighlights: lines), script = ReaderPrinting.script(linesUnderHighlights: lines)
        #expect(script.contains("style.textContent = `\(css)`;"))
        #expect(script.filter { $0 == "`" }.count == 2)
        #expect(!css.contains("\\") && !css.contains("${"))
    }
}
