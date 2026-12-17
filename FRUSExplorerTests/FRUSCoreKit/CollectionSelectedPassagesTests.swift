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

// MARK: - The cut (L46; the third review's J29)

/// The render model a document at the selected passages depth prints (L46): its heading and dateline once, its passages'
/// nodes cut to them, the sign where text is left out, and the notes they call. Over the fixture shaped as `frus1946v06`
/// d475 (`SelectedPassagesFixtures`), whose offsets are its flat text's own.
@Suite("L46: the cut of a document to its passages")
@MainActor
struct CollectionSelectedPassagesCutTests {

    typealias F = SelectedPassagesFixtures
    typealias P = CollectionSelectedPassages

    /// The range of `words` in `model`'s flat text.
    func range(_ words: String, in model: FRUSDocumentRenderModel) throws -> Range<Int> {
        let flat = buildFlatText(from: model)
        let found = try #require(flat.range(of: words), "“\(words)” is not in the flat text")
        let location = NSRange(found, in: flat).location
        return location..<location + words.utf16.count
    }

    @Test("The cut's text is the heading, the dateline, and each passage, with the sign where text is left out")
    func cutText() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let cut = P.cut(model, passages: [try range(F.secondPassage, in: model), try range(F.firstPassage, in: model)])
            let flat = buildFlatText(from: cut.model)
            let sign = P.omissionSign
            #expect(flat.hasPrefix("The Chargé in the Soviet Union (Kennan) to the Secretary of State"),
                    "the heading does not lead: \(flat.prefix(80))")
            #expect(flat.contains("Moscow, February 22, 1946—9 p.m.\n[Received February 22—3:52 p.m.]"),
                    "the dateline does not print whole")
            let expectedTail = sign + F.firstPassage + sign + F.secondPassage + sign
            #expect(flat.hasSuffix(expectedTail), "the passages and the sign: \(flat)")
            #expect(!flat.contains("secret") && !flat.contains("511.") && !flat.contains("Part 1") && !flat.contains("Part 3"),
                    "text left out prints")
            // The segments place each printed range of the document in the cut's text.
            let documentFlat = Array(buildFlatText(from: model).utf16)
            let cutFlat = Array(flat.utf16)
            for segment in cut.segments {
                let source = String(decoding: documentFlat[segment.source], as: UTF16.self)
                let printed = String(decoding: cutFlat[segment.at..<segment.at + segment.source.count], as: UTF16.self)
                #expect(source == printed, "a segment's text moved: “\(source)” prints as “\(printed)”")
            }
        }
    }

    @Test("The cut keeps the notes its passages call, and the source note's call above the heading")
    func cutNotes() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let cut = P.cut(model, passages: [try range(F.firstPassage, in: model), try range(F.secondPassage, in: model)])
            let labels = cut.model.footnotes.compactMap { note -> String? in
                guard case .footnoteBody(_, let type, _, _, let label, _) = note else { return nil }
                return type == .source ? "source" : label
            }
            #expect(labels == ["source", "45"], "the cut's notes: \(labels)")
            // Before 1955 the source note leads the document, a call above the heading, and the plan prints it once as
            // *Source:* where Source note is on, as at Full depth (§3.5).
            let printing = CollectionDocumentPlan.footnotePrinting(model: cut.model, includeFootnotes: true,
                                                                   sourceLinePrints: true)
            #expect(printing.sourceLinePrints)
            #expect(printing.footnotes.printedKeys?.count == 1, "the source note's copy prints among the notes")
            // With Source note off it prints among the footnotes, as at Full depth.
            let notesOnly = CollectionDocumentPlan.footnotePrinting(model: cut.model, includeFootnotes: true,
                                                                    sourceLinePrints: false)
            #expect(notesOnly.footnotes == .all)
        }
    }

    @Test("Passages with only white space between them print as one, and the head is never printed twice")
    func joinsAndTheHead() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            // "involves questions so intricate" and "that I cannot compress…", with one space between them.
            let whole = try range(F.firstPassage, in: model)
            let first = whole.lowerBound..<whole.lowerBound + "involves questions so intricate".utf16.count
            let second = first.upperBound + 1..<whole.upperBound
            let joined = P.cut(model, passages: [first, second])
            #expect(buildFlatText(from: joined.model).contains(F.firstPassage), "the two print apart")
            #expect(P.count(of: P.omissionSign, in: buildFlatText(from: joined.model)) == 2,
                    "a sign stands between two passages with only a space between them")
            // A passage over the whole opener and the first paragraph: the dateline prints once, above.
            let opener = try range("secret", in: model)
            let overOpener = P.cut(model, passages: [opener.lowerBound..<whole.upperBound])
            let flat = buildFlatText(from: overOpener.model)
            #expect(P.count(of: "February 22, 1946—9 p.m.", in: flat) == 1, "the dateline prints twice")
            #expect(flat.contains("secret"), "the classification marking, in the passage, does not print")
            #expect(!flat.contains(P.omissionSign + "secret"), "a sign stands before the marking, where nothing is left out")
        }
    }

    @Test("A highlight prints in the cut at its passage, and nowhere it leaves out")
    func highlightsInTheCut() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let first = try range(F.firstPassage, in: model), second = try range(F.secondPassage, in: model)
            let cut = P.cut(model, passages: [first, second])
            let placed = cut.highlights([
                ExportHighlight(startOffset: first.lowerBound, endOffset: first.upperBound, color: .yellow),
                ExportHighlight(startOffset: second.lowerBound, endOffset: second.upperBound, color: .blue),
                // One over the paragraph left out between them draws nothing.
                ExportHighlight(startOffset: first.upperBound + 3, endOffset: second.lowerBound - 3, color: .pink),
            ])
            let cutFlat = Array(buildFlatText(from: cut.model).utf16)
            let words = placed.map { String(decoding: cutFlat[$0.startOffset..<$0.endOffset], as: UTF16.self) }
            #expect(words == [F.firstPassage, F.secondPassage], "\(words)")
            #expect(placed.map(\.color) == [.yellow, .blue])
        }
    }
}

