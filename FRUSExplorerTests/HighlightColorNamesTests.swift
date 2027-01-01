// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CoreGraphics
import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - HighlightColorNamesTests

/// What the reader calls the highlight colors (`HighlightColorNames`; row L207, the owner's answers 963, 1061 and 1064): what a
/// screen shows for a color, what a typed name comes to, and where the names are kept.
///
/// Other suites hold the names where they show: `SelectionEditMenuItemTests` in the menu over a selection,
/// `CollectionPassageListTests` in *Add Highlighted Passages…*, and `ResearchDataImporterTests` from an export.
/// `SelectionEditMenuTests`, in the UI target, gives a name in Settings, finds it in the menu and in Research, and changes it
/// there.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
///   1.1 — 2026-12-31 (row L201, #2428): what VoiceOver says when a highlight is made, moved to another color, or taken off,
///         and that each place that does so says it
@Suite("The reader's names for the highlight colors (L207)")
struct HighlightColorNamesTests {

    @Test("A color with a name is shown by it, and said with the color where only a dot stands for it")
    func whatAColorIsCalled() {
        let names = HighlightColorNames().naming(.blue, "Policy")
        #expect(names.given(.blue) == "Policy" && names.given(.green) == nil)
        #expect(names.shown(.blue) == "Policy" && names.shown(.green) == "Green")
        #expect(names.spoken(.blue) == "Policy, blue" && names.spoken(.green) == "Green")
        #expect(names.listTitle(.blue) == "Policy" && names.listTitle(.green) == "Green Highlights")
        // Two colors can have one name, and VoiceOver tells them apart.
        let both = names.naming(.teal, "Policy")
        #expect(both.shown(.teal) == both.shown(.blue) && both.spoken(.teal) == "Policy, teal")
        #expect(DocumentHighlight.Color.allCases.map(HighlightColorNames().shown)
                == ["Yellow", "Green", "Blue", "Pink", "Purple", "Teal", "Gray"])
    }

    @Test("A typed name is one line with no white space at its ends, and the color's own name is no name", arguments: [
        ("Policy", "Policy"), ("  Policy \t", "Policy"), ("Cold War\nletters", "Cold War letters"), ("a\r\n\r\nb", "a b"),
        ("外交政策", "外交政策"), ("Économie", "Économie"), ("👩‍👩‍👧‍👦", "👩‍👩‍👧‍👦"), ("a \"b\" / c", "a \"b\" / c"),
        ("", nil), (" \n\t ", nil), ("Blue", nil), (" Blue ", nil), ("Bluebooks", "Bluebooks"), ("Green", "Green"),
    ] as [(String, String?)])
    func whatATypedNameComesTo(typed: String, name: String?) {
        #expect(HighlightColorNames.name(typed: typed, for: .blue) == name)
        // And it reads back from what is stored as it was given.
        let names = HighlightColorNames().naming(.blue, typed)
        #expect(names.given(.blue) == name && HighlightColorNames(json: names.json) == names)
    }

    /// The owner's answer 1095 (L201, #2428). A highlight is a color on the page, and VoiceOver said nothing of it.
    @Test("VoiceOver says that a passage is highlighted, in what color, and that a highlight is gone")
    func whatIsSaidOfAHighlight() {
        let names = HighlightColorNames().naming(.blue, "Policy")
        #expect(HighlightAnnouncement.colored(.yellow).words(names) == "Highlighted in yellow")
        #expect(HighlightAnnouncement.colored(.blue).words(names) == "Highlighted as Policy, blue")
        #expect(HighlightAnnouncement.colored(.blue).words(HighlightColorNames()) == "Highlighted in blue")
        #expect(HighlightAnnouncement.removed.words(names) == "Highlight removed")
    }

    /// Read from the source, since no unit test can hear an announcement. The reader's page on iPhone and iPad and the Mac's
    /// each make a highlight, one card recolors it, and the card and the review after an update take it off. Its row in the
    /// Research rail does both (L216).
    @Test("Each place that makes a highlight, recolors it, or takes it off says so")
    func everyPlaceSaysIt() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("FRUSExplorer")
        func count(_ words: String, in file: String) throws -> Int {
            NaturalLanguageReadinessScanTests.code(try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8))
                .components(separatedBy: words).count - 1
        }
        for file in ["DocumentView/DocumentView.swift", "App/MacDocumentView.swift"] {
            #expect(try count("modelContext.insert(highlight)", in: file) == 1, "precondition: \(file) makes a highlight in one place")
            #expect(try count("HighlightAnnouncement.colored(color).post(highlightNames)", in: file) == 1, "\(file) says nothing of it")
        }
        let card = "DocumentView/HighlightColorControls.swift", review = "DocumentView/DocumentChangeReviewSheet.swift"
        let rail = "DocumentView/ResearchRailView.swift"
        #expect(try count("HighlightReview.recolor(", in: card) == count("HighlightAnnouncement.colored(color).post(names)", in: card))
        #expect(try count("HighlightReview.recolor(", in: rail) == 1
                && count("HighlightAnnouncement.colored(color).post(highlightNames)", in: rail) == 1, "the rail's rows")
        for file in [card, review, rail] {
            #expect(try count("HighlightReview.delete(", in: file) == count("HighlightAnnouncement.removed.post(", in: file), "\(file)")
        }
    }

    @Test("A menu shows the beginning of a long name, and a list the whole of it")
    func aLongNameInAMenu() {
        let forty = String(repeating: "x", count: HighlightColorNames.longestInMenu)
        #expect(HighlightColorNames().naming(.pink, forty).inMenu(.pink) == forty)
        let long = "Everything the embassy in Paris said about the quarantine"
        let names = HighlightColorNames().naming(.pink, long)
        #expect(names.inMenu(.pink) == "Everything the embassy in Paris said ab…" && names.shown(.pink) == long)
    }

    /// By the word that a highlight stores and not by the color, so that a version that knows seven keeps the name of an eighth.
    @Test("The names are stored as one JSON text by the colors' words, the same text for the same names and an empty one for none")
    func howTheyAreStored() {
        let names = HighlightColorNames().naming(.pink, "People").naming(.blue, "Policy")
        #expect(names.json == #"{"blue":"Policy","pink":"People"}"#)
        #expect(names.naming(.pink, "").naming(.blue, "Blue").json == "" && HighlightColorNames().json == "")
        for unreadable in ["", "not json", "[]", #"{"blue":3}"#, #"{"blue":""}"#] {
            #expect(HighlightColorNames(json: unreadable) == HighlightColorNames(), "\(unreadable)")
        }
        let later = HighlightColorNames(json: #"{"blue":"Policy","orange":"Trade"}"#)
        #expect(later.naming(.blue, "Law").json == #"{"blue":"Law","orange":"Trade"}"#)
        #expect(later.naming(.blue, "").json == #"{"orange":"Trade"}"#)
    }

    /// The record is the one that the lists' order is on, and the settings sync's: the earliest made, so that two devices that
    /// each made one agree (`SyncedPreferences.canonical(in:create:)`).
    @Test("A name is saved on the one preferences record, the earliest, and where nothing changes no record is made")
    @MainActor
    func givingAName() throws {
        let container = try ModelContainer.makeTestContainer(), context = container.mainContext
        // As every view's `@Query(sort: \SyncedPreferences.createdAt)` reads them, once saved.
        func records() throws -> [SyncedPreferences] {
            try ModelContext(container).fetch(FetchDescriptor<SyncedPreferences>(sortBy: [SortDescriptor(\.createdAt)]))
        }
        HighlightColorNames.give("", to: .blue, in: context)
        HighlightColorNames.give("Blue", to: .blue, in: context)
        #expect(try records().isEmpty, "leaving Settings with no name given made a preferences record")
        // Nor does one wait here unsaved: the context would save it by itself a moment later.
        #expect(try context.fetch(FetchDescriptor<SyncedPreferences>()).isEmpty, "a record waits to be saved")

        HighlightColorNames.give(" Policy ", to: .blue, in: context)
        #expect(try records().map(\.highlightNamesJSON) == [#"{"blue":"Policy"}"#])

        // Another device's record, made later, comes from iCloud. The first still counts, and takes the next name.
        let other = SyncedPreferences()
        other.createdAt = .now.addingTimeInterval(3_600)
        other.highlightNamesJSON = #"{"blue":"Law"}"#
        context.insert(other)
        try context.save()
        #expect(HighlightColorNames(in: try records()).shown(.blue) == "Policy")
        let changed = try #require(try records().first).updatedAt
        HighlightColorNames.give("People", to: .pink, in: context)
        #expect(try records().map(\.highlightNamesJSON) == [#"{"blue":"Policy","pink":"People"}"#, #"{"blue":"Law"}"#])
        // An import keeps the newer of two sets, so a name has to date the set it's in.
        #expect(try #require(try records().first).updatedAt > changed)

        // Clearing the field gives the color its own name back.
        HighlightColorNames.give("", to: .blue, in: context)
        #expect(HighlightColorNames(in: try records()).shown(.blue) == "Blue")
        #expect(try records().first?.highlightNamesJSON == #"{"pink":"People"}"#)
        #expect(HighlightColorNames(in: []) == HighlightColorNames())
    }

    @Test("Rename asks by the color's name, and says how to go back to its own")
    @MainActor
    func theQuestion() {
        // The one that Research asks. Its field holds the name, and Settings has a field for each color.
        let names = HighlightColorNames().naming(.gray, "To check")
        #expect(HighlightColorQuestion.title(names.shown(.gray)) == "Rename To check")
        #expect(HighlightColorQuestion.title(HighlightColorNames().shown(.gray)) == "Rename Gray")
        #expect(HighlightColorQuestion.message("Gray")
                == "The name shows wherever the color does. To go back to “Gray,” clear the field.")
    }

    // MARK: Where a color is said

    /// The owner's answer 1064 is that the reader's name shows wherever the color does. So a screen asks the names what to call
    /// a color, and only the names themselves, the page and the question that give them, the words for a dot that has no name,
    /// and Settings' search read a color's own. A screen that read `displayName` would go on saying *Blue*.
    @Test("No other screen says a highlight color by its own name")
    func everyScreenAsksTheNames() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var found: Set<String> = [], read = 0
        for file in AppSourceTree.swiftFiles(in: root) {
            let source = try String(contentsOf: file, encoding: .utf8)
            read += 1
            for line in source.split(separator: "\n") where !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                if line.contains(/[cC]olor\??\.displayName|HighlightColor\.allCases\.map\(\\\.displayName\)/) {
                    found.insert(file.lastPathComponent)
                }
            }
        }
        #expect(read > 500, "the scan read \(read) files")
        #expect(found == ["HighlightColorNames.swift", "HighlightColorsView.swift", "HighlightColorControls.swift",
                          "FloatingSelectionBar.swift", "SettingsPaneModel.swift"],
                "say it through HighlightColorNames.shown(_:) or spoken(_:)")
    }
}

