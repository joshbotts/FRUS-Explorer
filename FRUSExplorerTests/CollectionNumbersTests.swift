// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CoreText
import Foundation
import PDFKit
import SwiftData
import Testing
import WebKit
@testable import FRUSExplorer

// The app's half of L193, a collection's own numbers for its documents: the settings, the drawn opening, the PDF, and
// pointing at a number in the preview. What every export prints is held with the kit's suites
// (`CollectionDocumentNumberingTests.swift`, `CollectionPageTextTests.swift`).

// MARK: - CollectionNumbersSettingsTests

/// *Number the documents* and what it brings with it in the collection's settings (L193; the owner's answers 1046 and 1052).
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: Number the documents, in the collection's settings")
@MainActor
struct CollectionNumbersSettingsTests {

    /// The date is set as the collection is saved (`ModelModificationStamper`): a model's property observers never run.
    @Test("A collection doesn't number its documents until it is told to, and changing it is an edit")
    func offUntilTurnedOn() throws {
        let container = try ModelContainer.makeTestContainer(), stamper = ModelModificationStamper()
        stamper.start(observing: container.mainContext)
        defer { stamper.stop() }
        let collection = Collection(name: "Prisoners")
        collection.lastModified = .distantPast
        container.mainContext.insert(collection)
        try container.mainContext.save()
        #expect(!collection.numbersDocuments && collection.lastModified == .distantPast)
        collection.numbersDocuments = true
        try container.mainContext.save()
        #expect(try #require(collection.lastModified) > .distantPast, "iCloud and an import would take the older copy")
    }

    @Test("The switch says what it prints, in the collection's own word")
    func theCaption() {
        let rest = ", and so on, over each document and in the lists that name it. They follow the collection’s order, "
            + "so they change when you move a document."
        #expect(CollectionCitationsRows.numberingSubtitle(labelsJSON: nil) == "Item 1, Item 2" + rest)
        #expect(CollectionCitationsRows.numberingSubtitle(labelsJSON: #"{"item":"Reading"}"#) == "Reading 1, Reading 2" + rest)
    }

    @Test("Wording has a field for each word before a number only while the documents are numbered, after Contents")
    func theWordingFields() {
        let off = CollectionWordingFields.labels(numbersDocuments: false)
        #expect(off.count == 13 && !off.contains(.item) && !off.contains(.items))
        let on = CollectionWordingFields.labels(numbersDocuments: true)
        #expect(on.count == 15 && Array(on.prefix(3)) == [.contents, .item, .items])
        #expect(on.filter { !$0.isDocumentNumbers } == off, "the other fields moved")
    }

    @Test("An empty field shows the word that prints: Items takes Item's own word, and no other field takes another's")
    func anEmptyField() {
        typealias Fields = CollectionWordingFields
        #expect(Fields.prompt(for: .items, labelsJSON: nil) == "Items" && Fields.prompt(for: .item, labelsJSON: nil) == "Item")
        let own = #"{"item":"Reading","contents":"Readings"}"#
        #expect(Fields.prompt(for: .items, labelsJSON: own) == "Reading")
        for label in CollectionWording.Label.allCases where label != .items {
            #expect(Fields.prompt(for: label, labelsJSON: own) == label.appWord, "\(label)")
        }
        #expect(Fields.prompt(for: .items, labelsJSON: #"{"item":"Reading","items":"Readings"}"#) == "Readings")
    }

    @Test("A click on a number opens the collection's settings at the switch, and VoiceOver is told so")
    func pointingAtANumber() {
        let body: [String: Any] = ["anchor": "doc-frus1946v06-d475", "part": "number"]
        #expect(CollectionPreviewPoint(messageBody: body) == .document(anchor: "doc-frus1946v06-d475", part: .number))
        let first = CollectionSettingsReveal.nextOfNumber(after: nil)
        #expect(first.target == .number && first.part == nil && first.apparatus == nil)
        #expect(CollectionFrontMatterPart.allCases.allSatisfy { first.focusRequest(for: $0) == nil },
                "a switch's reveal asks a field of the title page for focus")
        let again = CollectionSettingsReveal.nextOfNumber(after: first)
        #expect(again != first && again.serial == first.serial + 1, "pointing again brings nothing back into view")
        #expect(CollectionSettingsReveal.next(after: again, of: .note).serial == again.serial + 1)
        #expect(CollectionPreviewPointing.openedNumberSettingsAnnouncement
                == "Opened the collection’s settings: Number. Citations & wording is in view.")
    }
}