extension CollectionSelectedPassages {
    /// How many times `needle` occurs in `haystack`, for the suites.
    static func count(of needle: String, in haystack: String) -> Int {
        haystack.components(separatedBy: needle).count - 1
    }
}

// MARK: - Which passages, and where each prints

/// Which passages a document offers (the owner's answers 6 and 8) and where each prints in its text as it is now (answer
/// 4), with the excerpt check over those a file brought (answer 8; the third review's J12).
@Suite("L46: which passages print, and where")
@MainActor
struct CollectionSelectedPassagesPlacementTests {

    typealias F = SelectedPassagesFixtures
    typealias P = CollectionSelectedPassages

    /// "None chosen" chooses none (decision 281), unless the entry keeps a collection file's passages, which print then as
    /// for an empty selection (#2217, L134, on the recommendation put to the owner as question 594). Until L134 it chose
    /// none there too, while the document's settings said the file's passages would print again.
    @Test("The chosen highlights, else the file's passages, else every highlight; none chosen is none, or the file's passages where the entry keeps them")
    func candidates() throws {
        let a = DocumentHighlightExport(id: UUID(), volumeId: F.volume, documentId: "d475", startOffset: 90,
                                        endOffset: 100, colorTag: "blue", selectedText: "b", renderingVersion: "v")
        let b = DocumentHighlightExport(id: UUID(), volumeId: F.volume, documentId: "d475", startOffset: 10,
                                        endOffset: 20, colorTag: "pink", selectedText: "a", renderingVersion: "v")
        let file = [P.Passage(text: "from the file")]
        #expect(P.candidates(highlights: [a, b], selectedHighlightIds: [a.id], imported: file).passages.map(\.text) == ["b"])
        #expect(P.candidates(highlights: [a, b], selectedHighlightIds: [], imported: file).origin == .collectionFile)
        let all = P.candidates(highlights: [a, b], selectedHighlightIds: [], imported: nil)
        #expect(all.origin == .allHighlights)
        #expect(all.passages.map(\.text) == ["a", "b"], "in the document's order")
        let none = P.candidates(highlights: [a, b], selectedHighlightIds: [P.noneChosen], imported: nil)
        #expect(none.passages.isEmpty && none.origin == .chosenHighlights)
        let noneOfYours = P.candidates(highlights: [a, b], selectedHighlightIds: [P.noneChosen], imported: file)
        #expect(noneOfYours.passages.map(\.text) == ["from the file"] && noneOfYours.origin == .collectionFile)
        #expect(P.choosesNoHighlight([]) && P.choosesNoHighlight([P.noneChosen]) && !P.choosesNoHighlight([a.id]))
    }