// MARK: - HighlightColorsUsedTests

/// The colors the reader highlighted in last (`HighlightColorsUsed`; row L207, the owner's answers 1059 and 1060): the two that
/// the menu over a selection begins with, and the one that ⇧⌘H highlights in.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
@Suite("The highlight colors used last (L207)")
struct HighlightColorsUsedTests {

    @Test("Two colors begin the menu, in their usual order, and yellow and green stand in until two have been used", arguments: [
        (nil, nil, [.yellow, .green]), (.teal, nil, [.yellow, .teal]), (.yellow, nil, [.yellow, .green]),
        (.green, nil, [.yellow, .green]), (.pink, .blue, [.blue, .pink]), (.blue, .pink, [.blue, .pink]),
        (.gray, .yellow, [.yellow, .gray]),
    ] as [(HighlightColor?, HighlightColor?, [HighlightColor])])
    func theTwo(last: HighlightColor?, before: HighlightColor?, two: [HighlightColor]) {
        #expect(HighlightColorsUsed.two(last: last, before: before) == two)
    }

    @Test("They're read from the highlights, by when each was made, in any document and on any device")
    @MainActor
    func fromTheHighlights() throws {
        let container = try ModelContainer.makeTestContainer(), context = container.mainContext
        @discardableResult
        func highlight(_ word: String, at time: TimeInterval, in document: String = "d1") -> DocumentHighlight {
            let highlight = DocumentHighlight(volumeId: "v1", documentId: document, startOffset: 0, endOffset: 4, colorTag: word,
                                              renderingVersion: "v")
            highlight.createdAt = Date(timeIntervalSince1970: time)
            context.insert(highlight)
            return highlight
        }
        func newest() throws -> [DocumentHighlight] { try context.fetch(HighlightColorsUsed.newest) }

        #expect(HighlightColorsUsed.lastTwo(in: context) == [.yellow, .green])
        #expect(HighlightColorsUsed.last(try newest()) == .yellow, "⇧⌘H has a color before the first highlight")

        let latest = highlight("pink", at: 30)
        #expect(HighlightColorsUsed.lastTwo(in: context) == [.yellow, .pink])
        highlight("pink", at: 20, in: "d2")
        highlight("teal", at: 10, in: "d3")
        highlight("blue", at: 5)
        #expect(HighlightColorsUsed.lastTwo(in: context) == [.pink, .teal], "the other color used last, and not the last highlight but one")
        #expect(HighlightColorsUsed.last(try newest()) == .pink)
        #expect(try newest().count == 1, "the reader's page and the Mac's window read one highlight for it")

        // One made in a color that only a later version knows is passed over: it can't be made here.
        highlight("orange", at: 40)
        #expect(HighlightColorsUsed.lastTwo(in: context) == [.pink, .teal])
        #expect(HighlightColorsUsed.last(try newest()) == .pink)

        // A passage moved to another color keeps the time it was made, so the newest one's move counts.
        HighlightReview.recolor(latest, to: .gray)
        #expect(HighlightColorsUsed.lastTwo(in: context) == [.pink, .gray])
        #expect(HighlightColorsUsed.last(try newest()) == .gray)
    }
}