// MARK: - CollectionNumbersOpeningTests

/// A document's settings draw the collection's own number over its opening (L193), as `CollectionOpeningDrawingTests` holds
/// the rest of it.
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: the opening is drawn with the collection's own number")
@MainActor
struct CollectionNumbersOpeningTests {

    private typealias D = CollectionOpeningDrawing
    private typealias Opening = CollectionOpeningDrawingTests

    private static func lines(title: String? = nil, headingLeads: Bool = false, labels: String? = nil) -> [D.Line] {
        D.lines(titleOverride: title, dateLine: nil, citation: Opening.citation, indexedHeader: Opening.heading,
                indexedDateline: Opening.dateline, volumeHeadingLeads: headingLeads, textPrints: true, number: 28,
                wording: CollectionWording(json: labels))
    }

    @Test("The number is the first line whatever leads, no heading of its own, and VoiceOver reads it first")
    func theNumberIsFirst() {
        #expect(Self.lines().map(\.role) == [.number, .citation, .volumeHeading, .dateline])
        #expect(Self.lines().map(\.isHeading) == [false, true, false, false])
        #expect(Self.lines(headingLeads: true).map(\.isHeading) == [false, false, true, false])
        #expect(Self.lines(title: "The Long Telegram").map(\.role).prefix(2) == [.number, .title])
        #expect(Self.lines().first?.text == "Item 28")
        #expect(Self.lines(labels: #"{"item":"Reading"}"#).first?.text == "Reading 28")
        #expect(D.spoken(Self.lines()).hasPrefix("Opening, as it prints: Number: Item 28. Citation, the heading: "),
                "\(D.spoken(Self.lines()))")
    }

    /// The export counts the entries it is given before it reads any of them (`CollectionContentAssembly`), so the row's number
    /// is held to the kit's own numbering over the same rows.
    @Test("A row's number is its place among the documents, by position, as an export counts them")
    func theRowsNumber() {
        func row(_ kind: CollectionEntryKind, _ volume: String, _ document: String, _ order: Int) -> CollectionEntry {
            let entry = CollectionEntry(collectionId: UUID(), documentId: document, volumeId: volume, sortOrder: order)
            entry.entryKind = kind
            return entry
        }
        let heading = row(.heading, "", "", 0), first = row(.document, "frus1946v06", "d475", 1), note = row(.prose, "", "", 2)
        let unread = row(.document, "", "d9", 3), passage = row(.excerpt, "frus1946v06", "d475", 4)
        let second = row(.document, "frus1961-63v11", "d255", 5), again = row(.document, "frus1946v06", "d475", 6)
        let rows = [again, passage, second, heading, unread, note, first]
        #expect([first, second, again].map { D.number(of: $0, among: rows) } == [1, 2, 3])
        #expect([heading, note, unread, passage].allSatisfy { D.number(of: $0, among: rows) == nil })
        let numbering = CollectionDocumentNumbering(documents: [first, second, again].map { ($0.volumeId, $0.documentId) })
        #expect(numbering.name(volumeId: "frus1961-63v11", documentId: "d255") == "Item 2")
    }
}

// MARK: - CollectionNumbersPDFTests

/// The PDF's half (L193): the number over each document, a source note's dot at the heading's end, a note's mark raised, and
/// a letter's opening and closing as the volume's lines. `CollectionNumberedPlanTests` and `CollectionPageTextTests` hold Word
/// and the web page to the same.
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: the PDF's numbers, marks, and signatures")
@MainActor
struct CollectionNumbersPDFTests {

    typealias F = PageTextFixtures