    /// What a document's settings write when a highlight is checked or unchecked at this depth (#2217, L134): the last one
    /// unchecked chooses none (decision 281), or, in an entry that keeps a collection file's passages, returns it to those.
    /// The inspector writes what this returns (`CollectionEntryInspector.setHighlightIncluded`).
    @Test("L134 (#2217): unchecking the last highlight returns an entry that keeps a file's passages to those, and chooses none in any other")
    func uncheckingTheLastHighlight() {
        let a = UUID(), b = UUID()
        let ids = [a, b]
        // An entry that keeps a file's passages: they print (the empty selection) until one of the reader's is checked,
        // and again once none is.
        let checked = P.selection(afterSetting: a, included: true, in: [], highlightIds: ids, keepsFilePassages: true)
        #expect(checked == [a])
        #expect(P.selection(afterSetting: a, included: false, in: checked, highlightIds: ids, keepsFilePassages: true) == [])
        // There, every highlight checked stays a list, since the empty selection prints the file's.
        #expect(P.selection(afterSetting: b, included: true, in: checked, highlightIds: ids, keepsFilePassages: true) == [a, b])
        // "None chosen" that 1.1 wrote there: checking one chooses it, and unchecking it returns to the file's.
        #expect(P.selection(afterSetting: b, included: true, in: [P.noneChosen], highlightIds: ids, keepsFilePassages: true) == [b])
        // An entry that keeps none: the last unchecked chooses none, and every one checked is every one, later ones too.
        #expect(P.selection(afterSetting: a, included: false, in: [a], highlightIds: ids, keepsFilePassages: false) == [P.noneChosen])
        #expect(P.selection(afterSetting: b, included: true, in: [a], highlightIds: ids, keepsFilePassages: false) == [])
        // From every highlight, the empty selection, unchecking one leaves the other; from none, checking one chooses it.
        #expect(P.selection(afterSetting: a, included: false, in: [], highlightIds: ids, keepsFilePassages: false) == [b])
        #expect(P.selection(afterSetting: b, included: true, in: [P.noneChosen], highlightIds: ids, keepsFilePassages: false) == [b])
    }