// MARK: - HighlightColorsOnScreenTests

/// How the seven colors are drawn beside the reader's page: in Research's list of a color, on the page of a reader who can't go
/// by color, and in a PDF (row L207).
///
/// `ReaderPageTests` holds the page's own tints and the lines' shapes, and `CollectionRenderingPinTests` the web page's and
/// Word's.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
@Suite("The highlight colors in Research, on the page and in a PDF (L207)")
struct HighlightColorsOnScreenTests {

    /// Until L207 a row showed a document's three newest passages of any color, so the list for blue could show none of the blue
    /// (the owner's answer 1061).
    @Test("In a color's list a document's passages in that color come first, each part the newest first, and in no other list")
    @MainActor
    func aColorsListShowsItsPassagesFirst() throws {
        let container = try ModelContainer.makeTestContainer()
        let highlights = ["yellow", "yellow", "pink", "blue", "pink"].enumerated().map { place, word in
            let highlight = DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: place, endOffset: place + 1,
                                              colorTag: word, renderingVersion: "v")
            container.mainContext.insert(highlight)
            return highlight
        }
        func row(listing color: HighlightColor?) -> [Int] {
            ResearchDocumentEntry(id: "v1/d1", volumeId: "v1", documentId: "d1", latestNote: nil, noteCount: 0, allTagIds: [],
                                  collectionIds: [], highlights: highlights, listedColor: color)
                .highlightsAsShown.map(\.startOffset)
        }
        #expect(row(listing: nil) == [0, 1, 2, 3, 4])
        #expect(row(listing: .pink) == [2, 4, 0, 1, 3])
        #expect(row(listing: .blue) == [3, 0, 1, 2, 4])
        // The row's list is for the color its item names, and for no other kind of list.
        #expect(ResearchSidebarItem.highlightColor(.pink).highlightColor == .pink)
        #expect(ResearchSidebarItem.allAnnotated.highlightColor == nil && ResearchSidebarItem.tag(UUID()).highlightColor == nil)
    }

    /// The lines are an addition to the head, so that every other reader's page is what it was (the owner's answer 1058).
    @Test("With Differentiate Without Color the page's head ends with the lines, the rest is as it was, and the page loads again")
    @MainActor
    func theLinesUnderTheWords() async throws {
        let model = try await ListShapeFixtures.renderModel(
            #"<div type="document" xml:id="d1"><p>The Ambassador saw the Foreign Minister.</p></div>"#)
        for scheme in [ColorScheme.light, .dark] {
            let page = HTMLTemplate.build(model: model, colorScheme: scheme)
            let lined = HTMLTemplate.build(model: model, colorScheme: scheme, linesUnderHighlights: true)
            #expect(HTMLTemplate.build(model: model, colorScheme: scheme, linesUnderHighlights: false) == page)
            #expect(page.components(separatedBy: "</head>").count == 2)
            #expect(lined == page.replacingOccurrences(of: "</head>", with: "<style>\n\(ReaderPage.highlightLinesCSS)\n</style>\n</head>"))
        }
        let without = WebViewSignature(documentId: "d1", colorScheme: .light, textSize: .medium, measure: .classic,
                                       isEditorialNote: false)
        var with = without
        with.linesUnderHighlights = true
        #expect(with != without, "the setting changes while a document is open, and its page isn't drawn again")
    }

    /// The owner's answer 1062: the PDF, Word and the web page alike paint a highlight as the reader does.
    @Test("A PDF paints each color as the reader's page does, and the bar beside a quotation at its full strength",
          arguments: HighlightColor.allCases)
    func aPDFsColors(_ color: HighlightColor) throws {
        let tint = color.tint
        let solid = [tint.red, tint.green, tint.blue].map { CGFloat($0) / 255 }
        for (paint, alpha) in [(color.cgColor, CGFloat(tint.percent) / 100), (color.barCGColor, 1)] {
            let components = try #require(paint.components)
            #expect(paint.colorSpace?.name == CGColorSpace.sRGB && components.count == 4)
            #expect(zip(components, solid + [alpha]).allSatisfy { abs($0 - $1) < 0.0001 }, "\(components)")
        }
    }
}