    /// The lines `xml`'s text is drawn as, before a page wraps them, without the empty ones that part its paragraphs. With its
    /// notes printed they follow the text, after a short rule, and aren't among these.
    static func lines(_ xml: String, includeFootnotes: Bool = true) async throws -> [String] {
        let body = PDFCollectionExporter().bodyAttributedString(for: try await F.model(xml), highlights: [],
                                                                includeFootnotes: includeFootnotes)
        return body.string.components(separatedBy: "\n\u{00A0}\n")[0].components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    @Test("The number stands on a line of its own over what leads, a paragraph and no heading")
    func theNumber() async throws {
        let items = try await CollectionNumberedPlanTests.items()
        let metadata = CollectionExportMetadata(name: "Numbers", note: nil, exportDate: CollectionRenderingFixtures.exportDate)
        for numbered in [true, false] {
            let options = numbered ? CollectionNumberedPlanTests.options() : CollectionExportOptions()
            let (pdf, tags, _) = try await TaggedPDFTests.export(metadata, items, options)
            let lines = (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
                .components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }
            let numbers = lines.indices.filter { lines[$0].wholeMatch(of: /Item \d/) != nil }
            guard numbered else {
                #expect(numbers.isEmpty, "a collection that doesn't number its documents prints \(numbers.map { lines[$0] })")
                continue
            }
            #expect(numbers.map { lines[$0] } == ["Item 1", "Item 2", "Item 3"])
            #expect(lines[try #require(numbers.first) + 1] == "The Long Telegram")
            guard #available(iOS 27.0, macOS 27.0, *) else { continue }
            let outline = TaggedPDFTests.outline(tags, try #require(tags.structureTree))
                .map { $0.trimmingCharacters(in: .whitespaces) }
            let at = try #require(outline.firstIndex { $0.hasPrefix("P \"Item 1\"") }, "\(outline)")
            #expect(outline[at + 1].hasPrefix("H2 \"The Long Telegram\""), "\(outline[at + 1])")
        }
    }

    @Test("No dot stands alone, and a signature is the volume's lines")
    func theVolumesLines() async throws {
        let telegram = try await Self.lines(F.numbered)
        #expect(telegram == ["The Chargé in the Soviet Union (Kennan) to the Secretary of State80 •", "secret", "No. 959",
                             "Moscow, March 25, 1946—3 p.m.", "I have received a letter from Vyshinski.", "Approved by:",
                             "Burton Y. Berry", "United States Representative in Rumania", "Prepared by:",
                             "Charles E. Hulick, Jr.", "Foreign Service Officer"], "\(telegram)")
        // With the notes left out, a number stays in the text and a dot goes with its note.
        let noteless = try await Self.lines(F.numbered, includeFootnotes: false)
        #expect(noteless.first == "The Chargé in the Soviet Union (Kennan) to the Secretary of State80", "\(noteless)")
        #expect(noteless.dropFirst() == telegram.dropFirst(), "\(noteless)")
        let gerard = try await Self.lines(F.gerard)
        #expect(gerard.suffix(2) == ["Berlin, February 8, 1915.", "J. W. G[erard]"], "\(gerard)")
        let under = try await Self.lines(F.under)
        #expect(under.first == "The Secretary of State to the Chargé•" && !under.contains("•"), "\(under)")
        // A line that a break ends, or opens, leaves no empty line in the closing.
        let body = PDFCollectionExporter().bodyAttributedString(for: try await F.model(F.gerard), highlights: [], includeFootnotes: false)
        #expect(body.string.contains("Berlin, February 8, 1915.\nJ. W. G[erard]\n"), "\(body.string.debugDescription)")
    }

    @Test("A highlight in a signature shades the words it was made on, and nothing the exporter took out moves it")
    func aHighlightInASignature() async throws {
        let model = try await F.model(F.numbered), flat = buildFlatText(from: model) as NSString
        let words = flat.range(of: "Charles E. Hulick, Jr.")
        let body = PDFCollectionExporter().bodyAttributedString(
            for: model, highlights: [ExportHighlight(startOffset: words.location, endOffset: NSMaxRange(words), color: .yellow)],
            includeFootnotes: false)
        var shaded = ""
        body.enumerateAttributes(in: NSRange(location: 0, length: body.length)) { attributes, range, _ in
            guard attributes.keys.contains(where: { $0.rawValue == PDFCollectionExporter.highlightAttrKey.rawValue }) else { return }
            shaded += (body.string as NSString).substring(with: range)
        }
        #expect(shaded == "Charles E. Hulick, Jr.", "\(shaded)")
    }