    @Test("A stale highlight prints where its words are found, and is left out where they are not (answer 4)")
    func staleHighlights() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let aligned = P.Passage(try F.highlight(F.firstPassage, in: model))
            // Made against an earlier text, three characters along: its words are found where they are now.
            let moved = P.Passage(try F.highlight(F.secondPassage, in: model, shift: 3, version: "0000000000000000"))
            let gone = P.Passage(try F.highlight(F.lastParagraph, in: model, version: "0000000000000000",
                                                 storedWords: F.removedWords))
            var wordless = P.Passage(try F.highlight(F.lastParagraph, in: model, version: "0000000000000000"))
            wordless.text = ""
            let placed = P.place([aligned, moved, gone, wordless], in: model, fromFile: false, bodyText: nil)
            let flat = Array(buildFlatText(from: model).utf16)
            guard case .printed(let s1, let e1) = placed[0], case .printed(let s2, let e2) = placed[1] else {
                Issue.record("the aligned and the moved highlight do not print: \(placed)")
                return
            }
            #expect(String(decoding: flat[s1..<e1], as: UTF16.self) == F.firstPassage)
            #expect(String(decoding: flat[s2..<e2], as: UTF16.self) == F.secondPassage, "the moved one prints elsewhere")
            #expect(placed[2] == .notFound, "a highlight whose words the text no longer holds prints")
            #expect(placed[3] == .notFound, "a stale highlight with no words prints")
        }
    }

    @Test("A file's passage prints only where its words are, and passes the excerpt check (answer 8)")
    func filePassages() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let sent = P.Passage(try F.highlight(F.firstPassage, in: model))
            let body = try #require(try await store.indexingPipeline?.fetchDocumentBodyText(volumeId: F.volume,
                                                                                            documentId: "d475"))
            #expect(P.place([sent], in: model, fromFile: true, bodyText: body) == [.printed(start: sent.start!, end: sent.end!)])
            // The offsets of another passage under these words, at this text's version: found by its words.
            var misplaced = sent
            misplaced.start = (sent.start ?? 0) + 200
            misplaced.end = (sent.end ?? 0) + 200
            #expect(P.place([misplaced], in: model, fromFile: true, bodyText: body)
                    == [.printed(start: sent.start!, end: sent.end!)],
                    "a file's passage at the wrong offsets is not found by its words")
            // Words the document does not hold, at its offsets and its version, are not printed.
            var forged = sent
            forged.text = "The Soviet Union will join the Western alliance before the year is out, the Chargé said."
            #expect(P.place([forged], in: model, fromFile: true, bodyText: body) == [.notFound])
            // The excerpt check refuses a passage the indexed text does not hold, wherever the search found it.
            #expect(P.place([sent], in: model, fromFile: true, bodyText: "An unrelated text.") == [.notFound])
        }
    }

    @Test("An entry keeps a file's passages in its text, read back the same; any other text is not passages")
    func keptOnTheEntry() throws {
        let passages = [P.Passage(text: "One passage.", start: 4, end: 16, renderingVersion: "0123456789abcdef",
                                  colorTag: "green"),
                        P.Passage(text: "Another, with no offsets.")]
        let text = try #require(P.entryText(keeping: passages))
        #expect(text.hasPrefix("{\"importedPassages\":["), "\(text)")
        #expect(P.importedPassages(inEntryText: text) == passages)
        #expect(P.entryText(keeping: []) == nil)
        #expect(P.importedPassages(inEntryText: "A section's title") == nil)
        #expect(P.importedPassages(inEntryText: "{\"something\":1}") == nil)
        #expect(P.importedPassages(inEntryText: nil) == nil)
    }

    @Test("The depth is offered at every scope, whether or not summaries can be had (answer 5)")
    func offeredEverywhere() {
        #expect(CollectionBodyDepth.available(summariesAvailable: false).contains(.selectedPassages))
        #expect(CollectionBodyDepth.available(summariesAvailable: true).contains(.selectedPassages))
        #expect(CollectionBodyDepth(rawValue: "selectedPassages") == .selectedPassages)
        #expect(CollectionBodyDepth.selectedPassages.printsText && CollectionBodyDepth.full.printsText)
        #expect(!CollectionBodyDepth.index.printsText && !CollectionBodyDepth.summaryOnly.printsText)
        // 1.0 reads a value it does not know as the full text; this build reads this one as itself, at every scope.
        #expect(CollectionBodyDepth.resolve(entryOverride: nil, sectionOverride: "selectedPassages",
                                            collectionDefault: "full") == .selectedPassages)
        #expect(CollectionBodyDepth.resolve(entryOverride: "index", sectionOverride: nil,
                                            collectionDefault: "selectedPassages") == .index)
    }
}

// MARK: - Through the assembly, the plan and the exporters

/// A collection at the selected passages depth, resolved through the assembly and drawn by the plan and the exporters.
@Suite("L46: a collection in selected passages, exported")
@MainActor
struct CollectionSelectedPassagesExportTests {

    typealias F = SelectedPassagesFixtures
    typealias P = CollectionSelectedPassages

