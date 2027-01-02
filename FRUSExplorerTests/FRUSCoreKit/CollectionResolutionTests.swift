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
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
// SHA-256 is CryptoKit's on Apple platforms; on Linux the web edition supplies swift-crypto's Crypto.
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
// L51's page fixtures write their rows with SQLite directly; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - CollectionResolutionFixtures

/// A collection resolved through a store the tests supply: one fixture volume indexed by the kit's own
/// pipeline (so the printed numbers, the source notes, the dates and the parsed archival sources are the
/// index's), its documents parsed by the kit's parser, and a store of notes, highlights, summaries and
/// tags as the research data export's records. Nothing here is the app's, so the suites run wherever
/// FRUSCoreKit does.
///
/// Version history:
///   1.0 — 2026-10-27 (FRUS Explorer Light, S18b): initial implementation, with the content assembly's
///          move into the kit
enum CollectionResolutionFixtures {

    static let volume = "frus1961-63v11"

    /// The documents' bodies: a telegram with a figure and a source note naming a lot, a memorandum
    /// citing the central files, and a letter with no source note and no date.
    static let documents: [(id: String, xml: String)] = [
        ("d7", """
        <head>7. Telegram From the Embassy in France to the Department of State<note n="0" type="source" xml:id="d7fn0">Source: Department of State, S/S Files: Lot 72 D 316, Paris Embassy Telegrams. Secret; Niact.</note></head>
        <opener><dateline rendition="#right"><placeName>Paris</placeName>, <date calendar="gregorian" when="1962-10-22">October 22, 1962</date>, 5 p.m.</dateline></opener>
        <p>The Ambassador saw the Foreign Minister <hi rend="italic">this morning</hi> and spoke of the quarantine.</p>
        <figure><head>The quarantine line</head><graphic url="fig1"/></figure>
        """),
        ("d8", """
        <head>8. Memorandum From the President’s Special Assistant to President Kennedy<note n="0" type="source" xml:id="d8fn0">Source: Department of State, Central Files, 611.3722/10–2362. Top Secret.</note></head>
        <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date calendar="gregorian" when="1962-10-23">October 23, 1962</date>.</dateline></opener>
        <p>The Executive Committee met at 10 a.m. and agreed on the text of the proclamation.</p>
        """),
        ("d9", """
        <head>9. Letter From Chairman Khrushchev to President Kennedy</head>
        <p>Dear Mr. President, I have received your letter.</p>
        """),
    ]

    /// Writes the fixture volume, with each document's number as the corpus prints it, as TEI.
    static func writeVolume(to directory: URL) throws -> URL {
        let blocks = documents.map { doc in
            "<div type=\"document\" subtype=\"historical-document\" n=\"\(doc.id.dropFirst())\" xml:id=\"\(doc.id)\">\(doc.xml)</div>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
          <publicationStmt><date>1996</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
          \(blocks)
          </div></body></text>
        </TEI>
        """
        let url = directory.appendingPathComponent("\(volume).xml")
        try xml.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    static let promptA = UUID(uuidString: "00000000-0000-0000-0000-00000000A001")!
    static let promptB = UUID(uuidString: "00000000-0000-0000-0000-00000000A002")!
    static let noteOne = UUID(uuidString: "00000000-0000-0000-0000-00000000B001")!
    static let noteTwo = UUID(uuidString: "00000000-0000-0000-0000-00000000B002")!
    static let noteThree = UUID(uuidString: "00000000-0000-0000-0000-00000000B003")!
    static let noteFour = UUID(uuidString: "00000000-0000-0000-0000-00000000B004")!
    static let highlightKept = UUID(uuidString: "00000000-0000-0000-0000-00000000C001")!
    static let highlightLeft = UUID(uuidString: "00000000-0000-0000-0000-00000000C002")!
    static let tagQuarantine = UUID(uuidString: "00000000-0000-0000-0000-00000000D001")!
    static let tagUnused = UUID(uuidString: "00000000-0000-0000-0000-00000000D002")!
    static let missingSummary = UUID(uuidString: "00000000-0000-0000-0000-00000000E404")!

    static func note(_ id: UUID, _ document: String, _ body: String, tags: [UUID] = []) -> ResearchNoteExport {
        ResearchNoteExport(id: id, documentId: document, volumeId: volume, bodyText: body, projectIds: [],
                           userTagIds: tags, selectedSummaryIds: [], linkedHighlightIds: [])
    }

    /// The researcher's notes: one picked by d7's entry, one d8's legacy link names, and two on d9, one
    /// of them empty, which no list carries.
    static let notes: [ResearchNoteExport] = [
        note(noteOne, "d7", "The Ambassador's account matches the French record.", tags: [tagQuarantine]),
        note(noteTwo, "d8", "Compare the proclamation's draft."),
        note(noteThree, "d9", "The first letter of the exchange."),
        note(noteFour, "d9", ""),
    ]

    static func summary(_ document: String, prompt: UUID, _ text: String, authorship: SummaryAuthorship? = nil,
                        draft: Bool = false) -> GeneratedSummaryExport {
        GeneratedSummaryExport(id: UUID(), documentId: document, volumeId: volume, promptId: prompt,
                               responseText: text, responseFormat: .general, wasChunked: false,
                               authorship: authorship, isHeadnoteDraft: draft)
    }

    static func entry(_ sortOrder: Int, kind: CollectionEntryKind, document: String = "", text: String? = nil,
                      level: Int = 1, configure: (inout CollectionEntryExport) -> Void = { _ in })
        -> CollectionEntryExport {
        var entry = CollectionEntryExport(
            id: UUID(), documentId: document, volumeId: document.isEmpty ? "" : volume, sortOrder: sortOrder,
            selectedNoteIds: [], kind: kind.rawValue, level: level, text: text, selectedHighlightIds: [])
        configure(&entry)
        return entry
    }

    /// The static collection: a section that turns on highlights, source notes and the "See also:"
    /// line for its two documents (one picking a note and a highlight, one with a legacy note link and
    /// a headnote whose chosen summary is gone), a prose block, an untitled sub-section at index depth
    /// holding d9 (whose notes are all of its own), an excerpt, four apparatus blocks, and three entries a
    /// resolve skips: a block type and an entry kind from a newer build, and a document with no ids.
    static func staticCollection(defaultBodyDepth: String = "full", summaryPromptId: UUID? = promptA)
        -> CollectionExport {
        let entries: [CollectionEntryExport] = [
            entry(0, kind: .heading, text: "The Crisis") {
                $0.applyHighlightsOverride = true
                $0.includeSourceNoteOverride = true
                $0.includeRelatedDocuments = true
            },
            entry(1, kind: .document, document: "d7") {
                $0.selectedNoteIds = [noteOne]
                $0.selectedHighlightIds = [highlightKept]
            },
            entry(2, kind: .document, document: "d8") {
                $0.researchNoteId = noteTwo
                $0.includeHeadnote = true
                $0.headnoteSummaryId = missingSummary
                $0.titleOverride = "The proclamation memorandum"
            },
            entry(3, kind: .prose, text: "An editorial note."),
            entry(4, kind: .heading, text: "  ", level: 2) { $0.bodyDepthOverride = "index" },
            entry(5, kind: .document, document: "d9"),
            entry(6, kind: .excerpt, document: "d7", text: "spoke of the quarantine") {
                $0.excerptColorTag = "green"
            },
            entry(7, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue },
            entry(8, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.chronology.rawValue },
            entry(9, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.archivalSources.rawValue },
            entry(10, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.thematicIndex.rawValue },
            entry(11, kind: .generated) { $0.generatedBlockType = "atlas" },
            entry(12, kind: .document) { $0.kind = "timeline" },
            entry(13, kind: .document),
        ]
        return CollectionExport(
            id: UUID(), name: "Missiles", projectIds: [], entries: entries,
            defaultBodyDepth: defaultBodyDepth, footnoteStyle: "all", tocStyle: "citation",
            applyHighlights: false, includeNotes: true, includeWordCloud: false,
            defaultIncludeHeadnote: false, summaryPromptId: summaryPromptId)
    }

    /// The prose block's paragraphs, as a host decodes them from its rich text.
    static let proseParagraphs: [[ProseFormattedSpan]] = [[
        ProseFormattedSpan(text: "An ", bold: false, italic: false, underline: false, colorHex: nil, linkURL: nil),
        ProseFormattedSpan(text: "editorial", bold: true, italic: false, underline: false, colorHex: nil, linkURL: nil),
        ProseFormattedSpan(text: " note.", bold: false, italic: false, underline: false, colorHex: nil, linkURL: nil),
    ]]

    /// The collection's entries as the assembly reads them, the prose block with its paragraphs.
    static func entries(of collection: CollectionExport) -> [CollectionContentAssembly.Entry] {
        collection.entries.map {
            CollectionContentAssembly.Entry($0, proseParagraphs: $0.entryKind == .prose ? proseParagraphs : nil)
        }
    }

    /// The fixture volume's annotations (L50), counted from its three documents as the generator counts a volume: none
    /// tags a person or cites another document, and two carry a source note of the citation form (d7's and d8's).
    static let annotations = VolumeAnnotationsIndex(
        generated: "2026-11-28", corpusCommit: "fixture", indexVersion: IndexingPipeline.currentDateIndexVersion,
        volumes: [volume: VolumeAnnotations(documents: 3, historicalDocuments: 3, personsListed: 0, termsListed: 0,
                                            era: .from1955, counts: [.sourceCitation: 2], sections: [])])

    /// The central-files index of two lots, `72D316` and `64D563`, and the claimants index dividing the
    /// second, as the shipped bundles hold every divided lot (`ArchivalResolver.lotResolution`'s note).
    static func archivalIndexes() throws -> ArchivalIndexes {
        let central = """
        {"schemaVersion":1,"generated":"2026-10-27",
         "numericalFile":{"seriesNaId":"654171","microfilm":"M862","rolls":[]},
         "countrySeries":[],
         "lotFiles":[{"lotNumber":"72D316","recordGroup":"59","naId":"1234567",
                      "title":"Paris Embassy Telegrams, 1962","catalogURL":"https://catalog.archives.gov/id/1234567",
                      "matchType":"control","levelOfDescription":"series"},
                     {"lotNumber":"64D563","recordGroup":"59","naId":"7654321",
                      "title":"Conference Files","catalogURL":"https://catalog.archives.gov/id/7654321",
                      "matchType":"control","levelOfDescription":"series"}]}
        """
        let claimants = """
        {"schemaVersion":1,"generated":"2026-10-27","lots":[{"lotNumber":"64D563","claimants":[
          {"naId":"1","title":"One","evidence":"controlNumber"},{"naId":"2","title":"Two","evidence":"controlNumber"}]}]}
        """
        return ArchivalIndexes(
            centralFiles: try JSONDecoder().decode(CentralFilesIndex.self, from: Data(central.utf8)),
            claimants: try JSONDecoder().decode(LotClaimantsIndex.self, from: Data(claimants.utf8)))
    }
}

// MARK: - FixtureContentStore

/// The store the suites supply: the fixture volume's index and parsed documents, the research data
/// export's records, and a record of every export step asked of it.
@MainActor
final class FixtureContentStore: CollectionContentDataSource {
    var manifestEntries: [VolumeManifestEntry]
    var indexingPipeline: IndexingPipeline?
    var asts: [String: FRUSDocumentAST] = [:]
    var crossReferences: [String: [(volumeId: String, documentId: String)]]? = [:]
    var personMentionStore: PersonMentionStore? = nil
    var archivalIndexes = ArchivalIndexes()
    /// The fixture volume's own annotations (L50), which the blocks' line of coverage reads.
    var volumeAnnotations: VolumeAnnotationsIndex? = CollectionResolutionFixtures.annotations
    var highlightRecords: [DocumentHighlightExport] = []
    var summaries: [GeneratedSummaryExport] = []
    var tags: [UserTagExport] = []
    var assignments: [DocumentTagAssignmentExport] = []
    var tagNamesByDocument: [String: [String]] = [:]
    var smartRefs: [SmartCollectionDocumentRef] = []
    var generated: [String: String] = [:]
    /// The format every summary in `generated` is written in.
    var generatedFormat: ResponseFormat = .general

    private(set) var preparedVolumeIds: [Set<String>] = []
    private(set) var fetchedImages: [[FigureImageName]] = []
    private(set) var generationPrompts: [UUID] = []

    init(manifestEntries: [VolumeManifestEntry], indexingPipeline: IndexingPipeline?) {
        self.manifestEntries = manifestEntries
        self.indexingPipeline = indexingPipeline
    }

    func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? {
        asts["\(volumeId)/\(documentId)"]
    }

    func crossReferenceTargets(volumeId: String, documentId: String) async -> [(volumeId: String, documentId: String)]? {
        guard let crossReferences else { return nil }
        return crossReferences["\(volumeId)/\(documentId)"] ?? []
    }

    func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] {
        highlightRecords.filter { $0.volumeId == volumeId && $0.documentId == documentId }
    }

    func summary(id: UUID) -> GeneratedSummaryExport? { summaries.first { $0.id == id } }

    func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] {
        summaries.filter { $0.volumeId == volumeId && $0.documentId == documentId && $0.isHeadnoteDraft != true }
    }

    func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? {
        // The protocol's contract since L34: the newest under the prompt, by `SummaryRecency`.
        SummaryRecency.newest(summaries.filter {
            $0.volumeId == volumeId && $0.documentId == documentId && $0.promptId == promptId
        }, recency: { $0.recency })
    }

    func zoteroTags(volumeId: String, documentId: String) -> [String] {
        tagNamesByDocument["\(volumeId)/\(documentId)"] ?? []
    }

    func userTags() -> [UserTagExport] { tags }

    func tagAssignments() -> [DocumentTagAssignmentExport] { assignments }

    func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] { smartRefs }

    func prepareVolumesForExport(_ volumeIds: Set<String>) async { preparedVolumeIds.append(volumeIds) }

    func fetchAbsentFigureImages(_ images: [FigureImageName]) async { fetchedImages.append(images) }

    func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                           bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] {
        generationPrompts.append(promptId)
        var result: [String: GeneratedSummaryExport] = [:]
        for doc in documents {
            let key = "\(doc.volumeId)/\(doc.documentId)"
            guard let text = generated[key] else { throw ExportError.renderingFailed }
            result[key] = GeneratedSummaryExport(id: UUID(), documentId: doc.documentId, volumeId: doc.volumeId,
                                                 promptId: promptId, responseText: text,
                                                 responseFormat: generatedFormat, wasChunked: false)
        }
        return result
    }

    /// The store over the fixture volume in `directory`: indexed by the kit's pipeline, each document
    /// parsed by the kit's parser, the fixture records, and d7's cross-reference to d8.
    static func make(in directory: URL) async throws -> FixtureContentStore {
        let volumes = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let volumeURL = try CollectionResolutionFixtures.writeVolume(to: volumes)
        let (pipeline, _) = try await makeTestPipeline(dir: directory, volumesDir: volumes)
        try await pipeline.indexVolume(CollectionResolutionFixtures.volume)
        let manifest = try testManifestEntries().filter { $0.volumeId == CollectionResolutionFixtures.volume }
        let store = FixtureContentStore(manifestEntries: manifest, indexingPipeline: pipeline)
        for doc in CollectionResolutionFixtures.documents {
            store.asts["\(CollectionResolutionFixtures.volume)/\(doc.id)"] =
                try await FRUSDocumentParser().parseDocument(documentId: doc.id, volumeURL: volumeURL)
        }
        let volume = CollectionResolutionFixtures.volume
        store.crossReferences = ["\(volume)/d7": [(volume, "d8"), (volume, "d7"), (volume, "d42")]]
        store.archivalIndexes = try CollectionResolutionFixtures.archivalIndexes()
        store.highlightRecords = [
            DocumentHighlightExport(id: CollectionResolutionFixtures.highlightKept, volumeId: volume,
                                    documentId: "d7", startOffset: 4, endOffset: 13, colorTag: "pink",
                                    selectedText: "Ambassador", renderingVersion: "v"),
            DocumentHighlightExport(id: CollectionResolutionFixtures.highlightLeft, volumeId: volume,
                                    documentId: "d7", startOffset: 20, endOffset: 30, colorTag: "blue",
                                    selectedText: "Foreign", renderingVersion: "v"),
        ]
        store.summaries = [
            CollectionResolutionFixtures.summary("d8", prompt: CollectionResolutionFixtures.promptB,
                                                 "The other prompt's summary."),
            CollectionResolutionFixtures.summary("d8", prompt: CollectionResolutionFixtures.promptA,
                                                 "The proclamation was agreed.", authorship: .userWritten),
            CollectionResolutionFixtures.summary("d9", prompt: CollectionResolutionFixtures.promptA,
                                                 "A private draft.", draft: true),
        ]
        store.tags = [UserTagExport(id: CollectionResolutionFixtures.tagUnused, name: "Berlin"),
                      UserTagExport(id: CollectionResolutionFixtures.tagQuarantine, name: "Quarantine")]
        store.assignments = [DocumentTagAssignmentExport(id: UUID(), volumeId: volume, documentId: "d9",
                                                         tagId: CollectionResolutionFixtures.tagQuarantine)]
        store.tagNamesByDocument = ["\(volume)/d7": ["Quarantine"]]
        return store
    }
}

/// Runs `body` in a fresh temporary directory, removed afterwards — on the main actor, where the store is.
@MainActor
private func withResolutionDirectory<T>(_ body: @MainActor (URL) async throws -> T) async throws -> T {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSResolutionTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    return try await body(dir)
}

// MARK: - A plain dump of resolved items

/// Every resolved item, one field to a line, so a pin's failure shows what moved.
enum ResolvedItemsDump {
    static func text(of items: [CollectionExportItem]) -> String {
        items.map(text(of:)).joined(separator: "\n")
    }

    /// A summary's format after its text: nothing for `.general`, which every pinned summary is, so the
    /// pin taken before the formats were carried (2026-10-31) still holds; a structured one's field names.
    static func format(_ format: ResponseFormat) -> String {
        guard case .structured(let schema) = format else { return "" }
        return " structured(\(schema.fields.map(\.name).joined(separator: ",")))"
    }

    static func text(of item: CollectionExportItem) -> String {
        switch item {
        case .heading(let title, let level):
            return "heading \(level) \(title.debugDescription)"
        case .prose(let paragraphs):
            return "prose " + paragraphs.map { $0.map { "\($0.text)\($0.bold ? "*" : "")" }.joined() }
                .joined(separator: " ¶ ")
        case .excerpt(let excerpt):
            return "excerpt \(excerpt.text.debugDescription) \(excerpt.volumeId)/\(excerpt.documentId) "
                + "color=\(excerpt.colorTag ?? "-") citation=\(excerpt.citation)"
        case .generated(let block):
            // L50: a block's line of coverage, where it has one, so a pinned fixture's line shows where it moved. A block
            // always had a row before L50, so a block without a line dumps as it did.
            var lines = ["block \(block.type.rawValue) \(block.title)"]
            if let coverage = block.coverageLine { lines.append("  coverage=\(coverage)") }
            lines += block.rows.map {
                "  " + String(repeating: "  ", count: $0.indentLevel) + $0.text
                    + ($0.secondaryText.map { " | \($0)" } ?? "") + ($0.url.map { " <\($0)>" } ?? "")
            }
            return lines.joined(separator: "\n")
        case .document(let doc):
            var lines = ["document \(doc.volumeId)/\(doc.documentId) #\(doc.sortOrder) depth=\(doc.bodyDepth.rawValue)"]
            lines.append("  title=\(doc.title) override=\(doc.titleOverride ?? "-") date=\(doc.date ?? "-")")
            lines.append("  citation=\(doc.citation)")
            lines.append("  short=\(doc.shortCitation)")
            lines.append("  header=\(doc.header) dateline=\(doc.dateline ?? "-")")
            lines.append("  body=\(doc.bodyText.prefix(60).debugDescription) model=\(doc.renderModel != nil)")
            lines.append("  notes=\(doc.noteTexts)")
            lines.append("  highlights=\(doc.highlights.map { "\($0.startOffset)-\($0.endOffset) \($0.color.rawValue)" })")
            lines.append("  source=\(doc.sourceNoteText ?? "-")")
            lines.append("  headnote=\(doc.includeHeadnote) \(doc.headnoteText ?? "-") \(doc.headnoteAuthorship.rawValue)"
                + format(doc.headnoteFormat))
            lines.append("  summary=\(doc.summaryText ?? "-")" + format(doc.summaryFormat))
            lines.append("  overrides hl=\(String(describing: doc.applyHighlightsOverride)) "
                + "notes=\(String(describing: doc.includeNotesOverride)) "
                + "fn=\(String(describing: doc.includeFootnotesOverride)) "
                + "prompt=\(doc.summaryPromptIdOverride?.uuidString ?? "-")")
            lines.append("  related=\(doc.relatedDocumentCitations)")
            if let item = doc.zoteroItem {
                lines.append("  zotero=\(item.title) | \(item.date ?? "-") | \(item.extra ?? "-") | "
                    + "tags=\((item.tags ?? []).map(\.tag)) notes=\((item.notes ?? []).map(\.note))")
            } else {
                lines.append("  zotero=-")
            }
            return lines.joined(separator: "\n")
        }
    }

    static func sha256(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - CollectionResolutionTests

/// A collection resolves through a data source the host supplies, as values: FRUSCoreKit's
/// `CollectionContentAssembly`, over a fixture volume the kit indexed and a store of records.
@Suite("Collection resolution through a data source")
@MainActor
struct CollectionResolutionTests {

    let enUS = Locale(identifier: "en_US")

    func assembly(_ collection: CollectionExport, store: FixtureContentStore,
                  notes: [ResearchNoteExport] = CollectionResolutionFixtures.notes) -> CollectionContentAssembly {
        CollectionContentAssembly(collection: collection, notes: notes, source: store, locale: enUS)
    }

    @Test("A static collection's preview resolves every entry through the store, each rule as the app's")
    func staticPreview() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = CollectionResolutionFixtures.staticCollection()
            let items = try await assembly(collection, store: store).resolve(
                entries: CollectionResolutionFixtures.entries(of: collection),
                introduction: [[ProseFormattedSpan(text: "Introduction.", bold: false, italic: false,
                                                   underline: false, colorHex: nil, linkURL: nil)]],
                purpose: .preview)

            // The introduction leads; the untitled sub-section stays in a preview; the newer build's
            // block, kind and the id-less document are skipped.
            #expect(items.count == 12, "\(ResolvedItemsDump.text(of: items))")
            guard case .prose(let intro) = items.first else { Issue.record("no introduction first"); return }
            #expect(intro.first?.first?.text == "Introduction.")
            let docs = items.documents
            #expect(docs.map(\.documentId) == ["d7", "d8", "d9"])

            let d7 = docs[0]
            // Section defaults reach the document: highlights (only the one it picked), its source note
            // from the index, the "See also:" line to d8 alone (self and a non-member left out).
            #expect(d7.highlights.map(\.startOffset) == [4] && d7.highlights.first?.color == .pink)
            #expect(d7.applyHighlightsOverride == true)
            #expect(d7.noteTexts == ["The Ambassador's account matches the French record."])
            #expect(d7.sourceNoteText?.contains("Lot 72 D 316") == true, "\(d7.sourceNoteText ?? "nil")")
            #expect(d7.relatedDocumentCitations.count == 1)
            // By its short form since L49: the collection prints d8 in full.
            #expect(d7.relatedDocumentCitations == ["_FRUS_, 1961–1963, vol. XI, doc. 8."],
                    "\(d7.relatedDocumentCitations)")
            // The render model is the store's AST, converted; the header is the one reading of its head, the
            // volume's number kept and the source note's call left out, and since L34 (#1994) the dateline is
            // read inside the opener, where it had been read at the top level alone and so as absent.
            #expect(d7.renderModel != nil && d7.header == "7. Telegram From the Embassy in France to the Department of State")
            #expect(d7.dateline == "Paris, October 22, 1962, 5 p.m.")
            // The record's title names the number once (decision 165), and its date line is the dateline (198).
            #expect(d7.zoteroItem?.title == "Document 7: Telegram From the Embassy in France to the Department of State")
            #expect(d7.zoteroItem?.extra == "Document date: Paris, October 22, 1962, 5 p.m.")
            #expect(d7.zoteroItem?.tags?.map(\.tag) == ["Quarantine"])
            #expect(d7.citation.contains("Document 7"), "\(d7.citation)")

            let d8 = docs[1]
            // The legacy note link, the headnote falling back from a gone summary to the collection
            // prompt's (written by the researcher), and the title override.
            #expect(d8.noteTexts == ["Compare the proclamation's draft."])
            #expect(d8.includeHeadnote && d8.headnoteText == "The proclamation was agreed.")
            #expect(d8.headnoteAuthorship == .userWritten)
            #expect(d8.titleOverride == "The proclamation memorandum")

            let d9 = docs[2]
            // The untitled sub-section's index depth; all of d9's own notes but the empty one; no
            // highlights below full depth.
            #expect(d9.bodyDepth == .index)
            #expect(d9.noteTexts == ["The first letter of the exchange."])
            #expect(d9.highlights.isEmpty)

            let headings = items.compactMap { item -> (String, Int)? in
                if case .heading(let title, let level) = item { return (title, level) } else { return nil }
            }
            #expect(headings.map(\.0) == ["The Crisis", "  "] && headings.map(\.1) == [1, 2])

            let excerpt = items.compactMap { item -> CollectionExportExcerpt? in
                if case .excerpt(let e) = item { return e } else { return nil }
            }.first
            #expect(excerpt?.colorTag == "green" && excerpt?.citation.contains("Document 7") == true)

            let blocks = items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item { return b } else { return nil }
            }
            #expect(blocks.map(\.type) == [.bibliography, .chronology, .archivalSources, .thematicIndex])
            let chronology = try #require(blocks.first { $0.type == .chronology })
            #expect(chronology.rows.first?.text == "October 22, 1962", "\(chronology.rows.map(\.text))")
            let archival = try #require(blocks.first { $0.type == .archivalSources })
            #expect(archival.rows.contains { $0.url == "https://catalog.archives.gov/id/1234567" },
                    "the lot the central-files index answers carries its link: \(archival.rows.map(\.text))")
            let thematic = try #require(blocks.first { $0.type == .thematicIndex })
            #expect(thematic.rows.map(\.text) == ["Quarantine", "Document 7", "Document 9"],
                    "the tag reaches d7 through its note and d9 through an assignment; Berlin reaches none")

            // Nothing an export does was asked of the store.
            #expect(store.preparedVolumeIds.isEmpty && store.fetchedImages.isEmpty && store.generationPrompts.isEmpty)
        }
    }

    /// #2426 (L191): *Show Parts* leads from a heading or a note on the preview's page to its row in Contents, so each item
    /// is handed with the entry it was made from. An item's place can't say it: a resolve leaves out an entry that prints
    /// nothing, here a block type and an entry kind of a newer build and a document with no ids, and an export an untitled
    /// heading too.
    @Test("Each item of a static collection comes with the entry it was made from, and the items are the resolve's own",
          arguments: [CollectionContentAssembly.Purpose.preview, .export])
    func itemsWithTheirEntries(purpose: CollectionContentAssembly.Purpose) async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = CollectionResolutionFixtures.staticCollection()
            let entries = CollectionResolutionFixtures.entries(of: collection)
            let introduction = [[ProseFormattedSpan(text: "What follows.", bold: false, italic: false, underline: false,
                                                    colorHex: nil, linkURL: nil)]]
            let resolved = try await assembly(collection, store: store)
                .resolveWithEntries(entries: entries, introduction: introduction, purpose: purpose)
            #expect(resolved.count > 8, "\(resolved.count) items")
            #expect(resolved.first?.entryId == nil, "the introduction is a field of the collection's, and has no row")
            #expect(resolved.dropFirst().allSatisfy { $0.entryId != nil })
            let byId = Dictionary(uniqueKeysWithValues: collection.entries.map { ($0.id, $0) })
            #expect(Set(resolved.compactMap(\.entryId)).count == resolved.count - 1, "two items name one entry")
            for pair in resolved.dropFirst() {
                let entry = try #require(pair.entryId.flatMap { byId[$0] }, "an item's entry is not the collection's")
                switch pair.item {
                case .heading(let text, _): #expect(entry.entryKind == .heading && entry.text == text)
                case .prose: #expect(entry.entryKind == .prose)
                case .excerpt(let excerpt): #expect(entry.entryKind == .excerpt && entry.text == excerpt.text)
                case .generated(let block): #expect(entry.entryKind == .generated && entry.generatedBlockType == block.type.rawValue)
                case .document(let document):
                    #expect(entry.entryKind == .document && entry.documentId == document.documentId)
                }
            }
            // The entries' order is the page's.
            let order = resolved.compactMap { $0.entryId.flatMap { byId[$0]?.sortOrder } }
            #expect(order == order.sorted())
            // And `resolve` hands the same items alone.
            let alone = try await assembly(collection, store: store)
                .resolve(entries: entries, introduction: introduction, purpose: purpose)
            #expect(alone.count == resolved.count)
            #expect(alone.documents.map(\.documentId) == resolved.map(\.item).documents.map(\.documentId))
        }
    }

    @Test("An export leaves out the untitled section, readies the documents' volumes and asks for printed figures")
    func staticExport() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = CollectionResolutionFixtures.staticCollection()
            let items = try await assembly(collection, store: store).resolve(
                entries: CollectionResolutionFixtures.entries(of: collection), introduction: nil,
                purpose: .export, printsFigureImages: true)
            let headings = items.compactMap { item -> String? in
                if case .heading(let title, _) = item { return title } else { return nil }
            }
            #expect(headings == ["The Crisis"], "an export leaves out a heading saved with no text")
            // The dropped heading's index depth still reaches d9.
            #expect(items.documents.first { $0.documentId == "d9" }?.bodyDepth == .index)
            // Document entries only: the excerpt's volume is provenance. The document entry with no ids
            // is asked for too, as an empty volume id, as the app's resolver always asked.
            #expect(store.preparedVolumeIds == [[CollectionResolutionFixtures.volume, ""]])
            // d7 is the one document at full depth with a figure.
            #expect(store.fetchedImages.count == 1)
            #expect(store.fetchedImages.first?.map(\.graphic) == ["fig1"], "\(store.fetchedImages)")
        }
    }

    /// 2026-10-31: the exporters print a structured summary as its fields, so the format it was written
    /// in must reach them from every place a summary comes from: a headnote, a stored summary attached to
    /// a preview, and a summary the store answers an export with. Until then the copy the summary phase
    /// makes (`withSummary`) also dropped the headnote's authorship, so a summary-depth document's
    /// headnote the reader had written was labelled AI-generated.
    @Test("A summary's format reaches its headnote and its summary body, and the headnote keeps its authorship")
    func summaryFormatAndHeadnoteAuthorship() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let schema = StructuredSummarySchema(fields: [.init(name: "Subject", description: ""),
                                                          .init(name: "Outcome", description: "")])
            let json = #"{"Outcome": "Agreed.", "Subject": "The proclamation"}"#
            let structured = ResponseFormat.structured(schema: schema)
            // d8's summary under the collection's prompt, which is its headnote too, structured.
            store.summaries = store.summaries.map { summary in
                guard summary.documentId == "d8", summary.promptId == CollectionResolutionFixtures.promptA
                else { return summary }
                var record = summary
                record.responseText = json
                record.responseFormat = structured
                return record
            }
            let collection = CollectionResolutionFixtures.staticCollection(defaultBodyDepth: "summaryOnly")
            let entries = CollectionResolutionFixtures.entries(of: collection)

            let preview = try await assembly(collection, store: store)
                .resolve(entries: entries, introduction: nil, purpose: .preview)
            let d8 = try #require(preview.documents.first { $0.documentId == "d8" })
            #expect(d8.headnoteText == json && d8.headnoteFormat == structured)
            #expect(d8.summaryText == json && d8.summaryFormat == structured)
            #expect(d8.headnoteAuthorship == .userWritten, "the summary phase dropped the headnote's authorship")
            #expect(ResolvedItemsDump.text(of: [.document(d8)])
                        .contains("  summary=\(json) structured(Subject,Outcome)"))

            // One entry at a time, as the preview refreshes a row.
            let d8Entry = try #require(entries.first { $0.documentId == "d8" })
            let single = try #require(await assembly(collection, store: store).resolveItem(d8Entry))
            guard case .document(let refreshed) = single else { Issue.record("not a document"); return }
            #expect(refreshed.summaryFormat == structured && refreshed.headnoteFormat == structured)

            store.generated = ["\(CollectionResolutionFixtures.volume)/d7": json,
                               "\(CollectionResolutionFixtures.volume)/d8": json]
            store.generatedFormat = structured
            let export = try await assembly(collection, store: store)
                .resolve(entries: entries, introduction: nil, purpose: .export)
            #expect(export.documents.filter { $0.bodyDepth == .summaryOnly }.map(\.summaryFormat)
                        == [structured, structured])
            #expect(export.documents.first { $0.documentId == "d8" }?.headnoteAuthorship == .userWritten)

            // And the page prints the fields, not the JSON.
            let html = CollectionItemHTMLRenderer(options: CollectionExportOptions())
                .pageHTML(metadata: CollectionExportMetadata(name: "Fields", note: nil), items: export)
            #expect(html.contains("<p><strong>Subject:</strong> The proclamation</p>"))
            #expect(html.contains("<p><em><strong>Outcome:</strong> Agreed.</em></p>"))
            #expect(!html.contains("{&quot;Outcome&quot;"), "the stored JSON is printed")
        }
    }

    @Test("The summary phase attaches stored summaries to a preview and asks the store for an export's")
    func summaryPhase() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let summaryCollection = CollectionResolutionFixtures.staticCollection(defaultBodyDepth: "summaryOnly")
            let entries = CollectionResolutionFixtures.entries(of: summaryCollection)
            let preview = try await assembly(summaryCollection, store: store)
                .resolve(entries: entries, introduction: nil, purpose: .preview)
            let previewSummaries = preview.documents.map { "\($0.documentId)=\($0.summaryText ?? "-")" }
            // d8 has a summary under the collection's prompt; d7 none; d9 is at index depth.
            #expect(previewSummaries == ["d7=-", "d8=The proclamation was agreed.", "d9=-"], "\(previewSummaries)")

            store.generated = ["\(CollectionResolutionFixtures.volume)/d7": "Generated for d7",
                               "\(CollectionResolutionFixtures.volume)/d8": "The proclamation was agreed."]
            let export = try await assembly(summaryCollection, store: store)
                .resolve(entries: entries, introduction: nil, purpose: .export)
            #expect(export.documents.map { $0.summaryText ?? "-" }
                        == ["Generated for d7", "The proclamation was agreed.", "-"])
            #expect(store.generationPrompts == [CollectionResolutionFixtures.promptA])

            // No prompt anywhere: an export refuses with the app's error; a preview shows placeholders.
            let promptless = CollectionResolutionFixtures.staticCollection(defaultBodyDepth: "summaryOnly",
                                                                          summaryPromptId: nil)
            await #expect(throws: CollectionResolveError.self) {
                try await assembly(promptless, store: store).resolve(
                    entries: CollectionResolutionFixtures.entries(of: promptless), introduction: nil,
                    purpose: .export)
            }
            let placeholders = try await assembly(promptless, store: store).resolve(
                entries: CollectionResolutionFixtures.entries(of: promptless), introduction: nil, purpose: .preview)
            #expect(placeholders.documents.allSatisfy { $0.summaryText == nil })
        }
    }

    @Test("A smart collection resolves its saved search's results, with its blocks around them")
    func smartCollection() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let volume = CollectionResolutionFixtures.volume
            store.smartRefs = [SmartCollectionDocumentRef(documentId: "d9", volumeId: volume, sortOrder: 0),
                               SmartCollectionDocumentRef(documentId: "d7", volumeId: volume, sortOrder: 1)]
            var smart = CollectionResolutionFixtures.staticCollection()
            smart.savedSearchId = UUID()
            smart.applyHighlights = true
            smart.includeSourceNote = true
            smart.entries = [
                CollectionResolutionFixtures.entry(0, kind: .generated) {
                    $0.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue
                },
                CollectionResolutionFixtures.entry(1, kind: .generated) {
                    $0.generatedBlockType = CollectionGeneratedBlockType.chronology.rawValue
                },
                // Left from before the link: its section defaults would turn both off, and reach no result.
                CollectionResolutionFixtures.entry(2, kind: .heading, text: "Before the link") {
                    $0.applyHighlightsOverride = false
                    $0.includeSourceNoteOverride = false
                },
            ]
            let items = try await assembly(smart, store: store)
                .resolve(entries: [], introduction: nil, purpose: .export)
            let kinds = items.map { item -> String in
                switch item {
                case .generated(let b): return b.type.rawValue
                case .document(let d): return d.documentId
                default: return "other"
                }
            }
            // The chronology is front matter, the bibliography back matter.
            #expect(kinds == ["chronology", "d9", "d7", "bibliography"], "\(kinds)")
            // A smart document takes every note and highlight on its document and the collection's
            // composition, and no heading's section defaults.
            let d7 = try #require(items.documents.first { $0.documentId == "d7" })
            #expect(d7.noteTexts == ["The Ambassador's account matches the French record."])
            #expect(d7.highlights.map(\.startOffset) == [4, 20] && d7.applyHighlightsOverride == nil)
            #expect(d7.sourceNoteText?.contains("Lot 72 D 316") == true)
            // A smart collection's volumes come from the index: nothing to ready.
            #expect(store.preparedVolumeIds.isEmpty)

            // The preview's capped path computes the blocks over the full result set.
            let capped = await assembly(smart, store: store)
                .resolveSmartItems(Array(store.smartRefs.prefix(1)), fullRefs: store.smartRefs)
            let bibliography = capped.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item, b.type == .bibliography { return b } else { return nil }
            }.first
            // The volume's entry and the two results under it (L54: the Bibliography by volume; two rows before).
            #expect(bibliography?.rows.count == 3, "\(bibliography?.rows.map(\.text) ?? [])")
            #expect(bibliography?.rows.map(\.indentLevel) == [0, 1, 1], "\(bibliography?.rows.map(\.text) ?? [])")
            #expect(capped.documents.map(\.documentId) == ["d9"])
        }
    }

    @Test("Documents-only and single-entry resolves agree with a full one")
    func documentsAndSingleItem() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = CollectionResolutionFixtures.staticCollection()
            let entries = CollectionResolutionFixtures.entries(of: collection)
            let assembled = assembly(collection, store: store)
            let documents = try await assembled.resolveDocuments(entries: entries, purpose: .preview)
            #expect(documents.map(\.documentId) == ["d7", "d8", "d9"])
            let single = await assembled.resolveItem(entries[2])
            guard case .document(let d8) = single else { Issue.record("d8 did not resolve"); return }
            #expect(d8.headnoteText == documents[1].headnoteText && d8.citation == documents[1].citation)
            // A single entry knows no section: d7 alone takes no section default.
            guard case .document(let d7) = await assembled.resolveItem(entries[1]) else {
                Issue.record("d7 did not resolve"); return
            }
            #expect(d7.highlights.isEmpty && d7.sourceNoteText == nil)
            #expect(await assembled.resolveItem(entries[11]) == nil, "a newer build's block type")
        }
    }

    /// R2b's finding, taken by L34: a headnote with no summary of its own printed the first summary the
    /// store returned, which in the app is the oldest, where the document's rail shows the newest.
    @Test("A headnote whose summary is gone prints the newest stored, under the collection's prompt where it has one (L34)")
    func headnoteFallsBackToTheNewest() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
            func made(_ text: String, prompt: UUID, day: Double) -> GeneratedSummaryExport {
                var summary = CollectionResolutionFixtures.summary("d8", prompt: prompt, text)
                summary.createdAt = start.addingTimeInterval(day * 86_400)
                return summary
            }
            let (a, b) = (CollectionResolutionFixtures.promptA, CollectionResolutionFixtures.promptB)
            // Stored oldest first, as the app's store returns them. d8's entry chose a summary that is gone.
            store.summaries = [made("The oldest.", prompt: b, day: 0), made("Older, under A.", prompt: a, day: 1),
                               made("Newer, under A.", prompt: a, day: 2), made("The newest.", prompt: b, day: 3)]
            func headnote(_ prompt: UUID?) async throws -> String? {
                let collection = CollectionResolutionFixtures.staticCollection(summaryPromptId: prompt)
                let items = try await assembly(collection, store: store).resolve(
                    entries: CollectionResolutionFixtures.entries(of: collection), introduction: nil, purpose: .preview)
                return items.documents.first { $0.documentId == "d8" }?.headnoteText
            }
            let underTheCollectionsPrompt = try await headnote(a)
            let withNoPrompt = try await headnote(nil)
            #expect(underTheCollectionsPrompt == "Newer, under A.")
            #expect(withNoPrompt == "The newest.")
        }
    }

    /// The whole static preview as text, pinned: the same values resolve the same items wherever the
    /// kit runs. Re-take the pin from the failure message when a change means to move a line, and say why.
    @Test("The fixture collection resolves to the pinned items")
    func pinnedItems() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = CollectionResolutionFixtures.staticCollection()
            let items = try await assembly(collection, store: store).resolve(
                entries: CollectionResolutionFixtures.entries(of: collection), introduction: nil, purpose: .preview)
            let dump = ResolvedItemsDump.text(of: items)
            let digest = ResolvedItemsDump.sha256(dump)
            #expect(digest == Self.pinnedItemsDigest, "\(digest), \(dump.utf8.count) bytes:\n\(dump)")
        }
    }

    /// The dump's SHA-256, 4,700 bytes, taken on macOS 27.2 in SwiftPM by L54 (2026-11-28).
    ///
    /// Re-taken by L54, because two of 1.0's blocks print differently, with no switch (decision 171; the Collections
    /// design's A10 and A8), and the 331 bytes fewer are their lines alone. The Bibliography cites the fixture's volume
    /// once, linked to its page on history.state.gov, with Documents 7, 8 and 9 under it, where it printed three full
    /// citations; the fixture's store places no page, so the documents print no pages. Sources & Archives groups d8's
    /// central file by its class, "Central Files, 611.3722, RG 59", with "Classification of 1950–1963" (the store passes
    /// no label table, so no class in words) and d8's row naming its file, 611.3722/10–2362, where 1.0 made the file
    /// number the group. The Chronology prints as it did: both dated documents are Kennedy's, so it has no heading
    /// (A11). The dump of L49 was 5,031 bytes, `48e8f9ad…689687c`.
    ///
    /// Re-taken by L49, because a collection names one of its documents again by the short form ("Wherever a document
    /// repeats"), and the dump prints each document's new `shortCitation`. The 630 bytes fewer are those lines alone:
    /// three `short=` lines, 46 bytes each, added (138); and four full citations of 229 bytes become short forms of 37
    /// (768 fewer): d7's See also line, which names d8, and the Chronology's three rows. The dump of 2026-11-27 was 5,661
    /// bytes, `2cfd6772…9b76b88`.
    ///
    /// Taken by L34 on macOS 27.2 in Xcode and SwiftPM alike (2026-11-27), because a document's heading and dateline are
    /// read once, from its parse
    /// (`DocumentHeadingReading`), and its record from that reading (decisions 165 and 198). The 137 bytes
    /// added are those lines alone: `d7`'s and `d8`'s datelines, which the opener holds and the old reading
    /// left `-` (#1994), 58 bytes; their records' *Document date:* lines, 88; and three records' titles that
    /// name the document's number once, "Document 7: Telegram From…" for "Document 7: 7. Telegram From…"
    /// (#2002), 9 fewer. The dump of 2026-10-27 was 5,524 bytes, `1f15f3dd…aad04a9`.
    static let pinnedItemsDigest = "b3c17ee720417cb2c7e9a7119b2f851f23c997fc3b9c83424b969e23e3930505"
}

// MARK: - The values' rules

@Suite("Collection values: composition, depth, snapshot and the native file")
struct CollectionValuesTests {

    @Test("Composition reads from values as the model's effective accessors read the legacy footnote style")
    func compositionFromValues() {
        var collection = CollectionResolutionFixtures.staticCollection()
        collection.footnoteStyle = "sourceNoteOnly"
        collection.includeFootnotes = nil
        collection.includeSourceNote = nil
        let derived = CollectionExportOptions(composing: collection)
        #expect(!derived.includeFootnotes && derived.includeSourceNote)
        collection.includeFootnotes = true
        let explicit = CollectionExportOptions(composing: collection)
        #expect(explicit.includeFootnotes && explicit.includeSourceNote)
        // A record from before format version 7 carries no composition: the model's defaults.
        let bare = CollectionExportOptions(composing: CollectionExport(id: UUID(), name: "Old", projectIds: [],
                                                                      entries: []))
        #expect(bare.tocStyle == .citation && bare.includeFootnotes && !bare.includeSourceNote
                && bare.includeNotes && !bare.applyHighlights && !bare.includeWordCloud && !bare.includeHeadnoteDefault)
        #expect(CollectionFootnoteStyle.bestFitRawValue(footnotes: true, sourceNote: true) == "all")
        #expect(CollectionFootnoteStyle.derivedFlags(fromStyleRawValue: "unknown") == (true, false))
    }

    /// L46 adds the fourth depth, *Selected passages*, which needs no summary and is offered everywhere (the owner's
    /// answer 5), after the three it follows.
    @Test("Summary-only depth is offered only where summaries can be had")
    func summaryAvailability() {
        #expect(CollectionBodyDepth.available(summariesAvailable: true) == [.full, .summaryOnly, .index, .selectedPassages])
        #expect(CollectionBodyDepth.available(summariesAvailable: false) == [.full, .index, .selectedPassages])
    }

    @Test("A snapshot copies the smart collection's name, note, projects and composition, with one entry per result")
    func snapshotValues() {
        // Since L29 (J39) the fixture's apparatus blocks travel too, its Chronology before the results and the
        // rest after; `snapshotCarriesSettingsAndBlocks` holds them.
        var smart = CollectionResolutionFixtures.staticCollection()
        smart.name = "  Missiles  "
        smart.note = "Searches for missiles."
        smart.projectIds = [UUID()]
        smart.savedSearchId = UUID()
        smart.includeFootnotes = false
        let snapshot = SmartCollectionSnapshot.snapshot(of: smart, results: [("d8", "v1"), ("d2", "v2")])
        #expect(snapshot.name == "Missiles (Snapshot)" && snapshot.note == smart.note)
        #expect(snapshot.projectIds == smart.projectIds && snapshot.savedSearchId == nil)
        #expect(snapshot.includeFootnotes == false && snapshot.summaryPromptId == smart.summaryPromptId)
        #expect(snapshot.defaultBodyDepth == smart.defaultBodyDepth && snapshot.footnoteStyle == smart.footnoteStyle
                && snapshot.tocStyle == smart.tocStyle && snapshot.includeNotes == smart.includeNotes)
        #expect(snapshot.entries.filter { $0.entryKind == .document }
                    .map { "\($0.volumeId)/\($0.documentId)#\($0.sortOrder)" } == ["v1/d8#1", "v2/d2#2"])
        #expect(snapshot.entries.map(\.entryKind)
                == [.generated, .document, .document, .generated, .generated, .generated, .generated])
        #expect(SmartCollectionSnapshot.snapshotName("   ") == "Smart Collection (Snapshot)")
        #expect(SmartCollectionSnapshot.resultLimit == 1_000)
    }

    /// The design's §4.5: a snapshot carries every setting of the smart collection and its own blocks
    /// (#1996), each in its place (the third review's J39). Until L29 it carried the composition alone,
    /// and no block, so a smart collection that printed a Chronology made a snapshot that printed none.
    /// A smart collection prints its front-matter blocks before the search's documents and the rest
    /// after (`CollectionContentAssembly.resolveSmartItems`), so the snapshot puts them there. The
    /// entries it held before its link, which nothing it produces prints, stay behind.
    @Test("A snapshot carries every setting and the smart collection's own blocks in their places (#1996, J39)")
    func snapshotCarriesSettingsAndBlocks() {
        typealias R = CollectionResolutionFixtures
        func block(_ sortOrder: Int, _ type: String) -> CollectionEntryExport {
            R.entry(sortOrder, kind: .generated) { $0.generatedBlockType = type }
        }
        let smart = CollectionExport(
            id: UUID(), name: "Missiles", note: "Searches for missiles.", projectIds: [UUID()],
            savedSearchId: UUID(),
            entries: [
                R.entry(0, kind: .document, document: "d1"),
                block(1, CollectionGeneratedBlockType.bibliography.rawValue),
                R.entry(2, kind: .heading, text: "Added before the link"),
                block(3, CollectionGeneratedBlockType.chronology.rawValue),
                block(4, "atlas"),
                block(5, CollectionGeneratedBlockType.personsIndex.rawValue),
            ],
            createdAt: Date(timeIntervalSince1970: 1_790_000_000),
            lastModified: Date(timeIntervalSince1970: 1_790_000_100),
            subtitle: "A reader", authorLine: "A. Researcher", introductionText: "An introduction.",
            introductionRichText: Data("{\\rtf1 An introduction.}".utf8),
            includeColophon: true, includeProjectProvenance: true, includeMethodAppendix: true,
            defaultBodyDepth: "index", footnoteStyle: "none", includeFootnotes: false, includeSourceNote: true,
            tocStyle: "headerAndDateline", applyHighlights: true, includeNotes: false, includeWordCloud: true,
            defaultIncludeHeadnote: true, summaryPromptId: UUID())
        let snapshot = SmartCollectionSnapshot.snapshot(of: smart, results: [("d8", "v1"), ("d2", "v2")])

        // Every setting, but the link, the name and the dates.
        var expected = smart
        expected.id = snapshot.id
        expected.name = "Missiles (Snapshot)"
        expected.savedSearchId = nil
        expected.createdAt = snapshot.createdAt
        expected.lastModified = snapshot.lastModified
        expected.entries = snapshot.entries
        #expect(snapshot == expected)
        #expect(snapshot.createdAt == nil && snapshot.lastModified == nil, "the host stamps a new collection's dates")

        // The Chronology before the documents, the rest after them in their order, a block type this build
        // does not know among them; nothing from before the link.
        #expect(snapshot.entries.map { $0.generatedBlockType ?? "\($0.volumeId)/\($0.documentId)" }
                == ["chronology", "v1/d8", "v2/d2", "bibliography", "atlas", "personsIndex"])
        #expect(snapshot.entries.map(\.sortOrder) == Array(0..<6))
        let sources = Set(smart.entries.map(\.id))
        #expect(snapshot.entries.allSatisfy { !sources.contains($0.id) }, "a carried block keeps its source's id")
    }

    /// 1,000, where Search lists 15,000: the owner's answer 862 raised one and left the other (row L178).
    @Test("A smart collection takes the first 1,000 results of its search")
    func aSmartCollectionTakesAThousand() {
        #expect(SmartCollectionSnapshot.resultLimit == 1_000)
    }

    @Test("A .fruscollection file writes from values and imports back into values")
    func nativeFileRoundTrip() throws {
        let collection = CollectionResolutionFixtures.staticCollection()
        let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: true) { entry in
            entry.documentId == "d7" ? ["A note that travels.", ""] : []
        }
        // Excerpts, blocks, levels and overrides make it a v2 file a v1 reader can open.
        #expect(file.formatVersion == 2 && file.minimumReaderVersion == 1)
        // The newer build's kind is left out of the file; its unknown block type travels.
        #expect(file.entries.count == 13)
        #expect(file.entries.contains { $0.kind == "generated" && $0.generatedBlockType == "atlas" })
        #expect(file.entries.first { $0.documentId == "d7" }?.notes == ["A note that travels."])
        #expect(file.entries.first { $0.kind == "heading" && $0.text == "  " }?.level == 2)

        let decoded = try NativeCollectionSerializer.decode(try NativeCollectionSerializer.encode(file))
        #expect(decoded == file)
        var ids = 0
        let imported = NativeCollectionSerializer.importedValues(from: decoded) {
            ids += 1
            return UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", ids))!
        }
        #expect(imported.collection.name == "Missiles")
        #expect(imported.collection.entries.map(\.sortOrder) == Array(0..<13))
        #expect(imported.notes.map(\.bodyText) == ["A note that travels."])
        let d7 = try #require(imported.collection.entries.first { $0.documentId == "d7" && $0.entryKind == .document })
        #expect(d7.selectedNoteIds == imported.notes.map(\.id))
        #expect(d7.selectedHighlightIds == [], "device-local highlight ids never travel")
        let heading = try #require(imported.collection.entries.first { $0.entryKind == .heading })
        #expect(heading.applyHighlightsOverride == true && heading.includeRelatedDocuments == true)
        #expect(imported.collection.summaryPromptId == nil && imported.collection.projectIds.isEmpty)
        // Written again, the import makes the same file but for the notes, which it pinned to its entries.
        let again = NativeCollectionSerializer.makeFile(from: imported.collection, includeNotes: false) { _ in [] }
        func withoutNotes(_ entries: [FRUSCollectionFile.Entry]) -> [FRUSCollectionFile.Entry] {
            entries.map { var entry = $0; entry.notes = nil; return entry }
        }
        #expect(withoutNotes(again.entries) == withoutNotes(file.entries))
        var expected = file
        expected.entries = withoutNotes(file.entries)
        #expect(again == expected)
    }

    /// The owner's answer 935 (L191): a file carries the summary prompt that a section or a document chose, as an id that
    /// only the maker's own devices hold, since each device makes its prompts' ids, the standard prompts' too. Opened
    /// elsewhere it stopped every export with a summary to write under it. The host says which ids it holds: one it lacks is
    /// left out, and one it holds is kept, so the maker's own file loses nothing.
    @Test("Opening a file leaves out a section's and a document's summary prompt that the host lacks, and keeps one it holds (answer 935)")
    func importLeavesOutAPromptTheHostLacks() throws {
        let held = UUID(), sendersOwn = UUID()
        func entry(_ order: Int, _ kind: CollectionEntryKind, prompt: UUID?) -> CollectionEntryExport {
            CollectionEntryExport(id: UUID(), documentId: kind == .document ? "d\(order)" : "",
                                  volumeId: kind == .document ? "frus1961-63v11" : "", sortOrder: order, selectedNoteIds: [],
                                  kind: kind.rawValue, text: kind == .heading ? "Part \(order)" : nil,
                                  bodyDepthOverride: "summaryOnly", summaryPromptIdOverride: prompt)
        }
        let entries = [entry(0, .heading, prompt: sendersOwn), entry(1, .document, prompt: held),
                       entry(2, .document, prompt: sendersOwn), entry(3, .heading, prompt: held), entry(4, .document, prompt: nil)]
        let file = NativeCollectionSerializer.makeFile(
            from: CollectionExport(id: UUID(), name: "Prompts", projectIds: [], entries: entries),
            includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(file.entries.map(\.summaryPromptIdOverride) == [sendersOwn, held, sendersOwn, held, nil], "the file names each")
        let decoded = try NativeCollectionSerializer.decode(NativeCollectionSerializer.encode(file))

        let opened = NativeCollectionSerializer.importedValues(from: decoded, holdsPrompt: { $0 == held }).collection.entries
        #expect(opened.map(\.summaryPromptIdOverride) == [nil, held, nil, held, nil])
        // Nothing else that the sections and the documents chose goes with it.
        #expect(opened.map(\.bodyDepthOverride) == entries.map(\.bodyDepthOverride) && opened.map(\.text) == entries.map(\.text))
        // The maker's own device holds them all, and a host that says nothing of its prompts keeps what the file names.
        for all in [NativeCollectionSerializer.importedValues(from: decoded, holdsPrompt: { _ in true }),
                    NativeCollectionSerializer.importedValues(from: decoded)] {
            #expect(all.collection.entries.map(\.summaryPromptIdOverride) == entries.map(\.summaryPromptIdOverride))
        }
    }

    /// L212: *Standard Summary* and its like are the app's own. Every device has them by name, and none by another's ids, so a
    /// colleague's file lost them. The file gives the name of one that the collection, a section or a document uses, and the
    /// host answers with its own. A prompt the compiler wrote has no name in the file, and is left out as before.
    @Test("A file names the summary prompts that are the app's own, and an import finds the host's by it (L212)")
    func theAppsOwnPromptsTravelByName() throws {
        let theirs = ["Standard Summary": UUID(), "Crisis Event": UUID()], written = UUID()
        let ours = ["Standard Summary": UUID(), "Crisis Event": UUID()]
        func entry(_ order: Int, _ kind: CollectionEntryKind, prompt: UUID?) -> CollectionEntryExport {
            CollectionEntryExport(id: UUID(), documentId: kind == .document ? "d\(order)" : "",
                                  volumeId: kind == .document ? "frus1961-63v11" : "", sortOrder: order, selectedNoteIds: [],
                                  kind: kind.rawValue, text: kind == .heading ? "Part \(order)" : nil, summaryPromptIdOverride: prompt)
        }
        var values = CollectionExport(id: UUID(), name: "Prompts", projectIds: [], entries: [
            entry(0, .heading, prompt: theirs["Crisis Event"]), entry(1, .document, prompt: theirs["Standard Summary"]),
            entry(2, .document, prompt: written), entry(3, .document, prompt: nil)])
        values.summaryPromptId = theirs["Standard Summary"]
        let name = { (id: UUID) in theirs.first { $0.value == id }?.key }
        let file = NativeCollectionSerializer.makeFile(from: values, includeNotes: false, resolveNoteTexts: { _ in [] },
                                                       standardPromptName: name)
        #expect(file.composition.summaryPromptName == "Standard Summary")
        #expect(file.entries.map(\.summaryPromptName) == ["Crisis Event", "Standard Summary", nil, nil])
        let decoded = try NativeCollectionSerializer.decode(NativeCollectionSerializer.encode(file))
        #expect(decoded == file && file.minimumReaderVersion == 1, "an older app opens it")

        let opened = NativeCollectionSerializer.importedValues(from: decoded, holdsPrompt: { ours.values.contains($0) },
                                                               standardPrompt: { ours[$0] }).collection
        #expect(opened.summaryPromptId == ours["Standard Summary"])
        #expect(opened.entries.map(\.summaryPromptIdOverride) == [ours["Crisis Event"], ours["Standard Summary"], nil, nil])
        // A host with no prompt of the name leaves it out, and the maker's own device finds the one it named.
        let without = NativeCollectionSerializer.importedValues(from: decoded, holdsPrompt: { _ in false }).collection
        #expect(without.summaryPromptId == nil && without.entries.allSatisfy { $0.summaryPromptIdOverride == nil })
        let makers = NativeCollectionSerializer.importedValues(from: decoded, standardPrompt: { theirs[$0] }).collection
        #expect(makers.summaryPromptId == values.summaryPromptId)
        #expect(makers.entries.map(\.summaryPromptIdOverride) == values.entries.map(\.summaryPromptIdOverride))

        // A collection whose own prompt is the compiler's says nothing of it, as before, and its file has no new key.
        values.summaryPromptId = written
        values.entries = [entry(0, .document, prompt: nil)]
        let plain = NativeCollectionSerializer.makeFile(from: values, includeNotes: false, resolveNoteTexts: { _ in [] },
                                                        standardPromptName: name)
        #expect(plain.formatVersion == 1)
        #expect(try !String(decoding: NativeCollectionSerializer.encode(plain), as: UTF8.self).contains("ummaryPrompt"))
    }

    @Test("A collection that uses no v2 feature writes a v1 file, and a newer reader's file is refused")
    func writeMinimumAndTheGate() throws {
        let plain = CollectionExport(
            id: UUID(), name: "Plain", projectIds: [],
            entries: [CollectionResolutionFixtures.entry(0, kind: .document, document: "d7"),
                      CollectionResolutionFixtures.entry(1, kind: .heading, text: "Part")],
            defaultBodyDepth: "full", footnoteStyle: "all", tocStyle: "citation", applyHighlights: false,
            includeNotes: true, includeWordCloud: false, defaultIncludeHeadnote: false)
        let file = NativeCollectionSerializer.makeFile(from: plain, includeNotes: false) { _ in [] }
        #expect(file.formatVersion == 1 && file.minimumReaderVersion == nil)
        var future = file
        future.formatVersion = 3
        future.minimumReaderVersion = 3
        #expect(throws: NativeCollectionError.self) {
            _ = try NativeCollectionSerializer.decode(try NativeCollectionSerializer.encode(future))
        }
    }

    @Test("A divided lot links nothing; an unknown lot links nothing; a known one links its series")
    func archivalIndexesPassedIn() throws {
        let indexes = try CollectionResolutionFixtures.archivalIndexes()
        #expect(ArchivalResolver.documentResolution(lotFile: "Lot 72 D 316", indexes: indexes)?.naId == "1234567")
        // Central files answers the divided lot, and the claimants index alone refuses it (#1205).
        #expect(ArchivalResolver.documentResolution(lotFile: "64–D 563", indexes: indexes) == nil)
        var undivided = indexes
        undivided.claimants = nil
        #expect(ArchivalResolver.documentResolution(lotFile: "64–D 563", indexes: undivided)?.naId == "7654321")
        #expect(ArchivalResolver.documentResolution(lotFile: "99 D 999", indexes: indexes) == nil)
        #expect(ArchivalResolver.documentResolution(lotFile: "72 D 316", indexes: ArchivalIndexes()) == nil)
    }
}

// MARK: - The newest summary

/// The order a document's summaries are shown and printed in (L34): FRUSCoreKit's `SummaryRecency`, the
/// rule the app's `GeneratedSummary.ranksAbove(_:_:)` reads its records through.
@Suite("A document's summaries, newest first (SummaryRecency)")
struct SummaryRecencyTests {

    /// A summary as the tests store one: its words, its prompt and its place in the order.
    struct Stored {
        let text: String
        let prompt: UUID
        let recency: SummaryRecency
    }

    @Test("Newest first: by when each was made, then when it was last saved, then by id; no date is the oldest")
    func order() throws {
        let early = Date(timeIntervalSinceReferenceDate: 800_000_000), late = early.addingTimeInterval(60)
        let idA = try #require(UUID(uuidString: "00000000-0000-0000-0000-00000000000A"))
        let idB = try #require(UUID(uuidString: "00000000-0000-0000-0000-00000000000B"))
        // When it was made decides, whatever the save stamps say.
        #expect(SummaryRecency(createdAt: late, lastModified: early, id: idB)
            .ranksAbove(SummaryRecency(createdAt: early, lastModified: late, id: idA)))
        // Made together: the later save.
        #expect(SummaryRecency(createdAt: early, lastModified: late, id: idB)
            .ranksAbove(SummaryRecency(createdAt: early, lastModified: early, id: idA)))
        // Alike in both: the id, so that the order is total.
        #expect(SummaryRecency(createdAt: early, lastModified: early, id: idA)
            .ranksAbove(SummaryRecency(createdAt: early, lastModified: early, id: idB)))
        // A summary with no date is the oldest.
        #expect(SummaryRecency(createdAt: early, lastModified: nil, id: idB)
            .ranksAbove(SummaryRecency(createdAt: nil, lastModified: late, id: idA)))
        let same = SummaryRecency(createdAt: early, lastModified: early, id: idA)
        #expect(!same.ranksAbove(same))
    }

    @Test("A headnote falls back to the newest under its prompt, else the newest of all, in whatever order they come")
    func fallback() {
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let (a, b, unused) = (UUID(), UUID(), UUID())
        func stored(_ text: String, _ prompt: UUID, day: Double) -> Stored {
            Stored(text: text, prompt: prompt,
                   recency: SummaryRecency(createdAt: start.addingTimeInterval(day * 86_400), lastModified: nil, id: UUID()))
        }
        let oldestFirst = [stored("oldest", b, day: 0), stored("older A", a, day: 1), stored("newer A", a, day: 2),
                           stored("newest", b, day: 3)]
        for summaries in [oldestFirst, Array(oldestFirst.reversed()), [oldestFirst[2], oldestFirst[0], oldestFirst[3], oldestFirst[1]]] {
            func pick(_ prompt: UUID?) -> String? {
                SummaryRecency.headnoteFallback(summaries, preferredPromptId: prompt,
                                                promptId: { $0.prompt }, recency: { $0.recency })?.text
            }
            #expect(pick(a) == "newer A")
            #expect(pick(b) == "newest")
            #expect(pick(nil) == "newest")
            #expect(pick(unused) == "newest", "a prompt with nothing stored under it falls back to the newest of all")
            #expect(SummaryRecency.newest(summaries, recency: { $0.recency })?.text == "newest")
        }
        let nothing: [Stored] = []
        #expect(SummaryRecency.headnoteFallback(nothing, preferredPromptId: a, promptId: { $0.prompt },
                                                recency: { $0.recency }) == nil)
    }
}

// MARK: - The new facts through the assembly (L43)

/// A collection's own facts as the assembly resolves them (L43): its citation style in every place a citation
/// prints, a section's headnote default, the collection's See also, and a document's date line.
@Suite("L43: a collection's facts through the assembly")
@MainActor
struct CollectionFactsResolutionTests {

    typealias Fixtures = CollectionResolutionFixtures

    func assembly(_ collection: CollectionExport, store: FixtureContentStore) -> CollectionContentAssembly {
        CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store,
                                  locale: Locale(identifier: "en_US"))
    }

    /// The design's §6 and decision 161: a collection in Chicago cites each document in the CMOS FAQ's note, named by
    /// the heading and dateline the index stores, and one document is cited alike wherever it is cited in full: at its
    /// head and in a passage's source line (and in the Bibliography's rows until L54, which cites the volume there, in
    /// the FAQ's bibliography entry). Since L49 the See also line names it by its short form, in Chicago's arabic
    /// figures. The italics the exporters read are `_…_`.
    @Test("A Chicago collection cites each document in the FAQ's note, alike wherever it is cited in full")
    func chicagoEverywhere() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            var collection = Fixtures.staticCollection()
            collection.citationStyle = CitationStyle.chicago.rawValue
            let items = try await assembly(collection, store: store).resolve(
                entries: Fixtures.entries(of: collection), introduction: nil, purpose: .preview)
            let docs = items.documents
            let d7 = try #require(docs.first { $0.documentId == "d7" })
            let d8 = try #require(docs.first { $0.documentId == "d8" })

            #expect(d7.citation == "The Embassy in France to the Department of State, telegram, Paris, October 22, 1962, "
                    + "in _Foreign Relations of the United States, 1961–1963_, ed. David S. Patterson, vol. 11, "
                    + "_Cuban Missile Crisis and Aftermath_, ed. Edward C. Keefer, Charles S. Sampson, and Louis J. Smith "
                    + "(Government Printing Office, 1996), doc. 7.", "\(d7.citation)")
            #expect(!d7.citation.contains("*"), "the exporters read one kind of italics")
            #expect(d8.citation.hasPrefix("The President’s Special Assistant to President Kennedy, memorandum, "
                                          + "Washington, October 23, 1962, in _Foreign Relations"), "\(d8.citation)")

            // The same note wherever the document is cited.
            let excerpt = items.compactMap { item -> CollectionExportExcerpt? in
                if case .excerpt(let e) = item { return e } else { return nil }
            }.first
            #expect(excerpt?.citation == d7.citation)
            #expect(d7.relatedDocumentCitations == [d8.shortCitation])
            #expect(d8.shortCitation == "_FRUS_, 1961–1963, vol. 11, doc. 8.", "\(d8.shortCitation)")
            let bibliography = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item, b.type == .bibliography { return b } else { return nil }
            }.first)
            // Since L54 the Bibliography cites the volume once, as the FAQ's bibliography lists "the collection and
            // volume, not usually the individual document" (decision 161), and its documents under it by "doc. N";
            // until then it held each document's note.
            let entry = try #require(store.manifestEntries.first { $0.volumeId == Fixtures.volume })
            #expect(bibliography.rows.first?.text
                    == CitationItalics.underscored(ChicagoCitationFormatter().formatVolume(FRUSVolumeMetadata(entry))),
                    "\(bibliography.rows.map(\.text))")
            #expect(bibliography.rows.dropFirst().map(\.text) == ["doc. 7", "doc. 8", "doc. 9"],
                    "\(bibliography.rows.map(\.text))")

            // History at State, 1.0's, for a collection that names no style.
            let plain = try await assembly(Fixtures.staticCollection(), store: store).resolve(
                entries: Fixtures.entries(of: Fixtures.staticCollection()), introduction: nil, purpose: .preview)
            #expect(plain.documents.first?.citation.hasPrefix("_Foreign Relations of the United States_, 1961–1963") == true)
        }
    }

    /// Decision 164 and the third review's J24: a section's headnote default is the heading's own field, read before
    /// the collection's; nested sections inherit it; and a heading's own `includeHeadnote`, which headings made under
    /// the builds of 2026-07-01 to 07-11 hold as an unseen `false`, switches nothing off.
    @Test("A section's headnote default governs its documents; a heading's own includeHeadnote does not (J24)")
    func sectionHeadnoteDefault() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            func collection(defaultHeadnote: Bool, _ entries: [CollectionEntryExport]) -> CollectionExport {
                CollectionExport(id: UUID(), name: "Headnotes", projectIds: [], entries: entries,
                                 defaultIncludeHeadnote: defaultHeadnote, summaryPromptId: Fixtures.promptA)
            }
            func headnotes(_ collection: CollectionExport) async throws -> [Bool] {
                try await assembly(collection, store: store)
                    .resolveDocuments(entries: Fixtures.entries(of: collection), purpose: .preview)
                    .map(\.includeHeadnote)
            }
            // On in the section, inherited by a sub-section; off where the collection's default is.
            let sections = collection(defaultHeadnote: false, [
                Fixtures.entry(0, kind: .heading, text: "On") { $0.headnoteDefault = true },
                Fixtures.entry(1, kind: .document, document: "d8"),
                Fixtures.entry(2, kind: .heading, text: "Inside", level: 2),
                Fixtures.entry(3, kind: .document, document: "d8"),
                Fixtures.entry(4, kind: .heading, text: "Off") { $0.headnoteDefault = false },
                Fixtures.entry(5, kind: .document, document: "d8"),
                Fixtures.entry(6, kind: .document, document: "d8") { $0.includeHeadnote = true },
            ])
            #expect(try await headnotes(sections) == [true, true, false, true], "the document's own setting wins")

            // The legacy explicit false on a heading's includeHeadnote is not a section default.
            let legacy = collection(defaultHeadnote: true, [
                Fixtures.entry(0, kind: .heading, text: "Made on 2026-07-05") { $0.includeHeadnote = false },
                Fixtures.entry(1, kind: .document, document: "d8"),
            ])
            #expect(try await headnotes(legacy) == [true])
        }
    }

    /// Decision 164: See also for the collection prints where neither the document nor its section sets it, and a
    /// section's Off still wins.
    @Test("The collection's See also prints where neither a document nor its section sets it")
    func collectionSeeAlso() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            func related(_ seeAlso: Bool, _ entries: [CollectionEntryExport]) async throws -> [Int] {
                let collection = CollectionExport(id: UUID(), name: "See also", projectIds: [], entries: entries,
                                                  defaultIncludeRelatedDocuments: seeAlso)
                return try await assembly(collection, store: store)
                    .resolveDocuments(entries: Fixtures.entries(of: collection), purpose: .preview)
                    .map(\.relatedDocumentCitations.count)
            }
            let plain = [Fixtures.entry(0, kind: .document, document: "d7"),
                         Fixtures.entry(1, kind: .document, document: "d8")]
            #expect(try await related(false, plain) == [0, 0], "1.0's: off")
            #expect(try await related(true, plain) == [1, 0], "d7 names d8; d8 names nothing")
            let sectionOff = [Fixtures.entry(0, kind: .heading, text: "Off") { $0.includeRelatedDocuments = false },
                              Fixtures.entry(1, kind: .document, document: "d7"),
                              Fixtures.entry(2, kind: .document, document: "d8")]
            #expect(try await related(true, sectionOff) == [0, 0])
        }
    }

    /// Decision 163: an entry's date line reaches its document, which the plan prints under a title alone (J41).
    @Test("An entry's date line reaches its document")
    func dateLine() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = CollectionExport(id: UUID(), name: "Date lines", projectIds: [], entries: [
                Fixtures.entry(0, kind: .document, document: "d8") {
                    $0.titleOverride = "The proclamation"
                    $0.dateLine = "Washington, 23 October 1962"
                },
                Fixtures.entry(1, kind: .heading, text: "A heading's date line is no document's") {
                    $0.dateLine = "Nowhere"
                },
            ])
            let docs = try await assembly(collection, store: store)
                .resolveDocuments(entries: Fixtures.entries(of: collection), purpose: .preview)
            #expect(docs.map(\.dateLine) == ["Washington, 23 October 1962"])
            #expect(docs.first?.printedDateLine == "Washington, 23 October 1962")
        }
    }
}

// MARK: - L49: the short form wherever a collection names a document again

/// The owner's answer for L49, "Wherever a document repeats": a collection names one of its documents again by its short
/// form (`FRUSShortCitation`), in a contents row, on the See also line and in the Chronology's rows, and cites it in
/// full at its head and in a passage's source line. Always, with no switch. The Bibliography cited it in full too, until
/// L54 had it cite the volume once and list the document under it by its number (the Collections design's A10).
@Suite("L49: the short form wherever a collection names a document again")
@MainActor
struct ShortFormPlacesTests {

    typealias Fixtures = CollectionResolutionFixtures

    /// The fixture collection in History at State ("vol. XI") and in Chicago ("vol. 11"), each place read off one
    /// resolve. Before L49 every one of these places printed the full citation.
    @Test("A document is named again by its short form, cited in full at its head and a passage, its volume in the Bibliography",
          arguments: [CitationStyle.historyAtState, .chicago])
    func shortFormWhereADocumentRepeats(style: CitationStyle) async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            var collection = Fixtures.staticCollection()
            collection.citationStyle = style.rawValue
            let items = try await CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store,
                                                            locale: Locale(identifier: "en_US"))
                .resolve(entries: Fixtures.entries(of: collection), introduction: nil, purpose: .preview)
            let docs = items.documents
            let volume = style == .historyAtState ? "XI" : "11"
            func short(_ number: String) -> String { "_FRUS_, 1961–1963, vol. \(volume), doc. \(number)." }
            #expect(docs.map(\.shortCitation) == [short("7"), short("8"), short("9")], "\(docs.map(\.shortCitation))")

            // Named again: the contents rows in Citation style, the author's title with the short form under it, the
            // See also line, and every document in the Chronology, dated or not.
            let rows = CollectionContentsRow.rows(for: items, style: .citation).filter { $0.number != nil }
            #expect(rows.map(\.text) == [short("7"), "The proclamation memorandum", short("9")], "\(rows.map(\.text))")
            #expect(rows.dropFirst().first?.lines.last == short("8"), "\(rows.map(\.lines))")
            #expect(docs.first?.relatedDocumentCitations == [short("8")])
            let chronology = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item, b.type == .chronology { return b } else { return nil }
            }.first)
            let named = chronology.rows.compactMap { $0.secondaryText ?? ($0.indentLevel > 0 ? $0.text : nil) }
            #expect(named.count == 3 && Set(named) == [short("7"), short("8"), short("9")], "\(named)")

            // Cited in full: the head and the passage's source line; and the Bibliography cites the volume in full, its
            // documents under it by their numbers (L54, where until then it held each document's full citation).
            #expect(docs.allSatisfy { $0.citation != $0.shortCitation && $0.citation.contains("Foreign Relations") },
                    "\(docs.map(\.citation))")
            let excerpt = items.compactMap { item -> CollectionExportExcerpt? in
                if case .excerpt(let e) = item { return e } else { return nil }
            }.first
            #expect(excerpt?.citation == docs.first?.citation)
            let bibliography = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item, b.type == .bibliography { return b } else { return nil }
            }.first)
            let entry = try #require(store.manifestEntries.first { $0.volumeId == Fixtures.volume })
            #expect(bibliography.rows.first?.text
                    == CitationItalics.underscored(style.makeFormatter().formatVolume(FRUSVolumeMetadata(entry))),
                    "\(bibliography.rows.map(\.text))")
            let locator = style == .historyAtState ? "Document" : "doc."
            #expect(bibliography.rows.dropFirst().map(\.text) == ["7", "8", "9"].map { "\(locator) \($0)" },
                    "\(bibliography.rows.map(\.text))")
        }
    }
}

// MARK: - L58: the defects, shown first

/// The three defects L58 ends, each held to what fixes it, written against what the format and the statement had before
/// L58 so that the same suite fails on L43's tip and passes on L58's (decision 183: a row shows its defect first).
///
/// - **J6** (the third review): the writer left a document's Off out, and the reader took the missing key for Default,
///   which a collection with headnotes on turns On.
/// - **#1999's file half**: the file named a headnote by its draft's id, an id of the sender's library, and carried
///   none of its words, so a headnote never reached a colleague.
/// - **#2005's rest**: a collection's statement of sources said nothing of the lines its compiler wrote, a title and its
///   date line or a headnote of theirs, beside the volumes' text.
@Suite("L58: the collection file's headnote and the statement of sources, shown first")
struct CollectionFileDefectTests {

    /// A collection of one document, d1, whose headnote is set as `includeHeadnote` says, under a collection whose
    /// headnotes are on.
    private func collection(includeHeadnote: Bool?, headnoteSummaryId: UUID? = nil) -> CollectionExport {
        let entry = CollectionEntryExport(id: UUID(), documentId: "d1", volumeId: "frus1961-63v11", sortOrder: 0,
                                          selectedNoteIds: [], kind: CollectionEntryKind.document.rawValue,
                                          includeHeadnote: includeHeadnote, headnoteSummaryId: headnoteSummaryId)
        return CollectionExport(id: UUID(), name: "Headnotes", projectIds: [], entries: [entry],
                                defaultIncludeHeadnote: true)
    }

    /// A file written from `collection` and read back, as a recipient's import reads it.
    private func roundTrip(_ collection: CollectionExport) throws -> (json: String, imported: NativeCollectionImport) {
        let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false, resolveNoteTexts: { _ in [] })
        let data = try NativeCollectionSerializer.encode(file)
        return (String(decoding: data, as: UTF8.self),
                NativeCollectionSerializer.importedValues(from: try NativeCollectionSerializer.decode(data)))
    }

    @Test("J6: a document switched Off, in a collection with headnotes on, arrives Off")
    func offArrivesOff() throws {
        let (json, imported) = try roundTrip(collection(includeHeadnote: false))
        let entry = try #require(imported.collection.entries.first)
        #expect(entry.includeHeadnote == false,
                "Off arrived as \(String(describing: entry.includeHeadnote)), which the collection's On turns on: \(json)")
    }

    @Test("#1999: a headnote is never named in the file by an id of the sender's library")
    func headnoteIsNoDraftId() throws {
        let draft = UUID()
        let (json, _) = try roundTrip(collection(includeHeadnote: true, headnoteSummaryId: draft))
        #expect(!json.contains(draft.uuidString), "the file names the sender's draft by its id: \(json)")
    }

    @Test("#2005: a collection's statement of sources names the lines its compiler wrote")
    func statementNamesTheCompilersLines() {
        let titled = CollectionExportDocument(documentId: "d1", volumeId: "frus1961-63v11", sortOrder: 0,
                                              title: "Volume — d1", titleOverride: "The Long Telegram",
                                              bodyText: "Text.", citation: "A citation.")
        let lines = CollectionColophon.sourceLines(for: [.document(titled)], embedsWordCloud: false)
        // L95: the owner’s words from the EditableContent review of 2026-12-03 name the compiler the collection’s
        // author (decision 9).
        #expect(lines.contains { $0.contains("set by the collection’s author") },
                "the statement says nothing of the title the compiler wrote: \(lines)")
        // A document with no line of the compiler's prints no such sentence.
        let plain = CollectionExportDocument(documentId: "d1", volumeId: "frus1961-63v11", sortOrder: 0,
                                             title: "Volume — d1", bodyText: "Text.", citation: "A citation.")
        #expect(!CollectionColophon.sourceLines(for: [.document(plain)], embedsWordCloud: false)
            .contains { $0.contains("set by the collection’s author") })
    }
}

// MARK: - L58: the Note on the Text

/// The Note on the Text (L58; the Collections design's §3.6): its rule over the documents' readings, and its place in a
/// resolve, outside the block seam (the third review's J18). The sentences are the row's proposal for the owner's
/// words, so a test that reads one is a reminder (decision 9 of the 2026-10-11 plan of record): an edit to the words
/// moves it, with the reason here.
///
/// Since L193 (the owner's answer 1049) a Note that names a document by its number begins with which number that is, so the
/// sentences read here come after it. `CollectionNumberedNoteTests` holds that sentence, and a numbered collection's.
@Suite("L58: the Note on the Text")
@MainActor
struct NoteOnTheTextTests {

    typealias Fixtures = CollectionResolutionFixtures
    typealias Note = CollectionNoteOnTheText

    /// What a Note says first where it names a document by the contents list's number (L193).
    private static let whichNumbers = CollectionNumberedNoteTests.contentsNumbers

    @Test("Documents are named by their contents numbers, a run of three or more as a range")
    func documentsPhrase() {
        #expect(Note.documentsPhrase([3]) == "document 3")
        #expect(Note.documentsPhrase([5, 2]) == "documents 2 and 5")
        #expect(Note.documentsPhrase([1, 2, 3, 4, 7]) == "documents 1–4 and 7")
        #expect(Note.documentsPhrase([1, 2, 5, 6, 7, 9]) == "documents 1, 2, 5–7 and 9")
    }

    @Test("A collection that prints its documents whole, as the volumes do, has nothing to say, and prints no Note")
    func nothingToSay() {
        let note = Note(documents: [Note.Document(number: 1), Note.Document(number: 2)])
        #expect(note.paragraphs.isEmpty)
        #expect(!note.hasSomethingToSay)
        #expect(note.block() == nil, "not even a title, and never Nothing to list")
        // A source note switched off still prints among a full text's footnotes (#1991), so nothing is left out.
        #expect(Note(documents: [Note.Document(number: 1, includesSourceNote: false)]).paragraphs.isEmpty)
    }

    @Test("Titles and date lines: said for every document, or with the documents named")
    func titles() throws {
        let some = Note(documents: [Note.Document(number: 1, hasTitle: true, hasDateLine: true),
                                    Note.Document(number: 2),
                                    Note.Document(number: 3, hasTitle: true)])
        #expect(some.paragraphs.first == Self.whichNumbers)
        let paragraph = try #require(some.paragraphs.dropFirst().first)
        // The owner’s words from row 1.1's copy pass (answer 371), the author the subject of each sentence.
        #expect(paragraph.hasPrefix("This collection’s author set the titles of documents 1 and 3;"), "\(paragraph)")
        #expect(paragraph.contains("_As published:_"))
        #expect(paragraph.hasSuffix("The author also set the date line under the title of document 1."), "\(paragraph)")

        let every = Note(documents: [Note.Document(number: 1, hasTitle: true, hasDateLine: true),
                                     Note.Document(number: 2, hasTitle: true, hasDateLine: true)])
        #expect(every.paragraphs.first?.hasPrefix("This collection’s author set every document’s title;") == true)
        #expect(every.paragraphs.first?.hasSuffix("The author also set the date line under each title.") == true)
        // A date line with no title prints nowhere (J41), so the Note says nothing of it.
        #expect(Note(documents: [Note.Document(number: 1, hasDateLine: true)]).paragraphs.isEmpty)
    }

    @Test("What is left out: summaries, citations, footnotes and source notes, each for the whole collection or named")
    func leftOut() throws {
        let note = Note(documents: [
            Note.Document(number: 1, includesFootnotes: false),
            Note.Document(number: 2, bodyDepth: .summaryOnly),
            Note.Document(number: 3, bodyDepth: .index, includesSourceNote: false),
            Note.Document(number: 4, includesFootnotes: false, includesSourceNote: false),
        ])
        #expect(note.paragraphs.first == Self.whichNumbers)
        let paragraph = try #require(note.paragraphs.dropFirst().first)
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9); the first sentence the
        // owner's from row 1.1's copy pass (answer 372).
        #expect(paragraph == "Apple Intelligence summarized document 2; the summary stands in place of its text. "
                + "Document 3 is listed by its citation alone. "
                + "Footnotes’ text is left out of documents 1 and 4; their numbers remain in the text. "
                + "The archival source notes of documents 3 and 4 are left out.", "\(paragraph)")

        let all = Note(documents: [Note.Document(number: 1, includesFootnotes: false, includesSourceNote: false),
                                   Note.Document(number: 2, includesFootnotes: false, includesSourceNote: false)])
        #expect(all.paragraphs == ["Footnotes’ text is left out; their numbers remain in the text. "
                                   + "The archival source notes are left out."])
        let summaries = Note(documents: [Note.Document(number: 1, bodyDepth: .summaryOnly),
                                         Note.Document(number: 2, bodyDepth: .summaryOnly)])
        #expect(summaries.paragraphs == ["Apple Intelligence summarized every document; each summary stands in place of its text."])
    }

    @Test("Headnotes: one sentence for each writer, by name, and one for all where one writer wrote them all")
    func headnotes() throws {
        let note = Note(documents: [
            Note.Document(number: 1, headnote: .appleIntelligence),
            Note.Document(number: 2, headnote: .person(name: "Jane Doe")),
            Note.Document(number: 3, headnote: .appleIntelligence),
            Note.Document(number: 4, headnote: .personFromDraft(name: "Jane Doe")),
            Note.Document(number: 5, headnote: .person(name: nil)),
            Note.Document(number: 6),
        ])
        // The owner’s words from row 1.1's copy pass (answer 373): the writer is each sentence's subject.
        #expect(note.paragraphs == [Self.whichNumbers, "Apple Intelligence wrote the headnotes to documents 1 and 3. "
                                    + "Jane Doe wrote the headnote to document 2. "
                                    + "Apple Intelligence drafted the headnote to document 4, and Jane Doe edited it. "
                                    + "This collection’s author wrote the headnote to document 5 by hand, without "
                                    + "Apple Intelligence."])
        let one = Note(documents: [Note.Document(number: 1, headnote: .person(name: "Jane Doe")),
                                   Note.Document(number: 2, headnote: .person(name: "Jane Doe"))])
        #expect(one.paragraphs == ["Jane Doe wrote the headnotes."])

        // Each writer has a whole sentence for each scope, so each pairing is read here: every headnote (one writer
        // wrote them all), one document's, and some documents' beside another writer's.
        let sentences: [(writer: CollectionHeadnoteWriter, all: String, one: String, some: String)] = [
            (.appleIntelligence, "Apple Intelligence wrote the headnotes.",
             "Apple Intelligence wrote the headnote to document 1.",
             "Apple Intelligence wrote the headnotes to documents 1 and 3."),
            (.person(name: "Jane Doe"), "Jane Doe wrote the headnotes.", "Jane Doe wrote the headnote to document 1.",
             "Jane Doe wrote the headnotes to documents 1 and 3."),
            (.person(name: nil), "This collection’s author wrote the headnotes by hand, without Apple Intelligence.",
             "This collection’s author wrote the headnote to document 1 by hand, without Apple Intelligence.",
             "This collection’s author wrote the headnotes to documents 1 and 3 by hand, without Apple Intelligence."),
            (.personFromDraft(name: "Jane Doe"), "Apple Intelligence drafted the headnotes, and Jane Doe edited them.",
             "Apple Intelligence drafted the headnote to document 1, and Jane Doe edited it.",
             "Apple Intelligence drafted the headnotes to documents 1 and 3, and Jane Doe edited them."),
            (.personFromDraft(name: nil),
             "Apple Intelligence drafted the headnotes, and this collection’s author edited them.",
             "Apple Intelligence drafted the headnote to document 1, and this collection’s author edited it.",
             "Apple Intelligence drafted the headnotes to documents 1 and 3, and this collection’s author edited them."),
        ]
        for expected in sentences {
            let other: CollectionHeadnoteWriter = expected.writer == .appleIntelligence
                ? .person(name: "Someone Else") : .appleIntelligence
            let all = Note(documents: [Note.Document(number: 1, headnote: expected.writer),
                                       Note.Document(number: 2, headnote: expected.writer)])
            let alone = Note(documents: [Note.Document(number: 1, headnote: expected.writer)])
            let some = Note(documents: [Note.Document(number: 1, headnote: expected.writer),
                                        Note.Document(number: 2, headnote: other),
                                        Note.Document(number: 3, headnote: expected.writer)])
            #expect(all.paragraphs == [expected.all], "\(expected.writer)")
            #expect(alone.paragraphs == [Self.whichNumbers, expected.one], "\(expected.writer)")
            #expect(some.paragraphs.count == 2 && some.paragraphs.last?.hasPrefix(expected.some + " ") == true, "\(some.paragraphs)")
        }
    }

    @Test("Quoted passages and the labels the compiler reworded")
    func passagesAndLabels() throws {
        let wording = CollectionWording(json: #"{"bibliography":"Works Cited","researchNote":"Commentary","later":"x"}"#)
        let note = Note(documents: [Note.Document(number: 1)], quotedPassageCount: 2, wording: wording)
        #expect(note.paragraphs.count == 2)
        #expect(note.paragraphs.first?.hasPrefix("The 2 passages quoted in this collection are excerpts") == true)
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9), with the name an export
        // gives the app (decision 568, row Copy-5).
        #expect(note.paragraphs.last == "These labels use the collection author’s own words in place of FRUS Explorer’s "
                + "defaults: _Commentary_ for Research Note and _Works Cited_ for Bibliography.", "\(note.paragraphs)")
    }

    /// J18: the Note is read from the resolved entries, outside the block seam, over the whole collection: its row
    /// prints it where its row is, a capped preview's Note is the export's, and a collection with nothing to say prints
    /// no item at all for the row, where a block prints *Nothing to list*.
    @Test("The assembly prints the Note at its row, read over every entry, and nothing where it has nothing to say")
    func throughTheAssembly() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            var collection = Fixtures.staticCollection()
            collection.entries.append(Fixtures.entry(20, kind: .generated) {
                $0.generatedBlockType = CollectionGeneratedBlockType.noteOnTheText.rawValue
            })
            let assembly = CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store,
                                                     locale: Locale(identifier: "en_US"))
            func note(_ items: [CollectionExportItem]) -> CollectionGeneratedBlock? {
                items.compactMap { item -> CollectionGeneratedBlock? in
                    if case .generated(let block) = item, block.type == .noteOnTheText { return block }
                    return nil
                }.first
            }
            let items = try await assembly.resolve(entries: Fixtures.entries(of: collection), introduction: nil,
                                                   purpose: .preview)
            let block = try #require(note(items), "the Note prints at its row")
            #expect(block.title == "Note on the Text")
            let text = block.rows.map(\.text).joined(separator: "\n")
            // d8 has a title of the compiler's; d9 is in an index-depth section; one passage is quoted.
            // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9).
            #expect(text.contains("This collection’s author set the title of document 2"), "\(text)")
            #expect(text.contains("Document 3 is listed by its citation alone."), "\(text)")
            #expect(text.contains("The passage quoted in this collection"), "\(text)")
            #expect(!text.contains(CollectionGeneratedBlocks.emptyRowText))
            if case .generated(let last)? = items.last {
                #expect(last.type == .noteOnTheText, "the Note prints where its row is, last")
            } else {
                Issue.record("the last item is not the Note: \(String(describing: items.last))")
            }

            // A capped preview passes a prefix of the entries; the Note is read over all of them.
            let capped = try await assembly.resolve(entries: Array(Fixtures.entries(of: collection).prefix(2)),
                                                    introduction: nil, purpose: .preview)
            #expect(capped.isEmpty || note(capped) == nil, "the capped prefix holds no Note row")
            let item = await assembly.resolveItem(CollectionContentAssembly.Entry(
                collection.entries.last!, proseParagraphs: nil))
            if case .generated(let single)? = item {
                #expect(single.rows.map(\.text) == block.rows.map(\.text), "the row's own resolve reads the whole collection")
            } else {
                Issue.record("the Note's row resolved to \(String(describing: item))")
            }

            // Nothing to say: the row prints nothing, not a title over Nothing to list.
            let plain = CollectionExport(id: UUID(), name: "Plain", projectIds: [], entries: [
                Fixtures.entry(0, kind: .document, document: "d7"),
                Fixtures.entry(1, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.noteOnTheText.rawValue },
            ], defaultBodyDepth: "full", footnoteStyle: "all")
            let plainItems = try await CollectionContentAssembly(collection: plain, notes: [], source: store)
                .resolve(entries: Fixtures.entries(of: plain), introduction: nil, purpose: .export)
            #expect(note(plainItems) == nil)
            #expect(plainItems.count == 1, "the document alone: \(plainItems.count) items")
        }
    }

    /// Decision 194: a headnote's caption names its writer, in the collection's word for a headnote, and the Note counts
    /// it the same way. A person's headnote never stamped is named by the collection's author line.
    @Test("A headnote's caption names its writer, by the name it carries, else the author line")
    func headnoteCaption() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let volume = Fixtures.volume
            let stamped = GeneratedSummaryExport(id: UUID(), documentId: "d7", volumeId: volume,
                                                 promptId: GeneratedSummaryExport.headnoteDraftPromptId,
                                                 responseText: "Jane's headnote.", responseFormat: .general,
                                                 wasChunked: false, authorship: .userWritten, isHeadnoteDraft: true,
                                                 writerName: "Jane Doe")
            let unstamped = GeneratedSummaryExport(id: UUID(), documentId: "d8", volumeId: volume,
                                                   promptId: GeneratedSummaryExport.headnoteDraftPromptId,
                                                   responseText: "An edited draft.", responseFormat: .general,
                                                   wasChunked: false, authorship: .aiEdited, isHeadnoteDraft: true)
            store.summaries += [stamped, unstamped]
            let collection = CollectionExport(id: UUID(), name: "Captions", projectIds: [], entries: [
                Fixtures.entry(0, kind: .document, document: "d7") { $0.includeHeadnote = true; $0.headnoteSummaryId = stamped.id },
                Fixtures.entry(1, kind: .document, document: "d8") { $0.includeHeadnote = true; $0.headnoteSummaryId = unstamped.id },
            ], authorLine: "The Compiler", labelsJSON: #"{"headnote":"Editor’s Note"}"#)
            let docs = try await CollectionContentAssembly(collection: collection, notes: [], source: store)
                .resolveDocuments(entries: Fixtures.entries(of: collection), purpose: .preview)
            #expect(docs.map(\.headnoteWriter) == [.person(name: "Jane Doe"), .personFromDraft(name: "The Compiler")])
            let options = CollectionExportOptions(composing: collection)
            let captions = docs.map { doc in
                CollectionDocumentPlan(document: doc, options: options).lines.first { $0.role == .headnote }?.attribution
            }
            #expect(captions == ["Editor’s Note by Jane Doe",
                                 "Editor’s Note by The Compiler, from a draft by Apple Intelligence"], "\(captions)")
            #expect(CollectionAIAttribution.headnoteLabel(writer: .appleIntelligence, label: "Headnote")
                    == "Headnote by Apple Intelligence (on-device)")
            #expect(CollectionAIAttribution.headnoteLabel(writer: .person(name: nil), label: "Headnote") == nil)
            // The stored name of nobody takes no author line after it (an import's mark).
            #expect(CollectionHeadnoteWriter(authorship: .userWritten, storedName: CollectionHeadnoteWriter.unnamed,
                                             authorLine: "The Recipient") == .person(name: nil))
        }
    }
}

// MARK: - L58: the collection file's new keys

/// The collection file's new keys (L58; the Collections design's §7.4; decisions 166, 193 and 194): each written only
/// where it is set, read back by the importer, and none a key 1.0 reads with a new type. The file run of 2026-11-27
/// opened a hand-made file with these keys in 1.0 (1861) by all four ways in: 1.0 dropped every new key and kept
/// `includeHeadnote: false` and an unknown block type (`L43-prep-file-run.md`).
@Suite("L58: the collection file's new keys")
struct CollectionFileKeysTests {

    /// A collection with every new fact set: Chicago, the volume's heading leading, two words and a later build's name,
    /// See also; a heading with its headnote default Off; d475 titled with a date line and its headnote On; d473 Off
    /// with a draft of its own; d470 at Default.
    private func collection() -> CollectionExport {
        func entry(_ order: Int, _ kind: CollectionEntryKind, _ document: String = "",
                   configure: (inout CollectionEntryExport) -> Void = { _ in }) -> CollectionEntryExport {
            var entry = CollectionEntryExport(id: UUID(), documentId: document,
                                              volumeId: document.isEmpty ? "" : "frus1946v06", sortOrder: order,
                                              selectedNoteIds: [], kind: kind.rawValue, level: 1,
                                              text: kind == .heading ? "Moscow, February 1946" : nil)
            configure(&entry)
            return entry
        }
        return CollectionExport(
            id: UUID(), name: "The new keys", projectIds: [], entries: [
                entry(0, .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.noteOnTheText.rawValue },
                entry(1, .heading) { $0.headnoteDefault = false },
                entry(2, .document, "d475") {
                    $0.titleOverride = "The Long Telegram"
                    $0.dateLine = "Moscow, 22 February 1946"
                    $0.includeHeadnote = true
                    $0.headnoteSummaryId = UUID()
                },
                entry(3, .document, "d473") { $0.includeHeadnote = false; $0.headnoteSummaryId = UUID() },
                entry(4, .document, "d470"),
            ],
            authorLine: "Jane Doe", defaultIncludeHeadnote: true,
            citationStyle: "chicago", opening: "volumeHeading",
            labelsJSON: #"{"bibliography":"Works Cited","later":"A later build's word"}"#,
            defaultIncludeRelatedDocuments: true)
    }

    /// The headnote d475 prints, Jane Doe's, as the app's store answers it.
    private let jane = FRUSCollectionFile.Headnote(text: "Kennan's answer to telegram 284.", format: "general",
                                                   authorship: "userWritten", writerName: "Jane Doe")

    @Test("Each new key is written where it is set, and a headnote travels as its text where it prints")
    func writtenWhereSet() throws {
        var asked: [String] = []
        let file = NativeCollectionSerializer.makeFile(from: collection(), includeNotes: false,
                                                       resolveNoteTexts: { _ in [] }) { entry, _ in
            asked.append(entry.documentId)
            return jane
        }
        #expect(file.formatVersion == 2 && file.minimumReaderVersion == 1, "no change of version or floor")
        #expect(file.citationStyle == "chicago" && file.opening == "volumeHeading")
        #expect(file.labels == ["bibliography": "Works Cited", "later": "A later build's word"])
        #expect(file.includeRelatedDocuments == true)
        #expect(file.authorLine == "Jane Doe", "the author line serves as the compiler's name (decision 234)")
        let entries = file.entries
        #expect(entries.map(\.generatedBlockType) == ["noteOnTheText", nil, nil, nil, nil])
        #expect(entries[1].headnoteDefault == false && entries[1].includeHeadnote == nil, "J24: a heading's own field")
        #expect(entries[2].dateLine == "Moscow, 22 February 1946" && entries[2].includeHeadnote == true)
        #expect(entries[2].headnote == jane)
        #expect(entries[3].includeHeadnote == false && entries[3].headnote == nil, "Off travels as Off, and no draft (193)")
        #expect(entries[4].includeHeadnote == nil && entries[4].headnote == nil,
                "d470 is Default in a section whose default is Off: no headnote prints, so none travels")
        #expect(entries.allSatisfy { $0.headnoteSummaryId == nil }, "no id of the sender's library (166)")
        #expect(asked == ["d475"], "only a headnote that prints is asked for")

        // 1.0 keeps reading what it read: no key it knows has a new type (the file run's finding 4).
        let json = String(decoding: try NativeCollectionSerializer.encode(file), as: UTF8.self)
        #expect(json.contains("\"includeHeadnote\" : false"))
        #expect(!json.contains("headnoteSummaryId"))
    }

    @Test("A collection that sets nothing new and has no headnote writes the bytes it wrote before L58")
    func writeMinimumStays() throws {
        let plain = CollectionExport(id: UUID(), name: "Plain", projectIds: [], entries: [
            CollectionEntryExport(id: UUID(), documentId: "d1", volumeId: "frus1961-63v11", sortOrder: 0,
                                  selectedNoteIds: [], kind: "document")])
        let file = NativeCollectionSerializer.makeFile(from: plain, includeNotes: false, resolveNoteTexts: { _ in [] })
        #expect(file.formatVersion == 1)
        // The keys 1.0's writer wrote, and no other (read as keys, so the check holds wherever the kit runs).
        let data = try NativeCollectionSerializer.encode(file)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["composition", "entries", "format", "formatVersion", "name"])
        let composition = try #require(object["composition"] as? [String: Any])
        #expect(Set(composition.keys) == ["applyHighlights", "defaultBodyDepth", "footnoteStyle", "includeNotes",
                                          "includeWordCloud", "tocStyle"])
        let entry = try #require((object["entries"] as? [[String: Any]])?.first)
        #expect(Set(entry.keys) == ["documentId", "kind", "volumeId"])
    }

    @Test("An import reads every new key back, and makes a headnote draft of its own")
    func importReadsThemBack() throws {
        var ids = (1...40).map { UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", $0))! }.makeIterator()
        let file = NativeCollectionSerializer.makeFile(from: collection(), includeNotes: false,
                                                       resolveNoteTexts: { _ in [] }) { _, _ in jane }
        let data = try NativeCollectionSerializer.encode(file)
        let imported = NativeCollectionSerializer.importedValues(from: try NativeCollectionSerializer.decode(data),
                                                                 makeId: { ids.next()! })
        let values = imported.collection
        #expect(values.citationStyle == "chicago" && values.opening == "volumeHeading")
        #expect(CollectionWording(json: values.labelsJSON).storedWords
                == ["bibliography": "Works Cited", "later": "A later build's word"], "a later build's word survives")
        #expect(values.defaultIncludeRelatedDocuments == true && values.defaultIncludeHeadnote == true)
        let entries = values.entries
        #expect(entries[1].headnoteDefault == false)
        #expect(entries[2].dateLine == "Moscow, 22 February 1946")
        #expect(entries[3].includeHeadnote == false, "Off arrives Off (J6)")
        let draft = try #require(imported.headnoteDrafts.first)
        #expect(imported.headnoteDrafts.count == 1)
        #expect(entries[2].headnoteSummaryId == draft.id, "the entry names the import's own draft")
        #expect(draft.responseText == jane.text && draft.authorship == .userWritten && draft.writerName == "Jane Doe")
        #expect(draft.isHeadnoteDraft == true && draft.promptId == GeneratedSummaryExport.headnoteDraftPromptId)
        #expect(draft.documentId == "d475" && draft.volumeId == "frus1946v06")
        // Ids in file order: the collection's, then each entry's own and its draft's.
        #expect(values.id.uuidString.hasSuffix("000000000001") && entries[2].id.uuidString.hasSuffix("000000000004"))
        #expect(draft.id.uuidString.hasSuffix("000000000005"))
    }

    @Test("A person's headnote with no writer's name takes the file's author line, else nobody's; a guess is never made")
    func writerNames() throws {
        func importing(_ headnote: FRUSCollectionFile.Headnote, authorLine: String?) throws -> GeneratedSummaryExport? {
            let file = FRUSCollectionFile(
                format: "fruscollection", formatVersion: 2, minimumReaderVersion: 1, name: "Names",
                authorLine: authorLine,
                composition: .init(defaultBodyDepth: "full", footnoteStyle: "all", tocStyle: "citation",
                                   applyHighlights: false, includeNotes: true, includeWordCloud: false),
                entries: [.init(kind: "document", documentId: "d1", volumeId: "v1", includeHeadnote: true,
                                headnote: headnote)])
            return NativeCollectionSerializer.importedValues(from: file).headnoteDrafts.first
        }
        let person = FRUSCollectionFile.Headnote(text: "Mine.", authorship: "userWritten")
        #expect(try importing(person, authorLine: "The Sender")?.writerName == "The Sender", "decision 234")
        #expect(try importing(person, authorLine: nil)?.writerName == CollectionHeadnoteWriter.unnamed,
                "named by nobody, so the recipient's author line never claims it")
        let ai = FRUSCollectionFile.Headnote(text: "The model's.", authorship: "aiGenerated", writerName: "Ignored")
        #expect(try importing(ai, authorLine: "The Sender")?.writerName == nil, "Apple Intelligence's has no person")
        #expect(try importing(FRUSCollectionFile.Headnote(text: "Whose?"), authorLine: nil) == nil,
                "no authorship: the import leaves it out rather than guess")
        #expect(try importing(FRUSCollectionFile.Headnote(text: "  ", authorship: "userWritten"), authorLine: nil) == nil)
        #expect(try importing(FRUSCollectionFile.Headnote(text: "x", authorship: "agentWritten"), authorLine: nil) == nil)
    }

    @Test("A structured headnote travels with its fields' names and imports as structured")
    func structuredHeadnote() throws {
        let schema = StructuredSummarySchema(fields: [.init(name: "KeyParticipants", description: "Who"),
                                                      .init(name: "Background", description: "Why")])
        let summary = GeneratedSummaryExport(id: UUID(), documentId: "d1", volumeId: "v1", promptId: UUID(),
                                             responseText: #"{"Background":"b","KeyParticipants":"k"}"#,
                                             responseFormat: .structured(schema: schema), wasChunked: false,
                                             authorship: .aiGenerated)
        let headnote = try #require(FRUSCollectionFile.Headnote(summary: summary, authorLine: "Jane Doe"))
        #expect(headnote.format == "structured" && headnote.fields == ["KeyParticipants", "Background"])
        #expect(headnote.writerName == nil, "Apple Intelligence's")
        guard case .structured(let back) = headnote.responseFormat else {
            Issue.record("a structured headnote read back as \(headnote.responseFormat)")
            return
        }
        #expect(back.fields.map(\.name) == ["KeyParticipants", "Background"])
        // A person's headnote never stamped carries the author line, the name its export prints.
        let edited = GeneratedSummaryExport(id: UUID(), documentId: "d1", volumeId: "v1", promptId: UUID(),
                                            responseText: "Edited.", responseFormat: .general, wasChunked: false,
                                            authorship: .aiEdited)
        #expect(FRUSCollectionFile.Headnote(summary: edited, authorLine: " Jane Doe ")?.writerName == "Jane Doe")
    }
}

// MARK: - L50: the line of coverage, shown first

/// The gap L50 fills (the Collections design's §8.2, A1), written against what the blocks had before L50, so that the
/// same suite fails on L44's tip and passes on L50's (decision 183: a row shows its defect first). Run 1 of Wave 6 prep
/// read it in 1.0 (1861): a collection of the eight telegrams of `frus1946v06` with a Persons Index printed the one row
/// *Nothing to list — this collection’s documents provided no entries for this block.*, and nothing on the page said
/// that the volume's editors tagged no one, which the bundled `volume-annotations-index.json` records.
///
/// Each case reads the page as an export prints it (`CollectionItemHTMLRenderer.pageHTML`), over the shipped file and a
/// data source that lists nothing, so the line is all that can say why a block is empty or short. The sentences are the
/// owner's (Wave 6 prep, decision 6: "The browser's line, adapted"), and the one-volume form the row's.
@Suite("L50: the line of coverage, shown first")
@MainActor
struct CollectionCoverageGapTests {

    /// The eight telegrams of Run 1: documents 470, 473 to 477, 480 and 486 of `frus1946v06`.
    static let telegrams: [(volumeId: String, documentId: String)] =
        ["d470", "d473", "d474", "d475", "d476", "d477", "d480", "d486"].map { (volumeId: "frus1946v06", documentId: $0) }

    /// The page an export prints for `block` alone.
    private func page(_ block: CollectionGeneratedBlock) -> String {
        CollectionItemHTMLRenderer(options: CollectionExportOptions())
            .pageHTML(metadata: CollectionExportMetadata(name: "Coverage", note: nil), items: [.generated(block)])
    }

    /// `type` resolved over `documents` from a source that lists nothing and carries the shipped file.
    private func resolved(_ type: CollectionGeneratedBlockType,
                          _ documents: [(volumeId: String, documentId: String)]) async throws -> CollectionGeneratedBlock {
        let source = CoverageBlockSource(volumeAnnotations: try CoverageFixtures.shippedAnnotations())
        return await CollectionGeneratedBlocks.resolve(type: type, documents: documents, dataSource: source)
    }

    @Test("The file says what the lines say: frus1946v06 and frus1952-54v01p1 tag no person, frus1961-63v11 does")
    func theFilesFacts() throws {
        let index = try CoverageFixtures.shippedAnnotations()
        #expect(try #require(index["frus1946v06"]).count(.people) == 0)
        #expect(try #require(index["frus1952-54v01p1"]).count(.people) == 0)
        #expect(try #require(index["frus1961-63v11"]).count(.people) > 0)
        #expect(try #require(index["frus1898"]).sourceNotes == 0)
    }

    @Test("Run 1's Persons Index says that its one volume's editors tagged no one")
    func runOne() async throws {
        let html = page(try await resolved(.personsIndex, Self.telegrams))
        #expect(html.contains("The editors did not tag people in this collection’s one volume, so no one is listed."),
                "\(html)")
    }

    @Test("Over two volumes that tag no one, the owner's sentence")
    func noneOfTwo() async throws {
        let html = page(try await resolved(.personsIndex, Self.telegrams + [("frus1952-54v01p1", "d1")]))
        #expect(html.contains("The editors tagged people in none of this collection’s volumes, so no one is listed."),
                "\(html)")
    }

    @Test("Over a volume that tags people and one that does not, the line says which part is listed")
    func oneOfTwo() async throws {
        let html = page(try await resolved(.personsIndex, Self.telegrams + [("frus1961-63v11", "d1")]))
        #expect(html.contains("The editors tagged people in 1 of this collection’s 2 volumes, and only that volume’s people are listed."),
                "\(html)")
    }

    @Test("Sources & Archives over a volume with no source note says so")
    func noSourceNotes() async throws {
        let html = page(try await resolved(.archivalSources, [("frus1898", "d1"), ("frus1898", "d2")]))
        #expect(html.contains("The editors did not write source notes in this collection’s one volume, so no source is listed."),
                "\(html)")
    }
}

/// The shipped `volume-annotations-index.json` for L50's suites: from the repository in the package, from the app's
/// bundle in Xcode (`VolumeAnnotationsTests.shippedIndex()`'s way).
enum CoverageFixtures {
    static func shippedAnnotations() throws -> VolumeAnnotationsIndex {
        #if SWIFT_PACKAGE
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/volume-annotations-index.json")
        return try JSONDecoder().decode(VolumeAnnotationsIndex.self, from: Data(contentsOf: url))
        #else
        return try #require(VolumeAnnotationsStore.shared, "volume-annotations-index.json must decode from the app bundle")
        #endif
    }
}

/// A blocks' data source that lists nothing (no dates, sources, people or tags) and carries an annotations file: what a
/// block can say when its documents give it nothing.
@MainActor
struct CoverageBlockSource: CollectionGeneratedBlockDataSource {
    /// The bundled file the line reads (L50).
    var volumeAnnotations: VolumeAnnotationsIndex?
    /// Person mentions to list, filtered to the documents asked for.
    var mentions: [CollectionGeneratedBlocks.PersonMention] = []
    /// Source records to list, filtered to the documents asked for.
    var sources: [CollectionGeneratedBlocks.SourceRecord] = []

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId)/\(documentId)"
    }

    func documentNumbers(for documents: [(volumeId: String, documentId: String)]) async -> [String: String] { [:] }

    func dateMetadata(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: DocumentDateMetadata] { [:] }

    func documentSources(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.SourceRecord] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return sources.filter { keys.contains("\($0.volumeId)/\($0.documentId)") }
    }

    func archivalResolution(recordGroup: String?, lotFile: String?) -> CollectionGeneratedBlocks.ArchivalLink? { nil }

    func personMentions(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.PersonMention] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return mentions.filter { keys.contains("\($0.volumeId)/\($0.documentId)") }
    }

    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

// MARK: - L50: the line of coverage

/// The line of coverage (L50; the Collections design's §8.2, A1): the rule over the annotations file
/// (`CollectionBlockCoverage`), each block's line as the seam resolves it, the line through the assembly's two paths,
/// and the line on the web page and in Word. The PDF's, which only the app draws, and the tick's and the outline row's,
/// which read the app's model, are `CollectionTests`'.
@Suite("L50: the line of coverage")
@MainActor
struct CollectionCoverageTests {

    typealias Fixtures = CollectionResolutionFixtures

    /// A volume of `documents` documents carrying `counts`.
    private static func volume(_ counts: [AnnotationCategory: Int], documents: Int = 10) -> VolumeAnnotations {
        VolumeAnnotations(documents: documents, historicalDocuments: documents, personsListed: 0, termsListed: 0,
                          era: .from1955, counts: counts, sections: [])
    }

    /// An annotations file of `volumes`.
    private static func index(_ volumes: [String: VolumeAnnotations]) -> VolumeAnnotationsIndex {
        VolumeAnnotationsIndex(generated: "2026-11-28", corpusCommit: "fixture",
                               indexVersion: IndexingPipeline.currentDateIndexVersion, volumes: volumes)
    }

    /// Five volumes: two tag people and three do not; one writes no source note.
    private static let five = index([
        "v1": volume([.people: 4, .sourceCitation: 10]), "v2": volume([.people: 1, .sourceFileNumber: 9]),
        "v3": volume([.sourceCitation: 10]), "v4": volume([.sourceCitation: 3]), "v5": volume([:]),
    ])

    private static let enUS = Locale(identifier: "en_US")

    // MARK: The rule

    @Test("A volume gives a layer where one of its documents carries it, whatever share")
    func eachLayersCount() {
        typealias Layer = CollectionBlockCoverage.Layer
        let one = Self.volume([.people: 1, .sourceFileNumber: 1, .xrefPages: 1, .abbreviations: 1], documents: 900)
        #expect(Layer.allCases.allSatisfy { $0.isGiven(by: one) }, "one document in 900 gives each layer")
        let none = Self.volume([.correspondents: 900, .footnotes: 900, .xrefFootnotes: 900], documents: 900)
        #expect(!Layer.allCases.contains { $0.isGiven(by: none) }, "no layer is read from another category")
        // References to documents are the three kinds the index resolves to a document (J40).
        for category in [AnnotationCategory.xrefDocuments, .xrefPages, .xrefVolumes] {
            #expect(Layer.documentReferences.isGiven(by: Self.volume([category: 1])), "\(category)")
        }
        #expect(Layer.sourceNotes.isGiven(by: Self.volume([.sourceCitation: 1])))
    }

    @Test("The owner's two sentences, and the one-volume form", arguments: [
        (["v1", "v2", "v3", "v4", "v5"], "The editors tagged people in 2 of this collection’s 5 volumes, and only those volumes’ people are listed."),
        (["v1", "v3"], "The editors tagged people in 1 of this collection’s 2 volumes, and only that volume’s people are listed."),
        (["v3", "v4", "v5"], "The editors tagged people in none of this collection’s volumes, so no one is listed."),
        (["v5", "v5"], "The editors did not tag people in this collection’s one volume, so no one is listed."),
    ])
    func peopleSentences(volumes: [String], line: String) throws {
        let coverage = try #require(CollectionBlockCoverage(layer: .people, volumeIds: volumes, index: Self.five))
        #expect(coverage.line(locale: Self.enUS) == line)
    }

    @Test("Every layer has its four sentences, each naming its own list")
    func everyLayersSentences() throws {
        let words: [(CollectionBlockCoverage.Layer, String, String)] = [
            (.people, "tagged people", "no one is listed"), (.sourceNotes, "wrote source notes", "no source is listed"),
            (.documentReferences, "referred to other documents", "no document is listed"),
            (.abbreviations, "linked abbreviations", "no term is listed"),
        ]
        let none = Self.index(["n1": Self.volume([:]), "n2": Self.volume([:])])
        let all: [AnnotationCategory: Int] = [.people: 1, .sourceCitation: 1, .xrefDocuments: 1, .abbreviations: 1]
        let some = Self.index(["n1": Self.volume([:]), "n2": Self.volume(all), "n3": Self.volume(all)])
        for (layer, verb, nothing) in words {
            let ofTwo = try #require(CollectionBlockCoverage(layer: layer, volumeIds: ["n1", "n2"], index: none))
            #expect(ofTwo.line(locale: Self.enUS) == "The editors \(verb) in none of this collection’s volumes, so \(nothing).")
            let ofOne = try #require(CollectionBlockCoverage(layer: layer, volumeIds: ["n1"], index: none))
            #expect(ofOne.line(locale: Self.enUS)?.hasPrefix("The editors did not ") == true)
            #expect(ofOne.line(locale: Self.enUS)?.hasSuffix(" in this collection’s one volume, so \(nothing).") == true)
            let part = try #require(CollectionBlockCoverage(layer: layer, volumeIds: ["n1", "n2", "n3"], index: some))
            #expect(part.line(locale: Self.enUS)?.hasPrefix("The editors \(verb) in 2 of this collection’s 3 volumes, and only those volumes’ ") == true,
                    "\(part.line(locale: Self.enUS) ?? "nil")")
            let full = try #require(CollectionBlockCoverage(layer: layer, volumeIds: ["n2", "n3"], index: some))
            #expect(full.isComplete && full.line(locale: Self.enUS) == nil, "every volume gives it: nothing to say")
        }
    }

    @Test("Both counts are grouped for the locale")
    func countsAreGrouped() throws {
        var volumes: [String: VolumeAnnotations] = [:]
        for n in 0..<1_200 { volumes["v\(n)"] = Self.volume(n < 1_001 ? [.people: 1] : [:]) }
        let coverage = try #require(CollectionBlockCoverage(layer: .people, volumeIds: Array(volumes.keys),
                                                            index: Self.index(volumes)))
        #expect(coverage.line(locale: Self.enUS)
                == "The editors tagged people in 1,001 of this collection’s 1,200 volumes, and only those volumes’ people are listed.")
    }

    @Test("Nothing is said with no file, no document, or a volume the file does not hold")
    func whatItCannotSay() {
        #expect(CollectionBlockCoverage(layer: .people, volumeIds: ["v5"], index: nil) == nil)
        #expect(CollectionBlockCoverage(layer: .people, volumeIds: [], index: Self.five) == nil)
        #expect(CollectionBlockCoverage(layer: .people, volumeIds: [""], index: Self.five) == nil)
        #expect(CollectionBlockCoverage(layer: .people, volumeIds: ["v5", "sideloaded"], index: Self.five) == nil,
                "nothing says what a volume the file does not hold gives")
    }

    @Test("A volume the block lists something of gives it, whatever the file says")
    func listedVolumesGive() throws {
        // A volume corrected since the file was counted: the file says it tags no one, and the block lists its people.
        let corrected = try #require(CollectionBlockCoverage(layer: .people, volumeIds: ["v5", "v3"], index: Self.five,
                                                             listedFrom: ["v5"]))
        #expect(corrected.giving == 1 && corrected.volumes == 2)
        #expect(corrected.line(locale: Self.enUS)
                == "The editors tagged people in 1 of this collection’s 2 volumes, and only that volume’s people are listed.")
        // A volume the file does not hold, which the block lists something of.
        let sideloaded = try #require(CollectionBlockCoverage(layer: .people, volumeIds: ["sideloaded", "v1"],
                                                              index: Self.five, listedFrom: ["sideloaded"]))
        #expect(sideloaded.isComplete && sideloaded.line() == nil)
    }

    /// 53 wrote no source note until index version 81. 22 volumes of 1906 and earlier had marks counted as notes (row L171,
    /// the owner's answer 795).
    @Test("The shipped file's figures, which the rule's note gives: 265 volumes tag no one, 75 write no source note")
    func theShippedFiguresHold() throws {
        let index = try CoverageFixtures.shippedAnnotations()
        let tagNoOne = index.volumeIds { !CollectionBlockCoverage.Layer.people.isGiven(by: $0) }
        let noSourceNote = index.volumeIds { !CollectionBlockCoverage.Layer.sourceNotes.isGiven(by: $0) }
        #expect(tagNoOne.count == 265 && noSourceNote.count == 75, "\(tagNoOne.count), \(noSourceNote.count)")
        // All but one of the 75 are from 1861 to 1906; the other is a Paris Peace Conference volume of two documents.
        #expect(noSourceNote.filter { !$0.hasPrefix("frus18") && !$0.hasPrefix("frus190") } == ["frus1919Parisv13"])
    }

    // MARK: The blocks

    @Test("A block that no volume gives anything prints its line in the place of Nothing to list")
    func theLineStandsForTheEmptyRow() async throws {
        let source = CoverageBlockSource(volumeAnnotations: Self.five)
        let block = await CollectionGeneratedBlocks.resolve(type: .personsIndex, documents: [("v5", "d1"), ("v3", "d2")],
                                                            dataSource: source, locale: Self.enUS)
        #expect(block.rows.isEmpty, "\(block.rows.map(\.text))")
        #expect(block.coverageLine == "The editors tagged people in none of this collection’s volumes, so no one is listed.")
    }

    @Test("A block some volumes give prints its rows under its line; one they give nothing found keeps Nothing to list")
    func partlyFilled() async throws {
        let mention = CollectionGeneratedBlocks.PersonMention(identityKey: "r1", name: "Kennan, George F.",
                                                              description: nil, role: nil, volumeId: "v1", documentId: "d1")
        var source = CoverageBlockSource(volumeAnnotations: Self.five, mentions: [mention])
        let documents: [(volumeId: String, documentId: String)] = [("v1", "d1"), ("v5", "d1")]
        let block = await CollectionGeneratedBlocks.resolve(type: .personsIndex, documents: documents,
                                                            dataSource: source, locale: Self.enUS)
        #expect(block.rows.map(\.text) == ["Kennan, George F."])
        #expect(block.coverageLine
                == "The editors tagged people in 1 of this collection’s 2 volumes, and only that volume’s people are listed.")
        source.mentions = []
        let found = await CollectionGeneratedBlocks.resolve(type: .personsIndex, documents: documents,
                                                            dataSource: source, locale: Self.enUS)
        // The volume tags people, so the line cannot say why none is listed: Nothing to list says that none was found.
        #expect(found.rows.map(\.text) == [CollectionGeneratedBlocks.emptyRowText])
        #expect(found.coverageLine == block.coverageLine)
    }

    @Test("The line never contradicts the rows: a volume the file says gives nothing, listed from, gives")
    func neverContradictsTheRows() async throws {
        // The file says v5 writes no source note; the index (a corrected volume) holds one.
        let record = CollectionGeneratedBlocks.SourceRecord(volumeId: "v5", documentId: "d1", repository: "National Archives",
                                                            recordGroup: "59", lotFile: nil, seriesName: nil,
                                                            rawText: "Source: …")
        let source = CoverageBlockSource(volumeAnnotations: Self.five, sources: [record])
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalSources, documents: [("v5", "d1")],
                                                            dataSource: source, locale: Self.enUS)
        #expect(block.coverageLine == nil, "\(block.coverageLine ?? "")")
        #expect(!block.rows.isEmpty)
    }

    /// L51 added *Documents Cited, Not Included*, the third block with a layer: the references to documents L50 worded.
    /// L52 added *Abbreviations & Terms*, the fourth: the linked abbreviations L50 worded. L53's *Archival Files Cited* reads
    /// none: the file counts no layer of the footnotes' pointers, and the block prints its own line.
    @Test("The Persons Index, Sources & Archives, Documents Cited and Abbreviations & Terms read a layer; no file, no line")
    func whichBlocks() async throws {
        #expect(CollectionGeneratedBlockType.allCases.filter { $0.coverageLayer != nil }
                == [.archivalSources, .personsIndex, .documentsCited, .abbreviations])
        #expect(CollectionGeneratedBlockType.documentsCited.coverageLayer == .documentReferences)
        #expect(CollectionGeneratedBlockType.abbreviations.coverageLayer == .abbreviations)
        let source = CoverageBlockSource(volumeAnnotations: Self.five)
        // L53's block has no layer, and its line says what it lists on every page that prints it (`ArchivalFilesCitedTests`).
        for type in CollectionGeneratedBlockType.allCases where type.coverageLayer == nil && type != .archivalFilesCited {
            let block = await CollectionGeneratedBlocks.resolve(type: type, documents: [("v5", "d1")], dataSource: source)
            #expect(block.coverageLine == nil, "\(type)")
        }
        let blind = await CollectionGeneratedBlocks.resolve(type: .personsIndex, documents: [("v5", "d1")],
                                                            dataSource: CoverageBlockSource(volumeAnnotations: nil))
        #expect(blind.coverageLine == nil && blind.rows.map(\.text) == [CollectionGeneratedBlocks.emptyRowText],
                "a host with no file prints what it printed before L50")
    }

    // MARK: Through the assembly

    /// The fixture collection's documents with a Persons Index and Sources & Archives, the first in the collection's
    /// own word.
    private static func withTheTwoBlocks() -> CollectionExport {
        var collection = Fixtures.staticCollection()
        collection.entries = collection.entries.filter { $0.entryKind == .document && !$0.documentId.isEmpty } + [
            Fixtures.entry(20, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.personsIndex.rawValue },
            Fixtures.entry(21, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.archivalSources.rawValue },
        ]
        collection.labelsJSON = CollectionWording.updating(nil, label: .personsIndex, with: "People")
        return collection
    }

    @Test("A static collection's Persons Index says its one volume tags no one, under the collection's own title")
    func staticPath() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = Self.withTheTwoBlocks()
            let items = try await CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store)
                .resolve(entries: Fixtures.entries(of: collection), introduction: nil, purpose: .preview)
            let blocks = items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item { return b } else { return nil }
            }
            let persons = try #require(blocks.first { $0.type == .personsIndex })
            #expect(persons.title == "People", "the collection's own word")
            #expect(persons.rows.isEmpty)
            #expect(persons.coverageLine == "The editors did not tag people in this collection’s one volume, so no one is listed.")
            let sources = try #require(blocks.first { $0.type == .archivalSources })
            #expect(sources.coverageLine == nil, "the volume writes source notes, and the block lists them")
            #expect(!sources.rows.isEmpty)
        }
    }

    @Test("A smart collection's Persons Index says it over its saved search's documents")
    func smartPath() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            var collection = Self.withTheTwoBlocks()
            collection.savedSearchId = UUID()
            let refs = ["d7", "d8", "d9"].enumerated().map {
                SmartCollectionDocumentRef(documentId: $1, volumeId: Fixtures.volume, sortOrder: $0)
            }
            let items = try await CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store)
                .resolve(smartRefs: refs, introduction: nil, purpose: .preview)
            let persons = items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item, b.type == .personsIndex { return b } else { return nil }
            }.first
            #expect(persons?.coverageLine
                    == "The editors did not tag people in this collection’s one volume, so no one is listed.")
        }
    }

    // MARK: On the page

    /// A Persons Index with its line and no rows, and a Sources & Archives block with its line and a row.
    private static let printed: [CollectionExportItem] = [
        .generated(CollectionGeneratedBlock(type: .personsIndex, title: "Persons Index", rows: [],
                                            coverageLine: "The editors tagged people in none of this collection’s volumes, so no one is listed.")),
        .generated(CollectionGeneratedBlock(type: .archivalSources, title: "Sources & Archives",
                                            rows: [CollectionGeneratedRow(text: "Lot 72 D 316, RG 59")],
                                            coverageLine: "The editors wrote source notes in 1 of this collection’s 2 volumes, and only that volume’s sources are listed.")),
    ]

    @Test("The web page prints the line under the block's title, in the rows' secondary style, and no list beside it alone")
    func onTheWebPage() {
        let html = CollectionItemHTMLRenderer(options: CollectionExportOptions())
            .pageHTML(metadata: CollectionExportMetadata(name: "Coverage", note: nil), items: Self.printed)
        // Each title carries its contents row's anchor since L112 (#2109).
        #expect(html.contains("""
              <h2 class="generated-title" id="block-1">Persons Index</h2>
              <p class="generated-coverage generated-secondary">The editors tagged people in none of this collection’s volumes, so no one is listed.</p>
            </section>
            """), "\(html)")
        #expect(html.contains("""
              <h2 class="generated-title" id="block-2">Sources &amp; Archives</h2>
              <p class="generated-coverage generated-secondary">The editors wrote source notes in 1 of this collection’s 2 volumes, and only that volume’s sources are listed.</p>
              <ul class="generated-rows">
            """), "\(html)")
        #expect(!html.contains("Nothing to list"))
    }

    @Test("Word prints the line under the block's title, in the secondary text's run")
    func inWord() throws {
        let data = DocxCollectionExporter().documentData(metadata: CollectionExportMetadata(name: "Coverage", note: nil),
                                                         items: Self.printed, options: CollectionExportOptions())
        let package = String(decoding: data, as: UTF8.self)
        let title = try #require(package.range(of: ">Persons Index</w:t>"))
        let line = try #require(package.range(of: "The editors tagged people in none of this collection’s volumes, so no one is listed."))
        #expect(title.upperBound < line.lowerBound, "the line follows the title")
        #expect(package.contains("<w:pStyle w:val=\"GeneratedRow\"/></w:pPr>\n      <w:r><w:rPr><w:color w:val=\"555555\"/>"),
                "the line is a GeneratedRow paragraph in the secondary run")
    }
}

// MARK: - L51: Documents Cited, Not Included, and See also by page, shown first

/// L51's two defects, shown first (decision 183).
///
/// - **No export lists what the collection's documents cite and the collection does not hold** (the Collections design's
///   A4). The index holds each reference, and no block reads them. Run 1's eight telegrams (`frus1946v06` d470, d473 to
///   d477, d480 and d486) cite two documents of their own volume and four pages of another, and their export says
///   nothing of any.
/// - **The *See also* line names the document a page reference was stored as, never the page the editors cited**
///   (candidate 10). Where several documents begin on the page and the note names none of them, the index stores the
///   first (`page_resolution` `first`, decision 190), so the line names the index's pick as the editors' citation, and
///   misses the collection's document beside it on the page.
///
/// The references are the index's own rows, read from a full index at version 76 on 2026-11-28. d470's note cites d463,
/// the one document beginning on p. 676 (`one`). d486's cites "telegram 3306, August 25, 1946, from Moscow, p. 776",
/// d530 of the two documents beginning there, by its day (`day`). d475's note 45 cites *Foreign Relations*, 1943, vol.
/// III, pp. 531–532 and 542–543, two ranges across documents, which the index leaves on that volume as four pages. And
/// d669's note "Ante, p. 931." names neither of the two documents that begin on p. 931, d659 and d660: the index stores
/// d659, the first.
@Suite("L51: documents cited outside a collection, and See also by page, shown first")
@MainActor
struct DocumentsCitedGapTests {

    /// The block's stored raw value, which a build before L51 keeps as an inert block.
    static let blockType = "documentsCited"

    /// Each telegram's references, as the index's rows give their targets.
    static let telegramReferences: [String: [(volumeId: String, documentId: String)]] = [
        "frus1946v06/d470": [("frus1946v06", "d463")],
        "frus1946v06/d475": [("frus1943v03", "pg_531"), ("frus1943v03", "pg_532"),
                             ("frus1943v03", "pg_542"), ("frus1943v03", "pg_543")],
        "frus1946v06/d486": [("frus1946v06", "d530")],
    ]

    /// A static collection of `documents`, with a block of each raw type in `blocks` after them, and its *See also*
    /// line on where `seeAlso`.
    static func collection(_ documents: [(volumeId: String, documentId: String)], blocks: [String] = [],
                           seeAlso: Bool = false) -> CollectionExport {
        var entries = documents.enumerated().map { position, document in
            CollectionEntryExport(id: UUID(), documentId: document.documentId, volumeId: document.volumeId,
                                  sortOrder: position, selectedNoteIds: [], kind: CollectionEntryKind.document.rawValue,
                                  level: 1)
        }
        for (offset, raw) in blocks.enumerated() {
            entries.append(CollectionEntryExport(id: UUID(), documentId: "", volumeId: "",
                                                 sortOrder: documents.count + offset, selectedNoteIds: [],
                                                 kind: CollectionEntryKind.generated.rawValue, level: 1,
                                                 generatedBlockType: raw))
        }
        return CollectionExport(id: UUID(), name: "Eight telegrams", projectIds: [], entries: entries,
                                defaultBodyDepth: "full", footnoteStyle: "all", tocStyle: "citation",
                                applyHighlights: false, includeNotes: true, includeWordCloud: false,
                                defaultIncludeHeadnote: false, defaultIncludeRelatedDocuments: seeAlso)
    }

    /// `collection` resolved for the preview through `source`.
    static func items(_ collection: CollectionExport, source: any CollectionContentDataSource) async throws
        -> [CollectionExportItem] {
        try await CollectionContentAssembly(collection: collection, notes: [], source: source)
            .resolve(entries: collection.entries.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) },
                     introduction: nil, purpose: .preview)
    }

    /// The rows of the block of `type` on `html`, each as its indent and its text with its tags left out; `nil` where the
    /// page has no such block.
    static func rows(ofBlock type: String, in html: String) -> [(indent: Int, text: String)]? {
        guard let start = html.range(of: "<section class=\"generated-block generated-\(type)\">"),
              let end = html.range(of: "</section>", range: start.upperBound..<html.endIndex) else { return nil }
        let section = String(html[start.upperBound..<end.lowerBound])
        let row = /<li class="generated-row(?: indent-(\d))?">(.*?)<\/li>/
        return section.matches(of: row).map { match in
            let text = String(match.output.2).replacing(/<[^>]+>/, with: "")
                .replacingOccurrences(of: "&amp;", with: "&")
            return (Int(match.output.1.map(String.init) ?? "0") ?? 0, text)
        }
    }

    @Test("An export of the eight telegrams lists the documents and pages they cite, each with the telegram citing it")
    func theEightTelegrams() async throws {
        let telegrams = CollectionCoverageGapTests.telegrams
        let source = try CitedReferencesFixtureSource(references: Self.telegramReferences)
        let collection = Self.collection(telegrams, blocks: [Self.blockType])
        let items = try await Self.items(collection, source: source)
        let html = CollectionItemHTMLRenderer(options: CollectionExportOptions(composing: collection))
            .pageHTML(metadata: CollectionExportMetadata(name: collection.name, note: nil), items: items)
        #expect(html.contains("<h2 class=\"generated-title\" id=\"block-1\">Documents Cited, Not Included</h2>"))  // its id is its contents row's anchor (L112)
        let rows = try #require(Self.rows(ofBlock: Self.blockType, in: html), "no block lists what the telegrams cite")
        try #require(rows.count == 6, "\(rows)")
        // The pages the index left on 1943 vol. III, as the note cites them, and never a document of its choosing.
        #expect(rows[0].indent == 0 && rows[0].text == "FRUS, 1943, vol. III, pp. 531, 532, 542 and 543.", "\(rows[0])")
        #expect(rows[1].indent == 1 && rows[1].text == "FRUS, 1946, vol. VI, doc. 475.", "\(rows[1])")
        // A cited document the collection does not hold keeps the full form (decision 238); a telegram, its short form.
        #expect(rows[2].indent == 0 && rows[2].text.hasPrefix("Foreign Relations of the United States, 1946")
                && rows[2].text.hasSuffix(", Document 463."), "\(rows[2])")
        #expect(rows[3].indent == 1 && rows[3].text == "FRUS, 1946, vol. VI, doc. 470.", "\(rows[3])")
        #expect(rows[4].indent == 0 && rows[4].text.hasSuffix(", Document 530."), "\(rows[4])")
        #expect(rows[5].indent == 1 && rows[5].text == "FRUS, 1946, vol. VI, doc. 486.", "\(rows[5])")
    }

    @Test("A page several documents begin on: See also names the collection's document on it, with the page cited")
    func seeAlsoByPage() async throws {
        try await withResolutionDirectory { dir in
            let store = try CitedPageFixtures.store(in: dir)
            let source = try CitedReferencesFixtureSource(store: store)
            // The collection holds d660, which begins on the page d669's note cites; the index stored d659.
            let beside = try await Self.items(Self.collection([("frus1946v06", "d669"), ("frus1946v06", "d660")],
                                                              seeAlso: true), source: source)
            #expect(try #require(beside.documents.first { $0.documentId == "d669" }).relatedDocumentCitations
                    == ["_FRUS_, 1946, vol. VI, doc. 660 (p. 931)."])
            // The collection holds d659, the index's pick: the line says it was cited by its page.
            let picked = try await Self.items(Self.collection([("frus1946v06", "d669"), ("frus1946v06", "d659")],
                                                              seeAlso: true), source: source)
            #expect(try #require(picked.documents.first { $0.documentId == "d669" }).relatedDocumentCitations
                    == ["_FRUS_, 1946, vol. VI, doc. 659 (p. 931)."])
        }
    }
}

/// L51's page fixture: an index holding d669's reference to p. 931 of `frus1946v06` as the index at version 76 stores it,
/// d659 by `first`, with the page rows of d658, d659 and d660 and their printed numbers (a full index at version 76,
/// 2026-11-28).
enum CitedPageFixtures {

    /// A `cross_references` row of `frus1946v06`'s `source` to `target` (`nil`: its own volume), as SQL.
    static func edge(_ source: String, target volume: String?, _ target: String, broken: Bool = false) -> String {
        """
        INSERT INTO cross_references (source_volume_id, source_document_id, target_volume_id, target_document_id,
                                      is_broken, reference_type)
        VALUES ('frus1946v06', '\(source)', \(volume.map { "'\($0)'" } ?? "NULL"), '\(target)', \(broken ? 1 : 0),
                'footnote')
        """
    }

    /// A store over a fresh index in `directory`, its tables made by the kit's pipeline, holding the fixture's rows and
    /// `extra` statements after them.
    @MainActor
    static func store(in directory: URL, extra: [String] = []) throws -> CrossReferenceStore {
        let dbURL = directory.appendingPathComponent("cited.sqlite")
        let volumes = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volumes, concurrencyLimit: 1)
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
        defer { sqlite3_close_v2(db) }
        let statements = [
            """
            INSERT INTO cross_references (source_volume_id, source_document_id, target_volume_id, target_document_id,
                                          is_broken, reference_type, context, cited_page_id, page_resolution)
            VALUES ('frus1946v06', 'd669', NULL, 'd659', 0, 'footnote', 'Ante, p. 931.', 'pg_931', 'first')
            """,
        ] + [("d658", 930, 1), ("d658", 931, 0), ("d659", 931, 1), ("d660", 931, 1), ("d660", 932, 0), ("d660", 933, 0)]
            .map { document, page, isStart in
                """
                INSERT INTO page_ranges (volume_id, document_id, section_id, page_number_type, page_number_int,
                                         page_number_raw, is_start)
                VALUES ('frus1946v06', '\(document)', '\(document)', 'arabic', \(page), '\(page)', \(isStart))
                """
            } + ["d658", "d659", "d660", "d669"].map { document in
                """
                INSERT INTO document_cache (volume_id, document_id, document_number, header, dateline, source_note,
                                            body_text, subject_tag_ids, user_tag_ids, summary_text, note_text)
                VALUES ('frus1946v06', '\(document)', '\(document.dropFirst())', 'Fixture', NULL, NULL, '', NULL, NULL,
                        NULL, NULL)
                """
            } + extra
        for sql in statements {
            try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "fixture: \(String(cString: sqlite3_errmsg(db)))")
        }
        return try CrossReferenceStore(databaseURL: dbURL, volumes: try crossReferenceTestCatalogue())
    }
}

/// A data source for L51's suites: the catalogue's entries for the volumes cited, no index and no parse, and each
/// document's references from a store, where it has one, or as given. It reads what the app's data source reads: on the
/// gap's commit the store's outbound edges, and since the *See also* line reads by page, the store's references with
/// their pages (`citedReferences(for:)`), the one change to this suite since the gap was shown.
@MainActor
final class CitedReferencesFixtureSource: CollectionContentDataSource {
    let manifestEntries: [VolumeManifestEntry]
    var indexingPipeline: IndexingPipeline? { nil }
    var personMentionStore: PersonMentionStore? { nil }
    var archivalIndexes: ArchivalIndexes { ArchivalIndexes() }
    /// The store the references are read from, or `nil`.
    let store: CrossReferenceStore?
    /// The references by `"volumeId/documentId"`, where no store is given.
    let references: [String: [(volumeId: String, documentId: String)]]

    init(store: CrossReferenceStore? = nil, references: [String: [(volumeId: String, documentId: String)]] = [:]) throws {
        manifestEntries = try testManifestEntries().filter { ["frus1946v06", "frus1943v03"].contains($0.volumeId) }
        self.store = store
        self.references = references
    }

    func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? { nil }

    func crossReferenceTargets(volumeId: String, documentId: String) async -> [(volumeId: String, documentId: String)]? {
        guard let store else { return references["\(volumeId)/\(documentId)"] ?? [] }
        let edges = (try? await store.outboundEdges(forDocumentId: documentId, volumeId: volumeId)) ?? []
        return edges.map { (volumeId: $0.targetVolumeId, documentId: $0.targetDocumentId) }
    }

    func citedReferences(for documents: [(volumeId: String, documentId: String)]) async -> [CitedReference]? {
        if let store { return (try? await store.citedReferences(forDocuments: documents)) ?? [] }
        return documents.flatMap { document in
            (references["\(document.volumeId)/\(document.documentId)"] ?? []).map {
                CitedReference(sourceVolumeId: document.volumeId, sourceDocumentId: document.documentId,
                               targetVolumeId: $0.volumeId, targetDocumentId: $0.documentId)
            }
        }
    }

    func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] { [] }
    func summary(id: UUID) -> GeneratedSummaryExport? { nil }
    func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] { [] }
    func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? { nil }
    func zoteroTags(volumeId: String, documentId: String) -> [String] { [] }
    func userTags() -> [UserTagExport] { [] }
    func tagAssignments() -> [DocumentTagAssignmentExport] { [] }
    func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] { [] }
    func prepareVolumesForExport(_ volumeIds: Set<String>) async {}
    func fetchAbsentFigureImages(_ images: [FigureImageName]) async {}
    func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                           bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] { [:] }
}

// MARK: - L51: Documents Cited, Not Included

/// *Documents Cited, Not Included* (L51; the Collections design's A4): the reading of a reference (`CitedReference`), the
/// store's read of index version 76's page and resolution, the block's rule, its line of coverage, and the block
/// through the assembly. The eight telegrams on the web page are `DocumentsCitedGapTests`'; the app's data source end to
/// end is `CollectionTests`'.
@Suite("L51: Documents Cited, Not Included")
@MainActor
struct DocumentsCitedTests {

    /// A reference from `v`'s d1 to `target` in `w`.
    private static func reference(_ target: String, page: String? = nil,
                                  resolution: PageSpanResolver.PageResolution? = nil,
                                  from source: String = "d1", onPage: CitedPageMap.Entry? = nil) -> CitedReference {
        CitedReference(sourceVolumeId: "v", sourceDocumentId: source, targetVolumeId: "w", targetDocumentId: target,
                       citedPageId: page, pageResolution: resolution, pageDocuments: onPage)
    }

    // MARK: The reading

    @Test("A page the index settled is the document; a first pick and a page left on its page are the page")
    func theReading() {
        for resolution in [PageSpanResolver.PageResolution.one, .range, .number, .day] {
            #expect(Self.reference("d9", page: "pg_12", resolution: resolution).citing
                    == .document(volumeId: "w", documentId: "d9"), "\(resolution)")
            #expect(Self.reference("d9", page: "pg_12", resolution: resolution).openPage == nil)
        }
        let two = CitedPageMap.Entry(claim: .begins, documentIds: ["d9", "d10"])
        #expect(Self.reference("d9", page: "pg_12", resolution: .first, onPage: two).citing
                == .page(volumeId: "w", page: 12, documents: two, isFirstOfSeveral: true),
                "the index's pick set aside")
        #expect(Self.reference("d9", page: "pg_12", resolution: .first).openPage == 12)
        #expect(Self.reference("d9").citing == .document(volumeId: "w", documentId: "d9"))
        #expect(Self.reference("pg_531").citing == .page(volumeId: "w", page: 531, documents: nil, isFirstOfSeveral: false))
        #expect(Self.reference("pg_531").openPage == 531)
        for anchor in ["pg_III", "pg_fm12", "pg_0", "ch3", "app2map4", "comp1", "index", "t_NSC1", "pg-seq-3", "preface",
                       "sources", "frus1943v03", "dx"] {
            #expect(Self.reference(anchor).citing == nil, "\(anchor) is no document or page")
        }
        for document in ["d1", "d463", "d373a", "d710a-1", "eta_d4", "bl_d12"] {
            #expect(CitedReference.isDocumentId(document), "\(document)")
        }
    }

    // MARK: The store

    @Test("The store reads the page a pass chose by and how, and what an open page names, from the device or the map")
    func theStoresRead() async throws {
        try await withResolutionDirectory { dir in
            let store = try CitedPageFixtures.store(in: dir, extra: [
                // A whole volume, a broken row and a document reference of d669's, and two pages of 1943 vol. III, the
                // first in the bundled page map and the second in no entry of it.
                CitedPageFixtures.edge("d669", target: "frus1943v03", ""),
                CitedPageFixtures.edge("d669", target: nil, "d700", broken: true),
                CitedPageFixtures.edge("d669", target: nil, "d640"),
                CitedPageFixtures.edge("d669", target: "frus1943v03", "pg_529"),
                CitedPageFixtures.edge("d669", target: "frus1943v03", "pg_531"),
            ])
            let references = try await store.citedReferences(forDocuments: [("frus1946v06", "d669"),
                                                                             ("frus1946v06", "d669")])
            #expect(references.map(\.targetDocumentId) == ["d659", "d640", "pg_529", "pg_531"],
                    "in the index's order, a repeat read once, the whole volume and the broken row left out")
            let first = try #require(references.first)
            #expect(first.targetVolumeId == "frus1946v06" && first.citedPageId == "pg_931"
                    && first.pageResolution == .first)
            #expect(first.pageDocuments == CitedPageMap.Entry(claim: .begins, documentIds: ["d659", "d660"]),
                    "the device's page index, by the rule the index resolved the page by")
            #expect(references[1].pageDocuments == nil && references[1].citedPageId == nil)
            // 1943 vol. III is not on the device: p. 529 is in the bundled page map (a single page cites it), p. 531 not.
            #expect(references[2].pageDocuments == CitedPageMap.Entry(claim: .begins, documentIds: ["d397"]))
            #expect(references[3].pageDocuments == nil)
        }
    }

    // MARK: The block

    /// The block resolved over `documents` from `references`.
    private static func block(_ documents: [(volumeId: String, documentId: String)], _ references: [CitedReference],
                              numbers: [String: String] = [:]) async -> CollectionGeneratedBlock {
        await CollectionGeneratedBlocks.resolve(type: .documentsCited, documents: documents,
                                                dataSource: CitedBlockSource(references: references, numbers: numbers))
    }

    /// A block's rows as `indent text | secondary`.
    private static func lines(_ block: CollectionGeneratedBlock) -> [String] {
        block.rows.map { String(repeating: "  ", count: $0.indentLevel) + $0.text + ($0.secondaryText.map { " | \($0)" } ?? "") }
    }

    @Test("Most cited first, then by volume, documents before pages; under each its citers in collection order")
    func theOrder() async {
        let documents: [(volumeId: String, documentId: String)] = [("v", "d1"), ("v", "d2"), ("v", "d3")]
        let block = await Self.block(documents, [
            Self.reference("d9", from: "d2"), Self.reference("pg_40", from: "d1"),
            Self.reference("d12", from: "d3"), Self.reference("d12", from: "d1"), Self.reference("d12", from: "d1"),
            CitedReference(sourceVolumeId: "v", sourceDocumentId: "d3", targetVolumeId: "a", targetDocumentId: "d5"),
            Self.reference("d10", from: "d1"),
        ], numbers: ["v/d1": "1", "v/d2": "2", "v/d3": "3", "w/d9": "9", "w/d10": "10", "w/d12": "12"])
        #expect(Self.lines(block) == [
            "Full w 12.", "  Short v 1.", "  Short v 3.",
            "Full a d5.", "  Short v 3.",
            "Full w 9.", "  Short v 2.",
            "Full w 10.", "  Short v 1.",
            "Vol w, p. 40.", "  Short v 1.",
        ])
    }

    @Test("What the collection holds is left out: a document it holds, and a page that names one")
    func whatTheCollectionHolds() async {
        let begins = CitedPageMap.Entry(claim: .begins, documentIds: ["d2", "d9"])
        let block = await Self.block([("v", "d1"), ("w", "d2")], [
            Self.reference("d2"),
            Self.reference("d2", page: "pg_7", resolution: .first, onPage: begins),
            Self.reference("pg_8", onPage: CitedPageMap.Entry(claim: .printed, documentIds: ["d2"])),
        ])
        #expect(block.rows.map(\.text) == [CollectionGeneratedBlocks.emptyRowText], "\(Self.lines(block))")
    }

    @Test("A page several documents share names them all; a volume's pages left on their page are one row")
    func thePages() async {
        let several = CitedPageMap.Entry(claim: .begins, documentIds: ["d659", "d660"])
        let printed = CitedPageMap.Entry(claim: .printed, documentIds: ["d40", "d41"])
        let block = await Self.block([("v", "d1"), ("v", "d2")], [
            Self.reference("d659", page: "pg_931", resolution: .first, onPage: several),
            Self.reference("d40", page: "pg_80", resolution: .first, from: "d2", onPage: printed),
            Self.reference("pg_543"), Self.reference("pg_531"), Self.reference("pg_532"), Self.reference("pg_542"),
            Self.reference("pg_531", from: "d2"),
        ], numbers: ["w/d659": "659", "w/d660": "660"])
        // p. 531, cited by both, first; then a volume's pages by their first page. L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9),
        // split at their semicolon by row Copy-5 (the voice guide's rule 11, decision 615), the second sentence the
        // owner's from row 1.1's copy pass (answer 367).
        #expect(Self.lines(block) == [
            "Vol w, p. 531.", "  d1.", "  d2.",
            "Vol w, p. 80. | Documents 40 and 41 are printed on this page. The note does not say which one the "
                + "editors meant.", "  d2.",
            "Vol w, pp. 532, 542 and 543.", "  d1.",
            "Vol w, p. 931. | Documents 659 and 660 begin on this page. The note does not say which one the "
                + "editors meant.", "  d1.",
        ].map { $0.replacingOccurrences(of: "  d", with: "  Short v d") })
    }

    @Test("Through the assembly: an outside document's full citation, the citer's short form, the collection's own title")
    func throughTheAssembly() async throws {
        try await withResolutionDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            var collection = CollectionResolutionFixtures.staticCollection()
            collection.entries.append(CollectionResolutionFixtures.entry(30, kind: .generated) {
                $0.generatedBlockType = CollectionGeneratedBlockType.documentsCited.rawValue
            })
            collection.labelsJSON = CollectionWording.updating(nil, label: .documentsCited, with: "Further Reading")
            let items = try await CollectionContentAssembly(collection: collection, notes: CollectionResolutionFixtures.notes,
                                                            source: store)
                .resolve(entries: CollectionResolutionFixtures.entries(of: collection), introduction: nil, purpose: .preview)
            let block = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let b) = item, b.type == .documentsCited { return b } else { return nil }
            }.first)
            #expect(block.title == "Further Reading", "the collection's own word")
            // d7 cites d8, which the collection holds, itself, and d42, which it does not (`FixtureContentStore`).
            #expect(block.rows.map(\.indentLevel) == [0, 1], "\(block.rows.map(\.text))")
            #expect(block.rows.first?.text.hasPrefix("_Foreign Relations of the United States_, 1961–1963") == true
                    && block.rows.first?.text.hasSuffix(", Document 42.") == true, "\(block.rows.map(\.text))")
            #expect(block.rows.last?.text == "_FRUS_, 1961–1963, vol. XI, doc. 7.")
            #expect([CollectionExportItem.generated(block)].provenanceSources == [.frusText])
        }
    }

    // MARK: See also, by page

    @Test("See also: a settled reference names its document; an open page names the collection's documents on it")
    func seeAlsoByPage() {
        let collection: [(volumeId: String, documentId: String)] =
            [("v", "d1"), ("w", "d9"), ("w", "d10"), ("w", "d40"), ("w", "d41"), ("w", "d532")]
        let related = CollectionContentAssembly.relatedDocuments(references: [
            Self.reference("d41", page: "pg_80", resolution: .day),                       // settled by the note's day
            Self.reference("d9", page: "pg_12", resolution: .first,
                           onPage: CitedPageMap.Entry(claim: .begins, documentIds: ["d9", "d10"])),
            Self.reference("d40", page: "pg_77", resolution: .first),                     // the page's documents unknown
            Self.reference("pg_532", onPage: CitedPageMap.Entry(claim: .begins, documentIds: ["d532"])),
            Self.reference("pg_600"),                                                     // left on its page, unknown
            Self.reference("d41"), Self.reference("d1"),
        ], selfVolumeId: "v", selfDocumentId: "d1", collectionDocuments: collection)
        #expect(related == [
            .init(volumeId: "w", documentId: "d9", citedPage: 12), .init(volumeId: "w", documentId: "d10", citedPage: 12),
            .init(volumeId: "w", documentId: "d40", citedPage: 77), .init(volumeId: "w", documentId: "d41"),
            .init(volumeId: "w", documentId: "d532", citedPage: 532),
        ], "in collection order; the first pick with its page where the page's documents are unknown")
        #expect(CollectionContentAssembly.citedByPage("_FRUS_, 1946, vol. VI, doc. 660.", page: 931)
                == "_FRUS_, 1946, vol. VI, doc. 660 (p. 931).")
        // A collection holding the document both ways names it as settled.
        #expect(CollectionContentAssembly.relatedDocuments(references: [
            Self.reference("d9", page: "pg_12", resolution: .first), Self.reference("d9"),
        ], selfVolumeId: "v", selfDocumentId: "d1", collectionDocuments: collection)
                == [.init(volumeId: "w", documentId: "d9")])
    }

    // MARK: The line of coverage

    @Test("Over volumes that refer to no document, the line stands in the place of Nothing to list")
    func theLine() async {
        let none = VolumeAnnotationsIndex(
            generated: "2026-11-28", corpusCommit: "fixture", indexVersion: IndexingPipeline.currentDateIndexVersion,
            volumes: ["n1": VolumeAnnotations(documents: 4, historicalDocuments: 4, personsListed: 0, termsListed: 0,
                                              era: .from1945, counts: [:], sections: [])])
        var source = CitedBlockSource()
        source.volumeAnnotations = none
        let block = await CollectionGeneratedBlocks.resolve(type: .documentsCited, documents: [("n1", "d1")],
                                                            dataSource: source, locale: Locale(identifier: "en_US"))
        #expect(block.rows.isEmpty)
        #expect(block.coverageLine
                == "The editors did not refer to other documents in this collection’s one volume, so no document is listed.")
    }
}

/// A blocks' data source for L51's suites: the references given, a citation, a short form and a volume's short form that
/// name the volume and the number given, else the id, and nothing else.
@MainActor
struct CitedBlockSource: CollectionGeneratedBlockDataSource {
    var references: [CitedReference] = []
    var numbers: [String: String] = [:]
    var volumeAnnotations: VolumeAnnotationsIndex?

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "Full \(volumeId) \(printedNumber ?? documentId)."
    }

    func shortCitation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "Short \(volumeId) \(printedNumber ?? documentId)."
    }

    func shortVolumeCitation(volumeId: String) -> String { "Vol \(volumeId)" }

    func documentNumbers(for documents: [(volumeId: String, documentId: String)]) async -> [String: String] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return numbers.filter { keys.contains($0.key) }
    }

    func citedReferences(for documents: [(volumeId: String, documentId: String)]) async -> [CitedReference] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return references.filter { keys.contains("\($0.sourceVolumeId)/\($0.sourceDocumentId)") }
    }

    func dateMetadata(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: DocumentDateMetadata] { [:] }
    func documentSources(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.SourceRecord] { [] }
    func archivalResolution(recordGroup: String?, lotFile: String?) -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.PersonMention] { [] }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

// MARK: - L52: Abbreviations & Terms and the web page's links, shown first

/// L52's defects, shown first (decision 183), on Run 3's page: Kennan's telegram of February 22, 1946 (`frus1946v06`
/// d475), which 1.0 (1861) exported as a web page for Wave 6 prep. It wrote *Dept* twice as
/// `frusexplorer://gloss/t_Dept1` and *UNO* seven times as `frusexplorer://gloss/t_UNO1`, links that name no volume and
/// that a browser cannot follow; on the owner's Mac, Safari handed one to the app, which refused it. It wrote *Kennan*,
/// a name the editors did not tag, as a link to `#`, which takes a click to the top of the page.
///
/// - **No export says what a term means** (the Collections design's A2): the index holds each document's linked terms at
///   version 76 (decision 172), and no block lists them.
/// - **A term in the web page leads nowhere** (decision 174): it is to lead to its row in *Abbreviations & Terms* where
///   the collection has that block, and be plain text where it has not.
/// - **A person's name leads nowhere either** (decision 202): to its row in the Persons Index where the collection has
///   one, plain text elsewhere, and a name the editors did not tag never a link (A11Y-10).
///
/// The terms are the index's own rows for d475 at version 76, read 2026-11-28: `t_Dept1` and `t_UNO1`, each linked in the
/// text (parts 1), with the volume's definitions. The text is d475's, trimmed; Bundy is `frus1961-63v11` d8's, as the
/// rendering fixtures have him.
@Suite("L52: Abbreviations & Terms and the web page's links, shown first")
@MainActor
struct AbbreviationsTermsGapTests {

    /// The block's stored raw value, which a build before L52 keeps as an inert block.
    static let blockType = "abbreviations"

    /// `collection` resolved through `source` and printed as an export's web page.
    static func page(_ collection: CollectionExport, source: any CollectionContentDataSource) async throws -> String {
        let items = try await DocumentsCitedGapTests.items(collection, source: source)
        return CollectionItemHTMLRenderer(options: CollectionExportOptions(composing: collection))
            .pageHTML(metadata: CollectionExportMetadata(name: collection.name, note: nil), items: items)
    }

    /// The rows of the block of `type` on `html`, each as its id, where it has one, and its text with its tags left out;
    /// `nil` where the page has no such block.
    static func rows(ofBlock type: String, in html: String) -> [(id: String?, text: String)]? {
        guard let start = html.range(of: "<section class=\"generated-block generated-\(type)\">"),
              let end = html.range(of: "</section>", range: start.upperBound..<html.endIndex) else { return nil }
        let section = String(html[start.upperBound..<end.lowerBound])
        let row = /<li class="generated-row(?: indent-\d)?"(?: id="([^"]*)")?>(.*?)<\/li>/
        return section.matches(of: row).map { match in
            let text = String(match.output.2).replacing(/<[^>]+>/, with: "")
                .replacingOccurrences(of: "&amp;", with: "&")
            return (match.output.1.map(String.init), text)
        }
    }

    /// Each link of `linkClass` on `html`, as its address and its text with its tags left out.
    static func links(ofClass linkClass: String, in html: String) -> [(href: String, text: String)] {
        html.matches(of: /<a class="([^"]*)" href="([^"]*)">(.*?)<\/a>/)
            .filter { String($0.output.1) == linkClass }
            .map { (String($0.output.2), String($0.output.3).replacing(/<[^>]+>/, with: "")) }
    }

    @Test("Abbreviations & Terms lists the terms d475 links, with the volume's definitions, and Dept leads to its row")
    func theTermsAndTheirRows() async throws {
        try await withResolutionDirectory { dir in
            let source = try TermsFixtureSource(store: try TermsFixtures.store(in: dir))
            let html = try await Self.page(DocumentsCitedGapTests.collection([("frus1946v06", "d475")],
                                                                             blocks: [Self.blockType]), source: source)
            #expect(html.contains("<h2 class=\"generated-title\" id=\"block-1\">Abbreviations &amp; Terms</h2>"))  // its id is its contents row's anchor (L112)
            let rows = try #require(Self.rows(ofBlock: Self.blockType, in: html), "no block lists the terms d475 links")
            #expect(rows.map(\.text) == ["Dept Department (usually the Department of State) — Document 475",
                                         "UNO United Nations Organization — Document 475"], "\(rows)")
            let dept = try #require(rows.first?.id, "Dept's row has no anchor")
            // Both of Dept's links lead to its row, and no term is a link no browser can follow.
            #expect(Self.links(ofClass: "gloss", in: html).filter { $0.text == "Dept" }.map(\.href) == ["#\(dept)", "#\(dept)"])
            #expect(!html.contains("frusexplorer://gloss/"), "a term is still an app's link")
        }
    }

    @Test("Without the block, a term is plain text, and a name the editors did not tag is no link")
    func withoutTheBlock() async throws {
        try await withResolutionDirectory { dir in
            let source = try TermsFixtureSource(store: try TermsFixtures.store(in: dir))
            let html = try await Self.page(DocumentsCitedGapTests.collection([("frus1946v06", "d475")]), source: source)
            #expect(Self.links(ofClass: "gloss", in: html).isEmpty, "\(Self.links(ofClass: "gloss", in: html))")
            #expect(html.contains("511. Answer to Dept’s 284"))
            // Kennan, untagged: 1.0 wrote `<a class="pers-name" href="#">`.
            #expect(!html.contains("href=\"#\""))
            #expect(html.contains("(<em>Kennan</em>)"))
        }
    }

    @Test("A tagged name links to its row where the collection has a Persons Index, and is plain text where it has not")
    func aPersonsRow() async throws {
        try await withResolutionDirectory { dir in
            let source = try TermsFixtureSource(store: try TermsFixtures.store(in: dir))
            let memorandum: [(volumeId: String, documentId: String)] = [("frus1961-63v11", "d8")]
            let html = try await Self.page(DocumentsCitedGapTests.collection(memorandum, blocks: ["personsIndex"]),
                                           source: source)
            let rows = try #require(Self.rows(ofBlock: "personsIndex", in: html))
            let bundy = try #require(rows.first { $0.text.hasPrefix("Bundy, McGeorge") }?.id, "Bundy's row has no anchor")
            #expect(Self.links(ofClass: "pers-name", in: html).map(\.href) == ["#\(bundy)"])
            #expect(!html.contains("frusexplorer://person/"), "a name is still an app's link")
            let without = try await Self.page(DocumentsCitedGapTests.collection(memorandum), source: source)
            #expect(Self.links(ofClass: "pers-name", in: without).isEmpty)
            #expect(without.contains("Special Assistant (Bundy) to President Kennedy"))
        }
    }
}

/// L52's fixtures: d475 of `frus1946v06`, trimmed to its source line, heading, opener and two paragraphs, which link
/// *Dept* twice and *UNO* once, and an index holding the rows version 76 stores for it, the volume's two entries and
/// d475's two `term_mentions`; with the People browser's rollup for Bundy in `frus1961-63v11` d8.
enum TermsFixtures {

    /// d475, trimmed: the volume's markup for what is kept, the first paragraph shortened between the two *Dept* links,
    /// and from the fifth part the sentence of item (c) that first names *UNO*.
    static let d475 = """
    <div type="document" subtype="historical-document" n="475" xml:id="d475">
      <note rend="inline" type="source">861.00/2–2246: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <opener><seg rendition="#left"><hi rend="smallcaps">secret</hi></seg><dateline rendition="#right"><placeName><hi rend="smallcaps">Moscow</hi></placeName>, <date calendar="gregorian" when="1946-02-22T21:00:00+03:00">February 22, 1946—9 p.m.</date><lb/>[Received February 22—3:52 p.m.]</dateline></opener>
      <p>511. Answer to <gloss target="#t_Dept1">Dept</gloss>’s 284, Feb 3 [<hi rend="italic">13</hi>]<note n="44" xml:id="d475fn44">Not printed.</note> involves questions so intricate, so delicate, so strange to our form of thought, and so important to analysis of our international environment that I cannot compress answers into single brief message. I hope, therefore, <gloss target="#t_Dept1">Dept</gloss> will bear with me if I submit in answer to this question five parts.</p>
      <p>Moscow sees in <gloss target="#t_UNO1">UNO</gloss> not the mechanism for a permanent and stable world society founded on mutual interest and aims of all nations, but an arena in which aims just mentioned can be favorably pursued.</p>
    </div>
    """

    /// The documents the fixture source parses, keyed `"volumeId/documentId"`.
    static let documents: [String: String] = [
        "frus1946v06/d475": d475,
        "frus1961-63v11/d8": CollectionRenderingFixtures.memorandumXML,
    ]

    /// A store over a fresh index in `directory`, its tables made by the kit's pipeline, holding the fixture's rows.
    @MainActor
    static func store(in directory: URL) throws -> PersonMentionStore {
        let dbURL = directory.appendingPathComponent("terms.sqlite")
        let volumes = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volumes, concurrencyLimit: 1)
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
        defer { sqlite3_close_v2(db) }
        let statements = [
            "INSERT INTO terms (volume_id, ref, term, definition) VALUES ('frus1946v06', 't_Dept1', 'Dept', 'Department (usually the Department of State)')",
            "INSERT INTO terms (volume_id, ref, term, definition) VALUES ('frus1946v06', 't_UNO1', 'UNO', 'United Nations Organization')",
            "INSERT INTO term_mentions (volume_id, document_id, term_ref, parts) VALUES ('frus1946v06', 'd475', 't_Dept1', 1)",
            "INSERT INTO term_mentions (volume_id, document_id, term_ref, parts) VALUES ('frus1946v06', 'd475', 't_UNO1', 1)",
            "INSERT INTO person_mentions (volume_id, document_id, person_ref) VALUES ('frus1961-63v11', 'd8', 'p_BMG1')",
            "INSERT INTO person_rollup_member (volume_id, ref, rollup_id) VALUES ('frus1961-63v11', 'p_BMG1', 1)",
            """
            INSERT INTO person_rollup (rollup_id, namekey, canonical_name, description, mention_count)
            VALUES (1, 'bundy mcgeorge', 'Bundy, McGeorge', 'President’s Special Assistant for National Security Affairs', 1)
            """,
        ]
        for sql in statements {
            try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "fixture: \(String(cString: sqlite3_errmsg(db)))")
        }
        return try PersonMentionStore(databaseURL: dbURL)
    }
}

/// A data source for L52's suites: the catalogue's entries for the fixture's volumes, each fixture document parsed as the
/// reader parses it, and the fixture's index as the People browser's store; no index of documents, so every number is
/// read from its id.
@MainActor
final class TermsFixtureSource: CollectionContentDataSource {
    let manifestEntries: [VolumeManifestEntry]
    var indexingPipeline: IndexingPipeline? { nil }
    let personMentionStore: PersonMentionStore?
    var archivalIndexes: ArchivalIndexes { ArchivalIndexes() }
    /// The documents parsed, keyed `"volumeId/documentId"`.
    let documents: [String: String]

    init(store: PersonMentionStore?, documents: [String: String] = TermsFixtures.documents) throws {
        let volumes = Set(documents.keys.compactMap { $0.split(separator: "/").first.map(String.init) })
        manifestEntries = try testManifestEntries().filter { volumes.contains($0.volumeId) }
        personMentionStore = store
        self.documents = documents
    }

    func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? {
        guard let xml = documents["\(volumeId)/\(documentId)"] else { return nil }
        return try? await ListShapeFixtures.ast(xml)
    }

    func crossReferenceTargets(volumeId: String, documentId: String) async -> [(volumeId: String, documentId: String)]? { nil }
    func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] { [] }
    func summary(id: UUID) -> GeneratedSummaryExport? { nil }
    func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] { [] }
    func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? { nil }
    func zoteroTags(volumeId: String, documentId: String) -> [String] { [] }
    func userTags() -> [UserTagExport] { [] }
    func tagAssignments() -> [DocumentTagAssignmentExport] { [] }
    func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] { [] }
    func prepareVolumesForExport(_ volumeIds: Set<String>) async {}
    func fetchAbsentFigureImages(_ images: [FigureImageName]) async {}
    func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                           bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] { [:] }
}

// MARK: - L52: Abbreviations & Terms

/// *Abbreviations & Terms* (L52; the Collections design's A2): the block over its data source (the rows, what prints, the
/// two meanings and the two spellings, what an `@ana` term counts as, the line), the rule over a document's settings and
/// its cascade through the assembly, the anchors and links of the web page (decisions 174 and 202), the serializer's
/// rules for a link the page writes as text, and the store's reads. The mentions are the index's own rows at version 76,
/// read from a full index on 2026-11-28, where a case names a volume's documents; the rest are made for the case.
@Suite("L52: Abbreviations & Terms")
@MainActor
struct AbbreviationsTermsTests {

    typealias M = CollectionGeneratedBlocks.TermMention

    /// A term mention: `volumeId`'s `ref`, printed `term`, defined `definition`, linked in `document` in `parts`.
    static func mention(_ volumeId: String, _ document: String, _ ref: String, _ term: String, _ definition: String?,
                        _ parts: Int) -> M {
        M(volumeId: volumeId, documentId: document, ref: ref, term: term, definition: definition,
          parts: TermMentionParts(rawValue: parts))
    }

    /// The eight telegrams' term mentions in `frus1946v06`, as the index stores them.
    static let telegrams: [M] = [
        mention("frus1946v06", "d477", "t_AP1", "AP", "Associated Press", 1),
        mention("frus1946v06", "d470", "t_Dept1", "Dept", "Department (usually the Department of State)", 1),
        mention("frus1946v06", "d475", "t_Dept1", "Dept", "Department (usually the Department of State)", 1),
        mention("frus1946v06", "d477", "t_Dept1", "Dept", "Department (usually the Department of State)", 1),
        mention("frus1946v06", "d486", "t_Dept1", "Dept", "Department (usually the Department of State)", 1),
        mention("frus1946v06", "d473", "t_Politburo1", "Politburo",
                "the Political Bureau of the Central Committee of the All Union Communist Party (of Bolsheviks)", 1),
        mention("frus1946v06", "d474", "t_Politburo1", "Politburo",
                "the Political Bureau of the Central Committee of the All Union Communist Party (of Bolsheviks)", 5),
        mention("frus1946v06", "d486", "t_Politburo1", "Politburo",
                "the Political Bureau of the Central Committee of the All Union Communist Party (of Bolsheviks)", 1),
        mention("frus1946v06", "d480", "t_Sov1", "Sov", "Soviet", 1),
        mention("frus1946v06", "d474", "t_UNO1", "UNO", "United Nations Organization", 1),
        mention("frus1946v06", "d475", "t_UNO1", "UNO", "United Nations Organization", 1),
        mention("frus1946v06", "d480", "t_UNO1", "UNO", "United Nations Organization", 1),
    ]

    /// `frus1969-76v06` d1 and d4's term mentions, as the index stores them: d1 links *Limdis* and *NIE* only in its
    /// source note and *SNIE* there and in its text; d4 links *CINCPAC* and *COMUSMACV* only in its footnote 3.
    static let vietnam: [M] = {
        let v = "frus1969-76v06"
        return [
            mention(v, "d1", "t_GVN1", "GVN", "Government of Vietnam", 1),
            mention(v, "d1", "t_LIMDIS1", "Limdis", "limited distribution", 8),
            mention(v, "d1", "t_NIE1", "NIE", "National Intelligence Estimate", 8),
            mention(v, "d1", "t_SNIE1", "SNIE", "Special National Intelligence Estimate", 9),
            mention(v, "d1", "t_VC1", "VC", "Viet Cong", 1),
            mention(v, "d4", "t_ARVN1", "ARVN", "Army of the Republic of (South) Vietnam", 1),
            mention(v, "d4", "t_B521", "B–52", "all weather, intercontinental, strategic heavy bomber", 1),
            mention(v, "d4", "t_CIA1", "CIA", "Central Intelligence Agency", 5),
            mention(v, "d4", "t_CINCPAC1", "CINCPAC", "Commander-in-Chief, Pacific", 4),
            mention(v, "d4", "t_COMUSMACV1", "COMUSMACV", "Commander, U.S. Military Assistance Command, Vietnam", 4),
            mention(v, "d4", "t_DRV1", "DRV (also DRVN)", "Democratic Republic of Vietnam (North Vietnam)", 1),
            mention(v, "d4", "t_GVN1", "GVN", "Government of Vietnam", 5),
            mention(v, "d4", "t_MACV1", "MACV", "Military Assistance Command, Vietnam", 5),
            mention(v, "d4", "t_NCO1", "NCO", "non-commissioned officer", 1),
            mention(v, "d4", "t_NIE1", "NIE", "National Intelligence Estimate", 5),
            mention(v, "d4", "t_NLF1", "NLF", "National Liberation Front", 1),
            mention(v, "d4", "t_NSC1", "NSC", "National Security Council", 12),
            mention(v, "d4", "t_NSSM1", "NSSM", "National Security Study Memorandum", 8),
            mention(v, "d4", "t_NVA1", "NVA (also NVNA)", "North Vietnamese Army", 1),
            mention(v, "d4", "t_NVN1", "NVN", "North Vietnam", 1),
            mention(v, "d4", "t_PF1", "PF", "Popular Forces", 1),
            mention(v, "d4", "t_RVNAF1", "RVNAF", "Republic of Vietnam Armed Forces", 1),
            mention(v, "d4", "t_SVN1", "SVN", "South Vietnam", 1),
            mention(v, "d4", "t_VC1", "VC", "Viet Cong", 1),
        ]
    }()

    static let enUS = Locale(identifier: "en_US")

    /// The block over `documents` from `source`.
    static func block(_ documents: [(volumeId: String, documentId: String)],
                      _ source: TermsBlockSource) async -> CollectionGeneratedBlock {
        await CollectionGeneratedBlocks.resolve(type: .abbreviations, documents: documents, dataSource: source,
                                                locale: enUS)
    }

    /// Each row as its term and its secondary text.
    static func lines(_ block: CollectionGeneratedBlock) -> [String] {
        block.rows.map { "\($0.text) — \($0.secondaryText ?? "")" }
    }

    @Test("The eight telegrams: the design's five rows, in the volume's own words, each its term's place")
    func theEightTelegrams() async {
        let block = await Self.block(CollectionCoverageGapTests.telegrams, TermsBlockSource(terms: Self.telegrams))
        #expect(block.title == "Abbreviations & Terms")
        #expect(Self.lines(block) == [
            "AP — Associated Press — Document 477",
            "Dept — Department (usually the Department of State) — Documents 470, 475, 477, 486",
            "Politburo — the Political Bureau of the Central Committee of the All Union Communist Party (of Bolsheviks) — Documents 473, 474, 486",
            "Sov — Soviet — Document 480",
            "UNO — United Nations Organization — Documents 474, 475, 480",
        ], "\(Self.lines(block))")
        #expect(block.rows.map(\.linkTargets) == ["t_AP1", "t_Dept1", "t_Politburo1", "t_Sov1", "t_UNO1"].map {
            [CollectionLinkTarget(kind: .term, volumeId: "frus1946v06", ref: $0)]
        })
        #expect(block.coverageLine == nil)
    }

    @Test("A term linked only where the collection does not print is left out, and the line says how many and where")
    func whatPrints() async {
        let documents: [(volumeId: String, documentId: String)] = [("frus1969-76v06", "d1"), ("frus1969-76v06", "d4")]
        // Full text with everything: every term (the default, a document the source says nothing of).
        let everything = await Self.block(documents, TermsBlockSource(terms: Self.vietnam))
        #expect(everything.rows.count == 21)
        #expect(everything.coverageLine == nil)
        // Footnotes off, the source note on, as Full text with your annotations: d4's footnote 3 does not print.
        let annotated: TermMentionParts = [.text, .heading, .sourceNote]
        let noFootnotes = await Self.block(documents, TermsBlockSource(
            terms: Self.vietnam, printed: ["frus1969-76v06/d1": annotated, "frus1969-76v06/d4": annotated]))
        #expect(noFootnotes.rows.count == 19)
        #expect(!noFootnotes.rows.contains { ["CINCPAC", "COMUSMACV"].contains($0.text) })
        // NSC is linked in d4's footnotes and its source note, which prints.
        #expect(noFootnotes.rows.contains { $0.text == "NSC" })
        #expect(noFootnotes.coverageLine
                == "2 terms are not listed: the documents link them only in the footnotes, which this collection does not print.")
        // Citations with source notes: the source note alone prints.
        let sourceOnly = await Self.block(documents, TermsBlockSource(
            terms: Self.vietnam, printed: ["frus1969-76v06/d1": .sourceNote, "frus1969-76v06/d4": .sourceNote]))
        #expect(sourceOnly.rows.map(\.text) == ["Limdis", "NIE", "NSC", "NSSM", "SNIE"])
        // NIE is d1's, from its source note; d4 links it in its text and footnotes, which do not print.
        #expect(sourceOnly.rows[1].secondaryText == "National Intelligence Estimate — Document 1")
        #expect(sourceOnly.coverageLine
                == "16 terms are not listed: the documents link them only in the text and the footnotes, which this collection does not print.")
        // Summaries, under the citation: nothing of the volume's prints, and the line stands for the empty row.
        let nothing = await Self.block(documents, TermsBlockSource(
            terms: Self.vietnam, printed: ["frus1969-76v06/d1": [], "frus1969-76v06/d4": []]))
        #expect(nothing.rows.isEmpty)
        #expect(nothing.coverageLine
                == "21 terms are not listed: the documents link them only in the text, the footnotes and the source notes, which this collection does not print.")
    }

    @Test("One term left out reads in the singular, and a row the index wrote with no part is listed")
    func oneLeftOut() async {
        let documents: [(volumeId: String, documentId: String)] = [("v", "d1")]
        let one = await Self.block(documents, TermsBlockSource(
            terms: [Self.mention("v", "d1", "t_A1", "A", "Alpha", 4), Self.mention("v", "d1", "t_B1", "B", "Beta", 0)],
            printed: ["v/d1": [.text, .heading]]))
        #expect(Self.lines(one) == ["B — Beta — Document 1"])
        #expect(one.coverageLine
                == "1 term is not listed: the documents link it only in the footnotes, which this collection does not print.")
    }

    @Test("A term the editors name only on @ana is not listed, and the line says what it counts as (J40)")
    func namedOnAna() async {
        let documents: [(volumeId: String, documentId: String)] = [("frus1981-88v16", "d1"), ("frus1981-88v16", "d2")]
        let block = await Self.block(documents, TermsBlockSource(terms: [
            Self.mention("frus1981-88v16", "d1", "t_NSC_1", "NSC", "National Security Council", 16),
            Self.mention("frus1981-88v16", "d2", "t_NSC_1", "NSC", "National Security Council", 16),
            Self.mention("frus1981-88v16", "d2", "t_SDI_1", "SDI", "Strategic Defense Initiative", 16),
        ]))
        #expect(block.rows.isEmpty, "the line stands for Nothing to list")
        #expect(block.coverageLine
                == "2 terms are not listed: the editors name them only in the list below each document, which no export prints.")
        // Beside a term linked only in a footnote the collection leaves out: a sentence for each.
        let both = await Self.block(documents + [("v", "d9")], TermsBlockSource(
            terms: [Self.mention("frus1981-88v16", "d1", "t_NSC_1", "NSC", "National Security Council", 16),
                    Self.mention("v", "d9", "t_A1", "A", "Alpha", 4)],
            printed: ["v/d9": [.text, .heading]]))
        #expect(both.coverageLine == "1 term is not listed: the documents link it only in the footnotes, which this collection "
                + "does not print. 1 term is not listed: the editors name it only in the list below its document, which no "
                + "export prints.")
    }

    @Test("Two meanings in one volume are two rows; across volumes a row names its volume beside the definition (J5)")
    func twoMeanings() async {
        // frus1946v11's BA: t_BA1 Buenos Aires (d201, d485) and t_BA2 the Division of Brazilian Affairs (d41, d114 of 11).
        let v = "frus1946v11"
        let ba = await Self.block([(v, "d41"), (v, "d114"), (v, "d201"), (v, "d485")], TermsBlockSource(terms: [
            Self.mention(v, "d201", "t_BA1", "BA", "Buenos Aires", 1),
            Self.mention(v, "d485", "t_BA1", "BA", "Buenos Aires", 1),
            Self.mention(v, "d41", "t_BA2", "BA", "Division of Brazilian Affairs, Department of State", 1),
            Self.mention(v, "d114", "t_BA2", "BA", "Division of Brazilian Affairs, Department of State", 1),
        ]))
        #expect(Self.lines(ba) == ["BA — Buenos Aires — Documents 201, 485",
                                   "BA — Division of Brazilian Affairs, Department of State — Documents 41, 114"])
        #expect(ba.rows.map { $0.linkTargets.map(\.ref) } == [["t_BA1"], ["t_BA2"]])
        // t_ADA1 is the Atomic Development Authority in frus1946v01 and an Area Division in frus1948v09.
        let ada = await Self.block([("frus1948v09", "d20"), ("frus1946v01", "d10")], TermsBlockSource(terms: [
            Self.mention("frus1948v09", "d20", "t_ADA1", "ADA", "Area Division", 1),
            Self.mention("frus1946v01", "d10", "t_ADA1", "ADA", "Atomic Development Authority", 1),
        ]))
        #expect(Self.lines(ada) == ["ADA — Atomic Development Authority (Vol frus1946v01) — Document 10",
                                    "ADA — Area Division (Vol frus1948v09) — Document 20"], "\(Self.lines(ada))")
        let places = CollectionItemHTMLRenderer.placesOnPage(in: [.generated(ada)])
        #expect(places.terms == ["frus1946v01": ["t_ADA1": "term-frus1946v01-t-ADA1"],
                                 "frus1948v09": ["t_ADA1": "term-frus1948v09-t-ADA1"]])
    }

    @Test("An entry that lists two spellings is two rows, each its own id (decision 189)")
    func twoSpellings() async {
        let v = "frus1917-72PubDipv08"
        let block = await Self.block([(v, "d1"), (v, "d2")], TermsBlockSource(terms: [
            Self.mention(v, "d1", "t_HAD_1", "HAD", "Henry A. Dunlap", 1),
            Self.mention(v, "d2", "t_HD_1", "HD", "Henry A. Dunlap", 1),
        ]))
        #expect(Self.lines(block) == ["HAD — Henry A. Dunlap — Document 1", "HD — Henry A. Dunlap — Document 2"])
        #expect(block.rows.map { $0.linkTargets.map(\.ref) } == [["t_HAD_1"], ["t_HD_1"]])
    }

    @Test("Its line of coverage: the shipped file says which of the collection's volumes link abbreviations")
    func coverage() async throws {
        let annotations = try CoverageFixtures.shippedAnnotations()
        let none = try #require(annotations.volumes.filter { $0.value.count(.abbreviations) == 0 }.keys.sorted().first,
                                "every volume links an abbreviation")
        let block = await Self.block(CollectionCoverageGapTests.telegrams + [(none, "d1")],
                                     TermsBlockSource(terms: Self.telegrams, volumeAnnotations: annotations))
        #expect(block.rows.count == 5)
        #expect(block.coverageLine
                == "The editors linked abbreviations in 1 of this collection’s 2 volumes, and only that volume’s terms are listed.")
    }

    @Test("What a document's settings print, by the plan's rule")
    func theRule() {
        typealias P = CollectionDocumentPlan
        #expect(P.printedParts(bodyDepth: .full, opening: .citation, includesFootnotes: true, includesSourceNote: false)
                == [.text, .heading, .footnote, .sourceNote])
        #expect(P.printedParts(bodyDepth: .full, opening: .citation, includesFootnotes: false, includesSourceNote: true)
                == [.text, .heading, .sourceNote])
        #expect(P.printedParts(bodyDepth: .full, opening: .title, includesFootnotes: false, includesSourceNote: false)
                == [.text, .heading])
        // The text does not print: the volume's heading prints as a line under a title, or where it leads.
        #expect(P.printedParts(bodyDepth: .summaryOnly, opening: .citation, includesFootnotes: true, includesSourceNote: false)
                == [])
        #expect(P.printedParts(bodyDepth: .summaryOnly, opening: .title, includesFootnotes: true, includesSourceNote: false)
                == [.heading])
        #expect(P.printedParts(bodyDepth: .index, opening: .volumeHeading, includesFootnotes: false, includesSourceNote: true)
                == [.heading, .sourceNote])
        #expect(!TermMentionParts.printedInFull.contains(.annotation))
    }

    @Test("Through the assembly: each document's parts follow the cascade, and a document entered twice prints both")
    func theCascade() {
        func entry(_ document: String, _ order: Int, kind: CollectionEntryKind = .document, depth: String? = nil,
                   footnotes: Bool? = nil, title: String? = nil) -> CollectionEntryExport {
            CollectionEntryExport(id: UUID(), documentId: kind == .document ? document : "",
                                  volumeId: kind == .document ? "v" : "", sortOrder: order, selectedNoteIds: [],
                                  kind: kind.rawValue, level: 1, text: kind == .heading ? "Part" : nil,
                                  titleOverride: title, bodyDepthOverride: depth, includeFootnotesOverride: footnotes)
        }
        let entries = [
            entry("d1", 0),
            entry("d2", 1, depth: CollectionBodyDepth.summaryOnly.rawValue),
            entry("d3", 2, depth: CollectionBodyDepth.index.rawValue, title: "A title of the author's"),
            entry("", 3, kind: .heading, footnotes: false),
            entry("d4", 4),
            entry("d5", 5, depth: CollectionBodyDepth.index.rawValue),
            entry("d5", 6),
        ]
        let collection = CollectionExport(id: UUID(), name: "Cascade", projectIds: [], entries: entries,
                                          defaultBodyDepth: "full", includeFootnotes: true, includeSourceNote: false)
        let parts = CollectionContentAssembly.printedParts(
            over: entries.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) },
            collection: collection, options: CollectionExportOptions(composing: collection))
        #expect(parts["v/d1"] == [.text, .heading, .footnote, .sourceNote])
        #expect(parts["v/d2"] == [])
        #expect(parts["v/d3"] == [.heading])
        #expect(parts["v/d4"] == [.text, .heading], "the section's footnotes, off")
        #expect(parts["v/d5"] == [.text, .heading], "entered twice: at index depth and in full, under the section")
    }

    @Test("Each term's link leads to its row; a block placed twice gives its second copy's rows their own anchors")
    func thePage() async throws {
        let model = try await ListShapeFixtures.renderModel(TermsFixtures.d475)
        let doc = CollectionExportDocument(documentId: "d475", volumeId: "frus1946v06", sortOrder: 0, title: "d475",
                                           bodyText: buildFlatText(from: model), renderModel: model, header: "", dateline: nil)
        let block = await Self.block([("frus1946v06", "d475")], TermsBlockSource(terms: Self.telegrams))
        let html = CollectionItemHTMLRenderer().pageHTML(metadata: CollectionExportMetadata(name: "d475", note: nil),
                                                          items: [.document(doc), .generated(block), .generated(block)])
        typealias G = AbbreviationsTermsGapTests
        let first = try #require(G.rows(ofBlock: "abbreviations", in: html))
        #expect(first.map(\.id) == ["term-frus1946v06-t-Dept1", "term-frus1946v06-t-UNO1"])
        let copies = html.matches(of: /<li class="generated-row" id="([^"]*)">/).map { String($0.output.1) }
        #expect(copies == ["term-frus1946v06-t-Dept1", "term-frus1946v06-t-UNO1",
                           "term-frus1946v06-t-Dept1_2", "term-frus1946v06-t-UNO1_2"])
        #expect(G.links(ofClass: "gloss", in: html).map(\.href)
                == ["#term-frus1946v06-t-Dept1", "#term-frus1946v06-t-Dept1", "#term-frus1946v06-t-UNO1"])
        // Every id on the page is one place.
        let ids = html.matches(of: #/ id="([^"]*)"/#).map { String($0.output.1) }
        #expect(Set(ids).count == ids.count, "\(ids)")
        // A document from a volume the page lists no term of keeps its terms as text.
        let other = CollectionExportDocument(documentId: "d475", volumeId: "frus1946v07", sortOrder: 1, title: "d475",
                                             bodyText: buildFlatText(from: model), renderModel: model, header: "", dateline: nil)
        let elsewhere = CollectionItemHTMLRenderer().pageHTML(metadata: CollectionExportMetadata(name: "x", note: nil),
                                                               items: [.document(other), .generated(block)])
        #expect(G.links(ofClass: "gloss", in: elsewhere).isEmpty)
    }

    @Test("A name links to its Persons Index row, by any id its identity's mentions name; below the threshold it is text")
    func persons() async throws {
        let mentions = (1...4).map { n in
            CollectionGeneratedBlocks.PersonMention(identityKey: "r1", name: "Bundy, McGeorge", description: nil, role: nil,
                                                    volumeId: n == 4 ? "frus1964-68v01" : "frus1961-63v11",
                                                    documentId: "d\(n)", ref: n == 4 ? "p_BMG2" : "p_BMG1")
        } + [CollectionGeneratedBlocks.PersonMention(identityKey: "r2", name: "Gavin, James M.", description: nil, role: nil,
                                                     volumeId: "frus1961-63v11", documentId: "d1", ref: "p_GJ1")]
        let documents: [(volumeId: String, documentId: String)] = (1...4).map {
            ($0 == 4 ? "frus1964-68v01" : "frus1961-63v11", "d\($0)")
        }
        let index = await CollectionGeneratedBlocks.resolve(type: .personsIndex, documents: documents,
                                                            dataSource: TermsBlockSource(mentions: mentions))
        // Four documents: a person named in one (Gavin) is below the threshold of two, and has no row.
        #expect(index.rows.map(\.text) == ["Bundy, McGeorge"])
        #expect(index.rows[0].linkTargets == [CollectionLinkTarget(kind: .person, volumeId: "frus1961-63v11", ref: "p_BMG1"),
                                              CollectionLinkTarget(kind: .person, volumeId: "frus1964-68v01", ref: "p_BMG2")])
        let places = CollectionItemHTMLRenderer.placesOnPage(in: [.generated(index)])
        #expect(places.persons == ["frus1961-63v11": ["p_BMG1": "person-frus1961-63v11-p-BMG1"],
                                   "frus1964-68v01": ["p_BMG2": "person-frus1961-63v11-p-BMG1"]])
        #expect(places.links(inVolume: "frus1961-63v11")
                == .page(terms: [:], persons: ["p_BMG1": "person-frus1961-63v11-p-BMG1"]))
    }

    // L68: since a page's reference leads where the page gives it an address (decision 248's candidate), the reference
    // here has one, `#doc-v-d2`; until L68 every live reference was the reader's link, and this test passed the page none.
    // A reference the page gives no address is its words, and a card holding it gives way to nothing.
    @Test("The page's rules for a link it writes as text: a reference inside still links, and an item of it holds no link alone")
    func linksTheyHold() async throws {
        let reference = FRUSRenderNode.crossRefLink(target: "d2", volumeId: nil, broken: nil, citing: nil,
                                                    children: [.plainText("Document 2")])
        let page = FRUSRenderNodeHTMLSerializer.ReferenceLinks.page(terms: ["t_A1": "term-v-t-A1"], persons: [:],
                                                                    references: ["d2": "#doc-v-d2"])
        // A name the page has no row for is its text, the reference inside it a link; the reader's card is a link.
        let bare = FRUSRenderNode.persNameLink(ref: "p_X1", children: [.plainText("Kennan")], person: nil)
        #expect(FRUSRenderNodeHTMLSerializer.givesWayToInnerLink(bare, links: page))
        #expect(!FRUSRenderNodeHTMLSerializer.givesWayToInnerLink(bare, links: .reader))
        let name = FRUSRenderNode.persNameLink(ref: "p_X1", children: [.plainText("See "), reference], person: nil)
        #expect(FRUSRenderNodeHTMLSerializer.givesWayToInnerLink(name, links: page))
        // A term with a row is a card, which gives way to a working reference, as the reader's does.
        let term = FRUSRenderNode.glossLink(ref: "t_A1", children: [reference], entry: nil)
        #expect(FRUSRenderNodeHTMLSerializer.givesWayToInnerLink(term, links: page))
        let plain = FRUSRenderNode.glossLink(ref: "t_A1", children: [.plainText("A")], entry: nil)
        #expect(!FRUSRenderNodeHTMLSerializer.givesWayToInnerLink(plain, links: page))
        // L68: with no address, the reference is its words, and the term a card around them.
        let noAddress = FRUSRenderNodeHTMLSerializer.ReferenceLinks.page(terms: ["t_A1": "term-v-t-A1"], persons: [:])
        #expect(FRUSRenderNodeHTMLSerializer.givesWayToInnerLink(reference, links: noAddress))
        #expect(!FRUSRenderNodeHTMLSerializer.givesWayToInnerLink(term, links: noAddress))
        // A list item of an untagged name alone holds a link in the reader and none on the page.
        let item = ListItemEntry(lead: [], children: [.persNameLink(ref: nil, children: [.plainText("Kennan")], person: nil)])
        #expect(FRUSRenderNodeHTMLSerializer.holdsLinksAlone(item))
        #expect(FRUSRenderNodeHTMLSerializer.holdsOnlyLinks(item, links: .reader))
        #expect(!FRUSRenderNodeHTMLSerializer.holdsOnlyLinks(item, links: page))
        // The reader writes what it wrote.
        let model = try await ListShapeFixtures.renderModel(TermsFixtures.d475)
        let reader = FRUSRenderNodeHTMLSerializer().serialize(model)
        #expect(reader.contains("<a class=\"gloss\" href=\"frusexplorer://gloss/t_Dept1\">Dept</a>"))
        #expect(reader.contains("<a class=\"pers-name\" href=\"#\"><em>Kennan</em></a>"))
    }

    @Test("The store reads each document's linked terms at once, and the people's mentions with their ids")
    func theStore() async throws {
        try await withResolutionDirectory { dir in
            let store = try TermsFixtures.store(in: dir)
            let linked = try await store.termsLinked(inDocuments: [("frus1946v06", "d475"), ("frus1946v06", "d470")])
            #expect(Array(linked.keys) == ["frus1946v06/d475"])
            #expect(linked["frus1946v06/d475"]?.map(\.entry.ref) == ["t_Dept1", "t_UNO1"])
            #expect(linked["frus1946v06/d475"]?.map(\.parts) == [.text, .text])
            let one = try await store.termsLinked(inDocument: "d475", volumeId: "frus1946v06")
            #expect(one.map(\.entry.term) == ["Dept", "UNO"])
            let refs = try await store.rollupMentionsWithRefs(forDocuments: [("frus1961-63v11", "d8")])
            #expect(refs.map(\.personRef) == ["p_BMG1"])
            let plain = try await store.rollupMentions(forDocuments: [("frus1961-63v11", "d8")])
            #expect(plain.map(\.personRef) == [nil])
            #expect(plain.map(\.canonicalName) == ["Bundy, McGeorge"])
        }
    }

    @Test("Its title is a label of the collection's own, and its source is the volumes' text")
    func wordingAndSources() async {
        #expect(CollectionWording.Label.abbreviations.appWord == "Abbreviations & Terms")
        #expect(CollectionWording.Label.abbreviations.blockType == .abbreviations)
        let block = await Self.block(CollectionCoverageGapTests.telegrams, TermsBlockSource(terms: Self.telegrams))
        #expect([CollectionExportItem.generated(block)].provenanceSources == [.frusText])
        var options = CollectionExportOptions()
        options.wording = CollectionWording(json: CollectionWording.updating(nil, label: .abbreviations, with: "Glossary"))
        #expect(CollectionContentAssembly.worded(block, options: options).title == "Glossary")
        #expect(CollectionGeneratedBlockType.abbreviations.systemImage == "character.book.closed")
        #expect(CollectionGeneratedBlockType.abbreviations.defaultPosition == .backMatter)
    }
}

/// A blocks' data source for L52's suites: the term mentions and person mentions given, each document's printed parts
/// where given, a citation that names the volume and the id, and a volume's short form "Vol" and its id.
@MainActor
struct TermsBlockSource: CollectionGeneratedBlockDataSource {
    var terms: [CollectionGeneratedBlocks.TermMention] = []
    var printed: [String: TermMentionParts] = [:]
    var mentions: [CollectionGeneratedBlocks.PersonMention] = []
    var volumeAnnotations: VolumeAnnotationsIndex?

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId)/\(documentId)"
    }

    func shortVolumeCitation(volumeId: String) -> String { "Vol \(volumeId)" }

    func documentNumbers(for documents: [(volumeId: String, documentId: String)]) async -> [String: String] { [:] }

    func linkedTerms(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.TermMention] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return terms.filter { keys.contains("\($0.volumeId)/\($0.documentId)") }
    }

    func printedParts(for documents: [(volumeId: String, documentId: String)]) -> [String: TermMentionParts] { printed }

    func dateMetadata(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: DocumentDateMetadata] { [:] }
    func documentSources(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.SourceRecord] { [] }
    func archivalResolution(recordGroup: String?, lotFile: String?) -> CollectionGeneratedBlocks.ArchivalLink? { nil }

    func personMentions(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.PersonMention] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return mentions.filter { keys.contains("\($0.volumeId)/\($0.documentId)") }
    }

    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

// MARK: - L53: Archival Files Cited, shown first

/// L53's defect, shown first (decision 183): **no export lists the archival files the documents' footnotes cite** (the
/// Collections design's A3, titled *Archival Files Cited* by decisions 196 and 253). The index stores each pointer a note
/// makes to an unprinted file (`external_citations`), Source Explorer shows a document's as *Unprinted Material*, and no
/// block of a collection reads them: the one archival list, *Sources & Archives*, names where each document was printed
/// from, never what its notes point to.
///
/// The documents are Run 2's of Wave 6 prep, read in 1.0 (1861): `frus1946v06` d474, Kennan's telegram of February 12,
/// 1946, whose note 39 quotes two memoranda of the Department, H. Freeman Matthews's (761.00/2–1146) and Elbridge
/// Durbrow's (861.00/2–1246), the second filed where d474 itself was; and d475, the Long Telegram, whose note 44 cites the
/// Department's telegram 284 (861.00/2–1246). 1.0's Source Explorer drew three rows, "fn 39 · 761.00", "fn 39 · 861.00"
/// and "fn 44 · 861.00", from exactly the three rows the index at version 76 holds for them. The fixture is the two
/// documents' TEI, trimmed, indexed by the kit's pipeline, so the rows are the grammar's own; d474's note 43 names no file
/// and d475's note 45 a printed volume, and neither is a pointer.
@Suite("L53: the archival files the documents' notes cite, shown first")
@MainActor
struct ArchivalFilesCitedGapTests {

    /// The block's stored raw value, which a build before L53 keeps as an inert block.
    static let blockType = "archivalFilesCited"

    /// d474 and d475, with Sources & Archives and the new block after them.
    static var telegrams: CollectionExport {
        DocumentsCitedGapTests.collection([("frus1946v06", "d474"), ("frus1946v06", "d475")],
                                          blocks: ["archivalSources", blockType])
    }

    @Test("An export of d474 and d475 lists the files notes 39 and 44 cite, by file, each with its note and the editors' words")
    func theTwoTelegrams() async throws {
        try await withResolutionDirectory { dir in
            let source = try ArchivalFilesFixtureSource(pipeline: try await ArchivalFilesFixtures.pipeline(in: dir))
            let html = try await AbbreviationsTermsGapTests.page(Self.telegrams, source: source)
            #expect(html.contains("<h2 class=\"generated-title\" id=\"block-2\">Archival Files Cited</h2>"))  // its id is its contents row's anchor (L112)
            let rows = try #require(DocumentsCitedGapTests.rows(ofBlock: Self.blockType, in: html),
                                    "no block lists the files the telegrams' notes cite")
            #expect(rows.map(\.text) == [
                "Central Files, 761.00",
                "FRUS, 1946, vol. VI, doc. 474, note 39. 761.00/2–1146",
                "Central Files, 861.00",
                "FRUS, 1946, vol. VI, doc. 474, note 39. 861.00/2–1246",
                "FRUS, 1946, vol. VI, doc. 475, note 44. 861.00/2–1246",
            ], "\(rows)")
            #expect(rows.map(\.indent) == [0, 1, 0, 1, 1], "\(rows)")
        }
    }

    @Test("The block says what the footnote grammar reads, and Sources & Archives still names only where each was printed from")
    func whatItListsAndWhatItDoesNot() async throws {
        try await withResolutionDirectory { dir in
            let source = try ArchivalFilesFixtureSource(pipeline: try await ArchivalFilesFixtures.pipeline(in: dir))
            let html = try await AbbreviationsTermsGapTests.page(Self.telegrams, source: source)
            #expect(html.contains("This list names the archival files that the documents’ footnotes cite."),
                    "no block says which files are listed for which years")
            // 1.0's one archival list names the files the two telegrams were printed from, and nothing their notes cite:
            // the Matthews memorandum's file, 761.00/2–1146, prints only in d474's own text, where its note does. Since
            // L54 the list groups them by class, each telegram's row naming its own file, where 1.0 made each file a
            // group of its own (the assertions read `hasPrefix` until then).
            let sources = try #require(DocumentsCitedGapTests.rows(ofBlock: "archivalSources", in: html))
            #expect(sources.contains { $0.text.hasSuffix("861.00/2–1246") }, "\(sources)")
            #expect(sources.contains { $0.text.hasSuffix("861.00/2–2246") }, "\(sources)")
            #expect(!sources.contains { $0.text.contains("761.00") }, "\(sources)")
        }
    }
}

/// L53's fixture: `frus1946v06` d474 and d475, trimmed to each one's source line, heading, opener and the paragraph that
/// holds its notes, the notes word for word, indexed by the kit's pipeline (the volume's text at the corpus's
/// `216cdb764`). The index writes three pointers, as a full index at version 76 does (read 2026-11-28): d474's note 39,
/// classes 761.00 and 861.00, and d475's note 44, class 861.00.
enum ArchivalFilesFixtures {

    /// The two documents, in a volume of their own.
    static let volumeXML = """
    <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
    <div type="document" subtype="historical-document" n="474" xml:id="d474">
      <note rend="inline" type="source">861.00/2–1246: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <opener><seg rendition="#left"><hi rend="smallcaps">confidential</hi></seg><dateline rendition="#right"><placeName><hi rend="smallcaps">Moscow</hi></placeName>, <date calendar="gregorian" when="1946-02-12T15:00:00+03:00">February 12, 1946—3 p.m.</date><lb/>[Received 4:58 p.m.]</dateline></opener>
      <p>In Stalin’s speech,<note n="39" xml:id="d474fn39">This speech, delivered in Moscow on February 9, called forth much comment within the Department of State. Among the memoranda written was one by H. Freeman Matthews, Director of the Office of European Affairs, dated February 11, which read in part: “Stalin’s speech of February 9 constitutes the most important and authoritative guide to post-war Soviet policy.… It should be given great weight in any plans which may be under consideration for extending credits or other forms of economic assistance to the Soviet Union.” (761.00/2–1146) In his memorandum of February 12, Elbridge Durbrow, Chief of the Division of Eastern European Affairs, remarked that Stalin firmly denounced capitalism and concluded: “It is felt that in view of the clear indication of the new Soviet line we should be most diligent to counteract Soviet propaganda and political moves which in all probability will be directed primarily at dividing the British and ourselves in order to give the Soviets a freer hand to attain their own aims.” (861.00/2–1246)</note> the party line was set forth.<note n="43" xml:id="d474fn43">Despatch 2442, February 12, from Moscow, not printed.</note></p>
    </div>
    <div type="document" subtype="historical-document" n="475" xml:id="d475">
      <note rend="inline" type="source">861.00/2–2246: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <opener><seg rendition="#left"><hi rend="smallcaps">secret</hi></seg><dateline rendition="#right"><placeName><hi rend="smallcaps">Moscow</hi></placeName>, <date calendar="gregorian" when="1946-02-22T21:00:00+03:00">February 22, 1946—9 p.m.</date><lb/>[Received February 22—3:52 p.m.]</dateline></opener>
      <p>511. Answer to <gloss target="#t_Dept1">Dept</gloss>’s 284, Feb 3 [<hi rend="italic">13</hi>]<note n="44" xml:id="d475fn44">Not printed; in this telegram the Department informed the Chargé: “We should welcome receiving from you an interpretive analysis of what we may expect in the way of future implementation of these announced policies …” (861.00/2–1246). The policies referred to were those contained in the preelection speeches of Stalin and his associates.</note> involves questions so intricate, so delicate, so strange to our form of thought, and so important to analysis of our international environment that I cannot compress answers into single brief message.</p>
      <p>Internal policy devoted to increasing in every way strength and prestige of Soviet state.<note n="45" xml:id="d475fn45">The Third (Communist) International, founded by the Bolsheviks at Moscow in March 1919, announced as having been dissolved in May 1943; see <ref target="frus1943v03#pg_531"><hi rend="italic">Foreign Relations</hi>, 1943, vol. <hi rend="smallcaps">iii</hi>, pp. 531</ref>–<ref target="frus1943v03#pg_532">532</ref>, and <ref target="frus1943v03#pg_542">542</ref>–<ref target="frus1943v03#pg_543">543</ref>.</note></p>
    </div>
    </body></text></TEI>
    """

    /// The kit's pipeline over a fresh index in `directory`, the fixture volume indexed into it.
    @MainActor
    static func pipeline(in directory: URL) async throws -> IndexingPipeline {
        let volumes = directory.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data(volumeXML.utf8).write(to: volumes.appendingPathComponent("frus1946v06.xml"))
        let dbURL = directory.appendingPathComponent("archival-files.sqlite")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL), databaseURL: dbURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("frus1946v06")
        return pipeline
    }
}

/// A data source for L53's suites: the catalogue's entry for `frus1946v06`, the fixture's index, and no parse, so each
/// document prints its citation where its text would be; no store of the researcher's.
@MainActor
final class ArchivalFilesFixtureSource: CollectionContentDataSource {
    let manifestEntries: [VolumeManifestEntry]
    let indexingPipeline: IndexingPipeline?
    var personMentionStore: PersonMentionStore? { nil }
    var archivalIndexes: ArchivalIndexes { ArchivalIndexes() }

    init(pipeline: IndexingPipeline?) throws {
        manifestEntries = try testManifestEntries().filter { $0.volumeId == "frus1946v06" }
        indexingPipeline = pipeline
    }

    func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? { nil }
    func crossReferenceTargets(volumeId: String, documentId: String) async -> [(volumeId: String, documentId: String)]? { nil }
    func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] { [] }
    func summary(id: UUID) -> GeneratedSummaryExport? { nil }
    func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] { [] }
    func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? { nil }
    func zoteroTags(volumeId: String, documentId: String) -> [String] { [] }
    func userTags() -> [UserTagExport] { [] }
    func tagAssignments() -> [DocumentTagAssignmentExport] { [] }
    func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] { [] }
    func prepareVolumesForExport(_ volumeIds: Set<String>) async {}
    func fetchAbsentFigureImages(_ images: [FigureImageName]) async {}
    func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                           bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] { [:] }
}

// MARK: - L53: Archival Files Cited

/// *Archival Files Cited* (L53; the Collections design's A3, decisions 191, 196 and 253 to 256): the block over its data
/// source (the files, their order and labels, the rows under each, what a clause gives and what it does not), the source
/// the block reads it through (the Archives Visit packet's refinement, J35), its line, and the block through the assembly
/// over an index, whatever the collection prints. The pointers are the index's own rows at version 76, read from a full
/// index on 2026-11-28, each case naming its volume and document; the app's data source end to end is `CollectionTests`'.
@Suite("L53: Archival Files Cited")
@MainActor
struct ArchivalFilesCitedTests {

    /// A pointer as the index stores it.
    static func pointer(_ anchor: String, note: String?, _ raw: String, ordinal: Int = 0, index: Int = 0,
                        lot: String? = nil, lotNorm: String? = nil, repository: String? = "Department of State",
                        collection: String? = nil, fileId: String? = nil, decimalClass: String? = nil,
                        inherited: Bool = false) -> ExternalCitation {
        ExternalCitation(anchor: anchor, repository: repository, collection: collection, lotFile: lot,
                         lotFileNorm: lotNorm, fileId: fileId, inherited: inherited, rawText: raw, noteOrdinal: ordinal,
                         decimalClass: decimalClass, noteLabel: note, citationIndex: index)
    }

    /// Each kind of file, from the documents of the full index that cite it (their rows as stored).
    static let pointers: [String: [ExternalCitation]] = [
        // Two citations of one lot in note 2, worded differently, and one clause in each of notes 3 to 5.
        "frus1952-54v02p1/d41": [
            pointer("lotFile", note: "2", "files, lot 66 D 95, “Record of Actions”", lot: "66 D 95", lotNorm: "66D95"),
            pointer("lotFile", note: "2", "files, lot 66 D 95, “NSC Record of Actions”", index: 1, lot: "66 D 95",
                    lotNorm: "66D95"),
            pointer("lotFile", note: "3", "A copy of this memorandum is in S/S – NSC files, lot 63 D 351, NSC 140 Series",
                    ordinal: 1, lot: "63 D 351", lotNorm: "63D351"),
            pointer("lotFile", note: "4", "A copy of this memorandum is in S/S – NSC files, lot 63 D 351, NSC 140 Series",
                    ordinal: 2, lot: "63 D 351", lotNorm: "63D351"),
        ],
        // Note 1 names the lot twice, word for word.
        "frus1952-54v04/d90": [
            pointer("lotFile", note: "1", "S/S – OCB files, lot 62 D 430, “Rio Conference”", lot: "62 D 430",
                    lotNorm: "62D430"),
            pointer("lotFile", note: "1", "S/S – OCB files, lot 62 D 430, “Rio Conference”", index: 1, lot: "62 D 430",
                    lotNorm: "62D430"),
        ],
        // A library's box, then two Ibid.s that carry it.
        "frus1917-72PubDipv08/d73": [
            pointer("presidentialLibrary", note: "3",
                    "National Archives, Nixon Presidential Materials, NSC Files, Box 293, Agency Files, USIA —Vol",
                    ordinal: 1, repository: "Nixon Presidential Materials", collection: "NSC Files", fileId: "Box 293"),
            pointer("presidentialLibrary", note: "3", "Ibid.", ordinal: 1, index: 1,
                    repository: "Nixon Presidential Materials", collection: "NSC Files", fileId: "Box 293", inherited: true),
            pointer("presidentialLibrary", note: "3", "Ibid.", ordinal: 1, index: 2,
                    repository: "Nixon Presidential Materials", collection: "NSC Files", fileId: "Box 293", inherited: true),
        ],
        "frus1946v06/d474": [
            pointer("centralFileClass", note: "39", "761.00/2–1146", decimalClass: "761.00"),
            pointer("centralFileClass", note: "39", "861.00/2–1246", index: 1, decimalClass: "861.00"),
        ],
        // An Ibid. that names a designator of its own (decision 191).
        "frus1964-68v05/d9": [
            pointer("centralFileClass", note: "2", "Ibid., POL 27 VIET S", decimalClass: "POL 27 VIET S", inherited: true),
        ],
        // Film numbers, one file.
        "frus1977-80v20/d100": [
            pointer("centralForeignPolicyFile", note: "2",
                    "National Archives, RG 59, Central Foreign Policy File, D770366–0499", fileId: "D770366–0499"),
            pointer("centralForeignPolicyFile", note: "3",
                    "National Archives, RG 59, Central Foreign Policy File, D770384–0430", ordinal: 1,
                    fileId: "D770384–0430"),
        ],
    ]

    /// The documents of `pointers`, in a collection order that is not the files' order.
    static let documents: [(volumeId: String, documentId: String)] = [
        ("frus1977-80v20", "d100"), ("frus1952-54v04", "d90"), ("frus1946v06", "d474"), ("frus1952-54v02p1", "d41"),
        ("frus1964-68v05", "d9"), ("frus1917-72PubDipv08", "d73"),
    ]

    @Test("Files run in the order the line names their kinds, then by number or name; each note under its file")
    func byFile() async {
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: Self.documents,
                                                            dataSource: ArchivalFilesBlockSource(pointers: Self.pointers))
        #expect(block.title == "Archival Files Cited")
        let rows = block.rows.map { [$0.text, $0.secondaryText].compactMap { $0 }.joined(separator: " | ") }
        #expect(rows == [
            "Lot 62 D 430",
            "frus1952-54v04 d90, note 1. | S/S – OCB files, lot 62 D 430, “Rio Conference”",
            "Lot 63 D 351",
            "frus1952-54v02p1 d41, note 3. | A copy of this memorandum is in S/S – NSC files, lot 63 D 351, NSC 140 Series",
            "frus1952-54v02p1 d41, note 4. | A copy of this memorandum is in S/S – NSC files, lot 63 D 351, NSC 140 Series",
            "Lot 66 D 95",
            "frus1952-54v02p1 d41, note 2. | files, lot 66 D 95, “Record of Actions”",
            "frus1952-54v02p1 d41, note 2. | files, lot 66 D 95, “NSC Record of Actions”",
            "Nixon Presidential Materials, NSC Files",
            // Its two *Ibid.*s carry a box that the words over them give, so they're no rows of their own (L212).
            "frus1917-72PubDipv08 d73, note 3. | National Archives, Nixon Presidential Materials, NSC Files, Box 293, Agency Files, USIA —Vol",
            "Central Files, 761.00",
            "frus1946v06 d474, note 39. | 761.00/2–1146",
            "Central Files, 861.00",
            "frus1946v06 d474, note 39. | 861.00/2–1246",
            "Central Files, POL 27 VIET S",
            "frus1964-68v05 d9, note 2. | Ibid., POL 27 VIET S",
            "Central Foreign Policy File",
            "frus1977-80v20 d100, note 2. | National Archives, RG 59, Central Foreign Policy File, D770366–0499",
            "frus1977-80v20 d100, note 3. | National Archives, RG 59, Central Foreign Policy File, D770384–0430",
        ], "\(rows)")
        #expect(block.rows.map(\.indentLevel) == [0, 1, 0, 1, 1, 0, 1, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 1])
        #expect(block.rows.allSatisfy { $0.url == nil && $0.linkTargets.isEmpty })
    }

    /// L212: a note that names a file and then says *Ibid.* of it was listed twice under the file, the second time with nothing
    /// after it or with a box number that the first gives. The rows are the full index's own (version 81).
    @Test("A note is listed once under a file, in the editors' words, unless its Ibid. gives a box or film number they don't")
    func aNoteAndItsIbid() async {
        func library(_ note: String, _ raw: String, _ index: Int, box: String? = nil) -> ExternalCitation {
            Self.pointer("presidentialLibrary", note: note, raw, index: index, repository: "Nixon Presidential Materials",
                         collection: "NSC Files", fileId: box, inherited: raw == "Ibid.")
        }
        let source = ArchivalFilesBlockSource(pointers: [
            // frus1969-76v41 d101: the lot, then *Ibid.* with nothing carried.
            "v/d1": [Self.pointer("lotFile", note: "4", "National Archives, RG 59, Records of U. Alexis Johnson, Lot 96D695, Telecons, March–April 1970",
                                  lot: "96D695", lotNorm: "96D695"),
                     Self.pointer("lotFile", note: "4", "Ibid.", index: 1, lot: "96D695", lotNorm: "96D695", inherited: true),
                     // Another note that says *Ibid.* alone keeps its row.
                     Self.pointer("lotFile", note: "5", "Ibid.", ordinal: 1, lot: "96D695", lotNorm: "96D695", inherited: true)],
            // Its *Ibid.* comes first, as in frus1961-63v18 d205; then one with another box, as in frus1969-76v06 d214, whose
            // number begins with the first one's.
            "v/d2": [library("7", "Ibid.", 0), library("7", "Nixon Presidential Materials, NSC Files, Box 101, Vietnam Subject Files", 1, box: "Box 101"),
                     library("7", "Ibid.", 2, box: "Box 101"), library("7", "Ibid.", 3, box: "Box 10")],
        ])
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: [("v", "d1"), ("v", "d2")],
                                                            dataSource: source)
        let rows = block.rows.map { [$0.text, $0.secondaryText].compactMap { $0 }.joined(separator: " | ") }
        #expect(rows == [
            "Lot 96D695",
            "v d1, note 4. | National Archives, RG 59, Records of U. Alexis Johnson, Lot 96D695, Telecons, March–April 1970",
            "v d1, note 5.",
            "Nixon Presidential Materials, NSC Files",
            "v d2, note 7. | Nixon Presidential Materials, NSC Files, Box 101, Vietnam Subject Files",
            "v d2, note 7. | Box 10",
        ], "\(rows)")
    }

    @Test("A row names the note only where the volume printed a number, and the editors' words only where they say more")
    func theRowsUnderAFile() async {
        let source = ArchivalFilesBlockSource(pointers: [
            // The volume printed no number for the note.
            "v/d1": [Self.pointer("lotFile", note: nil,
                                  "Department of State, Atomic Energy Files: Lot 57 D 688, India, Beryl 1955–57",
                                  lot: "57 D 688", lotNorm: "57D688")],
            // A bare Ibid. with nothing carried, and a library's clause that is its label.
            "v/d2": [Self.pointer("centralForeignPolicyFile", note: "4", "Ibid.", inherited: true),
                     Self.pointer("presidentialLibrary", note: " 2 ", "Kennedy Library, President’s Daily Diary",
                                  ordinal: 1, repository: "Kennedy Library", collection: "President’s Daily Diary")],
            // A document the collection does not hold.
            "v/d9": [Self.pointer("lotFile", note: "1", "files, lot 66 D 95", lot: "66 D 95", lotNorm: "66D95")],
        ])
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: [("v", "d1"), ("v", "d2")],
                                                            dataSource: source)
        #expect(block.rows.map(\.text) == ["Lot 57 D 688", "v d1.", "Kennedy Library, President’s Daily Diary",
                                           "v d2, note 2.", "Central Foreign Policy File", "v d2, note 4."],
                "\(block.rows.map(\.text))")
        #expect(block.rows.map(\.secondaryText)
                == [nil, "Department of State, Atomic Energy Files: Lot 57 D 688, India, Beryl 1955–57", nil, nil, nil, nil],
                "\(block.rows.map(\.secondaryText))")
    }

    @Test("A library's collection is one file whatever its case; a lot is keyed as the index keys it")
    func oneFileEachWay() async {
        let source = ArchivalFilesBlockSource(pointers: [
            "v/d1": [Self.pointer("presidentialLibrary", note: "1", "Eisenhower Library, Dulles papers",
                                  repository: "Eisenhower Library", collection: "Dulles papers"),
                     Self.pointer("lotFile", note: "2", "Matthews files, lot 53 D 413", ordinal: 1, lot: "53 D 413",
                                  lotNorm: "53D413")],
            "v/d2": [Self.pointer("presidentialLibrary", note: "5", "Eisenhower Library, Dulles Papers, Telephone Series",
                                  repository: "Eisenhower Library", collection: "Dulles Papers"),
                     Self.pointer("lotFile", note: "6", "Lot 53D413", ordinal: 1, lot: "53D413", lotNorm: "53D413")],
        ])
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: [("v", "d1"), ("v", "d2")],
                                                            dataSource: source)
        #expect(block.rows.map(\.text) == ["Lot 53 D 413", "v d1, note 2.", "v d2, note 6.",
                                           "Eisenhower Library, Dulles papers", "v d1, note 1.", "v d2, note 5."],
                "\(block.rows.map(\.text))")
    }

    @Test("Its line says what the grammar reads, for which years, with or without rows; and it has no layer")
    func theLine() async {
        // The owner’s words from row 1.1's copy pass (answer 368).
        #expect(CollectionGeneratedBlocks.archivalFilesCitedLine == """
            This list names the archival files that the documents’ footnotes cite. They are lot files, presidential \
            library collections, the Department’s central files (by decimal number to 1963, and by subject from 1963 \
            to 1973), and the Central Foreign Policy File (from 1973). A subject file cited without a number, such as \
            POL US–USSR, is not listed. A file is listed wherever a footnote cites it, even when the document itself \
            was printed from that file.
            """)
        #expect(CollectionGeneratedBlockType.archivalFilesCited.coverageLayer == nil)
        let listed = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: Self.documents,
                                                             dataSource: ArchivalFilesBlockSource(pointers: Self.pointers))
        #expect(listed.coverageLine == CollectionGeneratedBlocks.archivalFilesCitedLine)
        let none = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: [("v", "d1")],
                                                           dataSource: ArchivalFilesBlockSource())
        #expect(none.rows.map(\.text) == [CollectionGeneratedBlocks.emptyRowText])
        #expect(none.coverageLine == CollectionGeneratedBlocks.archivalFilesCitedLine)
    }

    @Test("A source without the packet's refinement lists no file, and the blocks' protocol gains no requirement")
    func throughTheRefinement() async {
        // L52's source conforms to the blocks' protocol alone, as every source but the collections' and the packet's.
        let plain = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: Self.documents,
                                                            dataSource: TermsBlockSource())
        #expect(plain.rows.map(\.text) == [CollectionGeneratedBlocks.emptyRowText])
        #expect(plain.coverageLine == CollectionGeneratedBlocks.archivalFilesCitedLine)
    }

    @Test("Through the assembly, over an index: the files print whatever the collection prints of the documents")
    func whateverTheCollectionPrints() async throws {
        try await withResolutionDirectory { dir in
            let source = try ArchivalFilesFixtureSource(pipeline: try await ArchivalFilesFixtures.pipeline(in: dir))
            var texts: [[String]] = []
            for depth in ["full", "summaryOnly", "index"] {
                let collection = Self.collection(depth: depth, footnotes: depth == "full" ? "none" : "all")
                let items = try await DocumentsCitedGapTests.items(collection, source: source)
                let block = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
                    if case .generated(let block) = item, block.type == .archivalFilesCited { return block }
                    return nil
                }.first, "\(depth)")
                texts.append(block.rows.map(\.text))
                #expect(block.coverageLine == CollectionGeneratedBlocks.archivalFilesCitedLine)
            }
            #expect(texts.allSatisfy { $0 == ["Central Files, 761.00", "_FRUS_, 1946, vol. VI, doc. 474, note 39.",
                                              "Central Files, 861.00", "_FRUS_, 1946, vol. VI, doc. 474, note 39.",
                                              "_FRUS_, 1946, vol. VI, doc. 475, note 44."] }, "\(texts)")
        }
    }

    /// d474 and d475 at `depth`, with `footnotes`, and the block after them.
    static func collection(depth: String, footnotes: String) -> CollectionExport {
        let documents = ["d474", "d475"]
        var entries = documents.enumerated().map { position, documentId in
            CollectionEntryExport(id: UUID(), documentId: documentId, volumeId: "frus1946v06", sortOrder: position,
                                  selectedNoteIds: [], kind: CollectionEntryKind.document.rawValue, level: 1)
        }
        entries.append(CollectionEntryExport(id: UUID(), documentId: "", volumeId: "", sortOrder: documents.count,
                                             selectedNoteIds: [], kind: CollectionEntryKind.generated.rawValue, level: 1,
                                             generatedBlockType: CollectionGeneratedBlockType.archivalFilesCited.rawValue))
        return CollectionExport(id: UUID(), name: "Two telegrams", projectIds: [], entries: entries,
                                defaultBodyDepth: depth, footnoteStyle: footnotes, tocStyle: "citation",
                                applyHighlights: false, includeNotes: true, includeWordCloud: false,
                                defaultIncludeHeadnote: false, defaultIncludeRelatedDocuments: false)
    }

    @Test("Its title is a label of the collection's own, its line kept; its source is the volumes' text")
    func wordingAndSources() async {
        #expect(CollectionWording.Label.archivalFilesCited.appWord == "Archival Files Cited")
        #expect(CollectionWording.Label.archivalFilesCited.blockType == .archivalFilesCited)
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalFilesCited, documents: Self.documents,
                                                            dataSource: ArchivalFilesBlockSource(pointers: Self.pointers))
        #expect([CollectionExportItem.generated(block)].provenanceSources == [.frusText])
        var options = CollectionExportOptions()
        options.wording = CollectionWording(json: CollectionWording.updating(nil, label: .archivalFilesCited,
                                                                             with: "Unprinted Material Cited"))
        let worded = CollectionContentAssembly.worded(block, options: options)
        #expect(worded.title == "Unprinted Material Cited")
        #expect(worded.coverageLine == CollectionGeneratedBlocks.archivalFilesCitedLine)
        #expect(CollectionGeneratedBlockType.archivalFilesCited.systemImage == "archivebox.circle")
        #expect(CollectionGeneratedBlockType.archivalFilesCited.defaultPosition == .backMatter)
        #expect(CollectionGeneratedBlockType.archivalFilesCited.listsMembership)
    }
}

/// A blocks' data source for L53's suites, conforming to the Archives Visit packet's refinement as the collections' own
/// does: the pointers given, by `"volumeId/documentId"`, and a short form that names the volume and the id.
@MainActor
struct ArchivalFilesBlockSource: TripPacketReferenceDataSource {
    var pointers: [String: [ExternalCitation]] = [:]

    func externalCitations(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: [ExternalCitation]] {
        let keys = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return pointers.filter { keys.contains($0.key) }
    }

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId)/\(documentId)"
    }

    func shortCitation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId) \(documentId)."
    }

    func documentNumbers(for documents: [(volumeId: String, documentId: String)]) async -> [String: String] { [:] }
    func dateMetadata(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: DocumentDateMetadata] { [:] }
    func documentSources(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.SourceRecord] { [] }
    func archivalResolution(recordGroup: String?, lotFile: String?) -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.PersonMention] { [] }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

// MARK: - L54: three of 1.0's blocks, shown first

/// L54's defects, shown first (decision 183), in the three blocks the owner took with no switch (decision 171; the
/// Collections design's A8, A10 and A11):
/// - **Sources & Archives makes each central file a group of its own** (A8): Run 1 of Wave 6 prep read eight groups of
///   one document in 1.0's preview for the eight telegrams of `frus1946v06`, four of them in 861.00. Here d473 and d475,
///   both 861.00, and three telegrams of `frus1945v05` in 860C.01, two of them in one file.
/// - **The Bibliography cites each document in full** (A10), so documents of one volume are entries that differ in their
///   last number, and none says the pages it is printed on.
/// - **The Chronology has no heading where the presidency changes** (A11): Roosevelt's telegram of 11 April 1945, the
///   Secretary's of 2 p.m. on 12 April, and Truman's of the 13th run on in one list.
///
/// The documents are the volumes' own TEI, trimmed to each one's source line, heading, opener and first words, with the
/// page breaks around them, indexed by the kit's pipeline (the corpus at `216cdb764`). The fixture's source passes only
/// what 1.0's data source protocol asks, so the suite runs on the commit before L54 and shows each defect there.
///
/// Version history:
///   1.0 — L54 (#2066): initial implementation
///   1.1 — FRUS Explorer Light's S32a: the Chronology's heading test runs where the host writes the app's long date, and
///          is skipped on Linux with its reason, which the web edition's CI names
///   1.2 — L168: the telegram of 2 p.m. on 12 April 1945 is under Roosevelt, where the day had a heading of its own. No
///          heading writes a date now, so the test runs on every host
@Suite("L54: Sources & Archives, the Bibliography and the Chronology, shown first")
@MainActor
struct ThreeBlocksGapTests {

    /// The seven documents, in collection order, with the three blocks after them.
    static var collection: CollectionExport {
        DocumentsCitedGapTests.collection(
            [("frus1945v05", "d173"), ("frus1945v05", "d174"), ("frus1945v05", "d175"), ("frus1945v05", "d176"),
             ("frus1946v06", "d470"), ("frus1946v06", "d473"), ("frus1946v06", "d475")],
            blocks: ["archivalSources", "bibliography", "chronology"])
    }

    @Test("Sources & Archives groups the central files by class, each document with its own file number")
    func sourcesByClass() async throws {
        try await withResolutionDirectory { dir in
            let html = try await AbbreviationsTermsGapTests.page(Self.collection,
                                                                source: try await ThreeBlocksFixtures.source(in: dir))
            let rows = try #require(DocumentsCitedGapTests.rows(ofBlock: "archivalSources", in: html))
            let soviet = try #require(rows.firstIndex { $0.indent == 0 && $0.text.hasPrefix("Central Files, 861.00, RG 59") },
                                      "no group of the class 861.00: \(rows)")
            // Each document's volume by its short form since L193 (the owner's answer 1048), where it was the volume's id.
            #expect(rows[soviet + 1].text == "Document 473 (1946, vol. VI) 861.00/2–846", "\(rows)")
            #expect(rows[soviet + 2].text == "Document 475 (1946, vol. VI) 861.00/2–2246", "\(rows)")
            let polish = try #require(rows.firstIndex { $0.indent == 0 && $0.text.hasPrefix("Central Files, 860C.01, RG 59") },
                                      "no group of the class 860C.01: \(rows)")
            #expect(rows[(polish + 1)...(polish + 3)].map(\.text) == [
                "Document 174 (1945, vol. V) 860C.01/4–1045",
                "Document 175 (1945, vol. V) 860C.01/4–1345",
                "Document 176 (1945, vol. V) 860C.01/4–1345",
            ], "\(rows)")
            // d470's file, whose class the index did not read until version 77 (#2079: 811.20200(D) has a qualifier
            // the class grammar refused, where it read the spaced 811.20200 (D)), is under its class now, its row naming
            // its file number, where L54 left it a group of its own, named by its number.
            let telegram = try #require(rows.firstIndex { $0.indent == 0 && $0.text.hasPrefix("Central Files, 811.20200, RG 59") },
                                        "no group of the class 811.20200: \(rows)")
            #expect(rows[telegram + 1].text == "Document 470 (1946, vol. VI) 811.20200(D)/2–546", "\(rows)")
            #expect(!rows.contains { $0.text.hasPrefix("Central Files, 811.20200(D)") }, "\(rows)")
        }
    }

    @Test("The Bibliography cites each volume once, its documents under it with the pages each is printed on")
    func bibliographyByVolume() async throws {
        try await withResolutionDirectory { dir in
            let html = try await AbbreviationsTermsGapTests.page(Self.collection,
                                                                source: try await ThreeBlocksFixtures.source(in: dir))
            let rows = try #require(DocumentsCitedGapTests.rows(ofBlock: "bibliography", in: html))
            #expect(rows.map(\.indent) == [0, 1, 1, 1, 1, 0, 1, 1, 1], "\(rows)")
            #expect(rows.count == 9 && rows[0].text.hasSuffix("(Washington, D.C.: Government Printing Office, 1969).")
                    && rows[0].text.contains("1945, Europe, Volume V"), "\(rows)")
            #expect(rows.count == 9 && rows[5].text.contains("1946, Eastern Europe, The Soviet Union, Volume VI"), "\(rows)")
            #expect(rows.filter { $0.indent == 1 }.map(\.text) == [
                "Document 173, p. 210", "Document 174, p. 210", "Document 175, p. 211", "Document 176, pp. 211–212",
                "Document 470, p. 689", "Document 473, pp. 692–694", "Document 475, pp. 696–709",
            ], "\(rows)")
        }
    }

    @Test("The Chronology heads each president's documents, and puts the telegram of 2 p.m. on April 12, 1945 under Roosevelt")
    func chronologyByAdministration() async throws {
        try await withResolutionDirectory { dir in
            let html = try await AbbreviationsTermsGapTests.page(Self.collection,
                                                                source: try await ThreeBlocksFixtures.source(in: dir))
            let rows = try #require(DocumentsCitedGapTests.rows(ofBlock: "chronology", in: html))
            // Until L168 the day had a heading of its own between the two, "April 12, 1945: from Franklin D. Roosevelt to
            // Harry S. Truman".
            #expect(rows.filter { $0.indent == 0 }.map(\.text)
                    == ["Franklin D. Roosevelt, 1933–1945", "Harry S. Truman, 1945–1953"], "\(rows)")
            #expect(rows.map(\.indent) == [0, 1, 1, 0, 1, 1, 1, 1, 1], "\(rows)")
            // The owner's words, from row 1.1's copy pass (answer 370) and L168 (answer 743).
            #expect(html.contains("FRUS Explorer lists each document under the president in office on the first day "
                                  + "it is dated. A document dated on the day the presidency changed, or to a span of a "
                                  + "month or less that includes it, goes under the president in office when it was written. "
                                  + "If the document does not show when that was, it goes under the president who held "
                                  + "office for most of that working day or span."),
                    "the page does not say how they fall")
        }
    }
}

/// L54's fixture: four documents of `frus1945v05`, the volume's d173 to d176 (Roosevelt's telegram to Churchill of 11
/// April 1945, the Secretary of State's to Schoenfeld of 2 p.m. on 12 April, and Truman's two to Churchill of the 13th),
/// and three of `frus1946v06` (d470, d473 and d475), each trimmed to its source line, heading, opener and first words,
/// with the page breaks the volumes print around them, so the index places each on its pages as a full index at version
/// 76 does (read 2026-11-28: d173 and d174 on p. 210, d175 on 211, d176 on 211–212; d470 on 689, d473 on 692–694, d475 on
/// 696–709).
enum ThreeBlocksFixtures {

    static let europe = """
    <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
    <pb n="210" xml:id="pg_210"/>
    <div frus:doc-dateTime-max="1945-04-11T23:59:59-05:00" frus:doc-dateTime-min="1945-04-11T00:00:00-05:00" n="173" subtype="historical-document" type="document" xml:id="d173">
      <head><hi rend="italic">President <persName type="from">Roosevelt</persName> to the British Prime Minister</hi> (<persName type="to"><hi rend="italic">Churchill</hi></persName>)<note n="12" type="source" xml:id="d173fn12">Copy of telegram obtained from the Franklin D. Roosevelt Library, Hyde Park, N.Y.</note></head>
      <opener><dateline rendition="#right">[<placeName><hi rend="smallcaps">Warm Springs, Georgia</hi></placeName>,] <date calendar="gregorian" when="1945-04-11">April 11, 1945</date>.</dateline></opener>
      <p>742. Your 944. I would minimize the general Soviet problem as much as possible.</p>
    </div>
    <div frus:doc-dateTime-max="1945-04-12T13:00:00-05:00" frus:doc-dateTime-min="1945-04-12T13:00:00-05:00" n="174" subtype="historical-document" type="document" xml:id="d174">
      <note rend="inline" type="source">860C.01/4–1045: Telegram</note>
      <head><hi rend="italic">The <gloss type="from">Secretary of State</gloss> to the Chargé to the Polish Government in Exile</hi> (<persName type="to"><hi rend="italic">Schoenfeld</hi></persName>), <hi rend="italic">at London</hi></head>
      <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">Washington</hi></placeName>, <date calendar="gregorian" when="1945-04-12T14:00:00-04:00">April 12, 1945—2 p.m.</date></dateline></opener>
      <p>Poles 10. Ambassador Harriman has been informed of the concern felt in London Polish circles.</p>
    </div>
    <pb n="211" xml:id="pg_211"/>
    <div frus:doc-dateTime-max="1945-04-13T23:59:59-05:00" frus:doc-dateTime-min="1945-04-13T00:00:00-05:00" n="175" subtype="historical-document" type="document" xml:id="d175">
      <note rend="inline" type="source">860C.01/4–1345: Telegram</note>
      <head><hi rend="italic">President <persName type="from">Truman</persName> to the British Prime Minister</hi> (<persName type="to"><hi rend="italic">Churchill</hi></persName>)</head>
      <opener><dateline rendition="#right">[<placeName><hi rend="smallcaps">Washington</hi></placeName>,] <date calendar="gregorian" when="1945-04-13">April 13, 1945</date>.</dateline></opener>
      <p>[1.] I am grateful for your message of sympathy.</p>
    </div>
    <div frus:doc-dateTime-max="1945-04-13T15:30:00-05:00" frus:doc-dateTime-min="1945-04-13T15:30:00-05:00" n="176" subtype="historical-document" type="document" xml:id="d176">
      <note rend="inline" type="source">860C.01/4–1345: Telegram</note>
      <head><hi rend="italic">President <persName type="from">Truman</persName> to the British Prime Minister</hi> (<persName type="to"><hi rend="italic">Churchill</hi></persName>)</head>
      <opener><dateline rendition="#right">[<placeName><hi rend="smallcaps">Washington</hi></placeName>,] <date calendar="gregorian" when="1945-04-13T16:30:00-04:00">April 13, 1945—4:30 p.m.</date></dateline></opener>
      <p>[2.] Stalin’s replies to you and to President Roosevelt make our next step of the greatest importance. I have very much in mind your observations on the <pb n="212" xml:id="pg_212"/> danger of protracted negotiations.</p>
    </div>
    </body></text></TEI>
    """

    static let sovietUnion = """
    <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
    <pb n="689" xml:id="pg_689"/>
    <div frus:doc-dateTime-max="1946-02-05T11:00:00-05:00" frus:doc-dateTime-min="1946-02-05T11:00:00-05:00" n="470" subtype="historical-document" type="document" xml:id="d470">
      <note rend="inline" type="source">811.20200(D)/2–546: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">Moscow</hi></placeName>, <date calendar="gregorian" when="1946-02-05T19:00:00+03:00">February 5, 1946—7 p.m.</date><lb/>[Received February 5—4:56 p.m.]</dateline></opener>
      <p>351. Confidential for Benton.</p>
    </div>
    <pb n="692" xml:id="pg_692"/>
    <div frus:doc-dateTime-max="1946-02-08T11:00:00-05:00" frus:doc-dateTime-min="1946-02-08T11:00:00-05:00" n="473" subtype="historical-document" type="document" xml:id="d473">
      <note rend="inline" type="source">861.00/2–846: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">Moscow</hi></placeName>, <date calendar="gregorian" when="1946-02-08T19:00:00+03:00">February 8, 1946—7 p.m.</date><lb/>[Received February 9—9:20 p.m.]</dateline></opener>
      <p>378. Sunday February 10 day fixed for elections to new Supreme Soviet of USSR.</p>
      <pb n="693" xml:id="pg_693"/>
      <p>In order that this event may appear in proper perspective.</p>
      <pb n="694" xml:id="pg_694"/>
      <p>Kennan</p>
    </div>
    <pb n="696" xml:id="pg_696"/>
    <div frus:doc-dateTime-max="1946-02-22T13:00:00-05:00" frus:doc-dateTime-min="1946-02-22T13:00:00-05:00" n="475" subtype="historical-document" type="document" xml:id="d475">
      <note rend="inline" type="source">861.00/2–2246: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">Moscow</hi></placeName>, <date calendar="gregorian" when="1946-02-22T21:00:00+03:00">February 22, 1946—9 p.m.</date><lb/>[Received February 22—3:52 p.m.]</dateline></opener>
      <p>511. Answer to Dept’s 284, Feb 3 involves questions so intricate.</p>
      <pb n="709" xml:id="pg_709"/>
      <p>Kennan</p>
    </div>
    </body></text></TEI>
    """

    /// The fixture's source over a fresh index in `directory`, both volumes indexed into it, `europe` standing in for
    /// `frus1945v05` where a case changes it (L168).
    @MainActor
    static func source(in directory: URL, europe: String = europe) async throws -> ThreeBlocksFixtureSource {
        let volumes = directory.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data(europe.utf8).write(to: volumes.appendingPathComponent("frus1945v05.xml"))
        try Data(sovietUnion.utf8).write(to: volumes.appendingPathComponent("frus1946v06.xml"))
        let dbURL = directory.appendingPathComponent("three-blocks.sqlite")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL), databaseURL: dbURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("frus1945v05")
        try await pipeline.indexVolume("frus1946v06")
        let administrations = try #require(appBundledURL(forResource: "administration-profiles-index",
                                                          withExtension: "json"))
        let source = try ThreeBlocksFixtureSource(
            pipeline: pipeline, pages: try PageRangeStore(databaseURL: dbURL),
            administrationProfiles: try JSONDecoder().decode(AdministrationProfilesIndex.self,
                                                             from: Data(contentsOf: administrations)))
        source.presidentialHandovers = try PresidentialHandoversTests.bundled()
        return source
    }
}

/// A data source for L54's suites: the catalogue's entries for the two volumes, the fixture's index and its pages, and the
/// bundled administrations; no parse, so each document prints its citation where its text would be; no store of the
/// researcher's. It declares the pages and the administrations as members of its own, which L54's protocol reads, and
/// passes the bundled archival indexes where `archivalIndexes` is set, so the gap suite compiles before L54 and shows
/// each defect there.
@MainActor
final class ThreeBlocksFixtureSource: CollectionContentDataSource {
    let manifestEntries: [VolumeManifestEntry]
    let indexingPipeline: IndexingPipeline?
    let pages: PageRangeStore
    let administrationProfiles: AdministrationProfilesIndex?
    /// The bundled list of the days two presidents share (L168), which `ThreeBlocksFixtures.source(in:)` passes.
    var presidentialHandovers: PresidentialHandovers?
    /// The volumes a document's parse is read from, where the case has one read (L168): its folder and its files' names.
    var parsesVolumesIn: URL?
    var personMentionStore: PersonMentionStore? { nil }
    var archivalIndexes = ArchivalIndexes()

    init(pipeline: IndexingPipeline?, pages: PageRangeStore, administrationProfiles: AdministrationProfilesIndex?) throws {
        manifestEntries = try testManifestEntries().filter { ["frus1945v05", "frus1946v06"].contains($0.volumeId) }
        indexingPipeline = pipeline
        self.pages = pages
        self.administrationProfiles = administrationProfiles
    }

    /// Each document's pages, from the fixture's page store, one document at a time.
    func printedPages(for documents: [(volumeId: String, documentId: String)]) async -> [String: ClosedRange<Int>] {
        var found: [String: ClosedRange<Int>] = [:]
        for document in documents {
            if let range = try? await pages.printedPages(forDocument: document.documentId, inVolume: document.volumeId) {
                found["\(document.volumeId)/\(document.documentId)"] = range
            }
        }
        return found
    }

    func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? {
        guard let folder = parsesVolumesIn else { return nil }
        return try? await FRUSDocumentParser().parseDocument(
            documentId: documentId, volumeURL: folder.appendingPathComponent("\(volumeId).xml"))
    }
    func crossReferenceTargets(volumeId: String, documentId: String) async -> [(volumeId: String, documentId: String)]? { nil }
    func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] { [] }
    func summary(id: UUID) -> GeneratedSummaryExport? { nil }
    func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] { [] }
    func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? { nil }
    func zoteroTags(volumeId: String, documentId: String) -> [String] { [] }
    func userTags() -> [UserTagExport] { [] }
    func tagAssignments() -> [DocumentTagAssignmentExport] { [] }
    func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] { [] }
    func prepareVolumesForExport(_ volumeIds: Set<String>) async {}
    func fetchAbsentFigureImages(_ images: [FigureImageName]) async {}
    func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                           bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] { [:] }
}

// MARK: - L54: the three blocks

/// The three blocks L54 changes (the Collections design's A8, A10 and A11; decision 171), each rule over a blocks' data
/// source that holds what the case needs, with the bundled label tables, scans and administrations where a rule reads
/// them; the app's data source end to end is `CollectionTests`'.
@Suite("L54: Sources & Archives by file class, the Bibliography by volume, the Chronology by administration")
@MainActor
struct ThreeBlocksTests {

    typealias Record = CollectionGeneratedBlocks.SourceRecord

    /// A decimal or subject-numeric note's record, as the index stores one: Department of State, RG 59, the file number
    /// as its series, the era and the class.
    static func central(_ document: String, _ file: String, class cls: String?, era: String = "decimal",
                        volume: String = "v1", repository: String = "Department of State") -> Record {
        Record(volumeId: volume, documentId: document, repository: repository, recordGroup: "59", lotFile: nil,
               seriesName: file, rawText: "\(file): Telegram", citationEra: era, decimalClass: cls)
    }

    static func day(_ iso: String) -> DocumentDateMetadata {
        DocumentDateMetadata(dateISO: iso, dateISOMax: nil, precision: .day, certainty: nil)
    }

    /// The bundled label tables, scans and central-files index, as the app passes them for a collection.
    static func bundledIndexes() throws -> ArchivalIndexes {
        func decoded<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
            try JSONDecoder().decode(T.self, from: Data(contentsOf: try #require(
                appBundledURL(forResource: name, withExtension: "json"))))
        }
        return ArchivalIndexes(
            centralFiles: try decoded("central-files-index", as: CentralFilesIndex.self),
            decimalClassLabels: try decoded("decimal-class-labels", as: DecimalClassLabelTable.self),
            subjectNumericLabels: try decoded("subject-numeric-labels", as: SubjectNumericLabelTable.self),
            digitizedRanges: try decoded("digitized-ranges-index", as: DigitizedRangeIndex.self),
            rollScans: try decoded("roll-scans-index", as: RollScansIndex.self))
    }

    /// The bundled administrations.
    static func administrations() throws -> [AdministrationProfile] {
        let url = try #require(appBundledURL(forResource: "administration-profiles-index", withExtension: "json"))
        return try JSONDecoder().decode(AdministrationProfilesIndex.self, from: Data(contentsOf: url)).administrations
    }

    // MARK: Sources & Archives

    @Test("A central file groups by its class, and by the classification of its year across 1 January 1950")
    func classAndClassification() async throws {
        var source = ThreeBlocksBlockSource()
        source.indexes = try Self.bundledIndexes()
        // 761.00 in 1946 and in 1952 is two files (J47); the two 861.00 notes of 1946 are one class.
        source.sources = [Self.central("d1", "761.00/2–1146", class: "761.00"),
                          Self.central("d2", "861.00/2–846", class: "861.00"),
                          Self.central("d3", "761.00/1–452", class: "761.00"),
                          Self.central("d4", "861.00/2–2246", class: "861.00")]
        source.dates = ["v1/d1": Self.day("1946-02-11"), "v1/d2": Self.day("1946-02-08"),
                        "v1/d3": Self.day("1952-01-04"), "v1/d4": Self.day("1946-02-22")]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3"), ("v1", "d4")], dataSource: source)
        #expect(block.rows.map(\.text) == [
            "Central Files, 761.00, RG 59", "Document 1",
            "Central Files, 761.00, RG 59", "Document 3",
            "Central Files, 861.00, RG 59", "Document 2", "Document 4",
        ], "\(block.rows.map(\.text))")
        #expect(block.rows.map(\.indentLevel) == [0, 1, 0, 1, 0, 1, 1])
        // Each group says the classification it was read in, and the class in words where the table can say it.
        #expect(block.rows[0].secondaryText == "Union of Soviet Socialist Republics and The World (classification of 1910–1949)")
        #expect(block.rows[2].secondaryText == "Union of Soviet Socialist Republics — Political affairs (classification of 1950–1963)")
        #expect(block.rows[4].secondaryText
                == "Union of Soviet Socialist Republics — Political affairs (classification of 1910–1949)")
        // A document's row names its own file number.
        #expect(block.rows[5].secondaryText == "861.00/2–846" && block.rows[6].secondaryText == "861.00/2–2246")
    }

    /// The files of 1950 to 1963 had their country alone here, or no words at all, until row L215 (the owner's answer 1113).
    @Test("A file of 1950 to 1963 is named in words: a conference, a base abroad, one country's file, and two that only the manual of their own years reads so (L215)")
    func filesOfTheFiftiesInWords() async throws {
        var source = ThreeBlocksBlockSource()
        source.indexes = try Self.bundledIndexes()
        source.sources = [Self.central("d1", "974.7301/7–2756", class: "974.7301"), Self.central("d2", "795.00/6–2550", class: "795.00"),
                          Self.central("d3", "396.1–GE/5–854", class: "396.1-GE"), Self.central("d4", "711.56396/3–1556", class: "711.56396"),
                          Self.central("d5", "795.00/11–1052", class: "795.00"),
                          // `frus1952-54v01p1/d42`. From 1955 the number is the free entry of officials' goods.
                          Self.central("d6", "411.0031/2–2553", class: "411.0031")]
        source.dates = ["v1/d1": Self.day("1956-07-27"), "v1/d2": Self.day("1950-06-25"), "v1/d3": Self.day("1954-05-08"),
                        "v1/d4": Self.day("1956-03-15"), "v1/d5": Self.day("1952-11-10"), "v1/d6": Self.day("1953-02-25")]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: (1...6).map { ("v1", "d\($0)") }, dataSource: source)
        let files = block.rows.filter { $0.indentLevel == 0 }
        #expect(files.map(\.text) == ["Central Files, 396.1-GE, RG 59", "Central Files, 411.0031, RG 59", "Central Files, 711.56396, RG 59",
                                      "Central Files, 795.00, RG 59", "Central Files, 974.7301, RG 59"])
        #expect(files.map(\.secondaryText) == [
            "International conferences at Geneva (classification of 1950–1963)", "United States and The World — Trade relations (classification of 1950–1963)",
            "United States — Bases in the Philippines (classification of 1950–1963)", "Korea — Political affairs (classification of 1950–1963)",
            "Egypt — Rivers and canals (classification of 1950–1963)",
        ])
    }

    @Test("A subject file is one class across the handbooks; the Foreign Policy File is one file; a class-less file stands alone")
    func subjectForeignPolicyAndClassless() async throws {
        var source = ThreeBlocksBlockSource()
        source.indexes = try Self.bundledIndexes()
        source.sources = [
            Self.central("d1", "POL 27 VIET S", class: "POL 27 VIET S", era: "subject_numeric", repository: "National Archives"),
            Self.central("d2", "POL 27 VIET S", class: "POL 27 VIET S", era: "subject_numeric"),
            Self.central("d3", "D750123–0456", class: nil, era: "cfpf"),
            Self.central("d4", "P750045–1234", class: nil, era: "cfpf"),
            // A Numerical File case number, which keeps no class (#2079; until index version 77 the example here was
            // d470's 811.20200(D)/2–546, whose class 77 reads).
            Self.central("d5", "5727/165", class: nil),
        ]
        source.dates = ["v1/d1": Self.day("1963-11-02"), "v1/d2": Self.day("1965-03-08")]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: (1...5).map { ("v1", "d\($0)") }, dataSource: source)
        #expect(block.rows.map(\.text) == [
            "Central Files, 5727/165, RG 59", "Document 5",
            "Central Files, POL 27 VIET S, RG 59", "Document 1", "Document 2",
            "Central Foreign Policy File, RG 59", "Document 3", "Document 4",
        ], "\(block.rows.map(\.text))")
        // Across 1963 and 1965 the subject reads where both handbooks print the same words (decision 68), with no
        // classification after it; the Foreign Policy File's rows carry their film numbers; a class-less file's row none.
        #expect(block.rows[2].secondaryText == "Vietnam, South — MILITARY OPERATIONS", "\(block.rows[2])")
        #expect(block.rows[6].secondaryText == "D750123–0456" && block.rows[7].secondaryText == "P750045–1234")
        #expect(block.rows[0].secondaryText == nil && block.rows[1].secondaryText == nil)
    }

    @Test("A note the index did not read as a central file keeps 1.0's group, though it stores a class")
    func libraryNoteKeepsItsGroup() async throws {
        var source = ThreeBlocksBlockSource()
        // A library's note that names a central file in a later sentence: the index stores the class, `structured`.
        source.sources = [Record(volumeId: "v1", documentId: "d1", repository: "Johnson Library", recordGroup: nil,
                                 lotFile: nil, seriesName: "National Security File, Country File, Spain",
                                 rawText: "Johnson Library, … RG 59, Central Files 1964-66, POL 7 SP.",
                                 citationEra: "structured", decimalClass: "POL 7 SP")]
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalSources, documents: [("v1", "d1")],
                                                            dataSource: source)
        #expect(block.rows.map(\.text) == ["National Security File, Country File, Spain, Johnson Library", "Document 1"])
    }

    @Test("A scan is the document's link, with the caveat of its route: a roll of the Numerical File, a range of the decimal file")
    func scans() async throws {
        var source = ThreeBlocksBlockSource()
        let indexes = try Self.bundledIndexes()
        source.indexes = indexes
        source.sources = [Self.central("d1", "5727/165", class: nil),
                          Self.central("d2", "763.72/1476", class: "763.72"),
                          Self.central("d3", "763.72/2–1446", class: "763.72")]
        source.dates = ["v1/d1": Self.day("1908-05-02"), "v1/d2": Self.day("1915-01-20"), "v1/d3": Self.day("1946-02-14")]
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalSources,
                                                            documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3")],
                                                            dataSource: source)
        let rolls = try #require(indexes.centralFiles?.numericalFile.rolls(forFileNumber: "5727/165"))
        let roll = try #require(rolls.first, "the bundled index holds no roll for case 5727")
        let one = try #require(block.rows.first { $0.text == "Document 1" })
        #expect(one.url == indexes.rollScans?.scan(forNaId: roll.naId)?.rollPDFURL?.absoluteString ?? roll.catalogURL)
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9).
        #expect(one.secondaryText?.hasPrefix("This is the scan of the entire microfilm roll that holds the case") == true,
                "\(one)")
        let two = try #require(block.rows.first { $0.text == "Document 2" })
        guard case .multipleRanges(let ranges) = try #require(indexes.digitizedRanges).match(decimalClass: "763.72", serial: 1476)
        else { Issue.record("763.72/1476 is in more than one range in the bundled index"); return }
        #expect(two.url == (ranges[0].rollPDFURL ?? ranges[0].catalogURL)?.absoluteString)
        #expect(two.secondaryText == "763.72/1476. " + SourceExplorerPanels.scanCaveat
                + " The link is the narrowest of the \(ranges.count) scanned ranges that contain it.", "\(two)")
        // A date-form number has no serial: its month is never read as one.
        let three = try #require(block.rows.first { $0.text == "Document 3" })
        #expect(three.url == nil && three.secondaryText == "763.72/2–1446", "\(three)")
    }

    // MARK: The Bibliography

    @Test("The Bibliography cites a volume once, linked, and its documents under it in the style's words, with their pages")
    func bibliography() async throws {
        var source = ThreeBlocksBlockSource()
        source.volumeEntries = ["frus1946v06": "The volume's entry."]
        source.pages = ["frus1946v06/d475": 696...709, "frus1946v06/d470": 689...689]
        source.numbers = ["frus1945Berlinv02/d710a-1": "[Unnumbered document following Document 710 (#1)]"]
        let documents: [(volumeId: String, documentId: String)] =
            [("frus1946v06", "d475"), ("frus1945Berlinv02", "d710a-1"), ("frus1946v06", "d470"), ("frus1946v06", "d475")]
        let block = await CollectionGeneratedBlocks.resolve(type: .bibliography, documents: documents, dataSource: source)
        // Series order, each document once: a volume the source cannot cite is named by its short form, and not linked.
        #expect(block.rows.map(\.text) == ["frus1945Berlinv02", "Unnumbered (d710a-1)",
                                           "The volume's entry.", "Document 470, p. 689", "Document 475, pp. 696–709"],
                "\(block.rows.map(\.text))")
        #expect(block.rows.map(\.indentLevel) == [0, 1, 0, 1, 1])
        #expect(block.rows[0].url == nil)
        #expect(block.rows[2].url == "https://history.state.gov/historicaldocuments/frus1946v06")
        source.style = .chicago
        let chicago = await CollectionGeneratedBlocks.resolve(type: .bibliography, documents: documents, dataSource: source)
        #expect(chicago.rows.map(\.text).suffix(2) == ["doc. 470, p. 689", "doc. 475, pp. 696–709"])
    }

    @Test("The assembly's entry is the formatter's volume form in the collection's style")
    func bibliographyThroughTheAssembly() async throws {
        try await withResolutionDirectory { dir in
            let source = try await ThreeBlocksFixtures.source(in: dir)
            var collection = DocumentsCitedGapTests.collection([("frus1946v06", "d475")], blocks: ["bibliography"])
            collection.citationStyle = CitationStyle.chicago.rawValue
            let items = try await DocumentsCitedGapTests.items(collection, source: source)
            let block = try #require(items.compactMap { item -> CollectionGeneratedBlock? in
                if case .generated(let block) = item { return block } else { return nil }
            }.first)
            let entry = try #require(testManifestEntries().first { $0.volumeId == "frus1946v06" })
            #expect(block.rows.map(\.text) == [
                CitationItalics.underscored(ChicagoCitationFormatter().formatVolume(FRUSVolumeMetadata(entry))),
                "doc. 475, pp. 696–709",
            ], "\(block.rows.map(\.text))")
            #expect(block.rows[0].text.hasPrefix("Gleason, S. Everett, ed. _Foreign Relations of the United States, 1946_. "
                                                 + "Vol. 6, _Eastern Europe, The Soviet Union_, edited by Rogers P. Churchill "
                                                 + "and William Slany."), "\(block.rows[0].text)")
        }
    }

    // MARK: The Chronology

    @Test("Under one president the Chronology prints as it did: no heading, no line")
    func onePresident() async throws {
        var source = ThreeBlocksBlockSource()
        source.terms = try Self.administrations()
        source.dates = ["v1/d1": Self.day("1946-02-08"), "v1/d2": Self.day("1946-02-22")]
        let block = await CollectionGeneratedBlocks.resolve(type: .chronology, documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3")],
                                                            dataSource: source, locale: Locale(identifier: "en_US"))
        #expect(block.rows.map(\.text) == ["February 8, 1946", "February 22, 1946", "Undated", "v1 d3."])
        #expect(block.rows.map(\.indentLevel) == [0, 0, 0, 1])
        #expect(block.coverageLine == nil)
    }

    @Test("Across presidents a heading opens each one's documents, and the days before Lincoln have one too")
    func acrossPresidents() async throws {
        var source = ThreeBlocksBlockSource()
        source.terms = try Self.administrations()
        source.handovers = try PresidentialHandoversTests.bundled()
        // A range from March 1881 into September falls under its first day; 19 September 1881, the day Garfield died, is
        // his, since he lived past its working day and d4 prints no hour; and a document of 1860 is before the first term
        // the app holds.
        source.dates = [
            "v1/d1": Self.day("1860-12-01"),
            "v1/d2": DocumentDateMetadata(dateISO: "1881-03-01", dateISOMax: "1881-09-30", precision: .month, certainty: nil),
            "v1/d3": Self.day("1881-07-02"),
            "v1/d4": Self.day("1881-09-19"),
            "v1/d5": Self.day("1881-09-20"),
        ]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology, documents: (1...6).map { ("v1", "d\($0)") }, dataSource: source,
            locale: Locale(identifier: "en_US"))
        #expect(block.rows.filter { $0.indentLevel == 0 }.map(\.text) == [
            "Before March 4, 1861",
            "Rutherford B. Hayes, 1877–1881",
            "James A. Garfield, 1881",
            "Chester A. Arthur, 1881–1885",
            "Undated",
        ], "\(block.rows.map(\.text))")
        #expect(block.rows.map(\.indentLevel) == [0, 1, 0, 1, 0, 1, 1, 0, 1, 0, 1])
        #expect(block.coverageLine == CollectionGeneratedBlocks.chronologyByAdministrationLine(placesSharedDays: true))
    }

    /// The Chronology's rows as a list: a heading, or a document's date and its short form.
    private static func listed(_ block: CollectionGeneratedBlock) -> [String] {
        block.rows.map { row in [row.text, row.secondaryText].compactMap { $0 }.joined(separator: " | ") }
    }

    /// The trap in the order (L168): sorted by date alone, with ties in the collection's order, the Secretary's telegram of
    /// 8 p.m. on 12 April 1945, added first, would print Truman, then Roosevelt, then Truman again.
    @Test("Two documents of one day go under two presidents, each president's together, in whatever order they were added")
    func oneDayTwoPresidents() async throws {
        var source = ThreeBlocksBlockSource()
        source.terms = try Self.administrations()
        source.handovers = try PresidentialHandoversTests.bundled()
        source.dates = ["frus1945v05/d973": Self.day("1945-04-12"), "frus1945v05/d174": Self.day("1945-04-12"),
                        "frus1945v05/d175": Self.day("1945-04-13"), "frus1945v05/d173": Self.day("1945-04-11")]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology, documents: ["d973", "d175", "d174", "d173"].map { ("frus1945v05", $0) }, dataSource: source,
            locale: Locale(identifier: "en_US"))
        #expect(Self.listed(block) == [
            "Franklin D. Roosevelt, 1933–1945",
            "April 11, 1945 | frus1945v05 d173.",
            "April 12, 1945 | frus1945v05 d174.",
            "Harry S. Truman, 1945–1953",
            "April 12, 1945 | frus1945v05 d973.",
            "April 13, 1945 | frus1945v05 d175.",
        ])
    }

    /// `frus1969-76ve14p1` d144, printed "August 1974" and stored as 1 to 17 August, is Ford's by the list, so it follows
    /// the documents of Nixon's last week though its first day comes before theirs.
    @Test("A span the list gives to the incoming president follows the outgoing one's documents of later days")
    func aSpanFromBeforeTheChange() async throws {
        var source = ThreeBlocksBlockSource()
        source.terms = try Self.administrations()
        source.handovers = try PresidentialHandoversTests.bundled()
        source.dates = [
            "frus1969-76ve14p1/d144": DocumentDateMetadata(dateISO: "1974-08-01", dateISOMax: "1974-08-17", precision: .month,
                                                           certainty: nil),
            "v1/d2": Self.day("1974-08-02"), "v1/d8": Self.day("1974-08-08"), "v1/d12": Self.day("1974-08-12"),
            // A span of the summer runs longer than a month, so it goes by its first day.
            "v1/d6": DocumentDateMetadata(dateISO: "1974-06-15", dateISOMax: "1974-09-15", precision: .day, certainty: nil),
        ]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology,
            documents: [("frus1969-76ve14p1", "d144"), ("v1", "d12"), ("v1", "d8"), ("v1", "d6"), ("v1", "d2")],
            dataSource: source, locale: Locale(identifier: "en_US"))
        #expect(Self.listed(block) == [
            "Richard M. Nixon, 1969–1974",
            "June 15, 1974 – September 15, 1974 | v1 d6.",
            "August 2, 1974 | v1 d2.",
            "August 8, 1974 | v1 d8.",
            "Gerald R. Ford, 1974–1977",
            "August 1974 | frus1969-76ve14p1 d144.",
            "August 12, 1974 | v1 d12.",
        ])
        #expect(block.coverageLine == CollectionGeneratedBlocks.chronologyByAdministrationLine(placesSharedDays: true))
    }

    /// The index stores a date of one month or one year as that month's or year's first and last days, and the block
    /// printed both, "April 1865 – April 1865", until L168 (the owner's answer 846): 251 documents dated to a month and 44
    /// to a year, in a full index at version 81. The dates are the index's for six documents of FRUS, `frus1862` d578 the
    /// one of its month-dated documents that runs into a second month.
    @Test("A date of one month or one year is printed once, and a span keeps its two ends")
    func aMonthOrAYearIsPrintedOnce() async throws {
        var source = ThreeBlocksBlockSource()
        source.dates = [
            "frus1872p2v2/ch1subch3": DocumentDateMetadata(dateISO: "1857-01-01", dateISOMax: "1865-03-28", precision: .year,
                                                           certainty: nil),
            "frus1861/d1": DocumentDateMetadata(dateISO: "1861-01-01", dateISOMax: "1861-12-31", precision: .year,
                                                certainty: nil),
            "frus1862/d578": DocumentDateMetadata(dateISO: "1862-07-23", dateISOMax: "1862-08-23", precision: .month,
                                                  certainty: nil),
            "frus1865p4/d145": DocumentDateMetadata(dateISO: "1865-04-01", dateISOMax: "1865-04-30", precision: .month,
                                                    certainty: nil),
            "frus1865p4/d899": DocumentDateMetadata(dateISO: "1865-04-09", dateISOMax: "1865-04-15", precision: .day,
                                                    certainty: nil),
            "frus1945v05/d174": Self.day("1945-04-12"),
        ]
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology,
            documents: [("frus1872p2v2", "ch1subch3"), ("frus1861", "d1"), ("frus1862", "d578"), ("frus1865p4", "d145"),
                        ("frus1865p4", "d899"), ("frus1945v05", "d174")],
            dataSource: source, locale: Locale(identifier: "en_US"))
        #expect(block.rows.map(\.text) == [
            "1857 – 1865",
            "1861",
            "July 1862 – August 1862",
            "April 1865",
            "April 9, 1865 – April 15, 1865",
            "April 12, 1945",
        ])
    }

    @Test("The line says how a shared day's document goes only where the block holds one")
    func theLineSaysWhatTheBlockHolds() async throws {
        var source = ThreeBlocksBlockSource()
        source.terms = try Self.administrations()
        source.handovers = try PresidentialHandoversTests.bundled()
        // A document of the day before, one of the day after, and a span longer than a month that includes the day.
        source.dates = ["v1/d1": Self.day("1945-04-11"), "v1/d2": Self.day("1945-04-13"),
                        "v1/d3": DocumentDateMetadata(dateISO: "1945-04-12", dateISOMax: "1945-07-31", precision: .day,
                                                      certainty: nil)]
        @MainActor func line() async -> String? {
            await CollectionGeneratedBlocks.resolve(type: .chronology, documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3")],
                                                    dataSource: source, locale: Locale(identifier: "en_US")).coverageLine
        }
        let byDate = "FRUS Explorer lists each document under the president in office on the first day it is dated."
        #expect(await line() == byDate)
        source.dates["v1/d2"] = Self.day("1945-04-12")
        #expect(await line() == byDate + " A document dated on the day the presidency changed, or to a span of a month or "
                + "less that includes it, goes under the president in office when it was written. If the document does not "
                + "show when that was, it goes under the president who held office for most of that working day or span.")
        // A host that passes no list gives the day to the incoming president, as it is dated, and says no more.
        source.handovers = nil
        #expect(await line() == byDate)
    }

    @Test("The hour is asked only of a document of a shared day that the list lacks, and places it")
    func theHourOfAnUnlistedDocument() async throws {
        var source = ThreeBlocksBlockSource()
        source.terms = try Self.administrations()
        source.handovers = try PresidentialHandoversTests.bundled()
        source.dates = ["frus1945v05/d973": Self.day("1945-04-12"), "v1/d1": Self.day("1945-04-12"),
                        "v1/d2": Self.day("1945-04-12"), "v1/d3": Self.day("1945-03-01"), "v1/d4": Self.day("1945-06-01")]
        // d1 prints 8 p.m., after Roosevelt died. d2 prints no hour, so it goes with most of the working day, which was his.
        source.printed = ["v1/d1": PrintedDate(value: "1945-04-12T20:00:00-04:00", text: "April 12, 1945—8 p.m."),
                          "v1/d2": PrintedDate(value: "1945-04-12", text: "April 12, 1945")]
        let asked = AskedDocuments()
        source.asked = asked
        let block = await CollectionGeneratedBlocks.resolve(
            type: .chronology, documents: [("frus1945v05", "d973"), ("v1", "d1"), ("v1", "d2"), ("v1", "d3"), ("v1", "d4")],
            dataSource: source, locale: Locale(identifier: "en_US"))
        #expect(Self.listed(block) == [
            "Franklin D. Roosevelt, 1933–1945",
            "March 1, 1945 | v1 d3.",
            "April 12, 1945 | v1 d2.",
            "Harry S. Truman, 1945–1953",
            "April 12, 1945 | frus1945v05 d973.",
            "April 12, 1945 | v1 d1.",
            "June 1, 1945 | v1 d4.",
        ])
        #expect(asked.keys == ["v1/d1", "v1/d2"])
    }

    /// End to end: a collection's page, over a volume the list knows nothing of, reads the hour from the document's own
    /// parse. The fixture is `frus1945v05` with the Secretary's telegram of 2 p.m. sent at 8 p.m. under another id.
    @Test("A collection's page reads an unlisted document's hour from its own dateline")
    func thePageReadsTheHour() async throws {
        try await withResolutionDirectory { dir in
            let source = try await ThreeBlocksFixtures.source(in: dir, europe: ThreeBlocksFixtures.europe
                .replacingOccurrences(of: "xml:id=\"d174\"", with: "xml:id=\"d9174\"")
                .replacingOccurrences(of: "1945-04-12T14:00:00-04:00\">April 12, 1945—2 p.m.",
                                      with: "1945-04-12T20:00:00-04:00\">April 12, 1945—8 p.m.")
                .replacingOccurrences(of: "1945-04-12T13:00:00-05:00", with: "1945-04-12T19:00:00-05:00"))
            let collection = DocumentsCitedGapTests.collection(
                [("frus1945v05", "d173"), ("frus1945v05", "d9174"), ("frus1945v05", "d175")], blocks: ["chronology"])
            @MainActor func indents() async throws -> [Int] {
                let html = try await AbbreviationsTermsGapTests.page(collection, source: source)
                return try #require(DocumentsCitedGapTests.rows(ofBlock: "chronology", in: html)).map(\.indent)
            }
            // With no parse to read, the telegram goes with most of the working day, Roosevelt's.
            #expect(try await indents() == [0, 1, 1, 0, 1])
            source.parsesVolumesIn = dir.appendingPathComponent("volumes", isDirectory: true)
            #expect(try await indents() == [0, 1, 0, 1, 1], "8 p.m. was Truman's")
        }
    }

    @Test("The data source's defaults print every block as before: no class, no scan, no volume entry, no heading")
    func defaults() async {
        let source = ArchivalFilesBlockSource()
        #expect(source.citationStyle == .historyAtState)
        #expect(source.volumeCitation(volumeId: "frus1946v06") == nil)
        #expect(await source.printedPages(for: [("frus1946v06", "d475")]).isEmpty)
        #expect(source.archivalIndexes.decimalClassLabels == nil && source.archivalIndexes.digitizedRanges == nil)
        #expect(source.administrations.isEmpty)
        #expect(source.presidentialHandovers == nil)
        #expect(await source.printedDates(for: [("frus1945v05", "d973")]).isEmpty)
    }
}

/// The documents a Chronology asks the hour of (L168), in the order it asks.
@MainActor
final class AskedDocuments {
    var keys: [String] = []
}

/// A blocks' data source for L54's suites: the records, dates, numbers, pages, volume entries, indexes and administrations
/// the case gives, a citation and a short form that name the volume and the id. With them, since L168, the list of the days
/// two presidents share and the hours its documents print.
@MainActor
struct ThreeBlocksBlockSource: CollectionGeneratedBlockDataSource {
    var sources: [CollectionGeneratedBlocks.SourceRecord] = []
    var dates: [String: DocumentDateMetadata] = [:]
    var numbers: [String: String] = [:]
    var pages: [String: ClosedRange<Int>] = [:]
    var volumeEntries: [String: String] = [:]
    var indexes = ArchivalIndexes()
    var terms: [AdministrationProfile] = []
    var handovers: PresidentialHandovers?
    var printed: [String: PrintedDate] = [:]
    var asked: AskedDocuments?
    var style: CitationStyle = .historyAtState

    var presidentialHandovers: PresidentialHandovers? { handovers }
    func printedDates(for documents: [(volumeId: String, documentId: String)]) async -> [String: PrintedDate] {
        let keys = documents.map { "\($0.volumeId)/\($0.documentId)" }
        asked?.keys += keys
        return printed.filter { keys.contains($0.key) }
    }
    var citationStyle: CitationStyle { style }
    var archivalIndexes: ArchivalIndexes { indexes }
    var administrations: [AdministrationProfile] { terms }
    func volumeCitation(volumeId: String) -> String? { volumeEntries[volumeId] }
    func printedPages(for documents: [(volumeId: String, documentId: String)]) async -> [String: ClosedRange<Int>] {
        pages
    }

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId)/\(documentId)"
    }

    func shortCitation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId) \(documentId)."
    }

    func documentNumbers(for documents: [(volumeId: String, documentId: String)]) async -> [String: String] { numbers }
    func dateMetadata(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: DocumentDateMetadata] { dates }
    func documentSources(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.SourceRecord] { sources }
    func archivalResolution(recordGroup: String?, lotFile: String?) -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.PersonMention] { [] }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

// MARK: - L68: a cross-reference in an export, its fixtures

/// L68's fixtures (decision 248's candidate, which the owner took on 2026-11-29): four of `frus1961-63v06`'s letters and
/// three of `frus1946v06`'s telegrams, their TEI trimmed to the heading, the dateline and the paragraphs whose notes hold a
/// reference (source notes left out), with the rows a full index at version 76 stores for those references (read
/// 2026-11-29 from a v76 index of the 533 printed volumes).
///
/// - `frus1961-63v06` d15's note 1 cites Document 7 (`#d7`), and its note 2 volume V, a whole volume (`frus1961-63v05`).
/// - d16's note 1 cites volume V too; its note 2 is the one d21's note 2 cites.
/// - d21's note 1 cites volume V; its note 2 footnote 2 of Document 16 (`#d16fn2`); its note 7 vol. XIV, p. 387
///   (`frus1961-63v14#pg_387`), which the index settled to d137, the one document that begins there (`one`).
/// - `frus1946v06` d470's note 34 cites p. 676 (`#pg_676`), which the index settled to d463, the one document that
///   begins there (`one`).
/// - d669's note 65, "Ante, p. 931.", names neither of the two documents that begin on p. 931, d659 and d660: the index
///   stored the first, d659 (`first`), its pick and not the editors' citation (decision 190).
enum CrossReferenceLinkFixtures {

    /// `frus1961-63v06` d7, trimmed to its heading, its dateline and one paragraph.
    static let d7 = """
    <div n="7" subtype="historical-document" type="document" xml:id="d7">
      <head>7. Letter From President <persName corresp="#p_KJF2" type="from">Kennedy</persName> to Chairman <persName corresp="#p_KNS2" type="to">Khrushchev</persName></head>
      <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date calendar="gregorian" type="conversation-or-meeting-date" when="1961-02-22">February 22, 1961</date>.</dateline></opener>
      <p>I hope it will be possible, before too long, for us to meet personally for an informal exchange of views in regard to some of these matters.</p>
    </div>
    """

    /// `frus1961-63v06` d15, trimmed to its heading, its dateline and the paragraph that holds notes 1 and 2, one
    /// sentence between them left out.
    static let d15 = """
    <div n="15" subtype="historical-document" type="document" xml:id="d15">
      <head>15. Telegram From the <gloss type="from">Department of State</gloss> to Secretary of State <persName corresp="#p_RD3" type="to">Rusk</persName> at Geneva</head>
      <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date calendar="gregorian" when="1961-05-16T13:33:00-04:00">May 16, 1961, 1:33 p.m.</date></dateline></opener>
      <p>I would like, although with a certain delay, to thank you for the message which was delivered to me by Ambassador <persName corresp="#p_TLET1">Thompson</persName> in Novosibirsk on March 9.<note n="1" xml:id="d15fn1">See <ref target="#d7">Document 7</ref>.</note> We share the considerations, which you expressed in the course of your recent conversation with the Minister of Foreign Affairs of the <gloss target="#t_USSR1">USSR</gloss>, <persName corresp="#p_GAA1">A.A. Gromyko</persName>,<note n="2" xml:id="d15fn2">See the March 27 memorandum of conversation in <ref target="frus1961-63v05">volume V</ref>.</note> concerning the necessity of avoiding dangerous complications, creating a threat to peace, and to assure peaceful co-existence and the peaceful development of our countries.</p>
    </div>
    """

    /// `frus1961-63v06` d16, whole but for its source note.
    static let d16 = """
    <div n="16" subtype="historical-document" type="document" xml:id="d16">
      <head>16. Letter From President <persName corresp="#p_KJF2" type="from">Kennedy</persName> to Chairman <persName corresp="#p_KNS2" type="to">Khrushchev</persName></head>
      <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date calendar="gregorian" when="1961-06-10">June 10, 1961</date>.</dateline></opener>
      <p><hi rend="smallcaps">Dear Mr. Chairman</hi>: Many thanks for your kindness in presenting me with a case of beverages during our recent meeting in Vienna.<note n="1" xml:id="d16fn1">Regarding these meetings June 3-4, see <ref target="frus1961-63v05">volume V</ref>.</note> I would also like to express my appreciation to the Soviet Government for the gold cigar chest, caviar and records. For these courtesies I am very grateful.</p>
      <p>Sincerely,</p>
      <closer><signed><persName corresp="#p_KJF2"><hi rend="strong">John F. Kennedy</hi></persName></signed><note n="2" xml:id="d16fn2">Printed from a copy that indicates the original was signed by President <persName corresp="#p_KRF1">Kennedy</persName>.</note></closer>
    </div>
    """

    /// `frus1961-63v06` d21, trimmed to its heading, its dateline and the three paragraphs that hold notes 1, 2 and 7.
    static let d21 = """
    <div n="21" subtype="historical-document" type="document" xml:id="d21">
      <head>21. Letter From Chairman <persName corresp="#p_KNS2" type="from">Khrushchev</persName> to President <persName corresp="#p_KJF2" type="to">Kennedy</persName></head>
      <opener><dateline rendition="#right"><placeName>Moscow</placeName>, <date calendar="gregorian" when="1961-09-29">September 29, 1961</date>.</dateline></opener>
      <p>I listened with great interest to the account which our journalists Adjubei and Kharlamov gave of the meeting they had with you in Washington.<note n="1" xml:id="d21fn1">See <persName corresp="#p_SPEG1">Pierre Salinger</persName>’s June 26 memorandum of conversation in <ref target="frus1961-63v05">volume V</ref>.</note> They gave me many interesting details and I questioned them most thoroughly.</p>
      <p>My thoughts have more than once returned to our meetings in Vienna.<note n="2" xml:id="d21fn2">See <ref target="#d16fn2">footnote 2, Document 16</ref>.</note> I remember you emphasized that you did not want to proceed towards war and favoured living in peace with our country while competing in the peaceful domain.</p>
      <p>Your wish, Mr. President, that perhaps our Ambassadors in Belgrade should be entrusted with an informal exchange of views, was communicated to me.<note n="7" xml:id="d21fn7">Regarding the discussions in Belgrade between Ambassadors Kennan and Yepishev, see <ref target="frus1961-63v14#pg_387">vol. XIV, p. 387</ref>.</note> In fact such meetings have already started.</p>
    </div>
    """

    /// `frus1946v06` d470, trimmed to its source line, heading, opener and the paragraph that holds note 34.
    static let d470 = """
    <div n="470" subtype="historical-document" type="document" xml:id="d470">
      <note rend="inline" type="source">811.20200(D)/2–546: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the <gloss type="to">Secretary of State</gloss></hi></head>
      <opener><seg rendition="#left"><hi rend="smallcaps">confidential</hi></seg><dateline rendition="#right"><placeName><hi rend="smallcaps">Moscow</hi></placeName>, <date calendar="gregorian" when="1946-02-05T19:00:00+03:00">February 5, 1946—7 p.m.</date><lb/>[Received February 5—4:56 p.m.]</dateline></opener>
      <p>We are inclined to agree with this estimate and would add that for reasons of domestic prestige Govt would hesitate to admit concern over effects of moderate and reasonable American broadcasts. (See also paragraphs 8 and 10 of Embassy’s 120[<hi rend="italic">187</hi>], Jan 20),<note n="34" xml:id="d470fn4">See the seventh and ninth paragraph of this telegram as printed, <ref target="#pg_676">p. 676</ref>.</note></p>
    </div>
    """

    /// `frus1946v06` d669, trimmed to its source line, heading, opener and the sentence that holds note 65.
    static let d669 = """
    <div n="669" subtype="historical-document" type="document" xml:id="d669">
      <note rend="inline" type="source">740.00119 Council/9–446: Telegram</note>
      <head><hi rend="italic">The <gloss type="from">Acting Secretary of State</gloss> to the <gloss type="to">Secretary of State</gloss>, at Paris</hi></head>
      <opener><seg rendition="#left"><hi rend="smallcaps">top secret</hi><lb/><hi rend="smallcaps">us urgent</hi></seg><dateline rendition="#right"><placeName><hi rend="smallcaps">Washington</hi></placeName>, <date calendar="gregorian" when="1946-09-04T18:00:00-04:00">September 4, 1946—6 p.m.</date></dateline></opener>
      <p>I then reviewed the reasons against such action (<gloss target="#t_Secdel1">Secdel</gloss> 783, Aug 29<note n="65" xml:id="d669fn65"><hi rend="italic">Ante</hi>, <ref target="#pg_931">p. 931</ref>.</note>) to which view I still adhere.</p>
    </div>
    """

    /// `frus1943CairoTehran` d225 (L75), trimmed to its heading, its first enclosure's line with note 1, which cites the
    /// chart by its page break's id, and the chart's break before the subenclosure it prints: a plate inside the document,
    /// which the index's `page_break_holders` holds (``holders``).
    static let d225 = """
    <div n="225" subtype="historical-document" type="document" xml:id="d225">
      <head><hi rend="italic">The <gloss type="from">Joint Chiefs of Staff</gloss> to the <gloss type="to">President</gloss></hi></head>
      <p>[Enclosure “A”]<note n="1" xml:id="d225fn1">For subenclosure, entitled “Organization Chart”, see <ref target="#pg-seq-299-chart-1">p. 207</ref>.</note></p>
      <p>The organization the enclosure proposes.</p>
      <pb facs="0299" n="[Chart 1]" xml:id="pg-seq-299-chart-1"/>
      <p><hi rend="italic">Organization Chart</hi> (Subenclosure to Enclosure “A”)</p>
    </div>
    """

    /// `frus1943CairoTehran` d310 (L75), trimmed to its heading and the sentence that holds note 2, which cites d225's
    /// chart by its page break's id.
    static let d310 = """
    <div n="310" subtype="historical-document" type="document" xml:id="d310">
      <head><hi rend="italic">Memorandum by the United States Chiefs of Staff</hi></head>
      <p>The paper proposes a unified command.<note n="2" xml:id="d310fn2">A chart attached to this paper is the same as the one printed <hi rend="italic">ante</hi>, <ref target="#pg-seq-299-chart-1">p. 207</ref>.</note></p>
    </div>
    """

    /// The documents the fixture source parses, keyed `"volumeId/documentId"`. `frus1946v06` d463 has no TEI here: the
    /// collection holds it without its text, as a document whose volume a preview has not downloaded.
    static let documents: [String: String] = [
        "frus1961-63v06/d7": d7, "frus1961-63v06/d15": d15, "frus1961-63v06/d16": d16, "frus1961-63v06/d21": d21,
        "frus1946v06/d470": d470, "frus1946v06/d669": d669,
        "frus1943CairoTehran/d225": d225, "frus1943CairoTehran/d310": d310,
    ]

    /// The two documents that cite `frus1943CairoTehran`'s first chart (L75), in the volume's order.
    static let charts: [(volumeId: String, documentId: String)] = [
        ("frus1943CairoTehran", "d225"), ("frus1943CairoTehran", "d310"),
    ]

    /// The rows the index's `page_break_holders` stores for the fixtures (L75), as a full index at version 77 stores
    /// them: `(volume, break order, page break id, holder, page number type, page number as printed)`.
    static let holders: [(String, Int, String, String, String, String)] = [
        ("frus1943CairoTehran", 123, "pg-seq-299-chart-1", "d225", "unparseable", "[Chart 1]"),
    ]

    /// The four letters, in the volume's order.
    static let letters: [(volumeId: String, documentId: String)] = [
        ("frus1961-63v06", "d7"), ("frus1961-63v06", "d15"), ("frus1961-63v06", "d16"), ("frus1961-63v06", "d21"),
    ]

    /// The rows the index stores for the fixtures' references, as SQL: `(source volume, source document, target volume
    /// or NULL, target document, context, cited page or NULL, page resolution or NULL)`.
    static let rows: [(String, String, String?, String, String, String?, String?)] = [
        ("frus1961-63v06", "d15", nil, "d7", "See Document 7.", nil, nil),
        ("frus1961-63v06", "d15", "frus1961-63v05", "", "See the March 27 memorandum of conversation in volume V.", nil, nil),
        ("frus1961-63v06", "d16", "frus1961-63v05", "", "Regarding these meetings June 3-4, see volume V.", nil, nil),
        ("frus1961-63v06", "d21", "frus1961-63v05", "",
         "See Pierre Salinger’s June 26 memorandum of conversation in volume V.", nil, nil),
        ("frus1961-63v06", "d21", nil, "d16", "See footnote 2, Document 16.", nil, nil),
        ("frus1961-63v06", "d21", "frus1961-63v14", "d137",
         "Regarding the discussions in Belgrade between Ambassadors Kennan and Yepishev, see vol. XIV, p. 387.",
         "pg_387", "one"),
        ("frus1946v06", "d470", nil, "d463", "See the seventh and ninth paragraph of this telegram as printed, p. 676.",
         "pg_676", "one"),
        ("frus1946v06", "d669", nil, "d659", "Ante, p. 931.", "pg_931", "first"),
        ("frus1943CairoTehran", "d225", nil, "pg-seq-299-chart-1",
         "For subenclosure, entitled “Organization Chart”, see p. 207.", nil, nil),
        ("frus1943CairoTehran", "d310", nil, "pg-seq-299-chart-1",
         "A chart attached to this paper is the same as the one printed ante, p. 207.", nil, nil),
    ]

    /// A store over a fresh index in `directory`, its tables made by the kit's pipeline, holding ``rows``.
    @MainActor
    static func store(in directory: URL) throws -> CrossReferenceStore {
        try index(in: directory).store
    }

    /// A store and the kit's pipeline over a fresh index in `directory`, its tables made by the pipeline, holding ``rows``
    /// and ``holders``.
    @MainActor
    static func index(in directory: URL) throws -> (store: CrossReferenceStore, pipeline: IndexingPipeline) {
        let dbURL = directory.appendingPathComponent("links.sqlite")
        let volumes = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
        defer { sqlite3_close_v2(db) }
        func quoted(_ value: String?) -> String {
            value.map { "'\($0.replacingOccurrences(of: "'", with: "''"))'" } ?? "NULL"
        }
        for (sourceVolume, source, targetVolume, target, context, page, resolution) in rows {
            let sql = """
                INSERT INTO cross_references (source_volume_id, source_document_id, target_volume_id, target_document_id,
                                              is_broken, reference_type, context, cited_page_id, page_resolution)
                VALUES (\(quoted(sourceVolume)), \(quoted(source)), \(quoted(targetVolume)), \(quoted(target)), 0,
                        'footnote', \(quoted(context)), \(quoted(page)), \(quoted(resolution)))
                """
            try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "fixture: \(String(cString: sqlite3_errmsg(db)))")
        }
        for (volume, order, pageId, holder, type, raw) in holders {
            let sql = """
                INSERT INTO page_break_holders (volume_id, break_order, page_id, holder_id, page_number_type,
                                                page_number_int, page_number_raw)
                VALUES (\(quoted(volume)), \(order), \(quoted(pageId)), \(quoted(holder)), \(quoted(type)), NULL,
                        \(quoted(raw)))
                """
            try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "fixture: \(String(cString: sqlite3_errmsg(db)))")
        }
        return (try CrossReferenceStore(databaseURL: dbURL, volumes: try crossReferenceTestCatalogue()), pipeline)
    }

    /// Runs `body` with a source over the fixtures and their index in a fresh temporary directory, removed afterwards;
    /// with `pipeline`, the source answers the index's own reads through the kit's pipeline over that index, as the
    /// app's does (L75: the document that holds a page break), and otherwise through none.
    @MainActor
    static func withSource<T>(pipeline: Bool = false,
                              _ body: @MainActor (CrossReferenceLinkFixtureSource) async throws -> T) async throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCrossReferenceLinks-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let index = try index(in: dir)
        return try await body(try CrossReferenceLinkFixtureSource(store: index.store,
                                                                  pipeline: pipeline ? index.pipeline : nil))
    }

    /// A static collection of `documents`, at full depth with every note, as an export prints it.
    @MainActor
    static func collection(_ documents: [(volumeId: String, documentId: String)]) -> CollectionExport {
        DocumentsCitedGapTests.collection(documents)
    }

    /// `collection` resolved through `source` for an export, its documents' text drawn as the preview draws it.
    @MainActor
    static func items(_ collection: CollectionExport, source: CrossReferenceLinkFixtureSource) async throws
        -> [CollectionExportItem] {
        try await DocumentsCitedGapTests.items(collection, source: source)
    }

    /// Each cross-reference link of `html`, as its text with its tags left out and its address, in the page's order.
    static func links(in html: String) -> [(text: String, href: String)] {
        html.matches(of: /<a class="cross-ref" href="([^"]*)"[^>]*>(.*?)<\/a>/).map {
            (String($0.output.2).replacing(/<[^>]+>/, with: ""), String($0.output.1).replacingOccurrences(of: "&amp;", with: "&"))
        }
    }

    /// The XML of the Word package's part named `name`, from its `<?xml` to the close of `root`, or `nil` where the
    /// package holds no such part. The package is written stored, so each part's bytes follow its name in the archive.
    static func part(_ name: String, root: String, in package: String) -> String? {
        guard let entry = package.range(of: name + "<?xml"),
              let end = package.range(of: "</\(root)>", range: entry.upperBound..<package.endIndex) else { return nil }
        return String(package[package.index(entry.lowerBound, offsetBy: name.count)..<end.upperBound])
    }

    /// Each `<w:hyperlink>` of `xml`: its attributes, and the words of the runs inside it.
    static func hyperlinks(in xml: String) -> [(attributes: String, text: String)] {
        xml.matches(of: /<w:hyperlink ([^>]*)>(.*?)<\/w:hyperlink>/).map { match in
            let words = String(match.output.2).matches(of: /<w:t(?: [^>]*)?>([^<]*)<\/w:t>/).map { String($0.output.1) }
            return (String(match.output.1), words.joined())
        }
    }

    /// The `Target` of the relationship `id` in the relationships part `rels`.
    static func target(of id: String, in rels: String) -> String? {
        rels.matches(of: /<Relationship Id="([^"]*)"[^>]* Target="([^"]*)"/)
            .first { String($0.output.1) == id }.map { String($0.output.2).replacingOccurrences(of: "&amp;", with: "&") }
    }
}

/// A data source for L68's suites: the catalogue's entries for the fixtures' volumes, each fixture document parsed as the
/// reader parses it, and the fixtures' index as the cross-reference store, whose references the assembly reads as the
/// app's data source does (`citedReferences(for:)`).
@MainActor
final class CrossReferenceLinkFixtureSource: CollectionContentDataSource {
    let manifestEntries: [VolumeManifestEntry]
    var indexingPipeline: IndexingPipeline? { pipeline }
    var personMentionStore: PersonMentionStore? { nil }
    var archivalIndexes: ArchivalIndexes { ArchivalIndexes() }
    /// The store the references are read from.
    let store: CrossReferenceStore
    /// The documents parsed, keyed `"volumeId/documentId"`.
    let documents: [String: String]
    /// The kit's pipeline over the fixtures' index, or `nil` for a source that reads no index through one.
    let pipeline: IndexingPipeline?

    init(store: CrossReferenceStore, documents: [String: String] = CrossReferenceLinkFixtures.documents,
         pipeline: IndexingPipeline? = nil) throws {
        manifestEntries = try testManifestEntries().filter {
            ["frus1961-63v06", "frus1946v06", "frus1961-63v05", "frus1961-63v14", "frus1943CairoTehran"]
                .contains($0.volumeId)
        }
        self.store = store
        self.documents = documents
        self.pipeline = pipeline
    }

    func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? {
        guard let xml = documents["\(volumeId)/\(documentId)"] else { return nil }
        return try? await ListShapeFixtures.ast(xml)
    }

    func crossReferenceTargets(volumeId: String, documentId: String) async -> [(volumeId: String, documentId: String)]? {
        let edges = (try? await store.outboundEdges(forDocumentId: documentId, volumeId: volumeId)) ?? []
        return edges.map { (volumeId: $0.targetVolumeId, documentId: $0.targetDocumentId) }
    }

    func citedReferences(for documents: [(volumeId: String, documentId: String)]) async -> [CitedReference]? {
        (try? await store.citedReferences(forDocuments: documents)) ?? []
    }

    func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] { [] }
    func summary(id: UUID) -> GeneratedSummaryExport? { nil }
    func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] { [] }
    func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? { nil }
    func zoteroTags(volumeId: String, documentId: String) -> [String] { [] }
    func userTags() -> [UserTagExport] { [] }
    func tagAssignments() -> [DocumentTagAssignmentExport] { [] }
    func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] { [] }
    func prepareVolumesForExport(_ volumeIds: Set<String>) async {}
    func fetchAbsentFigureImages(_ images: [FigureImageName]) async {}
    func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                           bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] { [:] }
}

// MARK: - L68: a cross-reference in an export

/// L68 (decision 248's candidate, which the owner took on 2026-11-29): where a cross-reference in a collection's export
/// leads (`CollectionCrossReferences`): each kind of target the grammar reads, a document entered twice, one the
/// collection does not hold, a note it prints or does not, a page the index settled or left open, and a reference that
/// names nothing; the web page's links as the serializer writes them, with the rules for a reference the page writes as
/// its words; and Word's hyperlinks, its notes' bookmarks and the notes' relationships. The PDF, which the app draws, is
/// `CrossReferenceLinkPDFTests` (`CollectionTests.swift`); the three formats over the index's own rows are
/// `CrossReferenceLinkGapTests`.
///
/// Version history:
///   1.0 — L68: initial implementation
///   1.1 — L75: a page break a reference names by its id (`frus1943CairoTehran`'s charts)
///   1.2 — L107: an index's entries on the web page, two volumes' indexes and one entered twice (#2105)
@Suite("L68: a cross-reference in an export leads to its document's place, or to history.state.gov")
@MainActor
struct CrossReferenceLinkTests {

    typealias F = CrossReferenceLinkFixtures
    typealias Page = CollectionCrossReferences.Page

    /// The start of every address on history.state.gov.
    static let hsg = "https://history.state.gov/historicaldocuments/"

    /// The destination of a page on history.state.gov at `path`.
    static func web(_ path: String) -> CollectionCrossReferences.Destination {
        .web(URL(string: hsg + path)!)
    }

    /// A document of `volumeId` for a plan, its text `xml` parsed as the reader parses it where given.
    static func document(_ documentId: String, _ xml: String? = nil, volumeId: String = "frus1961-63v06",
                         settledPages: [Page: String] = [:]) async throws -> CollectionExportDocument {
        var model: FRUSDocumentRenderModel?
        if let xml { model = try await ListShapeFixtures.renderModel(xml, converter: ASTToRenderNodeConverter(volumeId: volumeId)) }
        return CollectionExportDocument(documentId: documentId, volumeId: volumeId, sortOrder: 0,
                                        title: "\(volumeId) — \(documentId)", bodyText: "", renderModel: model,
                                        settledPages: settledPages)
    }

    /// `xml` parsed as the reader parses it, its reference to `deadTarget` marked broken as the corpus validation marks
    /// one. Off the main actor, so the converter's lookup belongs to no actor when it is handed to the parse.
    nonisolated static func model(_ xml: String, deadTarget: String) async throws -> FRUSDocumentRenderModel {
        let dead = BrokenRefInfo(target: deadTarget, reason: "no such document", resolvedVolume: nil, resolvedAnchor: nil)
        return try await ListShapeFixtures.renderModel(xml, converter: ASTToRenderNodeConverter(
            volumeId: "v", brokenRefLookup: { $0 == deadTarget ? dead : nil }))
    }

    /// The plan of `documents`, in order, with every note printed or none.
    static func plan(_ documents: [CollectionExportDocument], footnotes: Bool = true) -> CollectionExportPlan {
        var options = CollectionExportOptions()
        options.includeFootnotes = footnotes
        return CollectionExportPlan(items: documents.map { .document($0) }, options: options)
    }

    @Test("Each kind of target leads where the owner's rule says")
    func eachKind() async throws {
        let d21 = try await Self.document("d21", F.d21,
                                          settledPages: [Page(volumeId: "frus1961-63v14", pageId: "pg_387"): "d137"])
        let references = CollectionCrossReferences(plan: Self.plan([
            try await Self.document("d7", F.d7), try await Self.document("d16", F.d16), d21, try await Self.document("d7", F.d7),
        ]))
        func at(_ target: String) -> CollectionCrossReferences.Destination? {
            references.destination(of: target, inDocumentOf: "frus1961-63v06", "d21")
        }
        // A document the collection holds: its first entry, never the second.
        #expect(at("#d7") == .document(number: 1))
        // A note it prints, at its document's place; a note it does not hold leads to the document.
        #expect(at("#d16fn2") == .note(number: 2, key: "x-d16fn2"))
        #expect(at("#d16fn9") == .document(number: 2))
        // A document it does not hold, and a note of one: the document's page on history.state.gov.
        #expect(at("#d99") == Self.web("frus1961-63v06/d99"))
        #expect(at("#d99fn1") == Self.web("frus1961-63v06/d99"))
        #expect(at("frus1961-63v05#d28") == Self.web("frus1961-63v05/d28"))
        #expect(at("#ch1") == Self.web("frus1961-63v06/ch1"))
        // A page the index settled to one document leads to it; a page it did not, to the page.
        #expect(at("frus1961-63v14#pg_387") == Self.web("frus1961-63v14/d137"))
        #expect(at("frus1961-63v14#pg_388") == Self.web("frus1961-63v14/pg_388"))
        #expect(at("#pg_19") == Self.web("frus1961-63v06/pg_19"))
        #expect(at("#pg_III") == Self.web("frus1961-63v06/pg_III"))
        // A whole volume, and an outside address.
        #expect(at("frus1961-63v05") == Self.web("frus1961-63v05"))
        #expect(at("https://www.jfklibrary.org/") == .web(URL(string: "https://www.jfklibrary.org/")!))
        #expect(at("mailto:history@state.gov") == .web(URL(string: "mailto:history@state.gov")!))
        // A page break named by its id (L75): with no document holding it, its page, as a page the index left open.
        #expect(at("#pg_313a") == Self.web("frus1961-63v06/pg_313a"))
        // Nothing navigable: a note of the same document by its bare id, nothing, and an index entry the document does
        // not print.
        #expect(at("#fn1") == nil && at("") == nil && at("#in2") == nil)
        // The one note a reference on the page leads to.
        #expect(references.notesLinked == [CollectionCrossReferences.Note(number: 2, key: "x-d16fn2")])
    }

    @Test("A note the export does not print leads to its document")
    func notesOff() async throws {
        let references = CollectionCrossReferences(plan: Self.plan([
            try await Self.document("d16", F.d16), try await Self.document("d21", F.d21),
        ], footnotes: false))
        #expect(references.destination(of: "#d16fn2", inDocumentOf: "frus1961-63v06", "d21") == .document(number: 1))
        #expect(references.notesLinked.isEmpty)
    }

    @Test("An index's See reference leads to its entry where the citing document prints it")
    func indexEntry() async throws {
        let index = """
            <div type="document" xml:id="index"><list><item xml:id="in1">Berlin, 12. <ref target="#in2">See Germany</ref>.</item><item xml:id="in2">Germany, 4.</item></list></div>
            """
        let references = CollectionCrossReferences(plan: Self.plan([try await Self.document("index", index),
                                                                    try await Self.document("d7", F.d7)]))
        #expect(references.destination(of: "#in2", inDocumentOf: "frus1961-63v06", "index") == .indexEntry(id: "in2"))
        #expect(references.destination(of: "#in2", inDocumentOf: "frus1961-63v06", "d7") == nil)
    }

    @Test("A page settles to a document only where every row the index stores for it settled the same one")
    func settledPages() {
        func row(_ target: String, page: String?, _ resolution: PageSpanResolver.PageResolution?) -> CitedReference {
            CitedReference(sourceVolumeId: "v", sourceDocumentId: "d0", targetVolumeId: "v", targetDocumentId: target,
                           citedPageId: page, pageResolution: resolution)
        }
        let pages = CollectionCrossReferences.settledPages([
            row("d1", page: "pg_1", .one), row("d2", page: "pg_2", .range), row("d3", page: "pg_3", .number),
            row("d4", page: "pg_4", .day),
            row("d5", page: "pg_5", .first),                                    // the index's pick
            row("pg_6", page: nil, nil),                                        // left on its page
            row("d7", page: "pg_7", .one), row("d7", page: "pg_7", .day),       // two rows, one document
            row("d8", page: "pg_8", .day), row("d9", page: "pg_8", .number),    // two documents
            row("d10", page: "pg_10", .day), row("d10", page: "pg_10", .first), // a pick beside a settled row
            row("d11", page: nil, nil),                                         // a document's reference: no page
        ])
        #expect(pages == [Page(volumeId: "v", pageId: "pg_1"): "d1", Page(volumeId: "v", pageId: "pg_2"): "d2",
                          Page(volumeId: "v", pageId: "pg_3"): "d3", Page(volumeId: "v", pageId: "pg_4"): "d4",
                          Page(volumeId: "v", pageId: "pg_7"): "d7"], "\(pages)")
    }

    /// L75 (the owner's answer of 2026-11-29 refusing decision 344, "Link them in exports"): a reference that names a
    /// page break by its id, `frus1943CairoTehran`'s charts, leads where a reference to a printed page leads. That is the
    /// place of the document that holds the break where the collection holds it, and otherwise the break's own page on
    /// history.state.gov, which shows the chart's scan and names its document (200 for `pg-seq-299-chart-1` on
    /// 2026-11-29). Until L75 it led nowhere, and each format wrote its words.
    @Test("A page break a reference names by its id leads to the document that holds it, else to its page on history.state.gov")
    func pageAnchor() async throws {
        let chart = Page(volumeId: "frus1943CairoTehran", pageId: "pg-seq-299-chart-1")
        let d225 = try await Self.document("d225", F.d225, volumeId: "frus1943CairoTehran", settledPages: [chart: "d225"])
        let d310 = try await Self.document("d310", F.d310, volumeId: "frus1943CairoTehran", settledPages: [chart: "d225"])
        // The collection holds the chart's document: its place, from the document itself and from another.
        let both = CollectionCrossReferences(plan: Self.plan([d225, d310]))
        #expect(both.destination(of: "#pg-seq-299-chart-1", inDocumentOf: "frus1943CairoTehran", "d225")
                == .document(number: 1))
        #expect(both.destination(of: "#pg-seq-299-chart-1", inDocumentOf: "frus1943CairoTehran", "d310")
                == .document(number: 1))
        // It does not: the break's own page on history.state.gov, never the document's.
        let alone = CollectionCrossReferences(plan: Self.plan([d310]))
        #expect(alone.destination(of: "#pg-seq-299-chart-1", inDocumentOf: "frus1943CairoTehran", "d310")
                == Self.web("frus1943CairoTehran/pg-seq-299-chart-1"))
        // A host that knows no holder (an export with no index): the page, as for a page the index left open.
        let unknown = CollectionCrossReferences(plan: Self.plan([
            try await Self.document("d225", F.d225, volumeId: "frus1943CairoTehran"),
            try await Self.document("d310", F.d310, volumeId: "frus1943CairoTehran"),
        ]))
        #expect(unknown.destination(of: "#pg-seq-299-chart-1", inDocumentOf: "frus1943CairoTehran", "d310")
                == Self.web("frus1943CairoTehran/pg-seq-299-chart-1"))
        // Another volume's break, named with its volume.
        #expect(alone.destination(of: "frus1943CairoTehran#pg-seq-300-chart-2", inDocumentOf: "frus1961-63v06", "d7")
                == Self.web("frus1943CairoTehran/pg-seq-300-chart-2"))
    }

    @Test("The web page: a document entered twice is led to at its first entry, and a note by its scoped id")
    func pageAddresses() async throws {
        let d15 = try await Self.document("d15", F.d15)
        let d7 = try await Self.document("d7", F.d7)
        let d16 = try await Self.document("d16", F.d16)
        let d21 = try await Self.document("d21", F.d21)
        let items: [CollectionExportItem] = [.document(d15), .document(d7), .document(d16), .document(d21), .document(d7)]
        let html = CollectionItemHTMLRenderer().pageHTML(metadata: CollectionExportMetadata(name: "L68", note: nil),
                                                         items: items)
        let links = Set(F.links(in: html).map { "\($0.text) → \($0.href)" })
        #expect(links == ["Document 7 → #doc-frus1961-63v06-d7",
                          "footnote 2, Document 16 → #fnote-doc-frus1961-63v06-d16-x-d16fn2",
                          "volume V → \(Self.hsg)frus1961-63v05",
                          "vol. XIV, p. 387 → \(Self.hsg)frus1961-63v14/pg_387"], "\(links.sorted())")
        // The places the links name are on the page: d7's first entry, and d16's note in its list of notes.
        #expect(html.contains("<section id=\"doc-frus1961-63v06-d7\"") && html.contains("<section id=\"doc-frus1961-63v06-d7_2\""))
        #expect(html.contains("<li class=\"fn-list-item\" id=\"fnote-doc-frus1961-63v06-d16-x-d16fn2\">"))
        #expect(!html.contains("frusexplorer://"))
    }

    /// #2105 (L107): an index's entries are scoped by their entry's anchor on the page, as its notes are (#985), and a
    /// *See* reference leads to the entry in its own copy of its own index. Until L107 every index wrote `id="ix-in2"`
    /// and every reference `#ix-in2`, and a browser follows an id to the first element that carries it, so a reference
    /// in a second volume's index, or in an index entered twice, led to the first index's entry.
    @Test("The web page: a See reference leads to its own index's entry, with two volumes' indexes and one entered twice")
    func pageIndexEntries() async throws {
        // A volume's index as the reader opens it, by its id (`parseDocument(documentId:volumeURL:)`): a section at the
        // back of the book, which the whole volume's parse leaves out.
        func index(_ volumeId: String) async throws -> CollectionExportDocument {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("l107-\(UUID().uuidString).xml")
            try """
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt>
                <publicationStmt><p/></publicationStmt><sourceDesc><p/></sourceDesc></fileDesc></teiHeader>
                <text><body><div type="document" xml:id="d1"><head>1.</head><p>Text.</p></div></body><back>
                <div type="section" subtype="index" xml:id="index"><head>Index</head><list type="index"><item xml:id="in1">Berlin, 12. <hi rend="italic">See</hi> <ref target="#in2">Germany</ref>.</item><item xml:id="in2">Germany, 4.</item></list></div>
                </back></text></TEI>
                """.write(to: url, atomically: true, encoding: .utf8)
            defer { try? FileManager.default.removeItem(at: url) }
            let ast = try #require(try await FRUSDocumentParser().parseDocument(documentId: "index", volumeURL: url))
            var converter = ASTToRenderNodeConverter(volumeId: volumeId)
            return CollectionExportDocument(documentId: "index", volumeId: volumeId, sortOrder: 0,
                                            title: "\(volumeId) — Index", bodyText: "", renderModel: converter.convert(ast))
        }
        let v04 = try await index("frus1932v04"), v05 = try await index("frus1932v05")
        let html = CollectionItemHTMLRenderer().pageHTML(metadata: CollectionExportMetadata(name: "L107", note: nil),
                                                         items: [.document(v04), .document(v05), .document(v04)])
        // Each place on the page has its own two ids, and no id is written twice.
        let ids = html.matches(of: /<li id="(ix-[^"]*)"/).map { String($0.output.1) }
        #expect(ids == ["ix-doc-frus1932v04-index-in1", "ix-doc-frus1932v04-index-in2",
                        "ix-doc-frus1932v05-index-in1", "ix-doc-frus1932v05-index-in2",
                        "ix-doc-frus1932v04-index_2-in1", "ix-doc-frus1932v04-index_2-in2"], "\(ids)")
        // Each reference leads to the entry its own index prints, in the order the page prints them.
        #expect(F.links(in: html).map(\.href) == ["#ix-doc-frus1932v04-index-in2", "#ix-doc-frus1932v05-index-in2",
                                                    "#ix-doc-frus1932v04-index_2-in2"], "\(F.links(in: html))")
    }

    @Test("The serializer: a page's reference with an address is a link; one without, or a dead one, its words")
    func serializer() async throws {
        let xml = """
            <div type="document" xml:id="d1"><p>See <ref target="#d7">Document 7</ref>, <ref target="#d8">Document 8</ref>, <ref target="#d9"><persName corresp="#p_BMG1">Bundy</persName>’s memorandum</ref>, <persName corresp="#p_BMG1">Bundy <ref target="#d7">again</ref></persName> and <ref target="#d6">the dead one</ref>.</p><list><item><ref target="#d7">Document 7</ref></item><item><ref target="#d8">Document 8</ref></item></list></div>
            """
        let model = try await Self.model(xml, deadTarget: "#d6")
        let links = FRUSRenderNodeHTMLSerializer.ReferenceLinks.page(
            terms: [:], persons: ["p_BMG1": "person-v-p-BMG1"],
            references: ["#d7": "#doc-v-d7", "#d9": "\(Self.hsg)v/d9", "#d6": "#doc-v-d6"])
        let html = FRUSRenderNodeHTMLSerializer(links: links).serialize(model)
        #expect(html.contains("See <a class=\"cross-ref\" href=\"#doc-v-d7\">Document 7</a>, Document 8, "), "\(html)")
        // A reference holds a person's name as its words; a person's card gives way to a reference inside it.
        #expect(html.contains("<a class=\"cross-ref\" href=\"\(Self.hsg)v/d9\">Bundy’s memorandum</a>"), "\(html)")
        #expect(html.contains("Bundy <a class=\"cross-ref\" href=\"#doc-v-d7\">again</a>"), "\(html)")
        // A dead reference is its words, whatever address it is given, and draws no dagger.
        #expect(html.contains(" and the dead one.") && !html.contains("cross-ref-broken"), "\(html)")
        // An item of a link alone is links-only; an item whose reference is its words is not.
        #expect(html.contains("<li class=\"links-only\"><a class=\"cross-ref\" href=\"#doc-v-d7\">Document 7</a></li>"))
        #expect(html.contains("<li>Document 8</li>"), "\(html)")
        #expect(!html.contains("frusexplorer://"))
        // The reader writes what it wrote.
        let reader = FRUSRenderNodeHTMLSerializer().serialize(model)
        #expect(reader.contains("<a class=\"cross-ref\" href=\"frusexplorer://doc/") && reader.contains("cross-ref-broken"))
    }

    @Test("Word: a reference is a hyperlink, to a bookmark at its place or, in the body or a note, to an address")
    func word() async throws {
        let body = """
            <div type="document" xml:id="d30"><p>As the President wrote (<ref target="#d7">Document 7</ref>; see <ref target="frus1961-63v05#d28">vol. V, Document 28</ref>), the exchange goes on.<note n="1" xml:id="d30fn1">See <ref target="#d16fn2">footnote 2, Document 16</ref> and <ref target="frus1961-63v05">volume V</ref>.</note></p></div>
            """
        let documents = [try await Self.document("d7", F.d7), try await Self.document("d16", F.d16),
                         try await Self.document("d30", body)]
        let data = DocxCollectionExporter().documentData(metadata: CollectionExportMetadata(name: "L68", note: nil),
                                                         items: documents.map { .document($0) },
                                                         options: CollectionExportOptions())
        let package = String(decoding: data, as: UTF8.self)
        let document = try #require(F.part("word/document.xml", root: "w:document", in: package))
        let footnotes = try #require(F.part("word/footnotes.xml", root: "w:footnotes", in: package))
        let documentRels = try #require(F.part("word/_rels/document.xml.rels", root: "Relationships", in: package))
        let footnoteRels = try #require(F.part("word/_rels/footnotes.xml.rels", root: "Relationships", in: package))
        let inBody = F.hyperlinks(in: document), inNotes = F.hyperlinks(in: footnotes)
        // In the body: d7's bookmark, the contents list's first row's; and d28's page through the document's relationships.
        #expect(inBody.first { $0.text == "Document 7" }?.attributes == "w:anchor=\"frus_row_1\" w:history=\"1\"",
                "\(inBody)")
        let d28 = try #require(inBody.first { $0.text == "vol. V, Document 28" }?.attributes
            .firstMatch(of: /r:id="([^"]*)"/).map { String($0.output.1) })
        #expect(F.target(of: d28, in: documentRels) == "\(Self.hsg)frus1961-63v05/d28")
        // In the note: a bookmark at d16's note 2, which that note's call opens on, and volume V through the notes' own.
        #expect(inNotes.first { $0.text == "footnote 2, Document 16" }?.attributes == "w:anchor=\"frus_note_1\" w:history=\"1\"",
                "\(inNotes)")
        let mark = try #require(footnotes.range(of: "<w:bookmarkStart w:id=\"4\" w:name=\"frus_note_1\"/>"))
        let rest = footnotes[mark.upperBound...]
        let noteText = try #require(rest.range(of: "Printed from a copy that indicates"))
        #expect(!rest[..<noteText.lowerBound].contains("<w:footnote "), "the bookmark is not in d16's note 2")
        #expect(rest.contains("<w:bookmarkEnd w:id=\"4\"/>"))
        let volume = try #require(inNotes.first { $0.text == "volume V" }?.attributes
            .firstMatch(of: /r:id="([^"]*)"/).map { String($0.output.1) })
        #expect(volume == "rIdNote1" && F.target(of: volume, in: footnoteRels) == "\(Self.hsg)frus1961-63v05")
        #expect(footnotes.contains("xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\""))
        #expect(!documentRels.contains("frus1961-63v05\""), "a note's link is not the document part's")
    }

    @Test("Word: a package whose references lead nowhere it holds keeps its parts as before")
    func wordWithoutLinks() async throws {
        let data = DocxCollectionExporter().documentData(
            metadata: CollectionExportMetadata(name: "L68", note: nil), items: [.document(try await Self.document("d7", F.d7))],
            options: CollectionExportOptions())
        let package = String(decoding: data, as: UTF8.self)
        #expect(!package.contains("word/_rels/footnotes.xml.rels") && !package.contains("<w:hyperlink w:anchor=\"frus_note_"))
        let footnotes = try #require(F.part("word/footnotes.xml", root: "w:footnotes", in: package))
        #expect(!footnotes.contains("xmlns:r="))
    }

    /// Whitespace normalisation keeps one space where the TEI had whitespace before a text node, so a note can open on a
    /// reference whose words open on a space (`frus1969-76v41` d76 fn 4, ` Document 71`), as can the words a list's end
    /// leaves in a paragraph. Word's trim of a paragraph's first run (#1371) reads through the reference's hyperlink to
    /// the run inside it, as it reads through a run's formatting: L68's first build did not, and printed the note two
    /// spaces after its number (`FootnoteBlockDocxTests`).
    @Test("Word: a note, or the words after a list, that open on a reference open on its first word")
    func wordOpensOnTheReferencesFirstWord() async throws {
        let body = """
            <div type="document" xml:id="d31"><p>Body text.<note n="1" xml:id="d31fn1"><ref target="#d71"> Document 71</ref>.</note> Before a list:<list><item>An item.</item></list><ref target="#d7"> Document 7</ref> follows it.</p></div>
            """
        let documents = [try await Self.document("d7", F.d7), try await Self.document("d31", body)]
        let data = DocxCollectionExporter().documentData(metadata: CollectionExportMetadata(name: "L68", note: nil),
                                                         items: documents.map { .document($0) },
                                                         options: CollectionExportOptions())
        let package = String(decoding: data, as: UTF8.self)
        let document = try #require(F.part("word/document.xml", root: "w:document", in: package))
        let footnotes = try #require(F.part("word/footnotes.xml", root: "w:footnotes", in: package))
        let footnoteRels = try #require(F.part("word/_rels/footnotes.xml.rels", root: "Relationships", in: package))
        #expect(footnotes.contains("<w:hyperlink r:id=\"rIdNote1\" w:history=\"1\">"
                                   + "<w:r><w:t xml:space=\"preserve\">Document 71</w:t></w:r></w:hyperlink>"), "\(footnotes)")
        #expect(F.target(of: "rIdNote1", in: footnoteRels) == "\(Self.hsg)frus1961-63v06/d71")
        #expect(document.contains("<w:hyperlink w:anchor=\"frus_row_1\" w:history=\"1\">"
                                  + "<w:r><w:t xml:space=\"preserve\">Document 7</w:t></w:r></w:hyperlink>"), "\(document)")
        #expect(!package.contains("> Document 71<") && !package.contains("> Document 7<"))
    }
}

// MARK: - L72: the Paris Peace Conference's own file, by class

/// The Commission to Negotiate Peace's own decimal file, Record Group 256, in Sources & Archives (L72, the owner's answer
/// of 2026-11-29, "By class"). Until then each `Paris Peace Conf.` number was a group of its own, named by its number, as
/// 1.0 made every file: 1,548 notes in 13 volumes of a full index at version 77. Since L72 a group per class of the
/// Commission's file, "Paris Peace Conference Records, 184.01102, RG 256", each document's row naming its file; with no
/// class in words, since the Department's label table does not describe this file, and no scan, since a scan's two
/// routes are the Department's. A class the Department's own file uses too, `861.00`, is a group apart from the
/// Department's: 46 of the 145 classes the Commission's notes print are.
///
/// Version history:
///   1.0 — 2026-11-29 (L72): initial implementation
@Suite("L72: the Paris Peace Conference's own file, by class, in Sources & Archives")
@MainActor
struct ParisPeaceConferenceSourcesTests {

    /// A note of the Commission's file, `Paris Peace Conf.` and `number`, as the index stores it.
    private static func paris(_ document: String, _ number: String) -> CollectionGeneratedBlocks.SourceRecord {
        .init(volumeId: "frus1919Parisv01", documentId: document, repository: "Department of State",
              recordGroup: "256", lotFile: nil, seriesName: "Paris Peace Conf. \(number)",
              rawText: "Paris Peace Conf. \(number): Telegram", citationEra: "decimal")
    }

    @Test("A group per class of the Commission's file, keyed with RG 256, each row naming its file")
    func groupedByClass() async {
        var source = CoverageBlockSource()
        source.sources = [
            Self.paris("d107", "184/17"),
            Self.paris("d200", "184.01102/146"),
            Self.paris("d201", "184.01102/147"),
            Self.paris("d239", "183.9 Brazil/2"),
            Self.paris("d300", "861.00/52"),
            .init(volumeId: "frus1919Russia", documentId: "d10", repository: "Department of State",
                  recordGroup: "RG-59", lotFile: nil, seriesName: "861.00/4567",
                  rawText: "861.00/4567: Telegram", citationEra: "decimal", decimalClass: "861.00"),
        ]
        let documents = source.sources.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalSources, documents: documents,
                                                            dataSource: source)
        #expect(block.rows.map(\.text) == [
            "Central Files, 861.00, RG 59", "Document 10 (frus1919Russia)",
            "Paris Peace Conference Records, 183.9, RG 256", "Document 239 (frus1919Parisv01)",
            "Paris Peace Conference Records, 184, RG 256", "Document 107 (frus1919Parisv01)",
            "Paris Peace Conference Records, 184.01102, RG 256",
            "Document 200 (frus1919Parisv01)", "Document 201 (frus1919Parisv01)",
            "Paris Peace Conference Records, 861.00, RG 256", "Document 300 (frus1919Parisv01)",
        ], "\(block.rows.map(\.text))")
        let parisGroups = block.rows.filter { $0.indentLevel == 0 && $0.text.hasPrefix("Paris") }
        #expect(parisGroups.allSatisfy { $0.secondaryText == nil && $0.url == nil },
                "a Paris group read the Department's classification: \(parisGroups.map { $0.secondaryText ?? "-" })")
        let members = block.rows.filter { $0.indentLevel == 1 }
        #expect(members.map { $0.secondaryText ?? "-" } == [
            "861.00/4567", "Paris Peace Conf. 183.9 Brazil/2", "Paris Peace Conf. 184/17",
            "Paris Peace Conf. 184.01102/146", "Paris Peace Conf. 184.01102/147", "Paris Peace Conf. 861.00/52",
        ])
        #expect(members.dropFirst().allSatisfy { $0.url == nil }, "a Paris row was given a scan of the Department's")
    }

    @Test("A number that names no class of the Commission's file stays a group of its own")
    func aMisprintStaysByNumber() async {
        var source = CoverageBlockSource()
        source.sources = [Self.paris("d400", "8611.0146/1"), Self.paris("d401", "861 K.00/15")]
        let documents = source.sources.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalSources, documents: documents,
                                                            dataSource: source)
        #expect(!block.rows.contains { $0.text.hasPrefix("Paris Peace Conference Records") }, "\(block.rows.map(\.text))")
        #expect(block.rows.filter { $0.indentLevel == 0 }.count == 2, "\(block.rows.map(\.text))")
    }

    /// The Commission's own personnel files (`184.1 Polk, Frank L.`), which the parser took for no central file until L72
    /// (the owner's answer "Take L72's picks", the 41 outside the residue), are grouped by their class as the rest of the
    /// Commission's file is.
    @Test("The Commission's personnel files are grouped by their class")
    func theCommissionsPersonnelFiles() async {
        var source = CoverageBlockSource()
        source.sources = [Self.paris("d58", "184.1 Polk, Frank L"), Self.paris("d59", "184.1–Helms, Birch")]
        let documents = source.sources.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalSources, documents: documents,
                                                            dataSource: source)
        #expect(block.rows.map(\.text) == [
            "Paris Peace Conference Records, 184.1, RG 256", "Document 58", "Document 59",
        ], "\(block.rows.map(\.text))")
    }
}

// MARK: - L72: the Numerical File's case numbers, a kind of their own

/// The Numerical File's case numbers in Sources & Archives (L72, the owner's answer of 2026-11-29, "Take L72's picks",
/// D): from 1906 to 1910 the Department filed by case, and the volumes of 1907 to 1911 cite a document by its case and
/// its item, `File No. 4478/1.`. Until L72 each number was a group of its own, as 1.0 made every file: 2,435 notes in
/// 421 cases. Since L72 a group per case, "Numerical File, case 4478, RG 59", each row naming its number. A case number
/// is not a class, so none is stored as one; a number of the same shape in a later volume stays by its number.
///
/// Version history:
///   1.0 — 2026-11-29 (L72): initial implementation
@Suite("L72: the Numerical File's case numbers in Sources & Archives")
@MainActor
struct NumericalFileCaseSourcesTests {

    /// A note of `volume`'s that cites `number` with the *File No.* label, as the index stores it.
    private static func note(_ volume: String, _ document: String, _ number: String) -> CollectionGeneratedBlocks.SourceRecord {
        .init(volumeId: volume, documentId: document, repository: "Department of State", recordGroup: "59",
              lotFile: nil, seriesName: number, rawText: "File No. \(number).", citationEra: "decimal")
    }

    @Test("A group per case, each row naming its number; a later volume's number stays by itself")
    func groupedByCase() async {
        var source = CoverageBlockSource()
        source.sources = [
            Self.note("frus1907p1", "d10", "4478/1"),
            Self.note("frus1907p1", "d11", "4478/2"),
            Self.note("frus1907p1", "d2", "1271"),
            Self.note("frus1917", "d754", "6993/3"),
        ]
        let documents = source.sources.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        let block = await CollectionGeneratedBlocks.resolve(type: .archivalSources, documents: documents,
                                                            dataSource: source)
        #expect(block.rows.map(\.text) == [
            "Central Files, 6993/3, RG 59", "Document 754 (frus1917)",
            "Numerical File, case 1271, RG 59", "Document 2 (frus1907p1)",
            "Numerical File, case 4478, RG 59", "Document 10 (frus1907p1)", "Document 11 (frus1907p1)",
        ], "\(block.rows.map(\.text))")
        #expect(block.rows.filter { $0.indentLevel == 1 }.map { $0.secondaryText ?? "-" } == [
            "-", "1271", "4478/1", "4478/2",
        ])
    }
}

// MARK: - L134: the Persons Index's rule and Documents Cited's links, shown first

/// L134's defects in two of a collection's blocks, shown first (decision 183), on the index's own values.
///
/// - **The Persons Index reads as empty when a document names ten people** (#2228): R12's collection *R12 L112*, three
///   documents of `frus1946v06`, a volume that tags no one, and `frus1955-57v06` d19, which names ten people, each in
///   that document alone. A collection of four or more lists only the people named in two of its documents, so it
///   lists none, and 1.1 (1865) printed under its line *None of this collection’s documents has anything to list
///   here.*, which says the documents named no one. The ten are the index's rows for d19 at version 78, read from R12's
///   full index on 2026-12-16.
/// - **Documents Cited, Not Included links nothing** (#2277, the owner's idea of 2026-12-16): a document's row is to
///   lead to the document's page on history.state.gov, and a row of one page to the page's, where the site offers
///   *Show Documents on this Page*. A row of several pages is to lead to its volume's page, the owner's answer 595,
///   where the issue recommended leaving it plain: here 1943 vol. III's pp. 529 and 531, which d669 leaves on their
///   pages, and two pages of an E-volume. A row of one page of a volume that numbers its pages afresh in each document
///   stays plain: the site names a page by its break's `xml:id`, and `frus1981-88v16`'s breaks carry none (the
///   E-volumes' are `d1-01`). No reference in that index cites such a page. The site answered 200 for
///   `frus1961-63v06/pg_315` (#2277), and the other pages are pages their volumes print.
///
/// Version history:
///   1.0 — 2026-12-16 (L134): initial implementation
///   1.1 — 2026-12-17 (L134): a row of several pages leads to its volume's page, the owner's answer 595
@Suite("L134: the Persons Index's rule and Documents Cited's links, shown first")
@MainActor
struct CollectionBlocksPrintAndLinkGapTests {

    /// The ten people the index tags in `frus1955-57v06` d19: their ids, names and descriptions in the volume.
    static let documentNineteenPeople: [(ref: String, name: String, description: String)] = [
        ("p_CACC1", "Castillo Armas, Colonel Carlos", "President of Guatemala until July 26, 1957"),
        ("p_CSJL1", "Cruz Salazar, Jose Luis", "Guatemalan Ambassador to the United States"),
        ("p_LJSJ1", "Lay, James S., Jr.", "Executive Secretary of the National Security Council"),
        ("p_LDJ1", "Lozano Díaz, Julio", "Honduran Head of State until October 21, 1956"),
        ("p_MPE1", "Magloire, Paul E.", "President of Haiti until December 12, 1956"),
        ("p_RAAW1", "Radford, Admiral Arthur W.", "USN, Chairman of the Joint Chiefs of Staff until August 14, 1957"),
        ("p_RPGG1", "Rojas Pinilla, General Gustavo", "President of Colombia until May 10, 1957"),
        ("p_SGA1", "Smathers, George A.", "Democratic Senator from Florida; member, Senate Finance Committee and "
            + "Senate Interstate and Foreign Commerce Committee"),
        ("p_SGA2", "Somoza García, Anastasio", "President of Nicaragua until September 29, 1956"),
        ("p_YFGM1", "Ydígoras Fuentes, General Miguel", "Presidential candidate in Guatemalan election of October 20, "
            + "1957; President of Guatemala, 1959–1962"),
    ]

    /// The ten people of `frus1955-57v06` d19, as the index's mentions of them there (`documentNineteenPeople`).
    static var documentNineteenMentions: [CollectionGeneratedBlocks.PersonMention] {
        documentNineteenPeople.map {
            CollectionGeneratedBlocks.PersonMention(identityKey: $0.ref, name: $0.name, description: $0.description,
                                                    role: nil, volumeId: "frus1955-57v06", documentId: "d19", ref: $0.ref)
        }
    }

    /// *R12 L112*'s four documents, in the collection's order.
    static let r12Documents: [(volumeId: String, documentId: String)] =
        [("frus1946v06", "d264"), ("frus1946v06", "d370"), ("frus1946v06", "d453"), ("frus1955-57v06", "d19")]

    @Test("L134 (#2228): a collection of four whose one document names ten people does not say its documents named no one")
    func personsIndexDoesNotSayNoOne() async throws {
        let mentions = Self.documentNineteenMentions
        let source = CoverageBlockSource(volumeAnnotations: try CoverageFixtures.shippedAnnotations(), mentions: mentions)
        let block = await CollectionGeneratedBlocks.resolve(type: .personsIndex, documents: Self.r12Documents,
                                                            dataSource: source, locale: Locale(identifier: "en_US"))
        #expect(block.coverageLine
                == "The editors tagged people in 1 of this collection’s 2 volumes, and only that volume’s people are listed.")
        #expect(block.rows.map(\.text) != [CollectionGeneratedBlocks.emptyRowText],
                "the block says the collection's documents named no one, and d19 names ten")
        // It says the rule instead (#2228, the owner's answer 593).
        #expect(block.rows.map(\.text) == [CollectionGeneratedBlocks.personsIndexBelowThresholdText])
        #expect(block.rows.allSatisfy { $0.secondaryText == nil && $0.url == nil && $0.linkTargets.isEmpty })

        // A fifth document that names one of the ten again lists that person alone, and no rule.
        let again = mentions + [CollectionGeneratedBlocks.PersonMention(
            identityKey: "p_SGA2", name: "Somoza García, Anastasio", description: nil, role: nil,
            volumeId: "frus1955-57v06", documentId: "d20", ref: "p_SGA2")]
        let five = await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: Self.r12Documents + [("frus1955-57v06", "d20")],
            dataSource: CoverageBlockSource(volumeAnnotations: try CoverageFixtures.shippedAnnotations(), mentions: again),
            locale: Locale(identifier: "en_US"))
        #expect(five.rows.map(\.text) == ["Somoza García, Anastasio"])

        // With three documents everyone named is listed, by the rule for a smaller collection.
        let three = await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: Array(Self.r12Documents.suffix(3)),
            dataSource: source, locale: Locale(identifier: "en_US"))
        #expect(three.rows.count == Self.documentNineteenPeople.count)
    }

    /// A reference from `frus1946v06` d669 to `target` in `volume`.
    private static func reference(_ volume: String, _ target: String, page: String? = nil,
                                  resolution: PageSpanResolver.PageResolution? = nil,
                                  onPage: CitedPageMap.Entry? = nil) -> CitedReference {
        CitedReference(sourceVolumeId: "frus1946v06", sourceDocumentId: "d669", targetVolumeId: volume,
                       targetDocumentId: target, citedPageId: page, pageResolution: resolution, pageDocuments: onPage)
    }

    @Test("L134 (#2277): a document's row leads to its page, a row of one page to the page's, and a row of several to the volume's")
    func documentsCitedRowsLink() async {
        let block = await CollectionGeneratedBlocks.resolve(
            type: .documentsCited, documents: [("frus1946v06", "d669")],
            dataSource: CitedBlockSource(references: [
                Self.reference("frus1946v06", "d640"),
                Self.reference("frus1946v06", "d659", page: "pg_931", resolution: .first,
                               onPage: CitedPageMap.Entry(claim: .begins, documentIds: ["d659", "d660"])),
                Self.reference("frus1943v03", "pg_529", onPage: CitedPageMap.Entry(claim: .begins, documentIds: ["d397"])),
                Self.reference("frus1943v03", "pg_531"),
                Self.reference("frus1961-63v06", "pg_315"),
                Self.reference("frus1969-76ve05p1", "pg_3",
                               onPage: CitedPageMap.Entry(claim: .numberedPerDocument, documentIds: ["d12", "d13"])),
                Self.reference("frus1969-76ve05p1", "pg_7",
                               onPage: CitedPageMap.Entry(claim: .numberedPerDocument, documentIds: ["d20"])),
                Self.reference("frus1981-88v16", "pg_2",
                               onPage: CitedPageMap.Entry(claim: .numberedPerDocument, documentIds: ["d160", "d161"])),
            ]))
        let site = "https://history.state.gov/historicaldocuments/"
        #expect(block.rows.map { String(repeating: "  ", count: $0.indentLevel) + $0.text + " → " + ($0.url ?? "none") } == [
            "Vol frus1943v03, pp. 529 and 531. → \(site)frus1943v03", "  Short frus1946v06 d669. → none",
            "Full frus1946v06 d640. → \(site)frus1946v06/d640", "  Short frus1946v06 d669. → none",
            "Vol frus1946v06, p. 931. → \(site)frus1946v06/pg_931", "  Short frus1946v06 d669. → none",
            "Vol frus1961-63v06, p. 315. → \(site)frus1961-63v06/pg_315", "  Short frus1946v06 d669. → none",
            "Vol frus1969-76ve05p1, pp. 3 and 7. → \(site)frus1969-76ve05p1", "  Short frus1946v06 d669. → none",
            "Vol frus1981-88v16, p. 2. → none", "  Short frus1946v06 d669. → none",
        ])
    }
}

// MARK: - L167: a lot's name, and a CIA job

/// What Sources & Archives calls a lot whose stored series is a bare "Files", and a CIA job (the owner's answer 741). The
/// notes are the corpus's own, as a full index at version 80 stores them.
///
/// Version history:
///   1.0 — L167: initial implementation
@Suite("L167: a lot's name and a CIA job in Sources & Archives")
@MainActor
struct LotNameSourcesTests {

    /// A row of a volume's lot.
    private static func lot(_ volume: String, _ document: String, _ lot: String, series: String?,
                            _ note: String) -> CollectionGeneratedBlocks.SourceRecord {
        .init(volumeId: volume, documentId: document, repository: "Department of State", recordGroup: "59", lotFile: lot,
              seriesName: series, rawText: note, citationEra: "lot_file")
    }

    /// The block's rows over `sources`, in their order.
    private static func rows(_ sources: [CollectionGeneratedBlocks.SourceRecord]) async -> [String] {
        var source = ThreeBlocksBlockSource()
        source.sources = sources
        return await CollectionGeneratedBlocks.resolve(type: .archivalSources,
                                                       documents: sources.map { ($0.volumeId, $0.documentId) },
                                                       dataSource: source).rows.map(\.text)
    }

    @Test("A bare \"Files\" gives way to the lot's printed name, and a box and a note with no series keep their rows")
    func aBareFilesTakesTheLotsName() async {
        let rows = await Self.rows([
            Self.lot("frus1961-63v18", "d165", "72 D 316", series: "Files", "Source: Department of State, S/S – NSC Files: Lot 72 D 316, NSAM 227. Secret."),
            Self.lot("frus1961-63v18", "d192", "72 D 316", series: nil, "Source: Department of State, NSAM Files: Lot 72 D 316, NSAM 228. Secret."),
            Self.lot("frus1961-63v18", "d212", "72 D 316", series: "Box 891", "Source: Department of State, S/S - NSC Files: Lot 72 D 316, Box 891, NSAM 228. Secret."),
        ])
        #expect(rows == ["Box 891, Lot 72 D 316, RG 59, Department of State", "Document 212",
                         "Lot 72 D 316, RG 59, Department of State", "Document 192",
                         "S/S–NSC Files, Lot 72 D 316, RG 59, Department of State", "Document 165"])
    }

    @Test("A bare \"Files\" whose notes print no name before the number joins the lot's notes with no series")
    func aBareFilesWithNoNameJoinsTheLot() async {
        let rows = await Self.rows([
            Self.lot("frus1951v06p1", "d121", "M–88", series: "Files", "Lot M–88: CFM Files"),
            Self.lot("frus1951v06p1", "d123", "M–88", series: nil, "Lot M–88"),
        ])
        #expect(rows == ["Lot M–88, RG 59, Department of State", "Document 121", "Document 123"])
    }

    @Test("A CIA job number is called a job")
    func aJobIsCalledAJob() async {
        let rows = await Self.rows([.init(
            volumeId: "frus1945-50Intel", documentId: "d97", repository: "Central Intelligence Agency", recordGroup: nil,
            lotFile: "83–00036", seriesName: nil,
            rawText: "Source: Central Intelligence Agency Records, Job 83–00036, Box 3, Folder 16. Secret; American Eyes.",
            citationEra: "structured")])
        #expect(rows == ["Job 83–00036, Central Intelligence Agency", "Document 97"])
    }
}