    /// Helvetica has no superscripts of its own, so the attribute asked for before drew a mark that was small and stood on the
    /// line: "ForMin,1 Olszewski2". The share is the most that makes no line taller at any size the PDF sets text in, so that
    /// raising the marks moves no page.
    @Test("A note's mark is raised off the line, and no line is taller for it", arguments: [8, 9, 9.5, 10, 11, 12, 13] as [CGFloat])
    func theMarksAreRaised(size: CGFloat) async throws {
        let raise = PDFCollectionExporter.noteMarkRaise
        #expect(raise > 0.2)
        func height(_ raised: Bool) -> CGFloat {
            func font(_ size: CGFloat) -> CTFont { CTFontCreateWithName("Helvetica" as CFString, size, nil) }
            let key = NSAttributedString.Key(kCTFontAttributeName as String)
            let text = NSMutableAttributedString(string: "Vyshinski said so.", attributes: [key: font(size)])
            var mark: [NSAttributedString.Key: Any] = [key: font(max(size - 3, 6))]
            if raised { mark[NSAttributedString.Key(kCTBaselineOffsetAttributeName as String)] = (size * raise) as CFNumber }
            text.append(NSAttributedString(string: "12", attributes: mark))
            let setter = CTFramesetterCreateWithAttributedString(text)
            return CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(), nil, CGSize(width: 400, height: 1_000), nil).height
        }
        #expect(height(true) == height(false), "a line of \(size)-point text grows from \(height(false)) to \(height(true))")

        // And the exporter's own marks ask for it, in the heading and in the text.
        let body = PDFCollectionExporter().bodyAttributedString(for: try await F.model(F.numbered), highlights: [], includeFootnotes: false)
        let mark = (body.string as NSString).range(of: "80")
        let offset = body.attribute(NSAttributedString.Key(kCTBaselineOffsetAttributeName as String), at: mark.location,
                                    effectiveRange: nil) as? NSNumber
        #expect(offset.map { abs($0.doubleValue - 13 * Double(raise)) < 0.01 } == true, "\(String(describing: offset))")
    }
}

#if os(iOS)
// MARK: - CollectionNumbersPointingTests

/// A pointer's click on the collection's own number, in WebKit (L193), through the coordinator and the web view the preview
/// builds: inside the heading, where a title or the citation leads, and on a line of its own over the volume's.
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: a click on a document's number points at the number, in WebKit", .serialized)
@MainActor
struct CollectionNumbersPointingTests {

    private typealias Gap = CollectionFrontMatterPointingGapTests
    private typealias Place = CollectionPreviewPlaceWebKitTests
    private typealias Parts = CollectionPreviewPartsWebKitTests

    @Test("The number is a part of its own beside the heading's words, and with the parts hidden the click is the page's",
          arguments: [false, true])
    func theNumberPoints(volumeHeadingLeads: Bool) async throws {
        let document = try await CollectionPartMarkTests.document(PlanFixtures.early, id: "d475")
        let html = CollectionPartMarkTests.page(
            [.document(document)], options: CollectionNumberedPlanTests.options(volumeHeadingLeads: volumeHeadingLeads), marks: true)
        for shown in [true, false] {
            let (coordinator, webView) = Place.preview(CollectionPreviewPlace())
            let reports = Parts.Reports()
            coordinator.onPoint = { reports.points.append($0) }
            coordinator.show(html, collectionId: UUID(), reveal: nil, parts: .init(shown: shown), in: webView)
            try await Place.landed(coordinator, 1)
            #expect(try await Gap.click(".doc-number", in: webView) == shown)
            #expect(try await Gap.click("[data-part=\"citation\"]", in: webView) == shown)
            guard shown else {
                try await Task.sleep(for: .milliseconds(300))
                #expect(reports.points.isEmpty, "a click was reported with the parts hidden")
                continue
            }
            await Parts.reported(reports, 2)
            #expect(reports.points == [.document(anchor: "doc-frus1946v06-d475", part: .number),
                                       .document(anchor: "doc-frus1946v06-d475", part: .citation)])
            // Each has its name on its outline, and neither outline is inside the other's.
            let names = try await webView.evaluateJavaScript("""
            (function () {
              var number = document.querySelector('[data-part="number"]'), other = document.querySelector('[data-part="citation"]');
              if (number.contains(other) || other.contains(number)) { return 'one holds the other'; }
              return [number, other].map(function (p) {
                return p.firstElementChild.textContent + ' ' + getComputedStyle(p).outlineStyle;
              }).join('|');
            })()
            """) as? String
            #expect(names == "Number dashed|Citation dashed", "\(names ?? "nothing")")
        }
    }
}
#endif