    /// The resolved items of `collection` through `store`.
    func items(_ collection: CollectionExport, store: FixtureContentStore) async throws -> [CollectionExportItem] {
        try await CollectionContentAssembly(collection: collection, notes: [], source: store,
                                            locale: Locale(identifier: "en_US"))
            .resolve(entries: collection.entries.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) },
                     introduction: nil, purpose: .export)
    }

    @Test("Highlights in body draws the passages in their colours, and only them (answer 6)")
    func passagesInTheirColours() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model, color: "green")]
            let collection = F.collection(depth: "selectedPassages", applyHighlights: true, [F.entry(0, document: "d475")])
            let resolved = try await items(collection, store: store)
            let doc = try #require(resolved.documents.first)
            #expect(doc.bodyDepth == .selectedPassages)
            #expect(doc.passages == P.Resolution(origin: .allHighlights, offered: 1, printed: 1, notFound: 0, placed: true))
            let cutFlat = Array(buildFlatText(from: try #require(doc.renderModel)).utf16)
            #expect(doc.highlights.map { String(decoding: cutFlat[$0.startOffset..<$0.endOffset], as: UTF16.self) }
                    == [F.firstPassage])
            let page = CollectionItemHTMLRenderer(options: CollectionExportOptions(composing: collection))
                .pageHTML(metadata: CollectionExportMetadata(name: collection.name, note: nil), items: resolved)
            #expect(page.contains("<mark class=\"hl-green\">involves questions so intricate"),
                    "the passage is not drawn in its colour")
            #expect(P.count(of: "<mark class=", in: page) == 1, "something but the passage is drawn as a highlight")
            // Off, the passages print uncoloured, and still print.
            let plain = F.collection(depth: "selectedPassages", applyHighlights: false, [F.entry(0, document: "d475")])
            let uncoloured = try #require(try await items(plain, store: store).documents.first)
            #expect(uncoloured.highlights.isEmpty && uncoloured.renderModel != nil)
        }
    }

    @Test("A section and a document each set the depth, and a document set to another depth prints as that one")
    func everyScope() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model)]
            let collection = F.collection(depth: "full", [
                F.entry(0, kind: .heading) { $0.text = "Kennan"; $0.bodyDepthOverride = "selectedPassages" },
                F.entry(1, document: "d475"),
                F.entry(2, document: "d476") { $0.bodyDepthOverride = "full" },
            ])
            let documents = try await items(collection, store: store).documents
            #expect(documents.map(\.bodyDepth) == [.selectedPassages, .full])
            #expect(documents.last?.passages == nil, "a document at Full has a passages reading")
        }
    }

    @Test("No highlight chosen prints the heading only, as Index does, and the plan says it")
    func noneChosen() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model)]
            let collection = F.collection(depth: "selectedPassages", [
                F.entry(0, document: "d475") { $0.selectedHighlightIds = [P.noneChosen]; $0.titleOverride = "The Long Telegram" },
            ])
            let doc = try #require(try await items(collection, store: store).documents.first)
            #expect(doc.renderModel == nil && doc.passages?.printsHeadingOnly == true)
            let plan = CollectionDocumentPlan(document: doc, options: CollectionExportOptions(composing: collection))
            #expect(!plan.lines.contains { $0.role == .text }, "a document with no passage prints text")
            #expect(plan.lines.contains { $0.role == .volumeHeading && $0.label == CollectionDocumentPlan.asPublishedLabel },
                    "under a title, the volume's heading does not print as at Index depth")
        }
    }

    @Test("Word prints the passages and the sign in italics, and not the text left out")
    func word() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model), try F.highlight(F.secondPassage, in: model)]
            let collection = F.collection(depth: "selectedPassages", [F.entry(0, document: "d475")])
            let resolved = try await items(collection, store: store)
            let package = String(decoding: DocxCollectionExporter().documentData(
                metadata: CollectionExportMetadata(name: collection.name, note: nil), items: resolved,
                options: CollectionExportOptions(composing: collection)), as: UTF8.self)
            #expect(package.contains(F.firstPassage) && package.contains("Russian sense of insecurity."))
            #expect(!package.contains("Basic features of the post-war Soviet outlook"), "Word prints the text left out")
            #expect(P.count(of: "<w:i/></w:rPr><w:t xml:space=\"preserve\">Left out of this collection.</w:t>", in: package) == 3,
                    "the sign is not three italic runs")
            #expect(package.contains("See Foreign Relations, 1943") && !package.contains("interpretive analysis"),
                    "Word's notes are not the passages'")
        }
    }

    @Test("A figure prints where a passage holds it: at this depth a document's figures are its passages'")
    func figuresOfThePassages() async throws {
        try await withSelectedPassagesDirectory { dir in
            // The resolution suites' telegram, d7, whose figure follows its one paragraph.
            let store = try await FixtureContentStore.make(in: dir)
            let volume = CollectionResolutionFixtures.volume
            var converter = ASTToRenderNodeConverter(volumeId: volume)
            let model = converter.convert(try #require(store.asts["\(volume)/d7"]))
            let flat = buildFlatText(from: model)
            let words = "spoke of the quarantine."
            let found = try #require(flat.range(of: words))
            let start = NSRange(found, in: flat).location
            store.highlightRecords = [DocumentHighlightExport(
                id: UUID(), volumeId: volume, documentId: "d7", startOffset: start, endOffset: start + words.utf16.count,
                colorTag: "yellow", selectedText: words,
                renderingVersion: ASTToRenderNodeConverter.renderingVersion(for: model))]
            func images(_ depth: String) async throws -> [FigureImageName] {
                let collection = CollectionExport(
                    id: UUID(), name: "Figures", projectIds: [],
                    entries: [CollectionResolutionFixtures.entry(0, kind: .document, document: "d7")],
                    defaultBodyDepth: depth, footnoteStyle: "all", tocStyle: "citation", applyHighlights: false,
                    includeNotes: true, includeWordCloud: false, defaultIncludeHeadnote: false, summaryPromptId: nil)
                return CollectionContentAssembly.printedFigureImages(in: try await items(collection, store: store))
            }
            #expect(try await images("full").map(\.graphic) == ["fig1"], "the full text prints no figure")
            #expect(try await images("selectedPassages").isEmpty, "a figure no passage holds is fetched")
        }
    }

    @Test("A term the editors link prints where the plan prints the text: at this depth as at Full")
    func printedParts() {
        let parts = CollectionDocumentPlan.printedParts(bodyDepth: .selectedPassages, opening: .citation,
                                                        includesFootnotes: true, includesSourceNote: false)
        #expect(parts == CollectionDocumentPlan.printedParts(bodyDepth: .full, opening: .citation,
                                                             includesFootnotes: true, includesSourceNote: false))
    }
}

// MARK: - The collection file (answer 8)

/// A document's passages travel in the collection file as their text, and an import keeps them on the entry.
@Suite("L46: the passages in the collection file")
@MainActor
struct CollectionSelectedPassagesFileTests {

    typealias F = SelectedPassagesFixtures
    typealias P = CollectionSelectedPassages

    @Test("The file carries a document's passages where it prints in them, by the depth's cascade, and no other's")
    func written() throws {
        let passage = P.Passage(text: "One passage.", start: 4, end: 16, renderingVersion: "0123456789abcdef",
                                colorTag: "green")
        let collection = F.collection(depth: "full", [
            F.entry(0, document: "d475") { $0.bodyDepthOverride = "selectedPassages" },
            F.entry(1, kind: .heading) { $0.text = "In passages"; $0.bodyDepthOverride = "selectedPassages" },
            F.entry(2, document: "d476"),
            F.entry(3, kind: .heading) { $0.text = "In full"; $0.bodyDepthOverride = "full" },
            F.entry(4, document: "d477"),
        ])
        var asked: [String] = []
        let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false, resolveNoteTexts: { _ in [] },
                                                       resolvePassages: { asked.append($0.documentId); return [passage] })
        #expect(asked == ["d475", "d476"], "the writer asks for \(asked)")
        #expect(file.entries.map(\.passages) == [[passage], nil, [passage], nil, nil])
        #expect(file.formatVersion == 2 && file.minimumReaderVersion == 1)
        let json = String(decoding: try NativeCollectionSerializer.encode(file), as: UTF8.self)
        #expect(json.contains("\"passages\" : ["), "\(json)")
        #expect(!json.contains("selectedHighlightIds"), "a highlight's id travels")
    }

    @Test("A file's passages are kept on the imported entry, and written again from it")
    func importedAndWrittenAgain() throws {
        let passage = P.Passage(text: "One passage.", start: 4, end: 16, renderingVersion: "0123456789abcdef",
                                colorTag: "green")
        let collection = F.collection(depth: "selectedPassages", [F.entry(0, document: "d475")])
        let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false, resolveNoteTexts: { _ in [] },
                                                       resolvePassages: { _ in [passage] })
        let imported = NativeCollectionSerializer.importedValues(
            from: try NativeCollectionSerializer.decode(try NativeCollectionSerializer.encode(file)))
        let entry = try #require(imported.collection.entries.first)
        #expect(P.importedPassages(inEntryText: entry.text) == [passage])
        // A host with no highlights writes again what the entry keeps.
        let again = NativeCollectionSerializer.makeFile(from: imported.collection, includeNotes: false,
                                                        resolveNoteTexts: { _ in [] })
        #expect(again.entries.first?.passages == [passage])
    }

    @Test("A collection with no document at the depth writes the bytes it wrote before L46")
    func writeMinimum() throws {
        let collection = F.collection(depth: "full", [F.entry(0, document: "d475")])
        let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false, resolveNoteTexts: { _ in [] },
                                                       resolvePassages: { _ in
                                                           Issue.record("asked for passages at Full depth")
                                                           return []
                                                       })
        #expect(file.formatVersion == 1 && file.entries.first?.passages == nil)
    }
}

// MARK: - The Note on the Text (L58, L46)

/// What the Note on the Text says of documents at the selected passages depth: those given in passages, those with no
/// passage to print, and the passages whose words are not found.
@Suite("L46: the Note on the Text at the selected passages depth")
struct CollectionSelectedPassagesNoteTests {

    typealias Note = CollectionNoteOnTheText
    typealias R = CollectionSelectedPassages.Resolution

    /// A document of the Note's at the selected passages depth that prints `printed` of `offered`.
    func passages(_ number: Int, offered: Int, printed: Int) -> Note.Document {
        Note.Document(number: number, bodyDepth: .selectedPassages,
                      passages: R(origin: .allHighlights, offered: offered, printed: printed,
                                  notFound: offered - printed, placed: true))
    }

    @Test("One document, some, every one")
    func sentences() throws {
        let one = Note(documents: [passages(1, offered: 2, printed: 2), Note.Document(number: 2)]).paragraphs.joined()
        #expect(one.contains("Document 1 is given in selected passages; the words _Left out of this collection._ stand where its text is left out."), "\(one)")
        let some = Note(documents: [passages(1, offered: 2, printed: 2), Note.Document(number: 2),
                                    passages(3, offered: 1, printed: 1)]).paragraphs.joined()
        #expect(some.contains("Documents 1 and 3 are given in selected passages;"), "\(some)")
        let all = Note(documents: [passages(1, offered: 1, printed: 1), passages(2, offered: 3, printed: 3)])
            .paragraphs.joined()
        #expect(all.contains("Every document is given in selected passages;"), "\(all)")
    }

    @Test("A document with no passage to print, and passages not found, each said (answers 3 and 4)")
    func leftOut() throws {
        let note = Note(documents: [passages(1, offered: 3, printed: 2), passages(2, offered: 0, printed: 0),
                                    passages(3, offered: 1, printed: 0)]).paragraphs.joined(separator: "\n")
        #expect(note.contains("Document 1 is given in selected passages;"), "\(note)")
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9).
        #expect(note.contains("Documents 2 and 3 have no passage to print, and are included with their citations alone."),
                "\(note)")
        #expect(note.contains("2 passages chosen in documents 1 and 3 are left out: their words are not found"), "\(note)")
        let single = Note(documents: [passages(1, offered: 2, printed: 1)]).paragraphs.joined()
        #expect(single.contains("One passage chosen in document 1 is left out: its words are not found"), "\(single)")
        // A document with no passage prints no text, so its footnotes are not "left out" of it.
        let noFootnotes = Note(documents: [Note.Document(number: 1, bodyDepth: .selectedPassages, includesFootnotes: false,
                                                         passages: R(origin: .allHighlights, offered: 0, printed: 0,
                                                                     notFound: 0, placed: true))])
        #expect(!noFootnotes.paragraphs.joined().contains("Footnotes’ text is left out"))
    }

    @Test("Where the host has not read a document's passages, the Note names it in passages and says no more")
    func unread() {
        let note = Note(documents: [Note.Document(number: 1, bodyDepth: .selectedPassages)]).paragraphs.joined()
        #expect(note.contains("Document 1 is given in selected passages;") && !note.contains("left out:"), "\(note)")
    }
}

// MARK: - Which passages are left out (#2090, L113)

/// A document's settings mark each passage the export leaves out (#2090), so the resolution says which, not only how many.
/// Over the fixture shaped as `frus1946v06` d475.
@Suite("L113: the passages a document leaves out, named")
@MainActor
struct CollectionLeftOutPassagesTests {

    typealias F = SelectedPassagesFixtures
    typealias P = CollectionSelectedPassages

    /// The gap (#2090), shown at `030d40d8` before the change: two documents that each leave out one of two passages, a
    /// different one, resolved alike, so the settings could count the passages left out and not mark which.
    @Test("Two documents that leave out different passages resolve differently (#2090)")
    func resolutionsTellTheLeftOutApart() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let first = try F.highlight(F.firstPassage, in: model)
            let last = try F.highlight(F.lastParagraph, in: model)
            let firstGone = try F.highlight(F.firstPassage, in: model, version: "0000000000000000",
                                            storedWords: F.removedWords)
            let lastGone = try F.highlight(F.lastParagraph, in: model, version: "0000000000000000",
                                           storedWords: F.removedWords)
            let one = P.resolve(highlights: [first, lastGone], selectedHighlightIds: [], imported: nil, model: model,
                                bodyText: nil).resolution
            let other = P.resolve(highlights: [firstGone, last], selectedHighlightIds: [], imported: nil, model: model,
                                  bodyText: nil).resolution
            #expect(one.notFound == 1 && other.notFound == 1, "each leaves one out: \(one), \(other)")
            #expect(one != other, "the two resolutions read alike, so neither says which passage it leaves out")
        }
    }

    @Test("A resolution names the passages it leaves out, in the order the document offers them (#2090)")
    func resolutionNamesTheLeftOut() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let first = try F.highlight(F.firstPassage, in: model)
            let secondGone = try F.highlight(F.secondPassage, in: model, version: "0000000000000000",
                                             storedWords: F.removedWords)
            let lastGone = try F.highlight(F.lastParagraph, in: model, version: "0000000000000000",
                                           storedWords: F.removedWords)
            let resolved = P.resolve(highlights: [lastGone, first, secondGone], selectedHighlightIds: [], imported: nil,
                                     model: model, bodyText: nil).resolution
            #expect(resolved.leftOut == [P.Passage(secondGone), P.Passage(lastGone)], "in the document's order")
            #expect(resolved.notFound == resolved.leftOut.count)
            #expect(resolved.leavesOut(P.Passage(lastGone)) && !resolved.leavesOut(P.Passage(first)))
            // Only the passages offered: a highlight the selection leaves unchosen is neither printed nor left out.
            let chosen = P.resolve(highlights: [lastGone, first, secondGone], selectedHighlightIds: [first.id, lastGone.id],
                                   imported: nil, model: model, bodyText: nil).resolution
            #expect(chosen.leftOut == [P.Passage(lastGone)])
            // Where the text is not on the device nothing is placed, so nothing is said to be left out.
            let unplaced = P.resolve(highlights: [first, lastGone], selectedHighlightIds: [], imported: nil, model: nil,
                                     bodyText: nil).resolution
            #expect(!unplaced.placed && unplaced.leftOut.isEmpty)
        }
    }
}
